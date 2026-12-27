package io.github.tinnlaroli.mivaro.datos

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/** Ajustes en el almacenamiento privado de la app (sin copia de seguridad en la nube). */
class Ajustes(ctx: Context) {
    private val p = ctx.applicationContext.getSharedPreferences("ajustes", Context.MODE_PRIVATE)

    var url: String
        get() = p.getString("url", "")!!
        set(v) = p.edit().putString("url", v).apply()
    var clave: String
        get() = secreto("clave")
        set(v) = guardarSecreto("clave", v)

    private fun hay(nombre: String) = p.contains(nombre + CIFRADA) || p.getString(nombre, "")!!.isNotEmpty()

    /** Vacío si no hay, o si Android ya no puede abrirlo. Lo que se guardó sin cifrar antes de la 0.4.1 se cifra al leerlo. */
    private fun secreto(nombre: String): String {
        val cerrado = p.getString(nombre + CIFRADA, null)
        if (cerrado == null) return p.getString(nombre, "")!!.also { if (it.isNotEmpty()) guardarSecreto(nombre, it) }
        abiertos[cerrado]?.let { return it }
        return try { Caja.delTelefono.abrir(cerrado).also { abiertos[cerrado] = it } } catch (_: Exception) { "" }
    }

    private fun guardarSecreto(nombre: String, v: String) {
        val e = p.edit().remove(nombre).remove(nombre + CIFRADA)
        if (v.isNotEmpty()) {
            // Se comprueba que abra. Si el almacén de llaves del teléfono falla, es mejor conservarla como antes que perderla.
            val cerrado = runCatching { Caja.delTelefono.run { cerrar(v).also { check(abrir(it) == v) } } }.getOrNull()
            if (cerrado != null) e.putString(nombre + CIFRADA, cerrado) else e.putString(nombre, v)
        }
        e.apply()
    }

    private companion object {
        const val CIFRADA = "Cifrada"

        /** Para no pedirle la llave a Android cada vez que se dibuja la pantalla. */
        val abiertos = java.util.concurrent.ConcurrentHashMap<String, String>()
    }
    var apps: Set<String>
        get() = p.getStringSet("apps", null)?.toSet() ?: emptySet()
        set(v) = p.edit().putStringSet("apps", v).putBoolean("appsElegidas", true).apply()
    val appsElegidas get() = p.getBoolean("appsElegidas", false)
    var nombre: String
        get() = p.getString("nombre", "")!!
        set(v) = p.edit().putString("nombre", v).apply()
    var ultimaSync: Long
        get() = p.getLong("ultimaSync", 0)
        set(v) = p.edit().putLong("ultimaSync", v).apply()
    var error: String
        get() = p.getString("error", "")!!
        set(v) = p.edit().putString("error", v).apply()
    var yaPidioAvisar: Boolean
        get() = p.getBoolean("yaPidioAvisar", false)
        set(v) = p.edit().putBoolean("yaPidioAvisar", v).apply()

    /** Lo último que llegó de las apps elegidas, sin su texto: para saber si la lectura funciona. [problema] vacío si traía monto. */
    fun anotarAviso(app: String, momento: Long, problema: String) {
        if (momento < ultimoAviso) return
        p.edit().putLong("ultimoAviso", momento).putString("ultimoAvisoApp", app).putString("ultimoAvisoProblema", problema).apply()
    }
    val ultimoAviso get() = p.getLong("ultimoAviso", 0)
    val ultimoAvisoApp get() = p.getString("ultimoAvisoApp", "")!!
    val ultimoAvisoProblema get() = p.getString("ultimoAvisoProblema", "")!!

    /** "sistema", "claro" u "oscuro". */
    var tema: String
        get() = p.getString("tema", "sistema")!!
        set(v) = p.edit().putString("tema", v).apply()
    var ocultar: Boolean
        get() = p.getBoolean("ocultar", false)
        set(v) = p.edit().putBoolean("ocultar", v).apply()

    /** Pide la huella o el PIN del teléfono al abrir. */
    var candado: Boolean
        get() = p.getBoolean("candado", false)
        set(v) = p.edit().putBoolean("candado", v).apply()

    /** Ya pasó por los primeros pasos, o los saltó. */
    var bienvenida: Boolean
        get() = p.getBoolean("bienvenida", false)
        set(v) = p.edit().putBoolean("bienvenida", v).apply()

