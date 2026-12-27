package io.github.tinnlaroli.mivaro.sistema

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.os.Process
import android.os.SystemClock
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import androidx.core.app.NotificationCompat
import io.github.tinnlaroli.mivaro.datos.Ajustes
import io.github.tinnlaroli.mivaro.datos.Libro
import io.github.tinnlaroli.mivaro.datos.Recibido
import io.github.tinnlaroli.mivaro.dominio.aviso.Textos
import io.github.tinnlaroli.mivaro.dominio.aviso.lectores.LectorGeneral
import io.github.tinnlaroli.mivaro.dominio.aviso.lectores.Lectores

/** Lee solo las notificaciones de las apps de dinero elegidas en Ajustes; de las demás no lee el texto. */
class Escucha : NotificationListenerService() {

    override fun onListenerConnected() {
        viva = this
        revisarBarra()
        Avisar.cambio()
    }

    override fun onListenerDisconnected() {
        viva = null
        runCatching { requestRebind(ComponentName(this, Escucha::class.java)) }
        Avisar.cambio()
    }

    override fun onDestroy() {
        if (viva === this) viva = null
        super.onDestroy()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) = revisar(sbn)

    /** Recupera lo que llegó sin que se leyera y sigue en la barra. Lo ya visto no se repite. */
    private fun revisarBarra() {
        runCatching { activeNotifications }.getOrNull()?.forEach(::revisar)
    }

    /** Un aviso que falla no debe tumbar el servicio: se perderían los siguientes. */
    private fun revisar(sbn: StatusBarNotification) {
        if (sbn.packageName !in Ajustes(this).apps) return
        try {
            leer(sbn)
        } catch (e: Exception) {
            Ajustes(this).anotarAviso(nombreDe(sbn.packageName), sbn.postTime, "falla ${e.javaClass.simpleName}")
            Avisar.cambio()
        }
    }

    private fun leer(sbn: StatusBarNotification) {
        val n = sbn.notification
        // El resumen de un grupo repite lo de sus avisos; solo cuenta si la app no mandó ninguno más.
        if (n.flags and Notification.FLAG_GROUP_SUMMARY != 0 &&
            activeNotifications.orEmpty().any { it.key != sbn.key && it.groupKey == sbn.groupKey }
        ) return
        val e = n.extras
        // Ningún banco escribe tanto; así un texto enorme no detiene la lectura de los demás.
        fun texto(llave: String) = e.getCharSequence(llave)?.toString().orEmpty().take(4000)
        val mensajes = NotificationCompat.MessagingStyle.extractMessagingStyleFromNotification(n)?.messages?.takeLast(50)?.map { it.text?.toString().orEmpty().take(4000) }
        val t = Textos(
            texto(Notification.EXTRA_TITLE), texto(Notification.EXTRA_BIG_TEXT), texto(Notification.EXTRA_TEXT),
            mensajes ?: e.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)?.take(50)?.map { it?.toString().orEmpty().take(4000) }.orEmpty(),
        )
        val app = nombreDe(sbn.packageName)
        val juntos = t.juntos
        val conMonto = juntos.isNotEmpty() || LectorGeneral.tieneMonto(t.unico)
        Ajustes(this).anotarAviso(app, sbn.postTime, if (conMonto) "" else "sin monto")
        if (juntos.isEmpty()) return procesar(this, sbn.packageName, app, t.unico, sbn.postTime, sbn.key)
        Libro.de(this).avisos.sinVer(sbn.key, juntos, sbn.postTime).forEachIndexed { i, linea ->
            procesar(this, sbn.packageName, app, linea, sbn.postTime + i, sbn.key, revisado = true)
        }
    }

    private fun nombreDe(paquete: String): String = try {
        packageManager.run { getApplicationLabel(getApplicationInfo(paquete, 0)).toString() }
    } catch (_: Exception) {
        paquete
    }

    companion object {
        @Volatile private var viva: Escucha? = null

        /** Android la conecta unos segundos después de arrancar: antes de eso no se sabe. */
        val conectada get() = viva != null || SystemClock.elapsedRealtime() - Process.getStartElapsedRealtime() < GRACIA
        const val GRACIA = 15_000L

        /** Al abrir la app, por si algo no se leyó cuando llegó. */
        fun repasar() { viva?.revisarBarra() }

        /** Apagar y prender el servicio hace que Android lo vuelva a conectar. Conserva el permiso. */
        fun reconectar(ctx: Context) {
            val c = ComponentName(ctx, Escucha::class.java)
            for (e in listOf(PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.COMPONENT_ENABLED_STATE_ENABLED)) {
                ctx.packageManager.setComponentEnabledSetting(c, e, PackageManager.DONT_KILL_APP)
            }
            runCatching { requestRebind(c) }
        }

        @Synchronized
        fun procesar(ctx: Context, paquete: String, app: String, texto: String, momento: Long, clave: String, revisado: Boolean = false) {
            if (!LectorGeneral.tieneMonto(texto)) return
            val avisos = Libro.de(ctx).avisos
            val lectura = Lectores.para("$app $paquete").leer(texto, Ajustes(ctx).nombre)
            val id = avisos.recibir(Recibido(clave, paquete, app, texto.take(1000), momento, revisado), lectura) ?: return
            if (lectura != null) avisos.uno(id)?.let { Avisar.preguntar(ctx, it) }
            Avisar.cambio()
        }
    }
}
