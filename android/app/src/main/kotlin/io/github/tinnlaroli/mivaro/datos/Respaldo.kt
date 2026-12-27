package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.diario.TipoCuenta
import io.github.tinnlaroli.mivaro.dominio.dinero.PESOS
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoActivo
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoOperacion
import org.json.JSONObject
import java.time.LocalDate

/** Una fila de la pestaña App. [datos] es null si se quitó. [rev] solo importa al subir. */
class Extra(val id: String, val tipo: String, val datos: JSONObject?, val rev: Long = 0)

/** [porQuitar] son categorías y grupos que se quitaron en otro teléfono: se van cuando ya nada los use. */
/** [error] se le muestra a la persona. [falta] si quedó algo que conviene subir de una vez. */
class Recuperado(val error: String, val falta: Boolean, val porQuitar: List<Extra> = emptyList())

/**
 * Copia en la hoja de lo que no cabe en las pestañas de cada mes: tarjetas, pases, cortes, límites, categorías, grupos e
 * inversiones. Lo quitado se marca en vez de borrarse allá; así, si la pestaña se pierde, el teléfono la vuelve a llenar
 * en lugar de creer que todo se quitó.
 */
class Respaldo(private val base: Base, private val catalogos: Catalogos) {
    private val q = base.respaldoQueries

    /**
     * [catalogo] es falso mientras falten movimientos por mandar: si otro teléfono viera el nombre nuevo de una categoría
     * antes que sus movimientos, volvería a crear la anterior.
     */
    fun porSubir(catalogo: Boolean = true): List<Extra> = base.transactionWithResult {
        val rubros = if (!catalogo) emptyList() else q.gruposPorSubir().executeAsList().map {
            Extra(it.id, "grupo", JSONObject().put("nombre", it.nombre).put("icono", it.icono).put("orden", it.orden), it.rev)
        } + q.categoriasPorSubir().executeAsList().map {
            Extra(it.id, "categoria", JSONObject().put("nombre", it.nombre).put("ingreso", it.ingreso == 1L).put("icono", it.icono)
                .put("grupo", it.grupo_id.orEmpty()).put("orden", it.orden), it.rev)
        }
        rubros + q.cuentasPorSubir().executeAsList().map {
            Extra(it.id, "cuenta", JSONObject().put("nombre", it.nombre).put("tipo", it.tipo).put("moneda", it.moneda)
                .put("color", it.color).put("digitos", it.digitos).put("diseno", it.diseno).put("orden", it.orden), it.rev)
        } + q.pasesPorSubir().executeAsList().map {
            Extra(it.id, "pase", JSONObject().put("fecha", it.fecha).put("de", it.de.orEmpty()).put("a", it.a.orEmpty())
                .put("monedaSale", it.moneda_sale).put("sale", it.sale).put("monedaLlega", it.moneda_llega).put("llega", it.llega)
                .put("motivo", it.motivo).put("nota", it.nota), it.rev)
        } + q.cortesPorSubir().executeAsList().map {
            Extra(it.id, "corte", JSONObject().put("cuenta", it.cuenta_id).put("momento", it.momento).put("contado", it.contado)
                .put("esperado", it.esperado), it.rev)
        } + q.limitesPorSubir().executeAsList().map {
            Extra(it.id, "limite", JSONObject().put("categoria", it.categoria).put("moneda", it.moneda).put("centavos", it.centavos), it.rev)
        } + q.activosPorSubir().executeAsList().map {
            Extra(it.id, "activo", JSONObject().put("tipo", it.tipo).put("simbolo", it.simbolo).put("nombre", it.nombre).put("moneda", it.moneda)
                .put("fuente", it.fuente).put("fuenteId", it.fuente_id)
                .apply { if (it.valor != null) put("precio", it.valor).put("fechaPrecio", it.fecha) }, it.rev)
        } + q.operacionesPorSubir().executeAsList().map {
            Extra(it.id, "operacion", JSONObject().put("fecha", it.fecha).put("cuenta", it.cuenta_id.orEmpty()).put("activo", it.activo_id)
                .put("tipo", it.tipo).put("cantidad", it.cantidad).put("moneda", it.moneda).put("centavos", it.centavos).put("nota", it.nota), it.rev)
        } + q.quitados().executeAsList().filter { catalogo || !esCatalogo(it.tipo) }.map { Extra(it.id, it.tipo, null, rev = -1) }
    }

