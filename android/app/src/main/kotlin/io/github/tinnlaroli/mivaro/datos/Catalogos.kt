package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.diario.CatalogoInicial
import io.github.tinnlaroli.mivaro.dominio.diario.sinEmoji
import io.github.tinnlaroli.mivaro.dominio.dinero.PESOS
import org.json.JSONObject
import java.util.UUID

/** [revisar]: la creó la sincronización porque en la hoja apareció un nombre que no se conocía. */
data class Categoria(
    val id: String = "", val nombre: String, val ingreso: Boolean, val grupo: String = "", val icono: String = "", val revisar: Boolean = false,
)
data class Grupo(val id: String = "", val nombre: String, val icono: String = "", val revisar: Boolean = false)

/** Una categoría o un grupo que baja de la hoja. [ingreso] es null en los grupos. */
internal class Rubro(e: Extra, d: JSONObject, val ingreso: Boolean?) {
    val id = e.id
    val nombre = sinEmoji(d.getString("nombre").trim()).also { require(it.isNotEmpty()) }
    val icono: String = d.optString("icono")
    val orden = d.optLong("orden")
    val grupo: String = d.optString("grupo")
}

class Catalogos(private val base: Base) {
    private val q = base.catalogosQueries

    fun categorias(): List<Categoria> =
        q.categoriasActivas { id, nombre, ingreso, icono, grupo, revisar -> Categoria(id, nombre, ingreso == 1L, grupo.orEmpty(), icono, revisar == 1L) }.executeAsList()

    fun grupos(): List<Grupo> = q.gruposActivos { id, nombre, icono, revisar -> Grupo(id, nombre, icono, revisar == 1L) }.executeAsList()

    /** Cómo se llama hoy cada categoría de inicio, para proponerla aunque se haya renombrado. */
    fun sugeridas(): Map<String, String> = q.sugeridas { nombre, categoria -> nombre to categoria }.executeAsList().toMap()

    /** Pone las categorías de un tipo, o los grupos, en el orden de [ids]. */
    fun ordenar(ids: List<String>, grupos: Boolean) = base.transaction {
        ids.forEachIndexed { i, id -> if (grupos) q.acomodarGrupo(i.toLong(), id) else q.acomodarCategoria(i.toLong(), id) }
    }

    /** Crea o cambia. El tipo no cambia: un ingreso no puede volverse egreso con sus movimientos adentro. */
    fun guardarCategoria(c: Categoria): String = base.transactionWithResult {
        val nombre = nombreValido(c.nombre)
        val antes = if (c.id.isEmpty()) null else requireNotNull(q.unaCategoria(c.id).executeAsOneOrNull()) { "Esa categoría ya no existe" }
        val ingreso = antes?.ingreso ?: c.ingreso.aLong()
        require(q.categoriaParecida(ingreso, nombre, c.id).executeAsOneOrNull() == null) { "Ya tienes una categoría con ese nombre" }
        val grupo = if (ingreso == 1L) null else grupo(c.grupo)
        soltarNombre(tipoDe(ingreso), nombre, c.id)
        if (antes == null) {
            return@transactionWithResult nuevoId().also {
                q.crearCategoria(it, nombre, ingreso, grupo, q.ultimoOrdenCategoria(ingreso).executeAsOne(), 0, c.icono)
            }
        }
        q.cambiarCategoria(nombre, c.icono, grupo, c.id)
        if (antes.nombre != nombre) {
            q.recordarNombre(tipoDe(ingreso), antes.nombre, c.id)
            q.tocarPorCategoria(c.id)
            // El límite se llama como su categoría.
            for (l in quitarLimites(c.id)) ponerLimite(nombre, l.centavos, l.moneda)
        }
        c.id
    }

    fun guardarGrupo(g: Grupo): String = base.transactionWithResult {
        val nombre = nombreValido(g.nombre)
        require(q.grupoParecido(nombre, g.id).executeAsOneOrNull() == null) { "Ya tienes un grupo con ese nombre" }
        soltarNombre(GRUPO, nombre, g.id)
        if (g.id.isEmpty()) {
            return@transactionWithResult nuevoId().also { q.crearGrupo(it, nombre, q.ultimoOrdenGrupo().executeAsOne(), 0, g.icono) }
        }
        val antes = requireNotNull(q.nombreGrupo(g.id).executeAsOneOrNull()) { "Ese grupo ya no existe" }
        q.cambiarGrupo(nombre, g.icono, g.id)
        if (antes != nombre) {
            q.recordarNombre(GRUPO, antes, g.id)
            q.tocarPorGrupo(g.id)
        }
        g.id
    }

