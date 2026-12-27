package io.github.tinnlaroli.mivaro

import android.content.Intent
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.MethodCall
import io.github.tinnlaroli.mivaro.datos.Ajustes
import io.github.tinnlaroli.mivaro.datos.ArchivoExcel
import io.github.tinnlaroli.mivaro.datos.ArchivoInvalido
import io.github.tinnlaroli.mivaro.datos.Categoria
import io.github.tinnlaroli.mivaro.datos.Contenido
import io.github.tinnlaroli.mivaro.datos.Cuadre
import io.github.tinnlaroli.mivaro.datos.Grupo
import io.github.tinnlaroli.mivaro.datos.Libro
import io.github.tinnlaroli.mivaro.datos.precios.Hallazgo
import io.github.tinnlaroli.mivaro.dominio.aviso.Aviso
import io.github.tinnlaroli.mivaro.dominio.aviso.EstadoAviso
import io.github.tinnlaroli.mivaro.dominio.diario.Cuenta
import io.github.tinnlaroli.mivaro.dominio.diario.Movimiento
import io.github.tinnlaroli.mivaro.dominio.diario.TipoCuenta
import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero
import io.github.tinnlaroli.mivaro.dominio.inversion.Activo
import io.github.tinnlaroli.mivaro.dominio.inversion.Historia
import io.github.tinnlaroli.mivaro.dominio.inversion.Operacion
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoActivo
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoOperacion
import io.github.tinnlaroli.mivaro.dominio.inversion.valorDe
import io.github.tinnlaroli.mivaro.sistema.Actualizar
import io.github.tinnlaroli.mivaro.sistema.Avisar
import io.github.tinnlaroli.mivaro.sistema.Escucha
import io.github.tinnlaroli.mivaro.sistema.Sincronizar
import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalDate

/** Única entrada de las pantallas a la parte nativa. Los datos viajan como JSON. */
class Puente(private val actividad: MainActivity) {
    private val libro = Libro.de(actividad)
    private val ajustes = Ajustes(actividad)
    private var leido: Contenido? = null

