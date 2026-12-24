package io.github.tinnlaroli.mivaro.sistema

import android.content.Context
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import io.github.tinnlaroli.mivaro.datos.Ajustes
import io.github.tinnlaroli.mivaro.datos.HojaAppsScript
import io.github.tinnlaroli.mivaro.datos.HojaRechazo
import io.github.tinnlaroli.mivaro.datos.Libro
import org.json.JSONException
import java.io.IOException
import java.util.concurrent.TimeUnit

/** Sube lo pendiente y baja la hoja. Android la corre en cuanto hay internet. */
class Sincronizar(ctx: Context, params: WorkerParameters) : Worker(ctx, params) {

    /** De una en una: una respuesta vieja no debe aplicarse después de una nueva. */
    override fun doWork(): Result = synchronized(turno) { if (isStopped) Result.failure() else sincronizar() }

    private fun sincronizar(): Result {
        val ajustes = Ajustes(applicationContext)
        if (!ajustes.conectado) return Result.success()
        val resultado = try {
            val libro = Libro.de(applicationContext)
            val hoja = HojaAppsScript(ajustes.url, ajustes.clave)
            // Primero se baja la hoja para reconocer lo que vino de un archivo y no subirlo repetido.
            if (libro.movimientos.faltaUnir()) {
                val r = hoja.enviar(emptyList(), emptyList())
                if (isStopped) return Result.failure()
                libro.aplicar(emptyList(), emptyList(), r)
            }
            // La segunda vuelta solo hace falta si la hoja perdió algo o hubo dos tarjetas con el mismo nombre.
            for (vuelta in 1..2) {
                val cambios = libro.movimientos.porSubir()
                val extras = libro.respaldo.porSubir()
                val r = hoja.enviar(cambios, extras)
                // Si ya hay otra en cola, esa vuelve a mandar lo mismo; el id evita duplicados en la hoja.
                if (isStopped) return Result.failure()
                val hecho = libro.aplicar(cambios, extras, r)
                ajustes.ultimaSync = System.currentTimeMillis()
                ajustes.error = r.errores.values.firstOrNull() ?: hecho.error
                if (!hecho.falta) break
            }
            Result.success()
        } catch (e: HojaRechazo) {
            ajustes.error = e.message.orEmpty()
            Result.failure()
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
