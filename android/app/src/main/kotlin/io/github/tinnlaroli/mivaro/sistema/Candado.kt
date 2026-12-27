package io.github.tinnlaroli.mivaro.sistema

import android.app.Activity
import android.app.KeyguardManager
import android.content.Intent
import android.hardware.biometrics.BiometricManager.Authenticators
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.view.WindowManager

/** Pide la huella, el rostro o el PIN del teléfono. Protege la pantalla; no cifra los datos. */
class Candado(private val actividad: Activity) {
    private val guardia get() = actividad.getSystemService(KeyguardManager::class.java)
    private var responder: ((Boolean) -> Unit)? = null
    private var cancelar: CancellationSignal? = null

    /** Sin PIN ni huella en el teléfono no hay con qué cerrar. */
    val sePuede get() = guardia.isDeviceSecure

    fun pedir(motivo: String, alTerminar: (Boolean) -> Unit) {
        // Si quitó el PIN del teléfono ya no hay con qué abrir: dejar fuera a su dueño no protege nada.
        if (!sePuede) return alTerminar(true)
        terminar(false)
        responder = alTerminar
        if (Build.VERSION.SDK_INT >= 30) {
            val aviso = CancellationSignal().also { cancelar = it }
            BiometricPrompt.Builder(actividad).setTitle(motivo)
                .setAllowedAuthenticators(Authenticators.BIOMETRIC_WEAK or Authenticators.DEVICE_CREDENTIAL)
                .build()
                .authenticate(aviso, actividad.mainExecutor, object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(r: BiometricPrompt.AuthenticationResult?) = siEs(aviso, true)
                    override fun onAuthenticationError(codigo: Int, texto: CharSequence?) = siEs(aviso, false)
                })
        } else {
            @Suppress("DEPRECATION")
            val i = guardia.createConfirmDeviceCredentialIntent(motivo, null) ?: return terminar(true)
            @Suppress("DEPRECATION")
            actividad.startActivityForResult(i, PEDIDO)
        }
    }

    private fun siEs(aviso: CancellationSignal, bien: Boolean) {
        if (cancelar === aviso) terminar(bien)
    }

    fun alVolver(resultado: Int) = terminar(resultado == Activity.RESULT_OK)

    private fun terminar(bien: Boolean) {
        val r = responder
        responder = null
        cancelar?.let { cancelar = null; if (!bien) it.cancel() }
        r?.invoke(bien)
    }

    /** Que los montos no se vean en la lista de apps recientes. Antes de Android 13 eso también impide las capturas. */
    fun taparRecientes(si: Boolean) {
        if (Build.VERSION.SDK_INT >= 33) actividad.setRecentsScreenshotEnabled(!si)
        else if (si) actividad.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        else actividad.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    companion object {
        const val PEDIDO = 4
    }
}