    /** Devuelve [NADA] si Flutter pide algo que no existe. */
    fun atender(c: MethodCall): Any? = when (c.method) {
        "estado" -> estado().toString()
        "ruta" -> actividad.usarRuta()
        "guardar" -> { libro.movimientos.guardar(movimientoDe(JSONObject(c.arguments as String))); subir() }
        "borrar" -> { libro.movimientos.borrar(c.arguments as String); subir() }
        "aprobar" -> {
            val a = JSONObject(c.arguments as String)
            val id = a.getLong("aviso")
            libro.avisos.registrar(id, a.optJSONObject("mov")?.let(::movimientoDe))
                .also { Avisar.quitar(actividad, id); subir() }
        }
        "ignorar" -> {
            val id = (c.arguments as Number).toLong()
            libro.avisos.descartar(id)
            Avisar.quitar(actividad, id)
            null
        }
        "recuperar" -> { libro.avisos.recuperar((c.arguments as Number).toLong()); null }
        "guardarCuenta" -> libro.cuentas.guardar(cuentaDe(JSONObject(c.arguments as String))).also { subir() }
        "quitarCuenta" -> { libro.cuentas.quitar(c.arguments as String); subir() }
        "ordenarCuentas" -> { libro.cuentas.ordenar(textos(JSONArray(c.arguments as String))); null }
        "pasar" -> {
            val p = JSONObject(c.arguments as String)
            libro.cuentas.pasar(p.getString("de"), p.getString("a"), p.getLong("centavos"))
            subir()
        }
        "cuadrar" -> {
            val p = JSONObject(c.arguments as String)
            libro.cuentas.cuadrar(p.getString("cuenta"), p.getLong("contado"), p.getBoolean("dejar")).also { subir() }
        }
        "limite" -> {
            val a = JSONObject(c.arguments as String)
            libro.catalogos.ponerLimite(a.getString("categoria"), a.getLong("centavos"))
            subir()
        }
        "guardarRubro" -> {
            val r = JSONObject(c.arguments as String)
            val id = r.getString("id")
            val icono = r.getString("icono")
            (if (r.getString("tipo") == "grupo") libro.catalogos.guardarGrupo(Grupo(id, r.getString("nombre"), icono))
            else libro.catalogos.guardarCategoria(Categoria(id, r.getString("nombre"), r.getString("tipo") == "ingreso", r.getString("grupo"), icono)))
                .also { subir() }
        }
        "borrarRubro" -> {
            val r = JSONObject(c.arguments as String)
            if (r.getString("tipo") == "grupo") libro.catalogos.borrarGrupo(r.getString("id"), r.getString("destino"))
            else libro.catalogos.borrarCategoria(r.getString("id"), r.getString("destino"))
            subir()
        }
        "guardarOperacion" -> {
            val j = JSONObject(c.arguments as String)
            libro.inversiones.guardar(activoDe(j.getJSONObject("activo")), operacionDe(j)).also { subir() }
        }
        "seguir" -> libro.inversiones.seguir(activoDe(JSONObject(c.arguments as String))).also { subir() }
        "buscarBolsa" -> JSONArray(actividad.catalogo.buscar(c.arguments as String).map { it.aJson() }).toString()
        "quitarClaveBolsa" -> { ajustes.claveBolsa = ""; null }
        "borrarOperacion" -> { libro.inversiones.borrarOperacion(c.arguments as String); subir() }
        "borrarInversion" -> { libro.inversiones.borrar(c.arguments as String); subir() }
        "ponerPrecio" -> {
            val j = JSONObject(c.arguments as String)
            libro.inversiones.ponerPrecio(j.getString("activo"), j.getDouble("valor"))
            subir()
        }
        "verInversiones" -> { ajustes.verInversiones = c.arguments as Boolean; null }
        "preciosSolos" -> { ajustes.preciosSolos = c.arguments as Boolean; null }
        "ponerTema" -> { ajustes.tema = c.arguments as String; actividad.runOnUiThread { actividad.aplicarTema(ajustes.tema) }; null }
        "ocultar" -> { ajustes.ocultar = c.arguments as Boolean; null }
        "buscarVersiones" -> { ajustes.buscarVersiones = c.arguments as Boolean; null }
        "abrir" -> { actividad.runOnUiThread { actividad.abrir(c.arguments as String) }; null }
        "leerArchivo" -> leerArchivo().toString()
        "importar" -> {
            val l = leido ?: throw ArchivoInvalido("Vuelve a elegir el archivo.")
            leido = null
            libro.movimientos.importar(l.movimientos, ajustes.conectado).also { subir() }
        }
        "apps" -> apps().toString()
        "elegirApps" -> {
            ajustes.apps = textos(JSONArray(c.arguments as String)).toSet()
            null
        }
        "nombre" -> { ajustes.nombre = (c.arguments as String).trim(); null }
        "conectar" -> { ajustes.conectar(c.arguments as String); subir() }
        "desconectar" -> { ajustes.desconectar(); null }
        "sincronizar" -> subir()
        "pedirAvisar" -> { actividad.runOnUiThread { actividad.pedirAvisar(ajustes) }; null }
        "pedirLeer" -> { actividad.runOnUiThread { actividad.pedirLeer() }; null }
        "reconectar" -> { Escucha.reconectar(actividad); null }
        "pedirBateria" -> { actividad.runOnUiThread { actividad.pedirBateria() }; null }
        "probar" -> {
            val ahora = System.currentTimeMillis()
            Escucha.procesar(
                actividad, actividad.packageName, "Prueba", "Compraste con tarjeta \$85.00\nComercio: DIDI RIDES", ahora, "prueba$ahora",
            )
            null
        }
        else -> NADA
    }

