package io.github.tinnlaroli.mivaro.sistema

import io.github.tinnlaroli.mivaro.datos.precios.textoConTope
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.github.tinnlaroli.mivaro.datos.Ajustes
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest

/** Una versión publicada en GitHub. [sha256] es la huella del instalador, que calcula GitHub. */
data class Version(val numero: String, val notas: String, val url: String, val bytes: Long, val sha256: String) {
    fun aJson(): JSONObject = JSONObject()
        .put("numero", numero).put("notas", notas).put("url", url).put("bytes", bytes).put("sha256", sha256)

    companion object {
        const val REPO = "tinnlaroli/mivaro"
        private const val DESCARGAS = "https://github.com/$REPO/releases/download/"

        fun deJson(j: JSONObject) =
            Version(j.getString("numero"), j.getString("notas"), j.getString("url"), j.getLong("bytes"), j.getString("sha256"))

        /** Lee la respuesta de GitHub. Nulo si no trae un instalador de este repo con su huella. */
        fun deGitHub(r: JSONObject): Version? {
            val numero = r.optString("tag_name").removePrefix("v")
            if (!Regex("\\d+(\\.\\d+){1,3}").matches(numero)) return null
            val archivos = r.optJSONArray("assets") ?: return null
            return (0 until archivos.length()).map(archivos::getJSONObject).firstNotNullOfOrNull { a ->
                val url = a.optString("browser_download_url")
                val huella = a.optString("digest").removePrefix("sha256:")
                if (!url.startsWith(DESCARGAS) || !url.endsWith(".apk") || !Regex("[0-9a-f]{64}").matches(huella)) null
                else Version(numero, r.optString("body").trim(), url, a.optLong("size"), huella)
            }
        }

        /** Si [a] es posterior a [b]. Compara número por número: 0.10 va después de 0.9. */
        fun esPosterior(a: String, b: String): Boolean {
            fun partes(s: String) = s.split('.').map { it.toIntOrNull() ?: 0 }
            val x = partes(a)
            val y = partes(b)
            for (i in 0 until maxOf(x.size, y.size)) {
                val d = x.getOrElse(i) { 0 }.compareTo(y.getOrElse(i) { 0 })
                if (d != 0) return d > 0
            }
            return false
        }
    }
}

/** Busca versiones nuevas en GitHub, las baja y se las pasa a Android, que siempre pide confirmar. */
class Actualizar(ctx: Context) {
    private val ctx = ctx.applicationContext
    private val ajustes = Ajustes(ctx)
    private val instalada get() = ctx.packageManager.getPackageInfo(ctx.packageName, 0).versionName.orEmpty()

    /** La versión nueva que ya se conoce, sin usar internet. */
    fun conocida(): Version? = ajustes.version.ifEmpty { null }
        ?.let { runCatching { Version.deJson(JSONObject(it)) }.getOrNull() }
        ?.takeIf { Version.esPosterior(it.numero, instalada) }

    /** Pregunta a GitHub; por su cuenta, a lo mucho una vez al día. Devuelve si encontró una versión nueva. */
    fun buscar(forzar: Boolean): Boolean {
        val ahora = System.currentTimeMillis()
        if (!forzar && (!ajustes.buscarVersiones || ahora - ajustes.ultimaBusqueda in 0 until DIA)) return conocida() != null
        val c = abrir("https://api.github.com/repos/${Version.REPO}/releases/latest")
        try {
            c.setRequestProperty("Accept", "application/vnd.github+json")
            when (c.responseCode) {
                200 -> ajustes.version = Version.deGitHub(JSONObject(c.inputStream.use(::textoConTope)))?.aJson()?.toString().orEmpty()
                404 -> ajustes.version = "" // todavía no hay ninguna publicada
                else -> throw IOException("GitHub respondió ${c.responseCode}. Intenta más tarde.")
            }
        } finally {
            c.disconnect()
        }
        ajustes.ultimaBusqueda = ahora
        return conocida() != null
    }

    fun puedeInstalar(): Boolean = ctx.packageManager.canRequestPackageInstalls()

    fun permiso() = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${ctx.packageName}"))