    fun cuantosPorSubir(): Long = q.cuantos().executeAsOne()

    /** Lo que está por subir desde aquí gana; en lo demás gana la hoja. [hoja] es null si su script no conoce las tarjetas. */
    internal fun aplicar(enviados: List<Extra>, hechos: Set<String>, hoja: List<Extra>?): Recuperado {
        if (hoja == null) return Recuperado(if (enviados.isEmpty()) "" else SCRIPT_VIEJO, false)
        for (e in enviados) if (e.id in hechos) when {
            e.datos == null -> q.olvidarQuitado(e.id)
            e.tipo == "cuenta" -> q.cuentaSubida(e.id, e.rev)
            e.tipo == "pase" -> q.paseSubido(e.id, e.rev)
            e.tipo == "corte" -> q.corteSubido(e.id, e.rev)
            e.tipo == "categoria" -> q.categoriaSubida(e.id, e.rev)
            e.tipo == "grupo" -> q.grupoSubido(e.id, e.rev)
            e.tipo == "limite" -> q.limiteSubido(e.id, e.rev)
            e.tipo == "activo" -> q.activoSubido(e.id, e.rev)
            e.tipo == "operacion" -> q.operacionSubida(e.id, e.rev)
        }
        val aqui = q.estados().executeAsList().associate { it.id to it.sync }
        val quitados = q.quitados().executeAsList().mapTo(HashSet()) { it.id }
        var malos = 0
        // Se entiende todo antes de tocar la base: una fila dañada no debe dejar nada a medias.
        fun <T> leer(tipo: String, como: (Extra, JSONObject) -> T): List<T> =
            hoja.filter { it.tipo == tipo && it.datos != null && it.id !in quitados && (aqui[it.id] ?: 0L) == 0L }
                .mapNotNull { e -> runCatching { como(e, e.datos!!) }.onFailure { malos++ }.getOrNull() }

        // Primero los grupos: cada categoría apunta al suyo.
        val juntados = catalogos.bajar(leer("grupo") { e, d -> Rubro(e, d, null) }, aqui.keys) or
            catalogos.bajar(leer("categoria") { e, d -> Rubro(e, d, d.getBoolean("ingreso")).also { require(catalogos.puedeSer(e.id, it.ingreso!!)) } }, aqui.keys)
        // Si la hoja ya trae tarjetas, la de inicio sobra mientras nadie la use.
        val suyas = hoja.filter { it.tipo == "cuenta" && it.datos != null }
        if (suyas.isNotEmpty() && suyas.none { it.id == Esquema.EFECTIVO } && base.cuentasQueries.usos(Esquema.EFECTIVO).executeAsOne() == 0L) {
            base.cuentasQueries.borrar(Esquema.EFECTIVO)
        }
        val renombradas = bajarCuentas(leer("cuenta", ::Tarjeta), aqui.keys)
        for (p in leer("pase", ::Traspaso)) {
            // Sin su tarjeta el saldo quedaría mal; se deja para cuando aparezca.
            if (listOfNotNull(p.de, p.a).any { base.cuentasQueries.existe(it).executeAsOne() == 0L }) malos++
            else if (p.id in aqui) q.bajarPase(p.fecha, p.de, p.a, p.moneda, p.centavos, p.motivo, p.nota, p.id)
            else q.bajarPaseNuevo(p.id, p.fecha, p.de, p.a, p.moneda, p.centavos, p.moneda, p.centavos, p.motivo, p.nota)
        }
        for (c in leer("corte", ::Corte)) {
            if (base.cuentasQueries.existe(c.cuenta).executeAsOne() == 0L) malos++
            else q.bajarCorte(c.id, c.cuenta, c.momento, c.contado, c.esperado)
        }
        for (l in leer("limite", ::Tope)) catalogos.bajarLimite(l.categoria, l.centavos, l.moneda)

        for (a in leer("activo", ::Inversion)) {
            if (a.id !in aqui) q.bajarActivoNuevo(a.id, a.tipo, PESOS)
            q.bajarActivo(a.simbolo, a.nombre, a.fuente, a.fuenteId, a.id)
            a.precio?.let { base.inversionesQueries.ponerPrecio(a.id, a.fechaPrecio, it, "manual") }
        }
        for (o in leer("operacion", ::Compra)) {
            // Sin su tarjeta o su inversión las cuentas quedarían mal.
            if (base.inversionesQueries.existeActivo(o.activo).executeAsOne() == 0L ||
                o.cuenta != null && base.cuentasQueries.existe(o.cuenta).executeAsOne() == 0L) malos++
            else q.bajarOperacion(o.id, o.fecha, o.cuenta, o.activo, o.tipo, o.cantidad, PESOS, o.centavos, o.nota)
        }

        val seQuitan = hoja.filter { it.datos == null && aqui[it.id] == 0L }
        for (e in seQuitan) when (e.tipo) {
            "pase" -> q.borrarPase(e.id)
            "corte" -> q.borrarCorte(e.id)
            "limite" -> q.borrarLimite(e.id)
            "operacion" -> base.inversionesQueries.borrarOperacion(e.id)
        }
        var usadas = false
        for (e in seQuitan) if (e.tipo == "activo") {
            // Aquí se le acaba de agregar algo: se conserva y se vuelve a subir.
            if (base.inversionesQueries.idsDe(e.id).executeAsList().isEmpty()) base.inversionesQueries.borrarActivo(e.id)
            else { q.resubirActivo(e.id); usadas = true }
        }
        for (e in seQuitan) if (e.tipo == "cuenta") {
            q.soltarMovimientos(e.id)
            q.borrarRepartos(e.id)
            q.soltarSalidas(e.id)
            q.soltarLlegadas(e.id)
            q.soltarOperaciones(e.id)
            base.cuentasQueries.borrarCortes(e.id)
            base.cuentasQueries.borrar(e.id)
        }

        val alla = hoja.mapTo(HashSet()) { it.id }
        val perdidos = aqui.filter { (id, sync) -> sync == 0L && id !in alla }.keys
        for (id in perdidos) {
            q.resubirCuenta(id)
            q.resubirPase(id)
            q.resubirCorte(id)
            q.resubirLimite(id)
            q.resubirCategoria(id)
            q.resubirGrupo(id)
            q.resubirActivo(id)
            q.resubirOperacion(id)
        }
        return Recuperado(
            if (malos > 0) "La pestaña App de tu hoja tiene $malos datos que no se entienden" else "",
            perdidos.isNotEmpty() || renombradas || juntados || usadas, seQuitan.filter { esCatalogo(it.tipo) },
        )
    }

