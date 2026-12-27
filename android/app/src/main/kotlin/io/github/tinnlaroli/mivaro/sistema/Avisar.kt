package io.github.tinnlaroli.mivaro.sistema

import android.Manifest
import android.app.KeyguardManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.widget.Toast
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import io.github.tinnlaroli.mivaro.MainActivity
import io.github.tinnlaroli.mivaro.R
import io.github.tinnlaroli.mivaro.datos.Ajustes
import io.github.tinnlaroli.mivaro.datos.Libro
import io.github.tinnlaroli.mivaro.dominio.aviso.Aviso
import io.github.tinnlaroli.mivaro.dominio.aviso.Tipo
import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero
import io.github.tinnlaroli.mivaro.dominio.plan.Fijo
import io.github.tinnlaroli.mivaro.dominio.plan.cuando
import java.time.LocalDate
import java.util.Locale

/** Notificación propia que pide aprobar cada movimiento detectado. */
object Avisar {
    private const val CANAL = "aprobar"
    private const val FIJOS = "fijos"
    private const val FIJO = 1
    const val REGISTRAR = "io.github.tinnlaroli.mivaro.REGISTRAR"
    const val IGNORAR = "io.github.tinnlaroli.mivaro.IGNORAR"

    /** La pantalla se apunta aquí para refrescarse cuando cambian los datos. */
    @Volatile var alCambiar: (() -> Unit)? = null
    fun cambio() { alCambiar?.invoke() }

    private fun pesos(d: Dinero): String = String.format(Locale.US, "$%,.2f", d.centavos / 100.0)

    fun preguntar(ctx: Context, a: Aviso) {
        val que = when (a.tipo) {
            Tipo.INGRESO -> "ingreso"
            Tipo.RETIRO -> "retiro"
            Tipo.GASTO -> "gasto"
        }
        val detalle = listOf(a.lugar, a.categoria, a.app).filter { it.isNotEmpty() }.joinToString(" · ")
        val b = base(ctx)
            .setContentTitle("¿Registrar $que de ${pesos(a.monto)}${if (a.enDolares) " USD" else ""}?")
            .setContentText(detalle)
            .setStyle(NotificationCompat.BigTextStyle().bigText(if (a.duda.isEmpty()) detalle else "$detalle\n${a.duda}"))
            .setContentIntent(editar(ctx, a.id))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
        // En dólares no se puede registrar directo: falta el monto en pesos.
        if (!a.enDolares) b.addAction(boton("Registrar", accion(ctx, REGISTRAR, a.id)))
        b.addAction(0, "Editar", editar(ctx, a.id)).addAction(boton("Ignorar", accion(ctx, IGNORAR, a.id)))
        mostrar(ctx, a.id, b)
    }

    /** Con el teléfono bloqueado, Android pide desbloquear antes: nadie más debe poder cambiar las cuentas. */
    private fun boton(texto: String, toque: PendingIntent) =
        NotificationCompat.Action.Builder(0, texto, toque).setAuthenticationRequired(true).build()

    fun registrado(ctx: Context, a: Aviso) {
        val b = base(ctx).setContentTitle("Registrado: ${pesos(a.monto)}").setSilent(true).setTimeoutAfter(6000)
        // Quien oculta sus montos o cierra la app con huella no espera ver su saldo en una notificación.
        if (Ajustes(ctx).run { !ocultar && !candado }) b.setContentText("Quedan ${pesos(Libro.de(ctx).movimientos.saldo())}")
        mostrar(ctx, a.id, b)
    }

    fun quitar(ctx: Context, id: Long) = NotificationManagerCompat.from(ctx).cancel(numero(id))

    /** Pago fijo de hoy o de mañana. Al tocarlo se abre la lista, donde se registra o se salta. */
    fun recordar(ctx: Context, f: Fijo, fecha: LocalDate, hoy: LocalDate) {
        val toque = PendingIntent.getActivity(
            ctx, 1,
            Intent(ctx, MainActivity::class.java).setAction("fijos").putExtra("ruta", "fijos")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        if (!puede(ctx)) return
        val b = base(ctx, FIJOS, "Pagos que vienen", NotificationManager.IMPORTANCE_DEFAULT)
            .setContentTitle("${f.concepto}: toca pagar ${cuando(fecha, hoy)}")
            .setContentText("${pesos(Dinero(f.centavos))}. Toca para registrarlo.")
            .setContentIntent(toque)
        NotificationManagerCompat.from(ctx).notify(f.id, FIJO, b.build())
    }

    fun quitarRecordatorio(ctx: Context, fijo: String) = NotificationManagerCompat.from(ctx).cancel(fijo, FIJO)

    private fun base(
        ctx: Context, canal: String = CANAL, nombre: String = "Gastos por aprobar", importancia: Int = NotificationManager.IMPORTANCE_HIGH,
    ): NotificationCompat.Builder {
        ctx.getSystemService(NotificationManager::class.java).createNotificationChannel(NotificationChannel(canal, nombre, importancia))
        return NotificationCompat.Builder(ctx, canal)
            .setSmallIcon(R.drawable.ic_aviso)
            .setColor(0xFF2D6B4A.toInt())
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setAutoCancel(true)
    }

    private fun mostrar(ctx: Context, id: Long, b: NotificationCompat.Builder) {
        if (puede(ctx)) NotificationManagerCompat.from(ctx).notify(numero(id), b.build())
    }

    private fun puede(ctx: Context) = Build.VERSION.SDK_INT < 33 ||
        ctx.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED

    private fun numero(id: Long) = 1000 + id.toInt()

    private fun accion(ctx: Context, accion: String, id: Long) = PendingIntent.getBroadcast(
        ctx, numero(id), Intent(ctx, Respuesta::class.java).setAction(accion).putExtra("aviso", id),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    private fun editar(ctx: Context, id: Long) = PendingIntent.getActivity(
        ctx, numero(id),
        Intent(ctx, MainActivity::class.java).setAction("editar").putExtra("ruta", "aviso:$id")
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )
}

/** Botones Registrar e Ignorar de la notificación. */
class Respuesta : BroadcastReceiver() {
    override fun onReceive(ctx: Context, i: Intent) {
        // Antes de Android 12 el botón no sabe pedir el desbloqueo.
        if (Build.VERSION.SDK_INT < 31 && ctx.getSystemService(KeyguardManager::class.java).isDeviceLocked) {
            Toast.makeText(ctx, "Primero desbloquea tu teléfono", Toast.LENGTH_SHORT).show()
            return
        }
        val id = i.getLongExtra("aviso", -1)
        val avisos = Libro.de(ctx).avisos
        val a = avisos.uno(id) ?: return
        Avisar.quitar(ctx, id)
        if (i.action == Avisar.REGISTRAR) {
            if (avisos.registrar(id)) {
                Avisar.registrado(ctx, a)
                Sincronizar.pedirla(ctx)
            }
        } else {
            avisos.descartar(id)
        }
        Avisar.cambio()
    }
}
