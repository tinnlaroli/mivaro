package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.diario.Cuenta
import io.github.tinnlaroli.mivaro.dominio.diario.TipoCuenta
import io.github.tinnlaroli.mivaro.dominio.dinero.PESOS
import java.time.LocalDate

/**
 * Tarjetas, ahorro y efectivo. Decir cuánto hay en una reparte el dinero que ya existe: crea un pase desde
 * "sin asignar", así que el total nunca cambia.
 */
class Cuentas(private val base: Base) {
    private val q = base.cuentasQueries

    fun todas(): List<Cuenta> = q.activas { id, nombre, tipo, color, digitos, diseno, centavos ->
        Cuenta(id, nombre, TipoCuenta.valueOf(tipo.uppercase()), color, digitos, centavos, diseno)
    }.executeAsList()

    /** Crea o cambia. [Cuenta.centavos] es lo que hay de verdad en este momento. */
    fun guardar(c: Cuenta): String = base.transactionWithResult {
        val nombre = c.nombre.trim()
        require(nombre.isNotEmpty()) { "Ponle un nombre a la tarjeta" }
        // Solo los últimos cuatro: el número completo nunca debe llegar a la base.
        require(Regex("\\d{0,4}").matches(c.digitos)) { "Escribe solo los últimos 4 números" }
        val otra = q.conNombre(nombre).executeAsOneOrNull()
        require(otra == null || otra == c.id) { "Ya tienes una tarjeta con ese nombre" }
        val id = c.id.ifEmpty { nuevoId() }
        val tipo = c.tipo.name.lowercase()
        if (c.id.isEmpty()) q.insertar(id, nombre, tipo, PESOS, c.color, c.digitos, c.diseno)
        else {
            if (q.nombreDe(id).executeAsOneOrNull() != nombre) q.resubirMovimientos(id)
            q.cambiar(nombre, tipo, c.color, c.digitos, c.diseno, id)
        }
        val falta = c.centavos - q.saldoDe(id).executeAsOne()
        if (falta > 0) anotarPase(null, id, falta, "asignar") else if (falta < 0) anotarPase(id, null, -falta, "asignar")
        id
    }

    /** Mueve dinero de una cuenta a otra; no es ingreso ni egreso. */
    fun pasar(de: String, a: String, centavos: Long) {
        require(centavos > 0) { "El monto debe ser mayor que cero" }
        require(de != a) { "Elige dos tarjetas distintas" }
        anotarPase(de, a, centavos, "entre")
    }

    fun ordenar(ids: List<String>) = base.transaction { ids.forEachIndexed { i, id -> q.ordenar(i.toLong(), id) } }

    /** Sus movimientos se conservan y su dinero queda sin asignar. */
    fun quitar(id: String) = base.transaction {
        q.soltarMovimientos(id)
        q.anotarRepartos(id)
        q.borrarRepartos(id)
        q.soltarSalidas(id)
        q.soltarLlegadas(id)
        base.inversionesQueries.soltarCuenta(id)
        q.borrar(id)
        base.respaldoQueries.anotarQuitado(id, "cuenta")
    }

    /** Id de la que tiene ese nombre en la hoja; null si aquí no existe. */
    internal fun conNombre(nombre: String): String? = q.conNombre(nombre.trim()).executeAsOneOrNull()

    /** El id, o null si está vacío o esa cuenta ya no existe. */
    internal fun valida(id: String): String? = id.ifEmpty { null }?.takeIf { q.existe(it).executeAsOne() > 0 }

    internal fun deApp(paquete: String): String? = q.deApp(paquete).executeAsOneOrNull()?.cuenta_id

    internal fun aprenderApp(paquete: String, nombre: String, cuenta: String) { q.aprenderApp(paquete, nombre, cuenta) }

    private fun anotarPase(de: String?, a: String?, centavos: Long, motivo: String) {
        q.pasar(nuevoId(), LocalDate.now().toString(), de, a, PESOS, centavos, motivo)
    }
}