    /** Lo que se lleva un respaldo en archivo. Ni las claves de la hoja y de los precios, ni la huella, que es de este teléfono. */
    fun paraRespaldo(): JSONObject = JSONObject()
        .put("nombre", nombre).put("apps", JSONArray(apps.toList())).put("tema", tema).put("ocultar", ocultar)
        .put("verInversiones", verInversiones).put("verMetas", verMetas).put("verFijos", verFijos)
        .put("recordarFijos", recordarFijos).put("preciosSolos", preciosSolos)

    fun deRespaldo(j: JSONObject) {
        nombre = j.optString("nombre", nombre)
        j.optJSONArray("apps")?.let { a -> if (a.length() > 0) apps = (0 until a.length()).map(a::getString).toSet() }
        j.optString("tema").takeIf { it in setOf("sistema", "claro", "oscuro") }?.let { tema = it }
        ocultar = j.optBoolean("ocultar", ocultar)
        verInversiones = j.optBoolean("verInversiones", verInversiones)
        verMetas = j.optBoolean("verMetas", verMetas)
        verFijos = j.optBoolean("verFijos", verFijos)
        recordarFijos = j.optBoolean("recordarFijos", recordarFijos)
        preciosSolos = j.optBoolean("preciosSolos", preciosSolos)
    }

    /** Última versión publicada que se vio en GitHub, en JSON; vacío si ninguna. */
    var version: String
        get() = p.getString("version", "")!!
        set(v) = p.edit().putString("version", v).apply()
    var ultimaBusqueda: Long
        get() = p.getLong("ultimaBusqueda", 0)
        set(v) = p.edit().putLong("ultimaBusqueda", v).apply()
    var buscarVersiones: Boolean
        get() = p.getBoolean("buscarVersiones", true)
        set(v) = p.edit().putBoolean("buscarVersiones", v).apply()

    /** Quien no invierte puede quitarlas de la vista; no se borra nada. */
    var verInversiones: Boolean
        get() = p.getBoolean("verInversiones", true)
        set(v) = p.edit().putBoolean("verInversiones", v).apply()

    var verMetas: Boolean
        get() = p.getBoolean("verMetas", true)
        set(v) = p.edit().putBoolean("verMetas", v).apply()

    var verFijos: Boolean
        get() = p.getBoolean("verFijos", true)
        set(v) = p.edit().putBoolean("verFijos", v).apply()

    /** Avisar un día antes y el mismo día de un pago fijo. */
    var recordarFijos: Boolean
        get() = p.getBoolean("recordarFijos", true)
        set(v) = p.edit().putBoolean("recordarFijos", v).apply()

    /** Día en que se recordó por última vez, para no repetirlo si la tarea corre dos veces. */
    var ultimoRecordatorio: String
        get() = p.getString("ultimoRecordatorio", "")!!
        set(v) = p.edit().putString("ultimoRecordatorio", v).apply()

    /** Solo se consulta lo que se eligió de la búsqueda; sin eso no sale nada a internet. */
    var preciosSolos: Boolean
        get() = p.getBoolean("preciosSolos", true)
        set(v) = p.edit().putBoolean("preciosSolos", v).apply()
    var ultimosPrecios: Long
        get() = p.getLong("ultimosPrecios", 0)
        set(v) = p.edit().putLong("ultimosPrecios", v).apply()

    /** Cuándo respondió la bolsa por última vez. */
    var ultimaBolsa: Long
        get() = p.getLong("ultimaBolsa", 0)
        set(v) = p.edit().putLong("ultimaBolsa", v).apply()

    /** Historias de precios que ya se pidieron, para no gastar consultas en días que la fuente no tiene. */
    var historiasPedidas: Set<String>
        get() = p.getStringSet("historiasPedidas", emptySet())!!
        set(v) = p.edit().putStringSet("historiasPedidas", v).apply()

    /** Clave personal de DataBursatil. Se queda en el teléfono: no va a la hoja ni a las pantallas. */
    var claveBolsa: String
        get() = secreto("claveBolsa")
        set(v) = guardarSecreto("claveBolsa", v)

    /** Si la clave ya no se puede abrir sigue contando: así la hoja la rechaza y la app pide conectarla otra vez. */
    val conectado get() = url.isNotEmpty() && hay("clave")

    /** El código es "https://script.google.com/macros/s/…/exec#clave". */
    fun conectar(codigo: String) {
        val partes = codigo.trim().split('#', limit = 2)
        require(
            partes.size == 2 && partes[1].length >= 20 &&
                Regex("""https://script\.google\.com/macros/s/[\w-]+/exec""").matches(partes[0])
        ) { "Ese código no es válido. Cópialo completo desde Apps Script." }
        url = partes[0]
        clave = partes[1]
        error = ""
    }

    fun desconectar() {
        url = ""
        clave = ""
        error = ""
    }
}