    private fun bajarCuentas(l: List<Tarjeta>, aqui: Set<String>): Boolean {
        var renombradas = false
        fun renombrar(id: String, nombre: String) {
            q.renombrarCuenta(generateSequence(2) { it + 1 }.map { "$nombre ($it)" }.first { conNombre(it) == null }, id)
            base.cuentasQueries.resubirMovimientos(id)
            renombradas = true
        }
        for (c in l) if (c.id in aqui) q.apartarNombre(c.id)
        val puestas = HashSet<String>()
        for (c in l) {
            // Dos con el mismo nombre: se conservan ambas y cambia de nombre la que llegó después a la hoja.
            val otra = conNombre(c.nombre)?.takeIf { it != c.id }
            if (otra != null && otra !in puestas) renombrar(otra, c.nombre)
            val nombre = if (otra != null && otra in puestas) c.id else c.nombre
            if (c.id in aqui) q.bajarCuenta(nombre, c.tipo, c.color, c.digitos, c.diseno, c.id)
            else q.bajarCuentaNueva(c.id, nombre, c.tipo, PESOS, c.color, c.digitos, c.orden, c.diseno)
            if (nombre != c.nombre) renombrar(c.id, c.nombre)
            puestas += c.id
        }
        return renombradas
    }

    private fun conNombre(nombre: String) = base.cuentasQueries.conNombre(nombre).executeAsOneOrNull()

