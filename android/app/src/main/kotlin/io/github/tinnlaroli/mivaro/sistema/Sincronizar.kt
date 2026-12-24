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
    override fun doWork(): Result = synchronized(uno) {
        var r = Result.failure()
        if (!isStopped) turno.correr {
            r = sincronizar()
            !isStopped && r is Result.Success
        }
        r
    }

    private fun sincronizar(): Result {
        val ajustes = Ajustes(applicationContext)
        if (!ajustes.conectado) return Result.success()
        val resultado = try {
            // Si Android la detuvo, no se aplica nada más.
            val error = Libro.de(applicationContext).sincronizar(HojaAppsScript(ajustes.url, ajustes.clave)) { isStopped }
                ?: return Result.failure()
            ajustes.ultimaSync = System.currentTimeMillis()
            ajustes.error = error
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
        private val uno = Any()
        private val turno = Turno()

        fun pedirla(ctx: Context) {
            // La que va en curso no se corta: al terminar manda lo que falte.
            if (!Ajustes(ctx).conectado || !turno.pedir()) return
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
