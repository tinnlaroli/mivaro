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
    val inversiones = Inversiones(base, cuentas)
    val metas = Metas(base)
    val fijos = Fijos(base, catalogos, cuentas, movimientos)
    val copia = Copia(driver)
    val avisos = Avisos(base, movimientos, catalogos, cuentas)

    fun cuantosPorSubir(): Long = movimientos.cuantosPorSubir() + respaldo.cuantosPorSubir()

    /** Primero las tarjetas, para que cada movimiento encuentre la suya. */
    fun aplicar(cambios: List<Movimiento>, extras: List<Extra>, r: RespuestaHoja): Recuperado = base.transactionWithResult {
        respaldo.aplicar(extras, r.hechos, r.extras).also {
            movimientos.aplicar(cambios, r)
            catalogos.quitarLasDeLaHoja(it.porQuitar)
        }
    }

    /**
     * Sube lo pendiente en tandas, para que renombrar una categoría con muchos movimientos no agote el tiempo del script,
     * y baja la hoja. Devuelve el error que hay que mostrar, vacío si todo salió bien, o null si [detener] lo pidió.
     */
    fun sincronizar(hoja: HojaRemota, detener: () -> Boolean = { false }): String? {
        // Primero se baja la hoja para reconocer lo que vino de un archivo y no subirlo repetido.
        if (movimientos.faltaUnir()) {
            val r = hoja.enviar(emptyList(), emptyList())
            if (detener()) return null
            aplicar(emptyList(), emptyList(), r)
        }
        val mandados = HashSet<Pair<String, Long>>()
        var error = ""
        for (vuelta in 0 until MAXIMO) {
            val faltan = movimientos.porSubir().filter { (it.id to it.rev) !in mandados }
            val cambios = faltan.take(TANDA)
            val extras = respaldo.porSubir(catalogo = cambios.size == faltan.size).filter { (it.id to it.rev) !in mandados }
            if (vuelta > 0 && cambios.isEmpty() && extras.isEmpty()) break
            val r = hoja.enviar(cambios, extras)
            // Si ya hay otra en cola, esa vuelve a mandar lo mismo; el id evita duplicados en la hoja.
            if (detener()) return null
            val hecho = aplicar(cambios, extras, r)
            cambios.mapTo(mandados) { it.id to it.rev }
            extras.mapTo(mandados) { it.id to it.rev }
            error = error.ifEmpty { r.errores.values.firstOrNull() ?: hecho.error }
        }
        return error
    }

    companion object {
        private const val TANDA = 15
        private const val MAXIMO = 200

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
