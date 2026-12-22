package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.datos.sql.Base
import java.util.UUID

data class Categoria(val nombre: String, val ingreso: Boolean, val grupo: String)

class Catalogos(base: Base) {
    private val q = base.catalogosQueries

    fun categorias(): List<Categoria> =
        q.categoriasActivas { nombre, ingreso, grupo -> Categoria(nombre, ingreso == 1L, grupo.orEmpty()) }.executeAsList()

    fun grupos(): List<String> = q.gruposActivos().executeAsList()

    /** Id de la categoría. Si no existe se crea; [revisar] la marca cuando el nombre viene de la hoja. */
    internal fun categoria(nombre: String, ingreso: Boolean, revisar: Boolean = false): String {
        val i = ingreso.aLong()
        return q.idCategoria(i, nombre).executeAsOneOrNull()
            ?: nuevoId().also { q.crearCategoria(it, nombre, i, null, AL_FINAL, revisar.aLong()) }
    }

    internal fun grupo(nombre: String, revisar: Boolean = false): String? {
        if (nombre.isEmpty()) return null
        return q.idGrupo(nombre).executeAsOneOrNull()
            ?: nuevoId().also { q.crearGrupo(it, nombre, AL_FINAL, revisar.aLong()) }
    }

    private companion object {
        const val AL_FINAL = 1000L
    }
}

internal fun nuevoId() = UUID.randomUUID().toString()
internal fun Boolean.aLong() = if (this) 1L else 0L
