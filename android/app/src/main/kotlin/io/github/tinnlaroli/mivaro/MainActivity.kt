package io.github.tinnlaroli.mivaro

import android.Manifest
import android.content.ComponentName
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.Executors

/** Puente entre las pantallas en Flutter y la parte nativa. Los datos viajan como JSON. */
class MainActivity : FlutterActivity() {
    private val hilo = Executors.newSingleThreadExecutor()
    private val principal = Handler(Looper.getMainLooper())
    private var canal: MethodChannel? = null
    @Volatile private var ruta: String? = null
    private val refrescar: () -> Unit = { principal.post { canal?.invokeMethod("cambio", null) } }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tomarRuta(intent)
        canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mivaro").apply {
            setMethodCallHandler { c, r ->
                hilo.execute {
                    try {
                        val v = atender(c)
                        principal.post { if (v === NADA) r.notImplemented() else r.success(v) }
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

    /** Se usa una sola vez, para no reabrir el formulario si Android recrea la pantalla. */
    private fun tomarRuta(i: Intent?) {
        i?.getStringExtra("ruta")?.let { ruta = it; i.removeExtra("ruta") }
    }

    private fun atender(c: MethodCall): Any? {
        val datos = Datos.de(this)
        val ajustes = Ajustes(this)
        return when (c.method) {
            "estado" -> estado(datos, ajustes).toString()
            "ruta" -> ruta.also { ruta = null }
            "guardar" -> { datos.guardar(JSONObject(c.arguments as String)); subir() }
            "borrar" -> { datos.borrar(c.arguments as String); subir() }
            "aprobar" -> {
                val a = JSONObject(c.arguments as String)
                val id = a.getLong("aviso")
                datos.aprobar(id, a.optJSONObject("mov")).also { Avisar.quitar(this, id); subir() }
            }
            "ignorar" -> {
                val id = (c.arguments as Number).toLong()
                datos.ignorar(id)
                Avisar.quitar(this, id)
                null
            }
            "apps" -> apps(ajustes).toString()
            "elegirApps" -> {
                ajustes.apps = JSONArray(c.arguments as String).let { a -> (0 until a.length()).map(a::getString).toSet() }
                null
            }
            "nombre" -> { ajustes.nombre = (c.arguments as String).trim(); null }
            "conectar" -> { ajustes.conectar(c.arguments as String); subir() }
            "desconectar" -> { ajustes.desconectar(); null }
            "sincronizar" -> subir()
            "pedirAvisar" -> { principal.post { pedirAvisar(ajustes) }; null }
            "pedirLeer" -> { principal.post { pedirLeer() }; null }
            "probar" -> {
                val ahora = System.currentTimeMillis()
                Escucha.procesar(this, "Prueba", "Compraste con tarjeta \$85.00\nComercio: DIDI RIDES", ahora, "prueba$ahora")
                null
            }
            else -> NADA
        }
    }

    private fun estado(datos: Datos, ajustes: Ajustes) = JSONObject()
        .put("movimientos", datos.movimientos()).put("saldo", datos.saldo())
        .put("pendientes", datos.avisos("pendiente")).put("sinLeer", datos.avisos("sin_leer"))
        .put("porSubir", datos.porSubir().length())
        .put("conectado", ajustes.conectado).put("ultimaSync", ajustes.ultimaSync).put("error", ajustes.error)
        .put("nombre", ajustes.nombre).put("numApps", ajustes.apps.size)
        .put("permisoLeer", packageName in NotificationManagerCompat.getEnabledListenerPackages(this))
        .put("permisoAvisar", NotificationManagerCompat.from(this).areNotificationsEnabled())
        .put("ingresos", JSONArray(Catalogo.ingresos)).put("egresos", JSONArray(Catalogo.egresos))
        .put("grupos", JSONArray(Catalogo.grupos))
        .put("grupoDe", JSONObject((Catalogo.ingresos + Catalogo.egresos).associateWith(Catalogo::grupoPara)))

    private fun subir(): Any? {
        Sincronizar.pedirla(this)
        return null
    }

    /** Android solo pregunta las primeras veces; después hay que abrir sus ajustes. */
    private fun pedirAvisar(ajustes: Ajustes) {
        if (Build.VERSION.SDK_INT >= 33 && !ajustes.yaPidioAvisar) {
            ajustes.yaPidioAvisar = true
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
        } else {
            startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName))
        }
    }

    private fun pedirLeer() {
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

    /** Apps instaladas; las de dinero salen marcadas hasta que se guarde una elección. */
    private fun apps(ajustes: Ajustes): JSONArray {
        val deDinero = Regex("azteca|bazdigital|\\bbaz\\b|mercado ?pago|finsus|paypal|\\bnu\\b|bbva|banorte|santander|hsbc|banamex|scotiabank|\\bklar\\b|\\bstori\\b|hey ?banco", RegexOption.IGNORE_CASE)
        val elegidas = ajustes.apps
        return packageManager.queryIntentActivities(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER), 0)
            .map { it.activityInfo.packageName to it.loadLabel(packageManager).toString() }
            .distinctBy { it.first }.filter { it.first != packageName }
            .map { (p, n) ->
                val s = deDinero.containsMatchIn("$n $p")
                Triple(JSONObject().put("paquete", p).put("nombre", n)
                    .put("elegida", if (ajustes.appsElegidas) p in elegidas else s), s || p in elegidas, n.lowercase())
            }
            .sortedWith(compareBy({ !it.second }, { it.third }))
            .let { l -> JSONArray(l.map { it.first }) }
    }

    private companion object {
        val NADA = Any()
    }
}
