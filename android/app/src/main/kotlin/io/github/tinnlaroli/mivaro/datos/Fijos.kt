package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.diario.Movimiento
import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero
import io.github.tinnlaroli.mivaro.dominio.dinero.PESOS
import io.github.tinnlaroli.mivaro.dominio.plan.Cada
import io.github.tinnlaroli.mivaro.dominio.plan.Fijo
import io.github.tinnlaroli.mivaro.dominio.plan.pendientes
import java.time.LocalDate

/** Pagos e ingresos que se repiten. Nada se registra solo: cada vez se confirma o se salta. */
class Fijos(private val base: Base, private val catalogos: Catalogos, private val cuentas: Cuentas, private val movimientos: Movimientos) {
    private val q = base.fijosQueries

    fun todos(hoy: LocalDate = LocalDate.now()): List<Fijo> {
        val veces = q.veces().executeAsList().groupBy({ it.fijo_id }) { LocalDate.parse(it.fecha) }
        return q.todos().executeAsList().map {
            val desde = LocalDate.parse(it.desde)
            val cada = Cada.valueOf(it.cada.uppercase())
            Fijo(
                it.id, it.concepto, it.ingreso == 1L, it.categoria, it.cuenta_id.orEmpty(), it.centavos, cada, desde, it.activo == 1L,
                if (it.activo == 1L) cada.pendientes(desde, veces[it.id].orEmpty().toSet(), hoy) else emptyList(),
            )
        }
    }

    fun guardar(f: Fijo): String = base.transactionWithResult {
        val concepto = f.concepto.trim()
        require(concepto.isNotEmpty()) { "Escribe de qué es" }
        require(f.centavos > 0) { "El monto debe ser mayor que cero" }
        val categoria = catalogos.categoria(f.categoria, f.ingreso)
        val cuenta = cuentas.valida(f.cuenta)
        val cada = f.cada.name.lowercase()
        if (f.id.isEmpty()) {
            nuevoId().also { q.insertar(it, concepto, f.ingreso.aLong(), categoria, cuenta, PESOS, f.centavos, cada, f.desde.toString(), f.activo.aLong()) }
        } else {
            require(q.existe(f.id).executeAsOne() > 0) { "Ese pago ya no existe" }
            q.cambiar(concepto, f.ingreso.aLong(), categoria, cuenta, f.centavos, cada, f.desde.toString(), f.activo.aLong(), f.id)
            f.id
        }
    }

    /**
     * Anota el movimiento de esa [fecha]; [m] si se corrigió algo antes. Devuelve su id, o null si ya estaba hecho: pudo
     * tocarse a la vez en la notificación y en la app.
     */
    fun registrar(id: String, fecha: LocalDate, m: Movimiento? = null, hoy: LocalDate = LocalDate.now()): String? = base.transactionWithResult {
        val f = requireNotNull(q.uno(id).executeAsOneOrNull()) { "Ese pago ya no existe" }
        if (q.estaHecha(id, fecha.toString()).executeAsOne() > 0) return@transactionWithResult null
        marcar(id, fecha)
        movimientos.guardar(
            m ?: Movimiento(
                fecha = minOf(fecha, hoy), concepto = f.concepto, categoria = f.categoria, ingreso = f.ingreso == 1L,
                monto = Dinero(f.centavos, f.moneda), cuenta = f.cuenta_id.orEmpty(),
            ),
        )
    }

    fun saltar(id: String, fecha: LocalDate) = base.transaction { marcar(id, fecha) }

    /** Vuelve a quedar pendiente; [mov] es el movimiento que se había anotado, si lo hubo. */
    fun deshacer(id: String, fecha: LocalDate, mov: String) = base.transaction {
        q.desmarcar(id, fecha.toString())
        q.tocar(id)
        if (mov.isNotEmpty()) movimientos.borrar(mov)
    }

    /** Lo que ya se registró se conserva. */
    fun quitar(id: String) = base.transaction {
        q.olvidarVeces(id)
        q.borrar(id)
        base.respaldoQueries.anotarQuitado(id, "fijo")
    }

    private fun marcar(id: String, fecha: LocalDate) {
        q.marcar(id, fecha.toString())
        q.tocar(id)
    }
}
