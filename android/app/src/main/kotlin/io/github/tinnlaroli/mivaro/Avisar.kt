package io.github.tinnlaroli.mivaro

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
import org.json.JSONObject
import java.util.Locale

/** Notificación propia que pide aprobar cada movimiento detectado. */
object Avisar {
    private const val CANAL = "aprobar"
    const val REGISTRAR = "io.github.tinnlaroli.mivaro.REGISTRAR"
    const val IGNORAR = "io.github.tinnlaroli.mivaro.IGNORAR"

    /** La pantalla se apunta aquí para refrescarse cuando cambian los datos. */
    @Volatile var alCambiar: (() -> Unit)? = null
    fun cambio() { alCambiar?.invoke() }

    private fun pesos(centavos: Long): String = String.format(Locale.US, "$%,.2f", centavos / 100.0)

    fun preguntar(ctx: Context, d: JSONObject) {
        val id = d.getLong("id")
        val que = when (d.getString("tipo")) {
            Tipo.INGRESO.name -> "ingreso"
            Tipo.RETIRO.name -> "retiro"
            else -> "gasto"
        }
        val dolares = d.getInt("dolares") == 1
        val detalle = listOf(d.getString("lugar"), d.getString("categoria"), d.getString("app"))
            .filter { it.isNotEmpty() }.joinToString(" · ")
        val aviso = d.getString("aviso")
        val b = base(ctx)
            .setContentTitle("¿Registrar $que de ${pesos(d.getLong("centavos"))}${if (dolares) " USD" else ""}?")
            .setContentText(detalle)
            .setStyle(NotificationCompat.BigTextStyle().bigText(if (aviso.isEmpty()) detalle else "$detalle\n⚠️ $aviso"))
            .setContentIntent(editar(ctx, id))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
        // En dólares no se puede registrar directo: falta el monto en pesos.
        if (!dolares) b.addAction(0, "Registrar", accion(ctx, REGISTRAR, id))
        b.addAction(0, "Editar", editar(ctx, id)).addAction(0, "Ignorar", accion(ctx, IGNORAR, id))
        mostrar(ctx, id, b)
    }

    fun registrado(ctx: Context, id: Long, d: JSONObject) = mostrar(
        ctx, id,
        base(ctx).setContentTitle("Registrado: ${pesos(d.getLong("centavos"))}")
            .setContentText("Quedan ${pesos(Datos.de(ctx).saldo())}")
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
        val datos = Datos.de(ctx)
        val d = datos.aviso(id) ?: return
        Avisar.quitar(ctx, id)
        if (i.action == Avisar.REGISTRAR) {
            if (datos.aprobar(id)) {
                Avisar.registrado(ctx, id, d)
                Sincronizar.pedirla(ctx)
            }
        } else {
            datos.ignorar(id)
        }
        Avisar.cambio()
    }
}
