package io.github.tinnlaroli.mivaro.datos

import android.content.Context

/** Ajustes en el almacenamiento privado de la app (sin copia de seguridad en la nube). */
class Ajustes(ctx: Context) {
    private val p = ctx.applicationContext.getSharedPreferences("ajustes", Context.MODE_PRIVATE)

    var url: String
        get() = p.getString("url", "")!!
        set(v) = p.edit().putString("url", v).apply()
    var clave: String
        get() = p.getString("clave", "")!!
        set(v) = p.edit().putString("clave", v).apply()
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
        get() = p.getString("claveBolsa", "")!!
        set(v) = p.edit().putString("claveBolsa", v).apply()

    val conectado get() = url.isNotEmpty() && clave.isNotEmpty()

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