    private fun estado(): JSONObject {
        val categorias = libro.catalogos.categorias()
        val grupos = libro.catalogos.grupos()
        fun nombres(ingreso: Boolean) = JSONArray(categorias.filter { it.ingreso == ingreso }.map { it.nombre })
        fun avisos(e: EstadoAviso) = JSONArray(libro.avisos.en(e).map { it.aJson() })
        // Si un ingreso y un egreso se llaman igual, estos mapas se quedan con el egreso.
        val deEgreso = categorias.sortedByDescending { it.ingreso }
        return JSONObject()
            .put("movimientos", JSONArray(libro.movimientos.todos().map { it.aJson() }))
            .put("saldo", libro.movimientos.saldo().centavos)
            .put("cuentas", libro.cuentas.cuadres().let { q -> JSONArray(libro.cuentas.todas().map { it.aJson().con(q.getValue(it.id)) }) })
            .put("inversiones", inversiones()).put("verInversiones", ajustes.verInversiones)
            .put("preciosSolos", ajustes.preciosSolos).put("conBolsa", ajustes.claveBolsa.isNotEmpty()).put("ultimosPrecios", ajustes.ultimosPrecios)
            .put("pendientes", avisos(EstadoAviso.PENDIENTE)).put("sinLeer", avisos(EstadoAviso.NO_ENTENDIDO))
            .put("porSubir", libro.cuantosPorSubir())
            .put("conectado", ajustes.conectado).put("ultimaSync", ajustes.ultimaSync).put("error", ajustes.error)
            .put("tema", ajustes.tema).put("ocultar", ajustes.ocultar).put("limites", JSONObject(libro.catalogos.limites()))
            .put("version", actividad.packageManager.getPackageInfo(actividad.packageName, 0).versionName)
            .put("nueva", Actualizar(actividad).conocida()?.aJson() ?: JSONObject.NULL).put("buscarVersiones", ajustes.buscarVersiones)
            .put("nombre", ajustes.nombre).put("numApps", ajustes.apps.size)
            .put("permisoLeer", actividad.packageName in NotificationManagerCompat.getEnabledListenerPackages(actividad))
            .put("escuchando", Escucha.conectada).put("sinLimite", actividad.sinLimiteDeBateria)
            .put("ultimoAviso", ajustes.ultimoAviso).put("ultimoAvisoApp", ajustes.ultimoAvisoApp).put("ultimoAvisoProblema", ajustes.ultimoAvisoProblema)
            .put("permisoAvisar", NotificationManagerCompat.from(actividad).areNotificationsEnabled())
            .put("ingresos", nombres(true)).put("egresos", nombres(false)).put("grupos", JSONArray(grupos.map { it.nombre }))
            .put("rubros", JSONArray(categorias.map { it.aJson() } + grupos.map { it.aJson() }))
            .put("grupoDe", JSONObject(deEgreso.associate { it.nombre to it.grupo }))
            .put("iconos", JSONObject(deEgreso.associate { it.nombre to it.icono }))
            .put("iconosGrupo", JSONObject(grupos.associate { it.nombre to it.icono }))
    }

    private fun inversiones(): JSONArray {
        val hoy = LocalDate.now()
        return JSONArray(libro.inversiones.todas().map { it.aJson(hoy) })
    }

    /** Lee el archivo elegido y dice qué traería, sin guardar nada todavía. */
    private fun leerArchivo(): JSONObject {
        val uri = actividad.usarArchivo() ?: throw ArchivoInvalido("Vuelve a elegir el archivo.")
        val c = (actividad.contentResolver.openInputStream(uri) ?: throw ArchivoInvalido("No pude abrir el archivo.")).use(ArchivoExcel::leer)
        leido = c
        val nuevos = libro.movimientos.nuevos(c.movimientos)
        fun suma(ingreso: Boolean) = nuevos.filter { it.ingreso == ingreso }.sumOf { it.monto.centavos }
        return JSONObject().put("total", c.movimientos.size).put("nuevos", nuevos.size)
            .put("entro", suma(true)).put("gastado", suma(false)).put("inicial", c.inicial)
            .put("desde", nuevos.minOfOrNull { it.fecha }?.toString().orEmpty())
            .put("hasta", nuevos.maxOfOrNull { it.fecha }?.toString().orEmpty())
    }

    private fun subir(): Any? {
        Sincronizar.pedirla(actividad)
        return null
    }

    /** Apps instaladas; las de dinero salen marcadas hasta que se guarde una elección. */
    private fun apps(): JSONArray {
        val deDinero = Regex("azteca|bazdigital|\\bbaz\\b|mercado ?pago|finsus|paypal|\\bnu\\b|bbva|banorte|santander|hsbc|banamex|scotiabank|\\bklar\\b|\\bstori\\b|hey ?banco", RegexOption.IGNORE_CASE)
        val elegidas = ajustes.apps
        return actividad.packageManager.queryIntentActivities(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER), 0)
            .map { it.activityInfo.packageName to it.loadLabel(actividad.packageManager).toString() }
            .distinctBy { it.first }.filter { it.first != actividad.packageName }
            .map { (p, n) ->
                val s = deDinero.containsMatchIn("$n $p")
                Triple(JSONObject().put("paquete", p).put("nombre", n)
                    .put("elegida", if (ajustes.appsElegidas) p in elegidas else s), s || p in elegidas, n.lowercase())
            }
            .sortedWith(compareBy({ !it.second }, { it.third }))
            .let { l -> JSONArray(l.map { it.first }) }
    }

    companion object {
        val NADA = Any()
    }
}

internal fun movimientoDe(j: JSONObject) = Movimiento(
    id = j.optString("id"), fecha = LocalDate.parse(j.getString("fecha")), concepto = j.getString("concepto"),
    categoria = j.getString("categoria"), ingreso = j.getBoolean("ingreso"), monto = Dinero(j.getLong("centavos")),
    notas = j.optString("notas"), grupo = j.optString("grupo"), cuenta = j.optString("cuenta"),
)

