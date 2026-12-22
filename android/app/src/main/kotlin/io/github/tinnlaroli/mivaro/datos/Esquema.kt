package io.github.tinnlaroli.mivaro.datos

import app.cash.sqldelight.db.AfterVersion
import app.cash.sqldelight.db.QueryResult
import app.cash.sqldelight.db.SqlDriver
import app.cash.sqldelight.db.SqlSchema
import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.diario.CatalogoInicial

/** Crea la base o la trae desde una versión anterior. Android lo corre dentro de una sola transacción. */
object Esquema : SqlSchema<QueryResult.Value<Unit>> {
    override val version = 2L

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
            sembrar(driver)
        }
        return QueryResult.Unit
    }

    private fun leer(archivo: String) =
        checkNotNull(Esquema::class.java.getResourceAsStream(archivo)) { "Falta $archivo" }
            .bufferedReader().use { it.readText() }.replace("\r\n", "\n")

    /** Los comentarios van en su propia línea y ningún texto lleva punto y coma. */
    private fun correr(driver: SqlDriver, sql: String) =
        sql.lineSequence().filterNot { it.trimStart().startsWith("--") }.joinToString("\n").split(';')
            .filter { it.isNotBlank() }.forEach { driver.execute(null, it.trim(), 0) }

    /** Agrega las categorías y grupos de inicio que falten y los pone primero. */
    private fun sembrar(driver: SqlDriver) {
        val q = Base(driver).catalogosQueries
        q.categoriasAlFinal()
        q.gruposAlFinal()
        val grupos = CatalogoInicial.grupos.withIndex().associate { (i, nombre) ->
            val id = q.idGrupo(nombre).executeAsOneOrNull() ?: "g:$nombre".also { q.crearGrupo(it, nombre, 0, 0) }
            q.ordenarGrupo(i.toLong(), id)
            nombre to id
        }
        for ((ingreso, nombres) in listOf(1L to CatalogoInicial.ingresos, 0L to CatalogoInicial.egresos)) {
            nombres.forEachIndexed { i, nombre ->
                val id = q.idCategoria(ingreso, nombre).executeAsOneOrNull()
                    ?: "c$ingreso:$nombre".also { q.crearCategoria(it, nombre, ingreso, null, 0, 0) }
                q.ordenarCategoria(i.toLong(), grupos[CatalogoInicial.grupoPara(nombre)], id)
            }
        }
    }
}
