package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.dominio.diario.Movimiento
import io.github.tinnlaroli.mivaro.dominio.diario.sinEmoji
import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero
import org.xml.sax.Attributes
import org.xml.sax.InputSource
import org.xml.sax.SAXException
import org.xml.sax.helpers.DefaultHandler
import java.io.ByteArrayInputStream
import java.io.InputStream
import java.io.StringReader
import java.math.BigDecimal
import java.math.RoundingMode
import java.time.DateTimeException
import java.time.LocalDate
import java.util.zip.ZipInputStream
import javax.xml.parsers.SAXParserFactory

class ArchivoInvalido(mensaje: String) : Exception(mensaje)

/** [inicial] es el saldo con el que empieza el primer mes: no es un movimiento y se avisa aparte. */
class Contenido(val movimientos: List<Movimiento>, val inicial: Long)

/**
 * Lee un .xlsx con el formato de la plantilla: una pestaña por mes y movimientos desde la fila 7,
 * con Fecha, Concepto, Categoría, Entró, Salió, Queda, Notas y Grupo. Las demás pestañas se ignoran.
 */
object ArchivoExcel {
    private const val PRIMERA = 7
    private const val MAXIMO = 30_000_000 // bytes ya descomprimidos; una hoja normal no llega a 2 MB
    private val meses = listOf(
        "enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre",
    )

    fun leer(archivo: InputStream): Contenido {
        val partes = try {
            abrir(archivo)
        } catch (e: java.util.zip.ZipException) {
            throw ArchivoInvalido(NO_ES)
        }
        val libro = partes["xl/workbook.xml"] ?: throw ArchivoInvalido(NO_ES)
        return try {
            leer(partes, libro)
        } catch (e: SAXException) {
            throw ArchivoInvalido("El archivo está dañado. Vuelve a descargarlo.")
        }
    }

    private fun leer(partes: Map<String, ByteArray>, libro: ByteArray): Contenido {
        val rutas = HashMap<String, String>()
        partes["xl/_rels/workbook.xml.rels"]?.let { x ->
            recorrer(x) { n, a -> if (n == "Relationship") rutas[a.getValue("Id")] = a.getValue("Target") }
        }
        val pestanas = ArrayList<Pair<String, String>>()
        recorrer(libro) { n, a -> if (n == "sheet") pestanas += a.getValue("name") to rutas[a.getValue("r:id")].orEmpty() }
        val textos = partes["xl/sharedStrings.xml"]?.let(::textos).orEmpty()

        val todos = ArrayList<Movimiento>()
        val iniciales = ArrayList<Pair<LocalDate, Long>>()
        var hubo = false
        for ((nombre, ruta) in pestanas) {
            val mes = meses.indexOf(nombre.trim().substringBefore(' ').lowercase()) + 1
            if (mes == 0) continue
            hubo = true
            val xml = partes[if (ruta.startsWith("/")) ruta.drop(1) else "xl/$ruta"] ?: continue
            val filas = celdas(xml, textos)
            val anio = nombre.trim().substringAfter(' ', "").trim().toIntOrNull()
                ?: filas.filterKeys { it >= PRIMERA }.values.firstNotNullOfOrNull { fecha(it['A']) }?.year
                ?: LocalDate.now().year
            val respaldo = LocalDate.of(anio, mes, 1)
            iniciales += respaldo to (centavos(filas[4]?.get('B')) ?: 0)
            for ((_, f) in filas.filterKeys { it >= PRIMERA }.toSortedMap()) {
                val entro = centavos(f['D']) ?: 0
                val monto = if (entro > 0) entro else centavos(f['E']) ?: 0
                if (monto <= 0) continue
                todos += Movimiento(
                    fecha = fecha(f['A']) ?: respaldo,
                    concepto = f['B'].orEmpty().trim(),
                    categoria = f['C'].orEmpty().trim(),
                    ingreso = entro > 0, monto = Dinero(monto),
                    notas = f['G'].orEmpty().trim(), grupo = f['H'].orEmpty().trim(),
                )
            }
        }
        if (!hubo) throw ArchivoInvalido("No encontré pestañas con nombre de mes, como \"Enero\" o \"Enero 2027\".")
        return Contenido(todos, iniciales.minByOrNull { it.first }?.second ?: 0)
    }

    private fun abrir(archivo: InputStream): Map<String, ByteArray> {
        val partes = HashMap<String, ByteArray>()
        var total = 0
        ZipInputStream(archivo).use { zip ->
            while (true) {
                val e = zip.nextEntry ?: break
                if (!e.name.endsWith(".xml") && !e.name.endsWith(".rels")) continue
                val salida = java.io.ByteArrayOutputStream()
                val trozo = ByteArray(16_384)
                while (true) {
                    val n = zip.read(trozo)
                    if (n < 0) break
                    total += n
                    if (total > MAXIMO) throw ArchivoInvalido("El archivo es demasiado grande.")
                    salida.write(trozo, 0, n)
                }
                partes[e.name] = salida.toByteArray()
            }
        }
        return partes
    }

