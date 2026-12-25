package io.github.tinnlaroli.mivaro.datos.precios

import io.github.tinnlaroli.mivaro.dominio.inversion.Precio
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoActivo
import org.json.JSONException
import org.json.JSONObject
import java.io.IOException
import java.net.URLEncoder
import java.time.LocalDate

/**
 * Acciones, fondos e índices que se siguen desde México, en pesos: https://databursatil.com/docs.html
 * Cada persona usa su propia [clave]. Los índices llevan "^" antes de su nombre.
 */
class DataBursatil(private val clave: String, private val hoy: LocalDate = LocalDate.now(), private val pedir: (String) -> String = ::bajar) : FuentePrecio {
    override val nombre = NOMBRE
    override val descanso = 5
    override val historias = 10
    override fun conoce(id: String) = ID.matches(id)

    override fun actuales(ids: List<String>): Map<String, Precio> {
        val (indices, acciones) = ids.partition { it.startsWith("^") }
        val r = HashMap<String, Precio>()
        for (l in acciones.chunked(50)) {
            val j = leer("cotizaciones", "concepto" to "u", "bolsa" to "BMV,BIVA", "emisora_serie" to l.joinToString(",", transform = ::valido))
            for (id in l) {
                val bolsas = j.sin(id) ?: continue
                // La que se movió al último; si empatan, la BMV.
                listOf("bmv", "biva").mapNotNull { bolsas.sin(it)?.let(::precio) }.maxByOrNull { it.first }?.let { r[id] = it.second }
            }
        }
        if (indices.isNotEmpty()) {
            val j = leer("indices", "ticker" to indices.joinToString(",") { valido(it).drop(1) })
            for (id in indices) j.sin(id.drop(1))?.let(::precio)?.let { r[id] = it.second }
        }
        return r
    }

    override fun historia(id: String, dias: Int): List<Precio> {
        if (id.startsWith("^")) return emptyList()
        val j = leer(
            "historicos", "emisora_serie" to valido(id), "inicio" to hoy.minusDays(dias.coerceIn(1, UN_ANIO) - 1L).toString(), "final" to hoy.toString(),
        )
        return j.keys().asSequence().mapNotNull { dia ->
            val v = j.optJSONArray(dia)?.optDouble(0) ?: j.optJSONObject(dia)?.optDouble("precio") ?: return@mapNotNull null
            val f = fecha(dia)
            if (f != null && v.isFinite() && v > 0) Precio(f, v, nombre) else null
        }.sortedBy { it.fecha }.toList()
    }

    /** Los que quedan este mes. */
    fun creditos(): Long =
        leer("creditos").opt("disponibles")?.toString()?.filter { it.isDigit() || it == '.' }?.toDoubleOrNull()?.toLong() ?: throw IOException(RARO)

    /** Todo lo que se puede seguir. Pesa, así que se guarda en el teléfono y ahí se busca. */
    fun catalogo(): List<Hallazgo> {
        val r = ArrayList<Hallazgo>()
        for ((mercado, lugar) in listOf("local" to "Bolsa mexicana", "global" to "Mercado global")) {
            val j = leer("emisoras", "mercado" to mercado)
            for (emisora in j.keys()) {
                val series = j.optJSONObject(emisora) ?: continue
                for (serie in series.keys()) {
                    val d = series.optJSONObject(serie) ?: continue
                    val id = emisora.trim() + serie.trim()
                    if (!ID.matches(id) || RETIRADA.containsMatchIn(d.optString("estatus"))) continue
                    val simbolo = (emisora.trim() + serie.trim().trim('*')).uppercase()
                    val tipo = if (FONDO.containsMatchIn(d.optString("tipo_valor_id"))) TipoActivo.FONDO else TipoActivo.ACCION
                    if (simbolo.length <= 20) r += Hallazgo(id, simbolo, nombreBonito(d.optString("razon_social")).ifEmpty { simbolo }, tipo, lugar)
                }
            }
        }
        val j = leer("indices")
        for (k in j.keys()) {
            val nombre = nombreBonito(j.optJSONObject(k)?.optString("e").orEmpty())
            if (ID.matches("^$k") && k.length <= 20) r += Hallazgo("^$k", k.uppercase(), nombre.ifEmpty { k }, TipoActivo.OTRO, "Índice")
        }
        if (r.isEmpty()) throw IOException(RARO)
        return r.distinctBy { it.id }
    }

