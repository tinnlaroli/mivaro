package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.diario.Movimiento
import io.github.tinnlaroli.mivaro.dominio.diario.Sync
import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero
import io.github.tinnlaroli.mivaro.dominio.dinero.PESOS
import java.time.LocalDate

class Movimientos(private val base: Base, private val catalogos: Catalogos, private val cuentas: Cuentas) {
    private val q = base.movimientosQueries

    fun todos(): List<Movimiento> = q.visibles(::leer).executeAsList()

    fun saldo(moneda: String = PESOS) = Dinero(q.saldo(moneda).executeAsOne(), moneda)

    fun porSubir(): List<Movimiento> = q.porSubir { id, fecha, concepto, ingreso, categoria, grupo, moneda, centavos, notas, sync, rev, error, cuenta, nombre ->
        leer(id, fecha, concepto, ingreso, categoria, grupo, moneda, centavos, notas, sync, rev, error, cuenta).copy(nombreCuenta = nombre)
    }.executeAsList()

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
            val cuenta = cuentas.valida(m.cuenta)
            if (q.estadoDe(id).executeAsOneOrNull() == null) {
                q.insertar(
                    id, m.fecha.toString(), concepto, m.ingreso.aLong(), categoria, grupo,
                    m.monto.moneda, m.monto.centavos, m.notas, Sync.SUBIR.ordinal.toLong(), 1, cuenta,
                )
            } else {
                q.cambiar(m.fecha.toString(), concepto, m.ingreso.aLong(), categoria, grupo, m.monto.centavos, m.notas, cuenta, id)
            }
        }
        return id
    }

    /** Deja de verse y de contar; se quita de verdad cuando la hoja confirma. */
    fun borrar(id: String) { q.porBorrar(id) }

    /** Del archivo, los que todavía no están aquí. */
    fun nuevos(archivo: List<Movimiento>): List<Movimiento> {
        val ids = q.estados().executeAsList().mapTo(HashSet()) { it.id }
        val dichos = huellas(todos()).toSet()
        return archivo.zip(huellas(archivo)).filter { (_, h) -> h !in ids && h !in dichos }.map { (m, h) -> m.copy(id = h) }
    }

    /**
     * Guarda lo de un archivo. Con la hoja conectada se sube como cualquier movimiento; sin ella conserva
     * su huella como id, para que [unir] lo reconozca si esa misma hoja se conecta después.
     */
    fun importar(archivo: List<Movimiento>, conectado: Boolean): Int = base.transactionWithResult {
        val l = nuevos(archivo)
        for (m in l) q.insertar(
            if (conectado) nuevoId() else m.id, m.fecha.toString(), m.concepto, m.ingreso.aLong(),
            catalogos.categoria(m.categoria, m.ingreso, revisar = true), catalogos.grupo(m.grupo, revisar = true),
            m.monto.moneda, m.monto.centavos, m.notas, (if (conectado) Sync.SUBIR else Sync.LISTO).ordinal.toLong(), 0, null,
        )
        l.size
    }

    /** Hay algo de un archivo que falta comparar con la hoja; mientras, no se debe subir nada. */
    fun faltaUnir(): Boolean = q.importados().executeAsList().isNotEmpty()

    /** Lo importado que ya está en la hoja toma su id; lo que no, se sube. */
    private fun unir(hoja: List<Movimiento>) {
        val importados = q.importados().executeAsList()
        if (importados.isEmpty()) return
        val ids = q.estados().executeAsList().mapTo(HashSet()) { it.id }
        val alla = huellas(hoja).zip(hoja.map { it.id }).toMap()
        for ((id, sync) in importados) {
            val suyo = alla[id]
            when {
                suyo != null && suyo !in ids -> q.cambiarId(suyo, id)
                suyo != null || sync == Sync.BORRAR.ordinal.toLong() -> q.olvidar(id)
                else -> nuevoId().let { q.cambiarId(it, id); q.pedirSubida(it) }
            }
        }
    }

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
        unir(r.movimientos)
        val aqui = q.estados().executeAsList().associateBy { it.id }
        val vistos = HashSet<String>()
        val nombres = catalogos.Nombres(hojaSinCatalogo = r.extras == null)
        for (m in r.movimientos) {
            vistos += m.id
            val sync = aqui[m.id]?.sync
            if (sync != null && sync != Sync.LISTO.ordinal.toLong()) continue
            nombres.empezar()
            val categoria = nombres.categoria(m.categoria, m.ingreso)
            val grupo = nombres.grupo(m.grupo)
            // Un nombre que no es de ninguna tarjeta no cambia nada: pudo ser un error al escribir en la hoja.
            val cuenta = if (m.nombreCuenta == "") null else m.nombreCuenta?.let(cuentas::conNombre) ?: aqui[m.id]?.cuenta_id
            if (sync == null) {
                q.insertar(
                    m.id, m.fecha.toString(), m.concepto, m.ingreso.aLong(), categoria, grupo,
                    m.monto.moneda, m.monto.centavos, m.notas, Sync.LISTO.ordinal.toLong(), 0, cuenta,
                )
            } else {
                q.bajar(m.fecha.toString(), m.concepto, m.ingreso.aLong(), categoria, grupo, m.monto.centavos, m.notas, cuenta, m.id)
            }
            if (nombres.resubir) q.pedirSubida(m.id)
        }
        nombres.terminar()
        // Lo que ya estaba copiado y no viene en la hoja, se borró allá.
        for ((id, x) in aqui) if (x.sync == Sync.LISTO.ordinal.toLong() && id !in vistos) q.quitar(id)
    }

    private fun leer(
        id: String, fecha: String, concepto: String, ingreso: Long, categoria: String, grupo: String?, moneda: String,
        centavos: Long, notas: String, sync: Long, rev: Long, error: String, cuenta: String?,
    ) = Movimiento(
        id, LocalDate.parse(fecha), concepto, categoria, ingreso == 1L, Dinero(centavos, moneda), notas, grupo.orEmpty(),
        Sync.entries[sync.toInt()], rev, error, cuenta.orEmpty(),
    )
}