    /** Baja el instalador, comprueba su huella y abre la confirmación de Android. [avance] va de 0 a 100. */
    fun instalar(avance: (Int) -> Unit) {
        val v = conocida() ?: throw IOException("Ya tienes la versión más reciente")
        val archivo = File(ctx.cacheDir, "mivaro.apk")
        try {
            bajar(v, archivo, avance)
            entregar(archivo)
        } finally {
            archivo.delete()
        }
    }

    private fun bajar(v: Version, archivo: File, avance: (Int) -> Unit) {
        var c = abrir(v.url)
        // GitHub manda a su almacén de archivos; no se acepta ningún otro sitio.
        if (c.responseCode in 300..399) {
            val destino = URL(c.getHeaderField("Location") ?: throw IOException("Descarga no disponible"))
            c.disconnect()
            if (destino.protocol != "https" || !destino.host.endsWith(".githubusercontent.com")) throw IOException("Descarga desde un sitio inesperado")
            c = abrir(destino.toString())
        }
        val huella = MessageDigest.getInstance("SHA-256")
        try {
            if (c.responseCode != 200) throw IOException("No se pudo descargar (${c.responseCode})")
            var van = 0L
            var dicho = -1
            c.inputStream.use { de ->
                archivo.outputStream().use { a ->
                    val b = ByteArray(64 * 1024)
                    while (true) {
                        val n = de.read(b)
                        if (n < 0) break
                        van += n
                        if (van > v.bytes) throw IOException("El archivo no es el esperado")
                        huella.update(b, 0, n)
                        a.write(b, 0, n)
                        val p = (van * 100 / v.bytes).toInt()
                        if (p != dicho) avance(p.also { dicho = it })
                    }
                }
            }
        } finally {
            c.disconnect()
        }
        if (huella.digest().joinToString("") { "%02x".format(it) } != v.sha256) throw IOException("La descarga llegó dañada. Intenta otra vez.")
    }

    /** Android revisa además que venga firmada con la misma llave que la app instalada. */
    private fun entregar(archivo: File) {
        val instalador = ctx.packageManager.packageInstaller
        val datos = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL).apply {
            setAppPackageName(ctx.packageName)
            setSize(archivo.length())
        }
        val id = instalador.createSession(datos)
        instalador.openSession(id).use { s ->
            s.openWrite("mivaro", 0, archivo.length()).use { a ->
                archivo.inputStream().use { it.copyTo(a) }
                s.fsync(a)
            }
            // Android escribe la respuesta dentro del aviso, por eso tiene que poder cambiarse.
            val cambiable = if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
            val aviso = PendingIntent.getBroadcast(
                ctx, id, Intent(ctx, Instalacion::class.java), PendingIntent.FLAG_UPDATE_CURRENT or cambiable,
            )
            s.commit(aviso.intentSender)
        }
    }

    private fun abrir(url: String) = (URL(url).openConnection() as HttpURLConnection).apply {
        instanceFollowRedirects = false
        connectTimeout = 15_000
        readTimeout = 30_000
    }

    private companion object {
        const val DIA = 86_400_000L
    }
}

/** Respuesta de Android a la instalación. */
class Instalacion : BroadcastReceiver() {
    override fun onReceive(ctx: Context, i: Intent) {
        when (i.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                @Suppress("DEPRECATION")
                val confirmar = i.getParcelableExtra<Intent>(Intent.EXTRA_INTENT) ?: return
                ctx.startActivity(confirmar.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
            PackageInstaller.STATUS_SUCCESS -> alTerminar?.invoke("")
            PackageInstaller.STATUS_FAILURE_ABORTED -> alTerminar?.invoke("Cancelaste la instalación")
            PackageInstaller.STATUS_FAILURE_CONFLICT, PackageInstaller.STATUS_FAILURE_INCOMPATIBLE ->
                alTerminar?.invoke("Esta versión no se puede instalar encima de la que tienes")
            else -> alTerminar?.invoke("Android no pudo instalarla")
        }
    }

    companion object {
        @Volatile var alTerminar: ((String) -> Unit)? = null
    }
}