    private class Tarjeta(e: Extra, d: JSONObject) {
        val id = e.id
        val nombre = d.getString("nombre").trim().also { require(it.isNotEmpty()) }
        val tipo = TipoCuenta.valueOf(d.getString("tipo").uppercase()).name.lowercase()
        val color: String = d.getString("color")
        val digitos: String = d.getString("digitos").also { require(Regex("\\d{0,4}").matches(it)) }
        val orden = d.optLong("orden")
        val diseno: String = d.optString("diseno").ifEmpty { "monedas" }
        init { require(d.getString("moneda") == PESOS) }
    }

    /** Por ahora todas las cuentas son en pesos, así que sale y llega lo mismo. */
    private class Traspaso(e: Extra, d: JSONObject) {
        val id = e.id
        val fecha = LocalDate.parse(d.getString("fecha")).toString()
        val de = d.getString("de").ifEmpty { null }
        val a = d.getString("a").ifEmpty { null }
        val moneda: String = d.getString("monedaSale")
        val centavos = d.getLong("sale")
        val motivo: String = d.getString("motivo").also { require(it in MOTIVOS) }
        val nota: String = d.optString("nota")
        init { require(de != a && centavos > 0 && moneda == PESOS && d.getString("monedaLlega") == PESOS && d.getLong("llega") == centavos) }
    }

    private class Corte(e: Extra, d: JSONObject) {
        val id = e.id
        val cuenta: String = d.getString("cuenta")
        val momento = d.getLong("momento")
        val contado = d.getLong("contado")
        val esperado = d.getLong("esperado")
    }

    private class Tope(@Suppress("UNUSED_PARAMETER") e: Extra, d: JSONObject) {
        val categoria = d.getString("categoria").also { require(it.isNotBlank()) }
        val moneda: String = d.getString("moneda").also { require(it == PESOS) }
        val centavos = d.getLong("centavos").also { require(it > 0) }
    }

    private class Inversion(e: Extra, d: JSONObject) {
        val id = e.id
        val tipo = TipoActivo.valueOf(d.getString("tipo").uppercase()).name.lowercase()
        val simbolo = d.getString("simbolo").trim().also { require(it.isNotEmpty()) }
        val nombre = d.getString("nombre").trim().ifEmpty { simbolo }
        val fuente: String = d.optString("fuente").ifEmpty { "manual" }
        val fuenteId: String = d.optString("fuenteId")
        val precio = d.optDouble("precio").takeIf { it.isFinite() && it >= 0 }
        val fechaPrecio = if (precio == null) "" else LocalDate.parse(d.getString("fechaPrecio")).toString()
        init { require(d.getString("moneda") == PESOS) }
    }

    private class Compra(e: Extra, d: JSONObject) {
        val id = e.id
        val fecha = LocalDate.parse(d.getString("fecha")).toString()
        val cuenta = d.optString("cuenta").ifEmpty { null }
        val activo: String = d.getString("activo")
        private val clase = TipoOperacion.valueOf(d.getString("tipo").uppercase())
        val tipo = clase.name.lowercase()
        val cantidad = d.getLong("cantidad")
        val centavos = d.getLong("centavos")
        val nota: String = d.optString("nota")
        init { require(d.getString("moneda") == PESOS && centavos > 0 && cantidad >= 0 && (cantidad == 0L) == (clase == TipoOperacion.DIVIDENDO)) }
    }

    private companion object {
        fun esCatalogo(tipo: String) = tipo == "categoria" || tipo == "grupo"
        val MOTIVOS = setOf("retiro", "cambio", "entre", "asignar", "pago", "divisas")
        const val SCRIPT_VIEJO = "Tus tarjetas no se están respaldando: reemplaza el script de tu hoja por el actual y vuelve a implementarlo"
    }
}
