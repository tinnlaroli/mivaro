package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.dinero.PESOS
import io.github.tinnlaroli.mivaro.dominio.plan.Aporte
import io.github.tinnlaroli.mivaro.dominio.plan.Meta
import java.time.LocalDate

/** Metas de ahorro. Apartar no mueve el dinero de su cuenta: solo dice para qué es, y baja lo que queda libre. */
class Metas(private val base: Base) {
    private val q = base.metasQueries

    fun todas(): List<Meta> {
        val aportes = q.aportes().executeAsList().groupBy({ it.meta_id }) { Aporte(it.id, it.cuenta_id, LocalDate.parse(it.fecha), it.centavos) }
        return q.todas().executeAsList().map {
            Meta(it.id, it.nombre, it.icono, it.color, it.objetivo ?: 0, it.limite?.let(LocalDate::parse), it.activa == 1L, aportes[it.id].orEmpty())
        }
    }

    /** Crea o cambia lo que la describe; el dinero va con [apartar]. */
    fun guardar(m: Meta): String = base.transactionWithResult {
        val nombre = m.nombre.trim()
        require(nombre.isNotEmpty()) { "Ponle un nombre a tu meta" }
        require(nombre.length <= 40) { "Usa un nombre más corto" }
        require(m.objetivo >= 0) { "El monto debe ser mayor que cero" }
        val objetivo = m.objetivo.takeIf { it > 0 }
        val limite = m.limite?.toString()
        if (m.id.isEmpty()) nuevoId().also { q.insertar(it, nombre, m.icono, m.color, PESOS, objetivo, limite) }
        else {
            require(q.existe(m.id).executeAsOne() > 0) { "Esa meta ya no existe" }
            q.cambiar(nombre, m.icono, m.color, objetivo, limite, m.id)
            m.id
        }
    }

    /** Con [centavos] negativo se saca. Solo se aparta lo que la cuenta tiene libre, para no prometer dos veces lo mismo. */
    fun apartar(meta: String, cuenta: String, centavos: Long): String = base.transactionWithResult {
        require(centavos != 0L) { "El monto debe ser mayor que cero" }
        require(q.estaActiva(meta).executeAsOneOrNull() == 1L) { "Esa meta ya no está en curso" }
        require(base.cuentasQueries.existe(cuenta).executeAsOne() > 0) { "Esa tarjeta ya no existe" }
        if (centavos > 0) require(centavos <= libre(cuenta)) { "Esa tarjeta no tiene tanto dinero libre" }
        else require(-centavos <= q.apartadoDe(meta, cuenta).executeAsOne()) { "Tu meta no tiene tanto en esa tarjeta" }
        nuevoId().also { q.aportar(it, meta, cuenta, PESOS, LocalDate.now().toString(), centavos) }
    }

    /** Lo que se puede gastar de una cuenta sin tocar las metas. Negativo si ya se gastó algo apartado. */
    fun libre(cuenta: String): Long = base.cuentasQueries.saldoDe(cuenta).executeAsOne() - q.apartadoEn(cuenta).executeAsOne()

    fun quitarAporte(id: String) = base.transaction {
        q.anotarAporte(id)
        q.borrarAporte(id)
    }

    /** Cumplida: guarda cuánto juntó y suelta el dinero para usarlo. */
    fun terminar(id: String, cumplida: Boolean) { q.activar((!cumplida).aLong(), id) }

    /** El dinero sigue en su cuenta. */
    fun quitar(id: String) = base.transaction {
        q.anotarAportesDe(id)
        q.borrarAportesDe(id)
        q.borrar(id)
        base.respaldoQueries.anotarQuitado(id, "meta")
    }
}
