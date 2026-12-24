package io.github.tinnlaroli.mivaro

import android.Manifest
import android.app.UiModeManager
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.github.tinnlaroli.mivaro.datos.Ajustes
import io.github.tinnlaroli.mivaro.datos.Libro
import io.github.tinnlaroli.mivaro.datos.precios.CoinGecko
import io.github.tinnlaroli.mivaro.sistema.Actualizar
import io.github.tinnlaroli.mivaro.sistema.Avisar
import io.github.tinnlaroli.mivaro.sistema.Escucha
import io.github.tinnlaroli.mivaro.sistema.Instalacion
import io.github.tinnlaroli.mivaro.sistema.Sincronizar
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.Executors

/** Ventana de la app: conecta Flutter con el [Puente] y abre los permisos de Android. */
class MainActivity : FlutterActivity() {
    private val hilo = Executors.newSingleThreadExecutor()
    /** Aparte, para que una descarga no detenga lo demás. */
    private val red = Executors.newSingleThreadExecutor()
    private val principal = Handler(Looper.getMainLooper())
    private var canal: MethodChannel? = null
    @Volatile private var ruta: String? = null
    @Volatile private var archivo: Uri? = null
    private var esperaArchivo: MethodChannel.Result? = null
    private val alInstalar: (String) -> Unit = { m -> principal.post { canal?.invokeMethod("instalacion", m) } }
    private val refrescar: () -> Unit = { principal.post { canal?.invokeMethod("cambio", null) } }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tomarRuta(intent)
        // Se crea en el hilo de trabajo porque abrir la base puede incluir una migración.
        val puente by lazy { Puente(this) }
        canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mivaro").apply {
            setMethodCallHandler { c, r ->
                // Estos dos no pasan por la base: el tema se pide antes de dibujar y el selector espera a la persona.
                if (c.method == "tema") return@setMethodCallHandler r.success(Ajustes(this@MainActivity).tema)
                if (c.method == "elegirArchivo") return@setMethodCallHandler elegirArchivo(r)
                if (c.method in DE_RED) return@setMethodCallHandler enRed(c.method, c.arguments, r)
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
        Instalacion.alTerminar = alInstalar
        Sincronizar.pedirla(this)
    }

    /** Historias de precio que ya se pidieron desde que se abrió, para no repetirlas si vinieron incompletas. */
    private val pedidas = HashSet<String>()

    /** Devuelve si hubo consulta. Por su cuenta, a lo mucho cada media hora. */
    private fun precios(forzar: Boolean): Boolean {
        val ajustes = Ajustes(this)
        val ahora = System.currentTimeMillis()
        if (!forzar && (!ajustes.verInversiones || !ajustes.preciosSolos || ahora - ajustes.ultimosPrecios in 0..MEDIA_HORA)) return false
        val i = Libro.de(this).inversiones
        if (!i.tieneDe(CoinGecko.NOMBRE)) return false
        i.actualizar(CoinGecko(), yaSeIntento = { !pedidas.add(it) })
        ajustes.ultimosPrecios = ahora
        return true
    }

    private fun buscarCripto(texto: String) =
        JSONArray(CoinGecko().buscar(texto).map { JSONObject().put("fuenteId", it.id).put("simbolo", it.simbolo).put("nombre", it.nombre) }).toString()

    /** "buscarVersion" dice si hay una nueva. "actualizar" devuelve `false` si antes hay que dar permiso. */
    private fun enRed(metodo: String, dato: Any?, r: MethodChannel.Result) {
        val a = Actualizar(this)
        if (metodo == "actualizar" && !a.puedeInstalar()) {
            startActivity(a.permiso())
            return r.success(false)
        }
        red.execute {
            try {
                val v: Any = when (metodo) {
                    "buscarVersion" -> a.buscar(dato == true)
                    "precios" -> precios(dato == true)
                    "buscarCripto" -> buscarCripto(dato as String)
                    else -> { a.instalar { p -> principal.post { canal?.invokeMethod("avance", p) } }; true }
                }
                principal.post { r.success(v) }
            } catch (e: Exception) {
                val causa = if (e is java.net.UnknownHostException || e is java.net.SocketTimeoutException) "Sin conexión a internet" else e.message
                principal.post { r.error("error", causa ?: "Algo falló", null) }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        tomarRuta(intent)
        refrescar()
    }

    override fun onDestroy() {
        if (Avisar.alCambiar === refrescar) Avisar.alCambiar = null
        if (Instalacion.alTerminar === alInstalar) Instalacion.alTerminar = null
        canal?.setMethodCallHandler(null)
        canal = null
        hilo.shutdown()
        red.shutdownNow()
        super.onDestroy()
    }

    fun usarRuta(): String? = ruta.also { ruta = null }

    /** Se usa una sola vez, para no reabrir el formulario si Android recrea la pantalla. */
    private fun tomarRuta(i: Intent?) {
        i?.getStringExtra("ruta")?.let { ruta = it; i.removeExtra("ruta") }
        if (i?.action == Intent.ACTION_SEND) {
            // Una hoja compartida desde Google Sheets o Archivos.
            @Suppress("DEPRECATION")
            val uri = i.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
            i.removeExtra(Intent.EXTRA_STREAM)
            if (uri?.scheme == "content") { archivo = uri; ruta = "archivo" }
        }
    }

    fun usarArchivo(): Uri? = archivo.also { archivo = null }

    /** Contesta `true` si se eligió un archivo; se lee después con "leerArchivo". */
    private fun elegirArchivo(r: MethodChannel.Result) {
        esperaArchivo?.success(false)
        esperaArchivo = r
        try {
            // Algunas apps no declaran bien el tipo, así que se dejan ver todos y se revisa al leer.
            @Suppress("DEPRECATION")
            startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"), ARCHIVO)
        } catch (_: ActivityNotFoundException) {
            esperaArchivo = null
            r.error("error", "Este teléfono no tiene un explorador de archivos", null)
        }
    }

    @Deprecated("La clase de Flutter todavía usa esta forma")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != ARCHIVO) {
            @Suppress("DEPRECATION")
            return super.onActivityResult(requestCode, resultCode, data)
        }
        data?.data?.let { archivo = it }
        esperaArchivo?.success(resultCode == RESULT_OK && data?.data != null)
        esperaArchivo = null
    }

    /** Desde Android 12 el sistema también usa el tema elegido en la pantalla de arranque. */
    fun aplicarTema(tema: String) {
        if (Build.VERSION.SDK_INT < 31) return
        getSystemService(UiModeManager::class.java).setApplicationNightMode(
            when (tema) {
                "claro" -> UiModeManager.MODE_NIGHT_NO
                "oscuro" -> UiModeManager.MODE_NIGHT_YES
                else -> UiModeManager.MODE_NIGHT_AUTO
            }
        )
    }

    fun abrir(url: String) {
        if (!url.startsWith("https://")) return
        try {
            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
        } catch (_: ActivityNotFoundException) {
        }
    }

    private companion object {
        const val ARCHIVO = 2
        const val MEDIA_HORA = 30 * 60_000L
        val DE_RED = setOf("buscarVersion", "actualizar", "precios", "buscarCripto")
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
