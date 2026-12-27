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
import android.os.PowerManager
import android.os.SystemClock
import android.provider.DocumentsContract
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.github.tinnlaroli.mivaro.datos.Ajustes
import io.github.tinnlaroli.mivaro.datos.Libro
import io.github.tinnlaroli.mivaro.datos.precios.CatalogoBolsa
import io.github.tinnlaroli.mivaro.datos.precios.CoinGecko
import io.github.tinnlaroli.mivaro.datos.precios.ConMemoria
import io.github.tinnlaroli.mivaro.datos.precios.DataBursatil
import io.github.tinnlaroli.mivaro.datos.precios.FuentePrecio
import io.github.tinnlaroli.mivaro.datos.precios.UN_ANIO
import io.github.tinnlaroli.mivaro.datos.precios.huboBolsa
import io.github.tinnlaroli.mivaro.dominio.inversion.Historia
import io.github.tinnlaroli.mivaro.dominio.inversion.Precio
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoActivo
import io.github.tinnlaroli.mivaro.sistema.Actualizar
import io.github.tinnlaroli.mivaro.sistema.Avisar
import io.github.tinnlaroli.mivaro.sistema.Candado
import io.github.tinnlaroli.mivaro.sistema.Escucha
import io.github.tinnlaroli.mivaro.sistema.Instalacion
import io.github.tinnlaroli.mivaro.sistema.Recordar
import io.github.tinnlaroli.mivaro.sistema.Sincronizar
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.time.Instant
import java.time.LocalDate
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
    private val repintar = Runnable { refrescar() }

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
                if (c.method == "crearArchivo") return@setMethodCallHandler crearArchivo(c.arguments as String, r)
                if (c.method == "candado") return@setMethodCallHandler r.success(Ajustes(this@MainActivity).candado)
                if (c.method == "fuera") return@setMethodCallHandler r.success(if (salio == 0L) 0L else SystemClock.elapsedRealtime() - salio)
                if (c.method == "desbloquear") return@setMethodCallHandler candado.pedir("Abre MiVaro") { r.success(it) }
                if (c.method == "ponerCandado") return@setMethodCallHandler ponerCandado(c.arguments as Boolean, r)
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
        candado.taparRecientes(Ajustes(this).candado)
        Avisar.alCambiar = refrescar
        Instalacion.alTerminar = alInstalar
        Sincronizar.pedirla(this)
        hilo.execute { Recordar.programar(this) }
    }

    private val candado by lazy { Candado(this) }

    /** Cuándo se dejó de ver, con el reloj que sigue corriendo aunque el teléfono duerma. */
    private var salio = 0L

    override fun onStop() {
        salio = SystemClock.elapsedRealtime()
        super.onStop()
    }

    /** Para ponerlo y para quitarlo hay que demostrar que se es el dueño. */
    private fun ponerCandado(si: Boolean, r: MethodChannel.Result) {
        if (si && !candado.sePuede) return r.error("error", "Primero ponle un PIN o una huella a tu teléfono, en sus ajustes", null)
        candado.pedir(if (si) "Confirma que eres tú" else "Quitar el candado") { bien ->
            if (bien) {
                Ajustes(this).candado = si
                candado.taparRecientes(si)
            }
            r.success(bien)
        }
    }

    /** Historias de precio que ya se pidieron desde que se abrió, para no repetirlas si vinieron incompletas. */
    private val vistas = java.util.concurrent.ConcurrentHashMap<String, List<Precio>>()

    /** Devuelve si hubo consulta. Por su cuenta, a lo mucho cada media hora. */
    private fun precios(forzar: Boolean): Boolean {
        val ajustes = Ajustes(this)
        val ahora = System.currentTimeMillis()
        if (!forzar && (!ajustes.verInversiones || !ajustes.preciosSolos || ahora - ajustes.ultimosPrecios in 0..MEDIA_HORA)) return false
        val i = Libro.de(this).inversiones
        val bolsa = ajustes.claveBolsa.takeIf { it.isNotEmpty() }?.let { DataBursatil(it) }
        val fuentes = listOfNotNull(CoinGecko(), bolsa).filter { i.tieneDe(it.nombre) }
        // Que falle una no detiene a la otra; al final se dice la primera que falló.
        val hoy = LocalDate.now()
        val fallas = fuentes.mapNotNull { f ->
            runCatching {
                // Con la bolsa cerrada el precio no cambia: no se gastan créditos en preguntarlo.
                val abrio = f !is DataBursatil || huboBolsa(Instant.ofEpochMilli(ajustes.ultimaBolsa), Instant.ofEpochMilli(ahora))
                i.actualizar(ConMemoria(f, hoy, vistas), hoy, abrio, { it in ajustes.historiasPedidas }) {
                    ajustes.historiasPedidas = (if (ajustes.historiasPedidas.size > 500) emptySet() else ajustes.historiasPedidas) + it
                }
                if (f is DataBursatil && abrio) ajustes.ultimaBolsa = ahora
            }.exceptionOrNull()
        }.toMutableList()
        if (bolsa != null && catalogo.viejo()) runCatching { catalogo.guardar(bolsa.catalogo()) }.exceptionOrNull()?.let(fallas::add)
        if (fuentes.isEmpty() && fallas.isEmpty()) return false
        ajustes.ultimosPrecios = ahora
        fallas.firstOrNull()?.let { throw it }
        return true
    }

    val catalogo by lazy { CatalogoBolsa(File(filesDir, "bolsa.tsv")) }

    /** Se guarda solo si funciona. */
    private fun ponerClaveBolsa(texto: String): Boolean {
        val clave = DataBursatil.revisar(texto)
        val bolsa = DataBursatil(clave)
        // Si la lista ya está, basta con comprobar que la clave sirva.
        if (catalogo.viejo()) catalogo.guardar(bolsa.catalogo()) else bolsa.creditos()
        Ajustes(this).claveBolsa = clave
        return true
    }

    /** El último año de algo que todavía no se sigue. No guarda nada. */
    private fun mirar(dato: String): String {
        val a = activoDe(JSONObject(dato))
        val f: FuentePrecio = if (a.tipo == TipoActivo.CRIPTO) CoinGecko() else DataBursatil(Ajustes(this).claveBolsa)
        require(f.conoce(a.fuenteId)) { "No se reconoce esa clave" }
        val hoy = LocalDate.now()
        val l = ConMemoria(f, hoy, vistas).historia(a.fuenteId, UN_ANIO)
        val todos = if (l.lastOrNull()?.fecha == hoy) l else l + listOfNotNull(f.actuales(listOf(a.fuenteId))[a.fuenteId])
        return Historia(a, emptyList(), todos).aJson(hoy).toString()
    }

    private fun buscarCripto(texto: String) = JSONArray(CoinGecko().buscar(texto).map { it.aJson() }).toString()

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
                    "mirar" -> mirar(dato as String)
                    "creditosBolsa" -> DataBursatil(Ajustes(this).claveBolsa).creditos()
                    "ponerClaveBolsa" -> ponerClaveBolsa(dato as String)
                    else -> { a.instalar { p -> principal.post { canal?.invokeMethod("avance", p) } }; true }
                }
                principal.post { r.success(v) }
            } catch (e: Exception) {
                val causa = if (e is java.net.UnknownHostException || e is java.net.SocketTimeoutException) "Sin conexión a internet" else e.message
                principal.post { r.error("error", causa ?: "Algo falló", null) }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        hilo.execute { Escucha.repasar() }
        // Si para entonces Android no conectó la lectura, la pantalla lo dice.
        principal.postDelayed(repintar, Escucha.GRACIA + 1000)
    }

    override fun onPause() {
        principal.removeCallbacks(repintar)
        super.onPause()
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
        i?.getStringExtra("ruta")?.let {
            // Cualquier app puede abrir esta ventana: solo se aceptan las rutas propias.
            if (RUTA.matches(it)) ruta = it
            i.removeExtra("ruta")
        }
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

    @Volatile private var destino: Uri? = null

    /** Pregunta dónde guardar; se escribe después con [escribirArchivo]. */
    private fun crearArchivo(nombre: String, r: MethodChannel.Result) {
        esperaArchivo?.success(false)
        esperaArchivo = r
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(
                Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).putExtra(Intent.EXTRA_TITLE, nombre)
                    .setType(if (nombre.endsWith(".csv")) "text/csv" else "application/octet-stream"),
                CREAR,
            )
        } catch (_: ActivityNotFoundException) {
            esperaArchivo = null
            r.error("error", "Este teléfono no tiene un explorador de archivos", null)
        }
    }

    /** Escribe y vuelve a leer: un respaldo a medias es peor que ninguno. */
    fun escribirArchivo(datos: ByteArray) {
        val uri = destino ?: throw IllegalStateException("Vuelve a elegir dónde guardarlo")
        destino = null
        val bien = runCatching {
            contentResolver.openOutputStream(uri, "wt")!!.use { it.write(datos) }
            contentResolver.openInputStream(uri)!!.use { it.readBytes() }.contentEquals(datos)
        }.getOrDefault(false)
        if (bien) return
        try {
            DocumentsContract.deleteDocument(contentResolver, uri)
        } catch (_: Exception) {
        }
        throw IllegalStateException("No se pudo guardar ahí. Prueba en otra carpeta.")
    }

    @Deprecated("La clase de Flutter todavía usa esta forma")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == Candado.PEDIDO) return candado.alVolver(resultCode)
        if (requestCode == CREAR) {
            destino = data?.data
            esperaArchivo?.success(resultCode == RESULT_OK && destino != null)
            esperaArchivo = null
            return
        }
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
        val RUTA = Regex("nuevo|fijos|aviso:\\d{1,18}")
        const val ARCHIVO = 2
        const val CREAR = 3
        const val MEDIA_HORA = 30 * 60_000L
        val DE_RED = setOf("buscarVersion", "actualizar", "precios", "buscarCripto", "mirar", "ponerClaveBolsa", "creditosBolsa")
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

    val sinLimiteDeBateria get() = getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(packageName)

    /** La opción está dentro de la información de la app. */
    fun pedirBateria() = startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))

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
