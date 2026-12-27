package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.datos.precios.textoConTope
import io.github.tinnlaroli.mivaro.dominio.diario.Movimiento
import io.github.tinnlaroli.mivaro.dominio.diario.Sync
import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.time.DateTimeException
import java.time.LocalDate

/**
 * [errores] va por id. [movimientos] y [extras] son todo lo que tiene la hoja; [extras] es null si su script
 * es de antes de que se copiaran las tarjetas.
 */
class RespuestaHoja(
    val hechos: Set<String>, val errores: Map<String, String>, val movimientos: List<Movimiento>, val extras: List<Extra>? = null,
)

/** La hoja contestó, pero no aceptó el envío. El mensaje se le muestra a la persona. */
class HojaRechazo(mensaje: String) : Exception(mensaje)

/** Copia de los datos fuera del teléfono. */
fun interface HojaRemota {
    /** Sube los cambios y baja todo. Lanza [IOException] si conviene reintentar. */
    fun enviar(cambios: List<Movimiento>, extras: List<Extra>): RespuestaHoja
}

/** Habla con apps-script/Codigo.gs. */
class HojaAppsScript(private val url: String, private val clave: String) : HojaRemota {

    override fun enviar(cambios: List<Movimiento>, extras: List<Extra>): RespuestaHoja = leer(pedir(escribir(clave, cambios, extras)))

    /** Apps Script contesta con una redirección que se lee con GET. */
    private fun pedir(cuerpo: JSONObject): JSONObject {
        val c = abrir(url)
        c.requestMethod = "POST"
        c.doOutput = true
        c.setRequestProperty("Content-Type", "application/json; charset=utf-8")
        c.outputStream.use { it.write(cuerpo.toString().toByteArray()) }
        if (c.responseCode !in 300..399) return contenido(c)
        val destino = URL(c.getHeaderField("Location") ?: throw JSONException("Redirección vacía"))
        c.disconnect()
        if (destino.protocol != "https" || destino.host != "script.googleusercontent.com") {
            throw JSONException("Redirección a un sitio inesperado")
        }
        return contenido(abrir(destino.toString()))
    }

    private fun abrir(url: String) = (URL(url).openConnection() as HttpURLConnection).apply {
        instanceFollowRedirects = false
        connectTimeout = 20_000
        readTimeout = 90_000
    }

    private fun contenido(c: HttpURLConnection): JSONObject = try {
        when (val n = c.responseCode) {
            200 -> JSONObject(c.inputStream.use(::textoConTope))
            429, in 500..599 -> throw IOException("HTTP $n")
            else -> throw JSONException("HTTP $n")
        }
    } finally {
        c.disconnect()
    }

    /** Formato del contrato, en docs/tecnica/7-interfaces.md. */
    companion object {
        fun escribir(clave: String, cambios: List<Movimiento>, extras: List<Extra> = emptyList()): JSONObject =
            JSONObject().put("clave", clave).put("cambios", JSONArray(cambios.map { m ->
                JSONObject().put("id", m.id).put("borrar", m.sync == Sync.BORRAR).put("fecha", m.fecha.toString())
                    .put("concepto", m.concepto).put("categoria", m.categoria).put("grupo", m.grupo)
                    .put("ingreso", m.ingreso).put("centavos", m.monto.centavos).put("notas", m.notas)
                    .put("cuenta", m.nombreCuenta.orEmpty())
            })).put("extras", JSONArray(extras.map { e ->
                JSONObject().put("id", e.id).put("tipo", e.tipo).put("datos", e.datos ?: JSONObject().put("quitado", true))
            }))

        fun leer(r: JSONObject): RespuestaHoja {
            if (!r.optBoolean("ok")) throw HojaRechazo(r.optString("error", "La hoja rechazó la conexión"))
            val hechos = r.getJSONArray("hechos")
            val errores = r.getJSONObject("errores")
            val movimientos = r.getJSONArray("movimientos")
            val extras = r.optJSONArray("extras")
            return RespuestaHoja(
                (0 until hechos.length()).map(hechos::getString).toSet(),
                errores.keys().asSequence().associateWith(errores::getString),
                (0 until movimientos.length()).map { movimiento(movimientos.getJSONObject(it)) },
                extras?.let { l -> (0 until l.length()).map { extra(l.getJSONObject(it)) } },
            )
        }

        private fun extra(h: JSONObject): Extra {
            val datos = h.getJSONObject("datos")
            return Extra(h.getString("id"), h.getString("tipo"), datos.takeUnless { it.optBoolean("quitado") })
        }

        private fun movimiento(h: JSONObject) = Movimiento(
            h.getString("id"),
            try { LocalDate.parse(h.getString("fecha")) } catch (e: DateTimeException) { throw JSONException("Fecha inválida") },
            h.getString("concepto"), h.getString("categoria"), h.getBoolean("ingreso"), Dinero(h.getLong("centavos")),
            h.getString("notas"), h.getString("grupo"), Sync.LISTO,
            nombreCuenta = if (h.has("cuenta")) h.getString("cuenta").trim() else null,
        )
    }
}
