package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.diario.Cuenta
import io.github.tinnlaroli.mivaro.dominio.diario.TipoCuenta
import io.github.tinnlaroli.mivaro.dominio.dinero.PESOS
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId

/** Dinero que entró o salió de una tarjeta sin ser ingreso ni egreso. [otra] es la del otro lado; vacío si no hay. */
class Pase(val fecha: String, val centavos: Long, val otra: String)

/** [cuando] es la última vez que cuadró, o null. [diferencia] es lo que se dejó por aclarar; negativo si falta dinero. */
class Cuadre(val cuando: LocalDate?, val diferencia: Long, val pases: List<Pase>)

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

    /**
     * Compara lo que hay de verdad con lo anotado y devuelve la diferencia. Si es cero, guarda el corte. Si no, no cambia
     * nada, salvo que se pida [dejar]: entonces la tarjeta queda con lo contado y la diferencia, señalada por aclarar.
     */
    fun cuadrar(id: String, contado: Long, dejar: Boolean): Long = base.transactionWithResult {
        require(q.existe(id).executeAsOne() > 0) { "Esa tarjeta ya no existe" }
        val antes = q.diferencias().executeAsList().firstOrNull { it.cuenta_id == id }?.centavos ?: 0
        val diferencia = contado - (q.saldoDe(id).executeAsOne() - antes)
        if (diferencia == 0L || dejar && diferencia != antes) {
            q.anotarSinDiferencia(id)
            q.borrarDiferencia(id)
        }
        if (diferencia == 0L) q.cortar(nuevoId(), id, System.currentTimeMillis(), contado)
        else if (dejar && diferencia != antes) {
            q.dejarDiferencia(if (diferencia > 0) anotarPase(null, id, diferencia, "asignar") else anotarPase(id, null, -diferencia, "asignar"))
        }
        diferencia
    }

    /** De cada cuenta, por id. */
    fun cuadres(): Map<String, Cuadre> {
        val cortes = q.cortes().executeAsList().associate { it.cuenta_id to it.momento }
        val diferencias = q.diferencias().executeAsList().associate { it.cuenta_id to it.centavos }
        val todas = todas()
        val nombres = todas.associate { it.id to it.nombre }
        return todas.associate { c ->
            c.id to Cuadre(
                cortes[c.id]?.let { Instant.ofEpochMilli(it).atZone(ZoneId.systemDefault()).toLocalDate() }, diferencias[c.id] ?: 0,
                q.ultimosPases(c.id).executeAsList().map {
                    if (it.a == c.id) Pase(it.fecha, it.llega, nombres[it.de].orEmpty()) else Pase(it.fecha, -it.sale, nombres[it.a].orEmpty())
                },
            )
        }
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
        q.anotarCortes(id)
        q.borrarCortes(id)
        q.soltarMovimientos(id)
        q.anotarRepartos(id)
        q.borrarRepartos(id)
        q.soltarSalidas(id)
        q.soltarLlegadas(id)
        base.inversionesQueries.soltarCuenta(id)
        // Lo apartado era dinero de esta cuenta.
        base.metasQueries.anotarAportesDeCuenta(id)
        base.metasQueries.borrarAportesDeCuenta(id)
        base.fijosQueries.soltarCuenta(id)
        q.borrar(id)
        base.respaldoQueries.anotarQuitado(id, "cuenta")
    }

    /** Id de la que tiene ese nombre en la hoja; null si aquí no existe. */
    internal fun conNombre(nombre: String): String? = q.conNombre(nombre.trim()).executeAsOneOrNull()

    /** El id, o null si está vacío o esa cuenta ya no existe. */
    internal fun valida(id: String): String? = id.ifEmpty { null }?.takeIf { q.existe(it).executeAsOne() > 0 }

    internal fun deApp(paquete: String): String? = q.deApp(paquete).executeAsOneOrNull()?.cuenta_id

    internal fun aprenderApp(paquete: String, nombre: String, cuenta: String) { q.aprenderApp(paquete, nombre, cuenta) }

    private fun anotarPase(de: String?, a: String?, centavos: Long, motivo: String): String {
        val id = nuevoId()
        q.pasar(id, LocalDate.now().toString(), de, a, PESOS, centavos, motivo)
        return id
    }
}
