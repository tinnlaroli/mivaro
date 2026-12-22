package io.github.tinnlaroli.mivaro

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/** Lee solo las notificaciones de las apps de dinero elegidas en Ajustes; de las demás no lee el texto. */
class Escucha : NotificationListenerService() {

    override fun onListenerConnected() {
        // Recupera lo que llegó mientras el servicio estaba apagado y sigue en la barra.
        try {
            activeNotifications?.forEach(::revisar)
        } catch (_: SecurityException) {
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) = revisar(sbn)

    private fun revisar(sbn: StatusBarNotification) {
        if (sbn.packageName !in Ajustes(this).apps) return
        if (sbn.notification.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        val e = sbn.notification.extras
        val titulo = e.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
        val cuerpo = (e.getCharSequence(Notification.EXTRA_BIG_TEXT) ?: e.getCharSequence(Notification.EXTRA_TEXT))?.toString().orEmpty()
        procesar(this, nombreDe(sbn.packageName), "$titulo\n$cuerpo".trim(), sbn.postTime, sbn.key)
    }

    private fun nombreDe(paquete: String): String = try {
        packageManager.run { getApplicationLabel(getApplicationInfo(paquete, 0)).toString() }
    } catch (_: Exception) {
        paquete
    }

    companion object {
        private val ahorro = Regex("finsus|cetes|supertasas", RegexOption.IGNORE_CASE)

        fun procesar(ctx: Context, app: String, texto: String, momento: Long, origen: String) {
            if (!Lector.tieneMonto(texto)) return
            val datos = Datos.de(ctx)
            val aviso = Lector.leer(texto, esAhorro = ahorro.containsMatchIn("$app $origen"), miNombre = Ajustes(ctx).nombre)
            val id = datos.nuevoAviso(origen, app, texto.take(1000), momento, aviso) ?: return
            if (aviso != null) datos.aviso(id)?.let { Avisar.preguntar(ctx, it) }
            Avisar.cambio()
        }
    }
}
