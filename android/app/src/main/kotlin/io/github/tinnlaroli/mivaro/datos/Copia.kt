package io.github.tinnlaroli.mivaro.datos

import app.cash.sqldelight.TransacterImpl
import app.cash.sqldelight.db.QueryResult
import app.cash.sqldelight.db.SqlDriver
import io.github.tinnlaroli.mivaro.dominio.diario.Movimiento
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.time.LocalDate
import java.util.zip.GZIPInputStream
import java.util.zip.GZIPOutputStream

/** La base completa en un archivo, para guardarla donde uno quiera y regresarla después. */
class Copia(driver: SqlDriver) : TransacterImpl(driver) {

    /** Lo que trae un respaldo ya abierto. */
    class Contenida(val datos: JSONObject) {
        val fecha: String get() = datos.optString("fecha")
        val ajustes: JSONObject get() = datos.optJSONObject("ajustes") ?: JSONObject()
        fun cuantos(tabla: String) = datos.getJSONObject("tablas").optJSONObject(tabla)?.getJSONArray("filas")?.length() ?: 0
    }

    fun crear(clave: String, ajustes: JSONObject, hoy: LocalDate = LocalDate.now()): ByteArray {
        val tablas = JSONObject()
        transaction { for (t in TABLAS) tablas.put(t, leer(t)) }
        val j = JSONObject().put("version", Esquema.version).put("fecha", hoy.toString()).put("ajustes", ajustes).put("tablas", tablas)
        val junto = ByteArrayOutputStream()
        GZIPOutputStream(junto).use { it.write(j.toString().toByteArray()) }
        return Cifrado.cerrar(junto.toByteArray(), clave)
    }

    fun abrir(archivo: ByteArray, clave: String): Contenida {
        val j = try {
            JSONObject(GZIPInputStream(ByteArrayInputStream(Cifrado.abrir(archivo, clave))).use(::descomprimir).decodeToString())
        } catch (_: JSONException) {
            throw ArchivoInvalido("El archivo está dañado")
        }
        if (j.optLong("version") > Esquema.version) throw ArchivoInvalido("Ese respaldo es de una versión más nueva. Actualiza MiVaro primero.")
        if (j.optLong("version") < 8 || !j.has("tablas")) throw ArchivoInvalido("El archivo está dañado")
        return Contenida(j)
    }

    /** Con tope: unos KB bien hechos se pueden inflar hasta llenar la memoria. */
    private fun descomprimir(e: InputStream): ByteArray {
        val s = ByteArrayOutputStream()
        val parte = ByteArray(65_536)
        while (true) {
            val n = e.read(parte)
            if (n < 0) return s.toByteArray()
            s.write(parte, 0, n)
            if (s.size() > MAXIMO) throw ArchivoInvalido("El archivo es demasiado grande")
        }
    }

    /** Cambia todo lo que hay por lo del respaldo, o no cambia nada si algo falla. */
    fun restaurar(c: Contenida) = transaction {
        val tablas = c.datos.getJSONObject("tablas")
        for (t in TABLAS.reversed()) driver.execute(null, "DELETE FROM $t", 0)
        for (t in TABLAS) tablas.optJSONObject(t)?.let { escribir(t, it) }
        // Vuelve a subirse completo: una hoja más vieja, o de otra persona, no debe borrar lo que se acaba de recuperar.
        for (t in TABLAS) {
            if ("sync" !in columnas(t)) continue
            val importados = if (t == "mov") " AND id NOT LIKE '$IMPORTADO%'" else ""
            driver.execute(null, "UPDATE $t SET sync = 1, rev = rev + 1 WHERE sync <> 2$importados", 0)
        }
    }

    private fun columnas(tabla: String): List<String> = driver.executeQuery(null, "PRAGMA table_info($tabla)", { c ->
        QueryResult.Value(buildList { while (c.next().value) add(c.getString(1)!!) })
    }, 0).value

    private fun leer(tabla: String): JSONObject {
        val cs = columnas(tabla)
        val filas = driver.executeQuery(null, "SELECT ${cs.joinToString { "typeof($it), $it" }} FROM $tabla", { c ->
            val l = JSONArray()
            while (c.next().value) {
                l.put(JSONArray(cs.indices.map { i ->
                    when (c.getString(i * 2)) {
                        "null" -> JSONObject.NULL
                        "integer" -> c.getLong(i * 2 + 1)
                        "real" -> c.getDouble(i * 2 + 1)
                        else -> c.getString(i * 2 + 1)
                    }
                }))
            }
            QueryResult.Value(l)
        }, 0).value
        return JSONObject().put("columnas", JSONArray(cs)).put("filas", filas)
    }

    private fun escribir(tabla: String, j: JSONObject) {
        val hay = columnas(tabla).toSet()
        val traidas = j.getJSONArray("columnas").let { a -> (0 until a.length()).map(a::getString) }
        // Los nombres salen de esta base, no del archivo.
        val van = traidas.withIndex().filter { it.value in hay }
        if (van.isEmpty()) return
        val sql = "INSERT INTO $tabla(${van.joinToString { it.value }}) VALUES (${van.joinToString { "?" }})"
        val filas = j.getJSONArray("filas")
        for (n in 0 until filas.length()) {
            val f = filas.getJSONArray(n)
            driver.execute(null, sql, van.size) {
                van.forEachIndexed { i, (k, _) ->
                    when (val v = f.get(k)) {
                        JSONObject.NULL -> bindString(i, null)
                        is Int -> bindLong(i, v.toLong())
                        is Long -> bindLong(i, v)
                        is Number -> bindDouble(i, v.toDouble())
                        else -> bindString(i, v.toString())
                    }
                }
            }
        }
    }

    companion object {
        private const val MAXIMO = 128 shl 20

        /** Cada una después de las que menciona, para poder llenarlas en este orden y vaciarlas al revés. */
        val TABLAS = listOf(
            "moneda", "grupo", "categoria", "cuenta", "mov", "pase", "corte", "limite", "fijo", "fijo_vez", "meta", "aporte",
            "activo", "operacion", "precio", "tipo_cambio", "app", "aviso", "regla", "pista", "antes", "quitado",
        )

        /** Para abrirlo en Excel. Un texto que empieza como fórmula lleva un apóstrofo, para que no se ejecute. */
        fun csv(movimientos: List<Movimiento>, tarjetas: Map<String, String>): String {
            fun celda(s: String): String {
                val t = if (s.isNotEmpty() && s[0] in "=+-@\t\r") "'$s" else s
                return if (t.any { it in ",\"\n\r" }) "\"${t.replace("\"", "\"\"")}\"" else t
            }
            val filas = movimientos.sortedBy { it.fecha }.map { m ->
                listOf(
                    m.fecha.toString(), if (m.ingreso) "Ingreso" else "Egreso", m.monto.centavos.toBigDecimal().movePointLeft(2).toPlainString(),
                ) + listOf(m.concepto, m.categoria, m.grupo, tarjetas[m.cuenta].orEmpty(), m.notas).map(::celda)
            }
            return (listOf(listOf("Fecha", "Tipo", "Monto", "Concepto", "Categoría", "Grupo", "Tarjeta", "Notas")) + filas)
                .joinToString("\r\n", prefix = "\uFEFF", postfix = "\r\n") { it.joinToString(",") }
        }
    }
}
