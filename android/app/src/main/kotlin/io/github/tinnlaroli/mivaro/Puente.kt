package io.github.tinnlaroli.mivaro

import android.content.Intent
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.MethodCall
import io.github.tinnlaroli.mivaro.datos.Ajustes
import io.github.tinnlaroli.mivaro.datos.Libro
import io.github.tinnlaroli.mivaro.dominio.aviso.Aviso
import io.github.tinnlaroli.mivaro.dominio.aviso.EstadoAviso
import io.github.tinnlaroli.mivaro.dominio.diario.Movimiento
import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero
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
        "apps" -> apps().toString()
        "elegirApps" -> {
            ajustes.apps = JSONArray(c.arguments as String).let { a -> (0 until a.length()).map(a::getString).toSet() }
            null
        }
        "nombre" -> { ajustes.nombre = (c.arguments as String).trim(); null }
        "conectar" -> { ajustes.conectar(c.arguments as String); subir() }
        "desconectar" -> { ajustes.desconectar(); null }
        "sincronizar" -> subir()
        "pedirAvisar" -> { actividad.runOnUiThread { actividad.pedirAvisar(ajustes) }; null }
        "pedirLeer" -> { actividad.runOnUiThread { actividad.pedirLeer() }; null }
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
        return JSONObject()
            .put("movimientos", JSONArray(libro.movimientos.todos().map { it.aJson() }))
            .put("saldo", libro.movimientos.saldo().centavos)
            .put("pendientes", avisos(EstadoAviso.PENDIENTE)).put("sinLeer", avisos(EstadoAviso.NO_ENTENDIDO))
            .put("porSubir", libro.movimientos.cuantosPorSubir())
            .put("conectado", ajustes.conectado).put("ultimaSync", ajustes.ultimaSync).put("error", ajustes.error)
            .put("nombre", ajustes.nombre).put("numApps", ajustes.apps.size)
            .put("permisoLeer", actividad.packageName in NotificationManagerCompat.getEnabledListenerPackages(actividad))
            .put("permisoAvisar", NotificationManagerCompat.from(actividad).areNotificationsEnabled())
            .put("ingresos", nombres(true)).put("egresos", nombres(false)).put("grupos", JSONArray(grupos.map { it.nombre }))
            .put("grupoDe", JSONObject(categorias.associate { it.nombre to it.grupo }))
            .put("iconos", JSONObject(categorias.associate { it.nombre to it.icono }))
            .put("iconosGrupo", JSONObject(grupos.associate { it.nombre to it.icono }))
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
    notas = j.optString("notas"), grupo = j.optString("grupo"),
)

internal fun Movimiento.aJson(): JSONObject = JSONObject()
    .put("id", id).put("fecha", fecha.toString()).put("concepto", concepto).put("categoria", categoria)
    .put("ingreso", if (ingreso) 1 else 0).put("centavos", monto.centavos).put("notas", notas).put("grupo", grupo)
    .put("sync", sync.ordinal).put("error", error)

internal fun Aviso.aJson(): JSONObject = JSONObject()
    .put("id", id).put("app", app).put("texto", texto).put("momento", momento).put("tipo", tipo.name)
    .put("centavos", monto.centavos).put("lugar", lugar).put("categoria", categoria).put("grupo", grupo)
    .put("dolares", if (enDolares) 1 else 0).put("aviso", duda)
