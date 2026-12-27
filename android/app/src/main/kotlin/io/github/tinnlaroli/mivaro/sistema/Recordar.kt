package io.github.tinnlaroli.mivaro.sistema

import android.content.Context
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import io.github.tinnlaroli.mivaro.datos.Ajustes
import io.github.tinnlaroli.mivaro.datos.Libro
import java.time.Duration
import java.time.LocalDate
import java.time.LocalDateTime
import java.util.concurrent.TimeUnit

/** Cada mañana avisa de los pagos fijos de hoy y de mañana. */
class Recordar(ctx: Context, params: WorkerParameters) : Worker(ctx, params) {
    override fun doWork(): Result {
        val ajustes = Ajustes(applicationContext)
        val hoy = LocalDate.now()
        if (!ajustes.recordarFijos || ajustes.ultimoRecordatorio == hoy.toString()) return Result.success()
        for (f in Libro.de(applicationContext).fijos.todos(hoy)) {
            if (f.ingreso) continue
            f.fechas.firstOrNull { it == hoy || it == hoy.plusDays(1) }?.let { Avisar.recordar(applicationContext, f, it, hoy) }
        }
        ajustes.ultimoRecordatorio = hoy.toString()
        return Result.success()
    }

    companion object {
        private const val TAREA = "recordar"
        private const val HORA = 9

        /** Sin pagos fijos no queda ninguna tarea despertando al teléfono. */
        fun programar(ctx: Context) {
            val w = WorkManager.getInstance(ctx)
            if (!Ajustes(ctx).recordarFijos || Libro.de(ctx).fijos.todos().none { it.activo && !it.ingreso }) {
                w.cancelUniqueWork(TAREA)
                return
            }
            val ahora = LocalDateTime.now()
            val hoy = ahora.toLocalDate().atTime(HORA, 0)
            val falta = Duration.between(ahora, if (ahora < hoy) hoy else hoy.plusDays(1)).toMinutes()
            // KEEP: volver a programarla cada vez que se abre la app la iría aplazando.
            w.enqueueUniquePeriodicWork(
                TAREA, ExistingPeriodicWorkPolicy.KEEP,
                PeriodicWorkRequestBuilder<Recordar>(1, TimeUnit.DAYS).setInitialDelay(falta, TimeUnit.MINUTES).build(),
            )
        }

        fun quitar(ctx: Context, fijo: String) = Avisar.quitarRecordatorio(ctx, fijo)
    }
}
