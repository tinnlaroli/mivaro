package io.github.tinnlaroli.mivaro.datos

import android.content.Context
import androidx.sqlite.db.SupportSQLiteDatabase
import app.cash.sqldelight.db.SqlDriver
import app.cash.sqldelight.driver.android.AndroidSqliteDriver
import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.diario.Movimiento

/** Base local y sus repositorios. Es la fuente de la app: la red nunca hace falta para leer ni para anotar. */
class Libro(driver: SqlDriver) {
    private val base = Base(driver)
    val catalogos = Catalogos(base)
    val cuentas = Cuentas(base)
    val movimientos = Movimientos(base, catalogos, cuentas)
    val respaldo = Respaldo(base, catalogos)
    val avisos = Avisos(base, movimientos, catalogos, cuentas)

    fun cuantosPorSubir(): Long = movimientos.cuantosPorSubir() + respaldo.cuantosPorSubir()

    /** Primero las tarjetas, para que cada movimiento encuentre la suya. */
    fun aplicar(cambios: List<Movimiento>, extras: List<Extra>, r: RespuestaHoja): Recuperado = base.transactionWithResult {
        respaldo.aplicar(extras, r.hechos, r.extras).also { movimientos.aplicar(cambios, r) }
    }

    companion object {
        @Volatile private var unico: Libro? = null

        /** Una sola conexión para la app, el servicio y las tareas. */
        fun de(ctx: Context): Libro =
            unico ?: synchronized(this) { unico ?: Libro(abrir(ctx.applicationContext)).also { unico = it } }

        private fun abrir(ctx: Context) = AndroidSqliteDriver(
            Esquema, ctx, "mivaro.db",
            callback = object : AndroidSqliteDriver.Callback(Esquema) {
                override fun onConfigure(db: SupportSQLiteDatabase) = db.setForeignKeyConstraintsEnabled(true)
            },
        )
    }
}
