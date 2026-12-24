package io.github.tinnlaroli.mivaro.datos

import app.cash.sqldelight.db.AfterVersion
import app.cash.sqldelight.db.QueryResult
import app.cash.sqldelight.db.SqlDriver
import app.cash.sqldelight.db.SqlSchema
import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.diario.CatalogoInicial
import io.github.tinnlaroli.mivaro.dominio.diario.sinEmoji

/** Crea la base o la trae desde una versión anterior. Android lo corre dentro de una sola transacción. */
object Esquema : SqlSchema<QueryResult.Value<Unit>> {
    override val version = 4L

    override fun create(driver: SqlDriver): QueryResult.Value<Unit> {
        Base.Schema.create(driver)
        sembrar(driver)
        return QueryResult.Unit
    }

    override fun migrate(
        driver: SqlDriver, oldVersion: Long, newVersion: Long, vararg callbacks: AfterVersion,
    ): QueryResult.Value<Unit> {
        if (oldVersion < 2) {
            val (preparar, copiar) = leer("/migracion-1-a-2.sql").substringAfter("-- PREPARAR\n").split("-- COPIAR\n")
            correr(driver, preparar)
            Base.Schema.create(driver)
            correr(driver, copiar)
        }
        if (oldVersion < 3) {
            quitarEmojis(driver)
            sembrar(driver)
        }
        if (oldVersion < 4) correr(driver, leer("/migracion-3-a-4.sql"))
        return QueryResult.Unit
    }

    private fun leer(archivo: String) =
        checkNotNull(Esquema::class.java.getResourceAsStream(archivo)) { "Falta $archivo" }
            .bufferedReader().use { it.readText() }.replace("\r\n", "\n")

    /** Los comentarios van en su propia línea y ningún texto lleva punto y coma. */
    private fun correr(driver: SqlDriver, sql: String) =
        sql.lineSequence().filterNot { it.trimStart().startsWith("--") }.joinToString("\n").split(';')
            .filter { it.isNotBlank() }.forEach { driver.execute(null, it.trim(), 0) }

    /** Hasta la versión 2 el emoji era parte del nombre. Si ya existe el nombre limpio, se juntan en uno. */
    private fun quitarEmojis(driver: SqlDriver) {
        val q = Base(driver).catalogosQueries
        for (c in q.nombresCategorias().executeAsList()) {
            val limpio = sinEmoji(c.nombre)
            if (limpio == c.nombre) continue
            val otra = q.idCategoria(c.ingreso, limpio).executeAsOneOrNull()
            if (otra == null) q.renombrarCategoria(limpio, c.id)
            else juntar(driver, "categoria", c.id, otra, listOf("mov", "fijo", "limite", "aviso", "regla"))
        }
        for (g in q.nombresGrupos().executeAsList()) {
            val limpio = sinEmoji(g.nombre)
            if (limpio == g.nombre) continue
            val otro = q.idGrupo(limpio).executeAsOneOrNull()
            if (otro == null) q.renombrarGrupo(limpio, g.id)
            else juntar(driver, "grupo", g.id, otro, listOf("categoria", "mov", "aviso", "regla"))
        }
    }

    private fun juntar(driver: SqlDriver, catalogo: String, viejo: String, nuevo: String, usos: List<String>) {
        // IGNORE: si las dos categorías tenían límite en la misma moneda, queda el de la que permanece.
        for (t in usos) driver.execute(null, "UPDATE OR IGNORE $t SET ${catalogo}_id = ? WHERE ${catalogo}_id = ?", 2) {
            bindString(0, nuevo)
            bindString(1, viejo)
        }
        if ("limite" in usos) driver.execute(null, "DELETE FROM limite WHERE categoria_id = ?", 1) { bindString(0, viejo) }
        driver.execute(null, "DELETE FROM $catalogo WHERE id = ?", 1) { bindString(0, viejo) }
    }

    /** Agrega las categorías y grupos de inicio que falten y los pone primero. */
    private fun sembrar(driver: SqlDriver) {
        val q = Base(driver).catalogosQueries
        q.categoriasAlFinal()
        q.gruposAlFinal()
        val grupos = CatalogoInicial.grupos.withIndex().associate { (i, nombre) ->
            val id = q.idGrupo(nombre).executeAsOneOrNull() ?: "g:$nombre".also { q.crearGrupo(it, nombre, 0, 0, "") }
            q.ordenarGrupo(i.toLong(), CatalogoInicial.iconosGrupo.getValue(nombre), id)
            nombre to id
        }
        for ((ingreso, nombres) in listOf(1L to CatalogoInicial.ingresos, 0L to CatalogoInicial.egresos)) {
            nombres.forEachIndexed { i, nombre ->
                val id = q.idCategoria(ingreso, nombre).executeAsOneOrNull()
                    ?: "c$ingreso:$nombre".also { q.crearCategoria(it, nombre, ingreso, null, 0, 0, "") }
                q.ordenarCategoria(i.toLong(), CatalogoInicial.iconos.getValue(nombre), grupos[CatalogoInicial.grupoPara(nombre)], id)
            }
        }
    }
}
