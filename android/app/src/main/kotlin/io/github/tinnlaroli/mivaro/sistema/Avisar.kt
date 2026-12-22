package io.github.tinnlaroli.mivaro.sistema

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import io.github.tinnlaroli.mivaro.MainActivity
import io.github.tinnlaroli.mivaro.R
import io.github.tinnlaroli.mivaro.datos.Libro
import io.github.tinnlaroli.mivaro.dominio.aviso.Aviso
import io.github.tinnlaroli.mivaro.dominio.aviso.Tipo
import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero
import java.util.Locale

/** Notificación propia que pide aprobar cada movimiento detectado. */
object Avisar {
    private const val CANAL = "aprobar"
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
            .setStyle(NotificationCompat.BigTextStyle().bigText(if (a.duda.isEmpty()) detalle else "$detalle\n⚠️ ${a.duda}"))
            .setContentIntent(editar(ctx, a.id))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
        // En dólares no se puede registrar directo: falta el monto en pesos.
        if (!a.enDolares) b.addAction(0, "Registrar", accion(ctx, REGISTRAR, a.id))
        b.addAction(0, "Editar", editar(ctx, a.id)).addAction(0, "Ignorar", accion(ctx, IGNORAR, a.id))
        mostrar(ctx, a.id, b)
    }

    fun registrado(ctx: Context, a: Aviso) = mostrar(
        ctx, a.id,
        base(ctx).setContentTitle("Registrado: ${pesos(a.monto)}")
            .setContentText("Quedan ${pesos(Libro.de(ctx).movimientos.saldo())}")
            .setSilent(true).setTimeoutAfter(6000),
    )

    fun quitar(ctx: Context, id: Long) = NotificationManagerCompat.from(ctx).cancel(numero(id))

    private fun base(ctx: Context): NotificationCompat.Builder {
        ctx.getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel(CANAL, "Gastos por aprobar", NotificationManager.IMPORTANCE_HIGH)
        )
        return NotificationCompat.Builder(ctx, CANAL)
            .setSmallIcon(R.drawable.ic_aviso)
            .setColor(0xFF2D6B4A.toInt())
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setAutoCancel(true)
    }

    private fun mostrar(ctx: Context, id: Long, b: NotificationCompat.Builder) {
        if (Build.VERSION.SDK_INT >= 33 &&
            ctx.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) return
        NotificationManagerCompat.from(ctx).notify(numero(id), b.build())
    }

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
