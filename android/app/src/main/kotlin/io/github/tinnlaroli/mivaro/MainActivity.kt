package io.github.tinnlaroli.mivaro

import android.Manifest
import android.content.ComponentName
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.github.tinnlaroli.mivaro.datos.Ajustes
import io.github.tinnlaroli.mivaro.sistema.Avisar
import io.github.tinnlaroli.mivaro.sistema.Escucha
import io.github.tinnlaroli.mivaro.sistema.Sincronizar
import java.util.concurrent.Executors

/** Ventana de la app: conecta Flutter con el [Puente] y abre los permisos de Android. */
class MainActivity : FlutterActivity() {
    private val hilo = Executors.newSingleThreadExecutor()
    private val principal = Handler(Looper.getMainLooper())
    private var canal: MethodChannel? = null
    @Volatile private var ruta: String? = null
    private val refrescar: () -> Unit = { principal.post { canal?.invokeMethod("cambio", null) } }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tomarRuta(intent)
        // Se crea en el hilo de trabajo porque abrir la base puede incluir una migración.
        val puente by lazy { Puente(this) }
        canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mivaro").apply {
            setMethodCallHandler { c, r ->
                hilo.execute {
                    try {
                        val v = puente.atender(c)
                        principal.post { if (v === Puente.NADA) r.notImplemented() else r.success(v) }
                    } catch (e: Exception) {
                        principal.post { r.error("error", e.message ?: "Algo falló", null) }
                    }
                }
            }
        }
        Avisar.alCambiar = refrescar
        Sincronizar.pedirla(this)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        tomarRuta(intent)
        refrescar()
    }

    override fun onDestroy() {
        if (Avisar.alCambiar === refrescar) Avisar.alCambiar = null
        canal?.setMethodCallHandler(null)
        canal = null
        hilo.shutdown()
        super.onDestroy()
    }

    fun usarRuta(): String? = ruta.also { ruta = null }

    /** Se usa una sola vez, para no reabrir el formulario si Android recrea la pantalla. */
    private fun tomarRuta(i: Intent?) {
        i?.getStringExtra("ruta")?.let { ruta = it; i.removeExtra("ruta") }
    }

    /** Android solo pregunta las primeras veces; después hay que abrir sus ajustes. */
    fun pedirAvisar(ajustes: Ajustes) {
        if (Build.VERSION.SDK_INT >= 33 && !ajustes.yaPidioAvisar) {
            ajustes.yaPidioAvisar = true
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
        } else {
            startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName))
        }
    }

    fun pedirLeer() {
        if (Build.VERSION.SDK_INT >= 30) {
            try {
                startActivity(
                    Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS).putExtra(
                        Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
                        ComponentName(this, Escucha::class.java).flattenToString(),
                    )
                )
                return
            } catch (_: Exception) {
            }
        }
        startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
    }
}