    /** Sus movimientos pasan a [destino], que solo puede ir vacío si no tiene ninguno. */
    fun borrarCategoria(id: String, destino: String = "") = base.transaction {
        val c = requireNotNull(q.unaCategoria(id).executeAsOneOrNull()) { "Esa categoría ya no existe" }
        val a = if (destino.isEmpty()) {
            require(q.movimientosDeCategoria(id).executeAsOne() == 0L) { "Elige a qué categoría pasan sus movimientos" }
            requireNotNull(otra(c.ingreso, id)) { "Necesitas al menos una categoría de ${if (c.ingreso == 1L) "ingreso" else "egreso"}" }
        } else {
            require(destino != id && q.unaCategoria(destino).executeAsOneOrNull()?.ingreso == c.ingreso) { "Elige otra categoría" }
            destino
        }
        q.moverMovimientos(a, id)
        base.fijosQueries.moverCategoria(a, id)
        q.juntarAvisos(a, id)
        if (destino.isNotEmpty()) {
            q.juntarReglas(a, id)
            q.juntarPistas(a, id)
        }
        quitarLimites(id)
        q.olvidarNombresDe(id)
        q.borrarCategoria(id)
        base.respaldoQueries.anotarQuitado(id, "categoria")
    }

    /** Con [destino] vacío, lo que tenía queda sin grupo. */
    fun borrarGrupo(id: String, destino: String = "") = base.transaction {
        requireNotNull(q.nombreGrupo(id).executeAsOneOrNull()) { "Ese grupo ya no existe" }
        val a = destino.ifEmpty { null }
        require(a == null || (a != id && q.nombreGrupo(a).executeAsOneOrNull() != null)) { "Elige otro grupo" }
        q.moverMovimientosDeGrupo(a, id)
        q.moverCategoriasDeGrupo(a, id)
        q.juntarAvisosDeGrupo(a, id)
        q.juntarReglasDeGrupo(a, id)
        q.olvidarNombresDe(id)
        q.borrarGrupo(id)
        base.respaldoQueries.anotarQuitado(id, "grupo")
    }

    /**
     * [nombre] va a ser de otra. Si en la hoja todavía es el nombre anterior de alguna, los movimientos de esa se suben
     * uno por uno: ya no se podría saber de cuál son por su nombre.
     */
    private fun soltarNombre(tipo: String, nombre: String, id: String) {
        val suya = q.deAntes(tipo, nombre).executeAsOneOrNull() ?: return
        if (suya != id) if (tipo == GRUPO) q.resubirPorGrupo(suya) else q.resubirPorCategoria(suya)
        q.olvidarNombre(tipo, nombre)
    }

    /**
     * Traduce los nombres de la hoja mientras no se entera de que algo se renombró. Quien baja los movimientos vuelve a subir
     * los que sigan con el nombre anterior cuando la hoja ya tiene el nuevo: su script es viejo y no los cambió.
     */
    internal inner class Nombres(private val hojaSinCatalogo: Boolean) {
        private val antes = q.nombresDeAntes().executeAsList().associateBy { it.tipo to it.nombre }
        private val vistos = HashSet<Pair<String, String>>()

        /** Si el último movimiento que se tradujo hay que volver a subirlo. */
        var resubir = false
            private set

        fun empezar() { resubir = false }

        fun categoria(escrito: String, ingreso: Boolean): String {
            val nombre = sinEmoji(escrito)
            return q.idCategoria(ingreso.aLong(), nombre).executeAsOneOrNull()
                ?: deAntes(tipoDe(ingreso.aLong()), nombre) ?: categoria(escrito, ingreso, revisar = true)
        }

        fun grupo(escrito: String): String? {
            val nombre = sinEmoji(escrito)
            return q.idGrupo(nombre).executeAsOneOrNull() ?: deAntes(GRUPO, nombre) ?: grupo(escrito, revisar = true)
        }

        private fun deAntes(tipo: String, nombre: String): String? {
            val a = antes[tipo to nombre] ?: return null
            vistos += tipo to nombre
            if (a.sync == 0L || hojaSinCatalogo) resubir = true
            return a.id
        }

        /** La hoja ya tiene el nombre nuevo y nada usa el anterior. */
        fun terminar() {
            for ((clave, a) in antes) if (a.sync == 0L && clave !in vistos) q.olvidarNombre(a.tipo, a.nombre)
        }
    }