    private open class Lector : DefaultHandler() {
        /** Nunca se busca nada fuera del archivo. */
        override fun resolveEntity(publicId: String?, systemId: String?) = InputSource(StringReader(""))
    }

    /** Un Excel de verdad nunca declara un DOCTYPE. Con uno se puede pedir que se expanda hasta llenar la memoria. */
    private fun analizar(xml: ByteArray, h: DefaultHandler) {
        // Sin los ceros, se reconoce también si viene en UTF-16.
        if ("<!DOCTYPE" in String(xml, Charsets.ISO_8859_1).replace("\u0000", "")) throw ArchivoInvalido("El archivo está dañado. Vuelve a descargarlo.")
        SAXParserFactory.newInstance().newSAXParser().parse(ByteArrayInputStream(xml), h)
    }

    private fun recorrer(xml: ByteArray, f: (String, Attributes) -> Unit) = analizar(xml, object : Lector() {
        override fun startElement(uri: String?, local: String?, q: String, a: Attributes) = f(q, a)
    })

    private fun textos(xml: ByteArray): List<String> {
        val todos = ArrayList<String>()
        val actual = StringBuilder()
        var dentro = false
        analizar(xml, object : Lector() {
            override fun startElement(uri: String?, local: String?, q: String, a: Attributes) {
                if (q == "si") actual.clear()
                dentro = q == "t"
            }
            override fun characters(c: CharArray, i: Int, n: Int) { if (dentro) actual.append(c, i, n) }
            override fun endElement(uri: String?, local: String?, q: String) {
                dentro = false
                if (q == "si") todos += actual.toString()
            }
        })
        return todos
    }

    /** Fila → columna → texto. Solo las columnas de una letra, que son las que se usan. */
    private fun celdas(xml: ByteArray, textos: List<String>): Map<Int, Map<Char, String>> {
        val filas = HashMap<Int, HashMap<Char, String>>()
        val actual = StringBuilder()
        var donde = ""
        var tipo = ""
        var dentro = false
        analizar(xml, object : Lector() {
            override fun startElement(uri: String?, local: String?, q: String, a: Attributes) {
                if (q == "c") {
                    donde = a.getValue("r").orEmpty()
                    tipo = a.getValue("t").orEmpty()
                    actual.clear()
                }
                dentro = q == "v" || q == "t"
            }
            override fun characters(c: CharArray, i: Int, n: Int) { if (dentro) actual.append(c, i, n) }
            override fun endElement(uri: String?, local: String?, q: String) {
                dentro = false
                if (q != "c" || actual.isEmpty() || donde.length < 2 || donde.length > 8 || !donde.drop(1).all { it in '0'..'9' } || tipo == "e") return
                val valor = if (tipo == "s") textos.getOrNull(actual.toString().trim().toIntOrNull() ?: -1) ?: return else actual.toString()
                filas.getOrPut(donde.drop(1).toInt()) { HashMap() }[donde[0]] = valor
            }
        })
        return filas
    }

    private fun centavos(s: String?): Long? {
        val n = s?.take(40)?.replace(Regex("[$,\\s]"), "")?.toBigDecimalOrNull() ?: return null
        // "1E999999999" cabe en una celda, pero escrito completo llena la memoria.
        if (n.signum() == 0 || n.precision() - n.scale().toLong() !in -20..13) return 0
        return n.multiply(BigDecimal(100)).setScale(0, RoundingMode.HALF_UP).toLong()
    }

    /** Excel guarda las fechas como días desde el 30 de diciembre de 1899; a mano pueden venir como texto. */
    private fun fecha(s: String?): LocalDate? {
        val t = s?.trim().orEmpty()
        t.toDoubleOrNull()?.let { return if (it in 20_000.0..80_000.0) LocalDate.of(1899, 12, 30).plusDays(it.toLong()) else null }
        return try {
            Regex("""(\d{1,2})/(\d{1,2})/(\d{4})""").matchEntire(t)?.destructured
                ?.let { (d, m, a) -> LocalDate.of(a.toInt(), m.toInt(), d.toInt()) } ?: LocalDate.parse(t.take(10))
        } catch (_: DateTimeException) {
            null
        }
    }

    private const val NO_ES = "Ese archivo no es de Excel. En Google Sheets usa Archivo > Descargar > Microsoft Excel (.xlsx)."
}

const val IMPORTADO = "imp-"

/**
 * Un id para cada movimiento según lo que dice, contando los iguales. Sirve para reconocer el mismo
 * movimiento en un archivo, en la base y en la hoja, aunque cada uno le haya puesto otro id.
 */
internal fun huellas(l: List<Movimiento>): List<String> {
    val veces = HashMap<String, Int>()
    return l.map { m ->
        val base = listOf(m.fecha, m.concepto.trim(), sinEmoji(m.categoria.trim()), m.ingreso, m.monto.centavos).joinToString("|")
        val n = veces.merge(base, 1, Int::plus)
        val suma = java.security.MessageDigest.getInstance("SHA-256").digest("$base|$n".toByteArray())
        IMPORTADO + suma.take(12).joinToString("") { "%02x".format(it) }
    }
}
