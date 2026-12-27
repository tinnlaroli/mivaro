package io.github.tinnlaroli.mivaro.datos.precios

import io.github.tinnlaroli.mivaro.dominio.inversion.Precio
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoActivo
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.time.Duration
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId

/** Algo que se puede seguir, como lo llama la fuente. [lugar] es dónde cotiza. */
data class Hallazgo(val id: String, val simbolo: String, val nombre: String, val tipo: TipoActivo = TipoActivo.CRIPTO, val lugar: String = "Cripto")

/** Quién da los precios. Solo recibe qué se consulta, nunca cuánto se tiene. Los precios vienen en pesos; los índices, en puntos. */
interface FuentePrecio {
    val nombre: String

    /** Días seguidos que puede no haber precio sin que falte nada. */
    val descanso: Int

    /** Historias que se piden de una vez, para no pasar del tope de consultas. */
    val historias: Int
    fun conoce(id: String): Boolean

    /** El más reciente de cada uno, con su fecha: en fin de semana puede ser del viernes. */
    fun actuales(ids: List<String>): Map<String, Precio>

    /** Un precio por día de los últimos [dias]. Vacía si la fuente no la tiene. */
    fun historia(id: String, dias: Int): List<Precio>
}

const val UN_ANIO = 365

/** La respuesta no fue buena. No lleva la dirección, que puede incluir una clave. */
internal class FallaDeFuente(val codigo: Int, val cuerpo: String) : IOException("Respuesta $codigo")

private const val TOPE = 40 * 1024 * 1024

internal fun bajar(url: String): String {
    val c = URL(url).openConnection() as HttpURLConnection
    // Una redirección podría llevarse la clave que va en la dirección.
    c.instanceFollowRedirects = false
    c.connectTimeout = 15_000
    c.readTimeout = 40_000
    c.setRequestProperty("Accept", "application/json")
    try {
        val n = c.responseCode
        if (n != 200) throw FallaDeFuente(n, c.errorStream?.use { it.readNBytesHasta(4096) }?.decodeToString().orEmpty())
        return c.inputStream.use(::textoConTope)
    } finally {
        c.disconnect()
    }
}

/** Una respuesta sin fin no debe llenar la memoria. */
internal fun textoConTope(e: java.io.InputStream): String {
    val b = e.readNBytesHasta(TOPE + 1)
    if (b.size > TOPE) throw IOException("La respuesta es demasiado grande")
    return b.decodeToString()
}

private fun java.io.InputStream.readNBytesHasta(tope: Int): ByteArray {
    val salida = java.io.ByteArrayOutputStream()
    val b = ByteArray(16 * 1024)
    while (salida.size() < tope) {
        val n = read(b, 0, minOf(b.size, tope - salida.size()))
        if (n < 0) break
        salida.write(b, 0, n)
    }
    return salida.toByteArray()
}

/**
 * Los días que faltan: cada hueco mayor a lo normal, contando los extremos. Da el último día que sí se conoce antes de cada uno,
 * o nulo si falta desde el principio.
 */
internal fun huecos(fechas: List<LocalDate>, desde: LocalDate, hoy: LocalDate, descanso: Int): List<LocalDate?> {
    val inicio = desde.minusDays(1)
    val l = listOf(inicio) + fechas.filter { it in desde..hoy }.sorted() + hoy
    return l.zipWithNext().filter { (a, b) -> a.plusDays(descanso + 1L) < b }.map { (a, _) -> a.takeIf { it != inicio } }
}

/** Recuerda las historias del día, para no pedir otra vez lo que se acaba de ver. */
internal class ConMemoria(private val fuente: FuentePrecio, private val hoy: LocalDate, private val vistas: MutableMap<String, List<Precio>>) : FuentePrecio by fuente {
    override fun historia(id: String, dias: Int): List<Precio> {
        val clave = "$nombre $id $hoy"
        vistas[clave]?.let { return it }
        return fuente.historia(id, dias).also { if (dias >= UN_ANIO) vistas[clave] = it }
    }
}

/** Si la bolsa pudo abrir entre dos momentos: de lunes a viernes, con margen por el horario de verano de Estados Unidos y el retraso. */
internal fun huboBolsa(antes: Instant, ahora: Instant): Boolean {
    if (antes > ahora || Duration.between(antes, ahora).toDays() >= 4) return true
    val a = antes.atZone(MEXICO)
    val b = ahora.atZone(MEXICO)
    return generateSequence(a.toLocalDate()) { it.plusDays(1) }.takeWhile { it <= b.toLocalDate() }
        .filter { it.dayOfWeek.value <= 5 }.any { a < it.atTime(16, 0).atZone(MEXICO) && b > it.atTime(7, 30).atZone(MEXICO) }
}

private val MEXICO = ZoneId.of("America/Mexico_City")