    private fun nombreValido(escrito: String): String = sinEmoji(escrito.trim()).also {
        require(it.any(Char::isLetterOrDigit)) { "Escribe un nombre" }
        require(it.length <= 40) { "Usa un nombre más corto" }
    }

    private fun otra(ingreso: Long, id: String): String? =
        q.otraCategoria(ingreso, id, if (ingreso == 1L) CatalogoInicial.OTRO_INGRESO else CatalogoInicial.PERSONAL).executeAsOneOrNull()

    /** Quita los límites de una categoría, también en la hoja, y dice cuáles eran. */
    private fun quitarLimites(id: String) = q.limitesDe(id).executeAsList().also { l ->
        q.borrarLimitesDe(id)
        for (x in l) base.respaldoQueries.anotarQuitado(x.id, "limite")
    }

    /** Id de la categoría que hoy hace el papel de una de inicio, y su grupo. */
    internal fun paraAviso(inicial: String, ingreso: Boolean): Pair<String, String?> {
        val i = ingreso.aLong()
        val id = q.dePista(inicial, i).executeAsOneOrNull() ?: otra(i, "") ?: categoria(inicial, ingreso)
        return id to q.unaCategoria(id).executeAsOne().grupo_id
    }

    internal fun puedeSer(id: String, ingreso: Boolean) = q.unaCategoria(id).executeAsOneOrNull().let { it == null || it.ingreso == ingreso.aLong() }

    /**
     * Aplica las de la hoja. Dos con el mismo nombre son la misma: queda la que llegó primero a la hoja y la otra se junta
     * con ella, igual en todos los teléfonos. Devuelve si eso dejó algo por subir.
     */
    internal fun bajar(l: List<Rubro>, aqui: Set<String>): Boolean {
        var juntadas = false
        fun juntar(de: Rubro, viejo: String, a: String) {
            if (de.ingreso == null) {
                q.juntarMovimientosDeGrupo(a, viejo)
                q.juntarCategoriasDeGrupo(a, viejo)
                q.juntarAvisosDeGrupo(a, viejo)
                q.juntarReglasDeGrupo(a, viejo)
                q.juntarNombres(a, viejo)
                q.borrarGrupo(viejo)
            } else {
                q.juntarMovimientos(a, viejo)
                q.juntarFijos(a, viejo)
                q.juntarLimites(a, viejo)
                q.borrarLimitesDe(viejo)
                q.juntarAvisos(a, viejo)
                q.juntarReglas(a, viejo)
                q.juntarPistas(a, viejo)
                q.juntarNombres(a, viejo)
                q.borrarCategoria(viejo)
            }
        }
        fun quitar(r: Rubro, id: String) {
            base.respaldoQueries.anotarQuitado(id, if (r.ingreso == null) "grupo" else "categoria")
            juntadas = true
        }
        // Se renombró en otro teléfono: sus movimientos pueden venir todavía con el nombre anterior.
        val nuevos = l.mapTo(HashSet()) { it.ingreso to it.nombre }
        for (r in l) if (r.id in aqui) {
            val antes = if (r.ingreso == null) q.nombreGrupo(r.id).executeAsOneOrNull() else q.unaCategoria(r.id).executeAsOneOrNull()?.nombre
            if (antes != null && antes != r.nombre && (r.ingreso to antes) !in nuevos) q.recordarNombre(r.ingreso?.let { tipoDe(it.aLong()) } ?: GRUPO, antes, r.id)
        }
        // Libera los nombres mientras se acomodan: dos pudieron intercambiarlo.
        for (r in l) if (r.id in aqui) if (r.ingreso == null) q.renombrarGrupo(r.id, r.id) else q.renombrarCategoria(r.id, r.id)
        val puestas = HashMap<Pair<Boolean?, String>, String>()
        for (r in l) {
            val primera = puestas[r.ingreso to r.nombre]
            if (primera != null) {
                if (r.id in aqui) juntar(r, r.id, primera)
                quitar(r, r.id)
                continue
            }
            val otra = if (r.ingreso == null) q.idGrupo(r.nombre).executeAsOneOrNull()
            else q.idCategoria(r.ingreso.aLong(), r.nombre).executeAsOneOrNull()
            if (r.id !in aqui) if (r.ingreso == null) q.bajarGrupoNuevo(r.id) else q.bajarCategoriaNueva(r.id, r.ingreso.aLong())
            if (otra != null) {
                juntar(r, otra, r.id)
                quitar(r, otra)
            }
            if (r.ingreso == null) q.bajarGrupo(r.nombre, r.icono, r.orden, r.id)
            else q.bajarCategoria(r.nombre, r.icono, r.orden, r.grupo, r.id)
            puestas[r.ingreso to r.nombre] = r.id
        }
        return juntadas
    }