    private fun precio(d: JSONObject): Pair<String, Precio>? {
        val v = d.optDouble("u")
        val cuando = d.optString("f")
        return if (v.isFinite() && v > 0) cuando to Precio(minOf(fecha(cuando) ?: hoy, hoy), v, nombre) else null
    }

    private fun fecha(s: String) = try { LocalDate.parse(s.take(10)) } catch (_: java.time.DateTimeException) { null }

    /** La documentación no dice si respeta mayúsculas. */
    private fun JSONObject.sin(llave: String): JSONObject? =
        optJSONObject(llave) ?: keys().asSequence().firstOrNull { it.equals(llave, true) }?.let(::optJSONObject)

    private fun leer(que: String, vararg datos: Pair<String, String>): JSONObject {
        val ruta = datos.joinToString("") { (k, v) -> "&$k=" + URLEncoder.encode(v, "UTF-8") }
        try {
            val j = JSONObject(pedir("https://api.databursatil.com/v2/$que?token=" + URLEncoder.encode(clave, "UTF-8") + ruta))
            if (j.has("Error")) throw IOException(motivo(j))
            return j
        } catch (e: FallaDeFuente) {
            throw IOException(
                when {
                    e.codigo == 429 -> "DataBursatil pide esperar antes de consultar otra vez"
                    else -> try { motivo(JSONObject(e.cuerpo)) } catch (_: JSONException) { "DataBursatil no respondió bien (${e.codigo})" }
                },
            )
        } catch (e: JSONException) {
            throw IOException(RARO, e)
        }
    }

    /** Nunca se repite lo que contestó, por si incluyera la clave. */
    private fun motivo(j: JSONObject): String {
        val e = j.opt("Error")
        return when {
            (e as? JSONObject)?.has("token") == true -> "DataBursatil no reconoce tu clave"
            Regex("cr[eé]dito", RegexOption.IGNORE_CASE).containsMatchIn("$e") -> "Se acabaron tus créditos de DataBursatil de este mes"
            else -> "DataBursatil no pudo contestar"
        }
    }

    /** El id puede venir de la hoja: no debe poder cambiar lo que se consulta. */
    private fun valido(id: String) = id.also { require(ID.matches(it)) { "Clave inválida" } }

    companion object {
        const val NOMBRE = "databursatil"
        val ID = Regex("""\^?[\p{L}\p{N}*&./+_-]{1,30}""")
        private const val RARO = "DataBursatil respondió algo inesperado"
        private val RETIRADA = Regex("CANCEL|INACTIV", RegexOption.IGNORE_CASE)

        /** 1B y 1I: títulos que siguen a un grupo de acciones, de aquí y de fuera. */
        private val FONDO = Regex("^1[BI]", RegexOption.IGNORE_CASE)

        fun revisar(clave: String): String = clave.trim().also {
            require(Regex("[A-Za-z0-9]{20,64}").matches(it)) { "Esa clave no está completa. Cópiala de tu Dashboard de DataBursatil." }
        }

        private val LEGAL = Regex("""[,.]?\s+(S\.?\s?A\.?(\s?B\.?)?(\s?P\.?\s?I\.?)?(\s+DE\s+C\.?\s?V\.?)?|INC|CORP|CORPORATION|LTD|PLC|N\.?V|CO)\.?\s*$""", RegexOption.IGNORE_CASE)
        private val CHICAS = setOf("de", "del", "la", "las", "los", "el", "y", "e", "of", "the", "and")

        /** "ARCA CONTINENTAL, S.A.B. DE C.V." queda "Arca Continental". */
        fun nombreBonito(s: String): String {
            val corto = s.trim().replace(LEGAL, "").trim().trimEnd(',').ifEmpty { s.trim() }.replace(Regex("\\s+"), " ").take(60).trim()
            if (corto != corto.uppercase()) return corto
            return corto.split(' ').mapIndexed { i, p ->
                val m = p.lowercase()
                if (i > 0 && m in CHICAS) m else m.replaceFirstChar { it.uppercase() }
            }.joinToString(" ")
        }
    }
}
