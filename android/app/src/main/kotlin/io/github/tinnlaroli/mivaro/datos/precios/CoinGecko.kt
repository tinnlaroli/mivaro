package io.github.tinnlaroli.mivaro.datos.precios

import io.github.tinnlaroli.mivaro.dominio.inversion.Precio
import org.json.JSONException
import org.json.JSONObject
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.time.Instant
import java.time.ZoneId

/**
 * Precios de cripto. Se usa sin clave, así que admite pocas consultas por minuto: https://docs.coingecko.com/docs/keyless-public-api
 * [pedir] recibe la dirección y devuelve el texto; en las pruebas no toca la red.
 */
class CoinGecko(private val zona: ZoneId = ZoneId.systemDefault(), private val pedir: (String) -> String = ::bajar) : FuentePrecio {
    override val nombre = NOMBRE

    override fun actuales(ids: List<String>): Map<String, Double> {
        if (ids.isEmpty()) return emptyMap()
        val r = leer("simple/price?vs_currencies=mxn&precision=full&ids=" + ids.joinToString(",") { valido(it) })
        return ids.mapNotNull { id -> r.optJSONObject(id)?.optDouble("mxn")?.takeIf { it.isFinite() && it >= 0 }?.let { id to it } }.toMap()
    }

    override fun historia(id: String, dias: Int): List<Precio> {
        val l = leer("coins/${valido(id)}/market_chart?vs_currency=mxn&interval=daily&days=${dias.coerceIn(1, UN_ANIO)}").optJSONArray("prices")
            ?: return emptyList()
        return (0 until l.length()).mapNotNull { i ->
            val p = l.getJSONArray(i)
            val v = p.optDouble(1)
            if (v.isFinite() && v >= 0) Precio(Instant.ofEpochMilli(p.getLong(0)).atZone(zona).toLocalDate(), v, nombre) else null
        }.associateBy { it.fecha }.values.toList()
    }

    override fun buscar(texto: String): List<Hallazgo> {
        val l = leer("search?query=" + URLEncoder.encode(texto.trim(), "UTF-8")).optJSONArray("coins") ?: return emptyList()
        return (0 until minOf(l.length(), 12)).map(l::getJSONObject)
            .map { Hallazgo(it.getString("id"), it.getString("symbol").uppercase(), it.getString("name")) }
            .filter { ID.matches(it.id) }
    }

    private fun leer(ruta: String) = try {
        JSONObject(pedir("https://api.coingecko.com/api/v3/$ruta"))
    } catch (e: JSONException) {
        throw IOException("CoinGecko respondió algo inesperado", e)
    }

    /** El id puede venir de la hoja: no debe poder cambiar la dirección que se consulta. */
    private fun valido(id: String) = id.also { require(ID.matches(it)) { "Clave de cripto inválida" } }

    companion object {
        const val NOMBRE = "coingecko"
        const val UN_ANIO = 365
        val ID = Regex("[A-Za-z0-9_.-]{1,100}")

        private fun bajar(url: String): String {
            val c = URL(url).openConnection() as HttpURLConnection
            c.connectTimeout = 15_000
            c.readTimeout = 20_000
            c.setRequestProperty("Accept", "application/json")
            try {
                return when (val n = c.responseCode) {
                    200 -> c.inputStream.bufferedReader().readText()
                    429 -> throw IOException("CoinGecko pide esperar un minuto antes de consultar otra vez")
                    else -> throw IOException("CoinGecko no respondió bien ($n)")
                }
            } finally {
                c.disconnect()
            }
        }
    }
}