internal fun Movimiento.aJson(): JSONObject = JSONObject()
    .put("id", id).put("fecha", fecha.toString()).put("concepto", concepto).put("categoria", categoria)
    .put("ingreso", if (ingreso) 1 else 0).put("centavos", monto.centavos).put("notas", notas).put("grupo", grupo)
    .put("sync", sync.ordinal).put("error", error).put("cuenta", cuenta)

internal fun Aviso.aJson(): JSONObject = JSONObject()
    .put("id", id).put("app", app).put("texto", texto).put("momento", momento).put("tipo", tipo.name)
    .put("centavos", monto.centavos).put("lugar", lugar).put("categoria", categoria).put("grupo", grupo)
    .put("dolares", if (enDolares) 1 else 0).put("aviso", duda).put("cuenta", cuenta)

internal fun cuentaDe(j: JSONObject) = Cuenta(
    j.optString("id"), j.getString("nombre"), TipoCuenta.valueOf(j.getString("tipo").uppercase()), j.getString("color"),
    j.getString("digitos"), j.getLong("centavos"), j.optString("diseno").ifEmpty { "monedas" },
)

internal fun Cuenta.aJson(): JSONObject = JSONObject()
    .put("id", id).put("nombre", nombre).put("tipo", tipo.name.lowercase()).put("color", color).put("digitos", digitos)
    .put("centavos", centavos).put("diseno", diseno)

/** Le agrega a una tarjeta cuándo cuadró, lo que falta aclarar y sus pases. */
internal fun JSONObject.con(q: Cuadre): JSONObject = put("cuadro", q.cuando?.toString().orEmpty()).put("diferencia", q.diferencia)
    .put("pases", JSONArray(q.pases.map { JSONObject().put("fecha", it.fecha).put("centavos", it.centavos).put("otra", it.otra) }))

internal fun activoDe(j: JSONObject) = Activo(
    j.optString("id"), TipoActivo.valueOf(j.getString("tipo").uppercase()), j.getString("simbolo"), j.getString("nombre"), j.optString("fuenteId"),
)

internal fun operacionDe(j: JSONObject) = Operacion(
    j.optString("id"), "", LocalDate.parse(j.getString("fecha")), TipoOperacion.valueOf(j.getString("tipo").uppercase()),
    j.getLong("cantidad"), j.getLong("centavos"), j.optString("cuenta"), j.optString("nota"),
)

internal fun Hallazgo.aJson(): JSONObject = JSONObject()
    .put("fuenteId", id).put("simbolo", simbolo).put("nombre", nombre).put("tipo", tipo.name.lowercase()).put("lugar", lugar)

/** "valores" trae lo que valía cada día del último año, y "precios" lo que costaba una; 0 si no se sabe. */
internal fun Historia.aJson(hoy: LocalDate): JSONObject {
    val p = precio(hoy)
    val antes = anterior(hoy)
    return JSONObject()
        .put("id", activo.id).put("tipo", activo.tipo.name.lowercase()).put("simbolo", activo.simbolo).put("nombre", activo.nombre)
        .put("fuenteId", activo.fuenteId).put("cantidad", posicion.cantidad).put("costo", posicion.costo).put("realizado", posicion.realizado)
        .put("valor", if (p == null) 0 else valorDe(posicion.cantidad, p.valor)).put("precio", p?.valor ?: 0.0)
        .put("fechaPrecio", p?.fecha?.toString().orEmpty()).put("origen", p?.origen.orEmpty())
        .put("valores", JSONArray(valores(hoy.minusDays(364), 365).toList()))
        .put("precios", JSONArray((364L downTo 0).map { precio(hoy.minusDays(it))?.valor ?: 0.0 }))
        .put("antes", antes?.valor ?: 0.0).put("fechaAntes", antes?.fecha?.toString().orEmpty())
        .put("operaciones", JSONArray(operaciones.reversed().map { o ->
            JSONObject().put("id", o.id).put("fecha", o.fecha.toString()).put("tipo", o.tipo.name.lowercase()).put("compra", o.tipo.suma > 0)
                .put("cantidad", o.cantidad).put("centavos", o.centavos).put("cuenta", o.cuenta).put("nota", o.nota)
        }))
}

internal fun Categoria.aJson(): JSONObject = JSONObject()
    .put("id", id).put("nombre", nombre).put("tipo", if (ingreso) "ingreso" else "egreso").put("icono", icono)
    .put("grupo", grupo).put("revisar", revisar)

internal fun Grupo.aJson(): JSONObject = JSONObject()
    .put("id", id).put("nombre", nombre).put("tipo", "grupo").put("icono", icono).put("grupo", "").put("revisar", revisar)

private fun textos(a: JSONArray) = (0 until a.length()).map(a::getString)