    /** Se quitaron en otro teléfono y los movimientos ya bajaron. Si algo de aquí todavía las usa, se conservan y se vuelven a subir. */
    internal fun quitarLasDeLaHoja(l: List<Extra>) {
        for (e in l) if (e.tipo == "categoria") {
            val c = q.unaCategoria(e.id).executeAsOneOrNull() ?: continue
            val a = otra(c.ingreso, e.id)
            if (a == null || q.movimientosDeCategoria(e.id).executeAsOne() > 0) base.respaldoQueries.resubirCategoria(e.id)
            else {
                q.juntarMovimientos(a, e.id)
                q.juntarFijos(a, e.id)
                q.juntarAvisos(a, e.id)
                q.borrarLimitesDe(e.id)
                q.olvidarNombresDe(e.id)
                q.borrarCategoria(e.id)
            }
        } else if (q.movimientosDeGrupo(e.id).executeAsOne() > 0) base.respaldoQueries.resubirGrupo(e.id)
        else {
            q.juntarMovimientosDeGrupo(null, e.id)
            q.juntarCategoriasDeGrupo(null, e.id)
            q.olvidarNombresDe(e.id)
            q.borrarGrupo(e.id)
        }
    }

    /** Lo más que se quiere gastar al mes en cada categoría, en centavos. */
    fun limites(moneda: String = PESOS): Map<String, Long> =
        q.limites(moneda) { nombre, centavos -> nombre to centavos }.executeAsList().toMap()

    /** Con 0 se quita el límite. */
    fun ponerLimite(categoria: String, centavos: Long, moneda: String = PESOS) = base.transaction {
        val id = categoria(categoria, ingreso = false)
        val limite = idLimite(sinEmoji(categoria), moneda)
        if (centavos > 0) {
            q.ponerLimite(limite, id, moneda, centavos, 1, System.currentTimeMillis())
            base.respaldoQueries.olvidarQuitado(limite)
        } else {
            q.quitarLimite(id, moneda)
            base.respaldoQueries.anotarQuitado(limite, "limite")
        }
    }

    /** Un límite que vino de la hoja. */
    internal fun bajarLimite(categoria: String, centavos: Long, moneda: String) =
        q.ponerLimite(idLimite(sinEmoji(categoria), moneda), categoria(categoria, ingreso = false, revisar = true), moneda, centavos, 0, 0)

    /** Igual en todos los teléfonos, para que no haya dos límites de lo mismo. */
    private fun idLimite(categoria: String, moneda: String) = "limite:$moneda:$categoria"

    /** Id de la categoría. Si no existe se crea; [revisar] la marca cuando el nombre viene de la hoja. */
    internal fun categoria(escrito: String, ingreso: Boolean, revisar: Boolean = false): String {
        val nombre = sinEmoji(escrito)
        val i = ingreso.aLong()
        return q.idCategoria(i, nombre).executeAsOneOrNull()
            ?: nuevoId().also { soltarNombre(tipoDe(i), nombre, it); q.crearCategoria(it, nombre, i, null, AL_FINAL, revisar.aLong(), CatalogoInicial.iconoPara(nombre)) }
    }

    internal fun grupo(escrito: String, revisar: Boolean = false): String? {
        val nombre = sinEmoji(escrito)
        if (nombre.isEmpty()) return null
        return q.idGrupo(nombre).executeAsOneOrNull()
            ?: nuevoId().also { soltarNombre(GRUPO, nombre, it); q.crearGrupo(it, nombre, AL_FINAL, revisar.aLong(), CatalogoInicial.iconoPara(nombre)) }
    }

    private companion object {
        const val AL_FINAL = 1000L
        const val GRUPO = "grupo"
        fun tipoDe(ingreso: Long) = if (ingreso == 1L) "ingreso" else "egreso"
    }
}

internal fun nuevoId() = UUID.randomUUID().toString()
internal fun Boolean.aLong() = if (this) 1L else 0L
