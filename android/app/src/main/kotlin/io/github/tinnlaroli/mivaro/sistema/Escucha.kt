package io.github.tinnlaroli.mivaro.sistema

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import io.github.tinnlaroli.mivaro.datos.Ajustes
import io.github.tinnlaroli.mivaro.datos.Libro
import io.github.tinnlaroli.mivaro.datos.Recibido
import io.github.tinnlaroli.mivaro.dominio.aviso.lectores.LectorGeneral
import io.github.tinnlaroli.mivaro.dominio.aviso.lectores.Lectores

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
        procesar(this, sbn.packageName, nombreDe(sbn.packageName), "$titulo\n$cuerpo".trim(), sbn.postTime, sbn.key)
    }

    private fun nombreDe(paquete: String): String = try {
        packageManager.run { getApplicationLabel(getApplicationInfo(paquete, 0)).toString() }
    } catch (_: Exception) {
        paquete
    }

    companion object {
        fun procesar(ctx: Context, paquete: String, app: String, texto: String, momento: Long, clave: String) {
            if (!LectorGeneral.tieneMonto(texto)) return
            val avisos = Libro.de(ctx).avisos
            val lectura = Lectores.para("$app $paquete").leer(texto, Ajustes(ctx).nombre)
            val id = avisos.recibir(Recibido(clave, paquete, app, texto.take(1000), momento), lectura) ?: return
            if (lectura != null) avisos.uno(id)?.let { Avisar.preguntar(ctx, it) }
            Avisar.cambio()
        }
    }
}
