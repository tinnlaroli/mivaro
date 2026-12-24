package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.diario.CatalogoInicial
import io.github.tinnlaroli.mivaro.dominio.diario.sinEmoji
import io.github.tinnlaroli.mivaro.dominio.dinero.PESOS
import java.util.UUID

data class Categoria(val nombre: String, val ingreso: Boolean, val grupo: String, val icono: String)
data class Grupo(val nombre: String, val icono: String)

class Catalogos(private val base: Base) {
    private val q = base.catalogosQueries

    fun categorias(): List<Categoria> =
        q.categoriasActivas { nombre, ingreso, icono, grupo -> Categoria(nombre, ingreso == 1L, grupo.orEmpty(), icono) }.executeAsList()

    fun grupos(): List<Grupo> = q.gruposActivos(::Grupo).executeAsList()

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
            ?: nuevoId().also { q.crearCategoria(it, nombre, i, null, AL_FINAL, revisar.aLong(), CatalogoInicial.iconoPara(nombre)) }
    }

    internal fun grupo(escrito: String, revisar: Boolean = false): String? {
        val nombre = sinEmoji(escrito)
        if (nombre.isEmpty()) return null
        return q.idGrupo(nombre).executeAsOneOrNull()
            ?: nuevoId().also { q.crearGrupo(it, nombre, AL_FINAL, revisar.aLong(), CatalogoInicial.iconoPara(nombre)) }
    }

    private companion object {
        const val AL_FINAL = 1000L
    }
}

internal fun nuevoId() = UUID.randomUUID().toString()
internal fun Boolean.aLong() = if (this) 1L else 0L
