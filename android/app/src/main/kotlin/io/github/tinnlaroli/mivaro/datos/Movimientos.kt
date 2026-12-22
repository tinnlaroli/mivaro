package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.diario.Movimiento
import io.github.tinnlaroli.mivaro.dominio.diario.Sync
import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero
import io.github.tinnlaroli.mivaro.dominio.dinero.PESOS
import java.time.LocalDate

class Movimientos(private val base: Base, private val catalogos: Catalogos) {
    private val q = base.movimientosQueries

    fun todos(): List<Movimiento> = q.visibles(::leer).executeAsList()

    fun saldo(moneda: String = PESOS) = Dinero(q.saldo(moneda).executeAsOne(), moneda)

    fun porSubir(): List<Movimiento> = q.porSubir(::leer).executeAsList()

    fun cuantosPorSubir(): Long = q.cuantosPorSubir().executeAsOne()

    fun hayParecido(centavos: Long, ingreso: Boolean, desde: LocalDate): Boolean =
        q.parecidos(centavos, ingreso.aLong(), desde.toString()).executeAsOne() > 0

    /** Crea o cambia. Se edita la misma fila para no romper su enlace con el aviso del que nació. */
    fun guardar(m: Movimiento): String {
        require(m.monto.centavos > 0) { "El monto debe ser mayor que cero" }
        val id = m.id.ifEmpty { nuevoId() }
        val concepto = m.concepto.trim().ifEmpty { "Sin concepto" }
        base.transaction {
            val categoria = catalogos.categoria(m.categoria, m.ingreso)
            val grupo = catalogos.grupo(m.grupo)
            if (q.estadoDe(id).executeAsOneOrNull() == null) {
                q.insertar(
                    id, m.fecha.toString(), concepto, m.ingreso.aLong(), categoria, grupo,
                    m.monto.moneda, m.monto.centavos, m.notas, Sync.SUBIR.ordinal.toLong(), 1,
                )
            } else {
                q.cambiar(m.fecha.toString(), concepto, m.ingreso.aLong(), categoria, grupo, m.monto.centavos, m.notas, id)
            }
        }
        return id
    }

    /** Deja de verse y de contar; se quita de verdad cuando la hoja confirma. */
    fun borrar(id: String) { q.porBorrar(id) }

    /**
     * Aplica la respuesta de la hoja sin pisar lo que se haya cambiado aquí mientras tanto.
     * Va fila por fila: borrar todo e insertarlo otra vez rompería los enlaces con los avisos.
     */
    fun aplicar(enviados: List<Movimiento>, r: RespuestaHoja) = base.transaction {
        for (e in enviados) {
            if (e.id in r.hechos) {
                if (e.sync == Sync.BORRAR) q.borrado(e.id, e.rev) else q.subido(e.id, e.rev)
            } else r.errores[e.id]?.let { q.conError(it, e.id) }
        }
        val aqui = q.estados().executeAsList().associate { it.id to it.sync }
        val vistos = HashSet<String>()
        for (m in r.movimientos) {
            vistos += m.id
            val sync = aqui[m.id]
            if (sync != null && sync != Sync.LISTO.ordinal.toLong()) continue
            val categoria = catalogos.categoria(m.categoria, m.ingreso, revisar = true)
            val grupo = catalogos.grupo(m.grupo, revisar = true)
            if (sync == null) {
                q.insertar(
                    m.id, m.fecha.toString(), m.concepto, m.ingreso.aLong(), categoria, grupo,
                    m.monto.moneda, m.monto.centavos, m.notas, Sync.LISTO.ordinal.toLong(), 0,
                )
            } else {
                q.bajar(m.fecha.toString(), m.concepto, m.ingreso.aLong(), categoria, grupo, m.monto.centavos, m.notas, m.id)
            }
        }
        // Lo que ya estaba copiado y no viene en la hoja, se borró allá.
        for ((id, sync) in aqui) if (sync == Sync.LISTO.ordinal.toLong() && id !in vistos) q.quitar(id)
    }

    private fun leer(
        id: String, fecha: String, concepto: String, ingreso: Long, categoria: String, grupo: String?, moneda: String,
        centavos: Long, notas: String, sync: Long, rev: Long, error: String,
    ) = Movimiento(
        id, LocalDate.parse(fecha), concepto, categoria, ingreso == 1L, Dinero(centavos, moneda), notas, grupo.orEmpty(),
        Sync.entries[sync.toInt()], rev, error,
    )
}
