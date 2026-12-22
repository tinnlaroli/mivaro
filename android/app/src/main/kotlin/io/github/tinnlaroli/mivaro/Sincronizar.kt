package io.github.tinnlaroli.mivaro

import android.content.Context
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.TimeUnit

/** Sube lo pendiente y baja la hoja. Android la corre en cuanto hay internet. */
class Sincronizar(ctx: Context, params: WorkerParameters) : Worker(ctx, params) {

    /** De una en una: una respuesta vieja no debe aplicarse después de una nueva. */
    override fun doWork(): Result = synchronized(turno) { if (isStopped) Result.failure() else sincronizar() }

    private fun sincronizar(): Result {
        val ajustes = Ajustes(applicationContext)
        if (!ajustes.conectado) return Result.success()
        val resultado = try {
            val datos = Datos.de(applicationContext)
            val pendientes = datos.porSubir()
            val r = pedir(ajustes.url, JSONObject().put("clave", ajustes.clave).put("cambios", cambios(pendientes)))
            // Si ya hay otra en cola, esa vuelve a mandar lo mismo; el id evita duplicados en la hoja.
            if (isStopped) return Result.failure()
            if (r.optBoolean("ok")) {
                val hechos = r.getJSONArray("hechos").let { a -> (0 until a.length()).map(a::getString).toSet() }
                val errores = r.getJSONObject("errores").let { o -> o.keys().asSequence().associateWith(o::getString) }
                datos.aplicar(pendientes, hechos, errores, r.getJSONArray("movimientos"))
                ajustes.ultimaSync = System.currentTimeMillis()
                ajustes.error = errores.values.firstOrNull().orEmpty()
                Result.success()
            } else {
                ajustes.error = r.optString("error", "La hoja rechazó la conexión")
                Result.failure()
            }
        } catch (e: JSONException) {
            ajustes.error = "La hoja respondió algo inesperado. Revisa que el script esté implementado para \"Cualquier usuario\"."
            Result.failure()
        } catch (e: IOException) {
            ajustes.error = "Sin conexión con la hoja; se reintenta solo"
            Result.retry()
        }
        Avisar.cambio()
        return resultado
    }

    private fun cambios(p: JSONArray) = JSONArray().also { lista ->
        for (i in 0 until p.length()) {
            val m = p.getJSONObject(i)
            val o = JSONObject().put("id", m.getString("id")).put("borrar", m.getInt("sync") == Datos.BORRAR)
            for (k in listOf("fecha", "concepto", "categoria", "notas", "grupo")) o.put(k, m.getString(k))
            lista.put(o.put("ingreso", m.getInt("ingreso") == 1).put("centavos", m.getLong("centavos")))
        }
    }

    /** Apps Script contesta con una redirección que se lee con GET. */
    private fun pedir(url: String, cuerpo: JSONObject): JSONObject {
        val c = abrir(url)
        c.requestMethod = "POST"
        c.doOutput = true
        c.setRequestProperty("Content-Type", "application/json; charset=utf-8")
        c.outputStream.use { it.write(cuerpo.toString().toByteArray()) }
        if (c.responseCode !in 300..399) return leer(c)
        val destino = URL(c.getHeaderField("Location") ?: throw JSONException("Redirección vacía"))
        c.disconnect()
        if (destino.protocol != "https" || destino.host != "script.googleusercontent.com") {
            throw JSONException("Redirección a un sitio inesperado")
        }
        return leer(abrir(destino.toString()))
    }

    private fun abrir(url: String) = (URL(url).openConnection() as HttpURLConnection).apply {
        instanceFollowRedirects = false
        connectTimeout = 20_000
        readTimeout = 90_000
    }

    private fun leer(c: HttpURLConnection): JSONObject = try {
        when (val n = c.responseCode) {
            200 -> JSONObject(c.inputStream.bufferedReader().readText())
            429, in 500..599 -> throw IOException("HTTP $n")
            else -> throw JSONException("HTTP $n")
        }
    } finally {
        c.disconnect()
    }

    companion object {
        private val turno = Any()

        fun pedirla(ctx: Context) {
            if (!Ajustes(ctx).conectado) return
            WorkManager.getInstance(ctx).enqueueUniqueWork(
                "sync", ExistingWorkPolicy.REPLACE,
                OneTimeWorkRequestBuilder<Sincronizar>()
                    .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build())
                    .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 30, TimeUnit.SECONDS)
                    .build(),
            )
        }
    }
}
