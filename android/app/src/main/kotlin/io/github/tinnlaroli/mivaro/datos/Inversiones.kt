package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.datos.precios.CoinGecko
import io.github.tinnlaroli.mivaro.datos.precios.FuentePrecio
import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.dinero.PESOS
import io.github.tinnlaroli.mivaro.dominio.inversion.Activo
import io.github.tinnlaroli.mivaro.dominio.inversion.Historia
import io.github.tinnlaroli.mivaro.dominio.inversion.Operacion
import io.github.tinnlaroli.mivaro.dominio.inversion.Posicion
import io.github.tinnlaroli.mivaro.dominio.inversion.Precio
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoActivo
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoOperacion
import java.time.LocalDate
import java.time.temporal.ChronoUnit

/** Lo que se tiene invertido. Solo es seguimiento: aquí no se compra ni se vende nada. Todo va en pesos. */
class Inversiones(private val base: Base, private val cuentas: Cuentas) {
    private val q = base.inversionesQueries

    fun todas(): List<Historia> = base.transactionWithResult {
        val ops = q.operaciones(::operacion).executeAsList().groupBy { it.activo }
        val precios = q.precios { activo, fecha, valor, origen -> activo to Precio(LocalDate.parse(fecha), valor, origen) }
            .executeAsList().groupBy({ it.first }, { it.second })
        activos().map { Historia(it, ops[it.id].orEmpty(), precios[it.id].orEmpty()) }
    }

    private fun activos(): List<Activo> = q.activos { id, tipo, simbolo, nombre, fuenteId ->
        Activo(id, TipoActivo.valueOf(tipo.uppercase()), simbolo, nombre, fuenteId)
    }.executeAsList()

    /** Crea o cambia una operación, y el activo si todavía no está. Devuelve el id de la operación. */
    fun guardar(a: Activo, o: Operacion): String = base.transactionWithResult {
        require(o.tipo != TipoOperacion.DIVIDENDO && o.cantidad > 0) { "Escribe cuánto fue" }
        require(o.centavos > 0) { "Escribe el monto en pesos" }
        val activo = a.id.ifEmpty { crear(a) }
        require(q.existeActivo(activo).executeAsOne() > 0) { "Esa inversión ya no existe" }
        val cuenta = cuentas.valida(o.cuenta)
        // Sin tarjeta no se mueve dinero: ya se tenía de antes o se fue a otro lado.
        val compra = o.tipo.suma > 0
        // Si su tarjeta se quitó, sigue contando como dinero que salió. Al deshacer un borrado regresa como estaba.
        val deshace = o.id.isNotEmpty() && q.existeOperacion(o.id).executeAsOne() == 0L
        val antes = if (deshace) o.tipo else q.tipoSinCuenta(o.id).executeAsOneOrNull()?.let { TipoOperacion.valueOf(it.uppercase()) }
        val tipo = when {
            cuenta == null && antes != null && antes.suma == o.tipo.suma -> antes
            cuenta == null -> if (compra) TipoOperacion.ENTRADA else TipoOperacion.SALIDA
            else -> if (compra) TipoOperacion.COMPRA else TipoOperacion.VENTA
        }.name.lowercase()
        val id = o.id.ifEmpty { nuevoId() }
        if (q.existeOperacion(id).executeAsOne() > 0) {
            q.cambiarOperacion(o.fecha.toString(), cuenta, tipo, o.cantidad, o.centavos, o.nota.trim(), id)
        } else {
            q.crearOperacion(id, o.fecha.toString(), cuenta, activo, tipo, o.cantidad, PESOS, o.centavos, o.nota.trim(), 1, System.currentTimeMillis())
            base.respaldoQueries.olvidarQuitado(id)
        }
        revisar(activo, "No tienes tanto para vender en esa fecha")
        id
    }

    /** El id sale de lo que es, para que dos teléfonos que agregan lo mismo no lo dupliquen. */
    private fun crear(a: Activo): String {
        val simbolo = a.simbolo.trim().uppercase()
        val nombre = a.nombre.trim().ifEmpty { simbolo }
        require(simbolo.isNotEmpty() && simbolo.length <= 20 && nombre.length <= 60) { "Escribe su clave, por ejemplo BTC" }
        require(a.fuenteId.isEmpty() || CoinGecko.ID.matches(a.fuenteId)) { "Clave de cripto inválida" }
        val tipo = a.tipo.name.lowercase()
        val id = "$tipo:${a.fuenteId.ifEmpty { simbolo }}"
        if (q.existeActivo(id).executeAsOne() == 0L) {
            q.crearActivo(id, tipo, simbolo, nombre, PESOS, if (a.fuenteId.isEmpty()) "manual" else CoinGecko.NOMBRE, a.fuenteId, 1, System.currentTimeMillis())
            base.respaldoQueries.olvidarQuitado(id)
        }
        return id
    }

    fun borrarOperacion(id: String) = base.transaction {
        val activo = q.activoDe(id).executeAsOneOrNull() ?: return@transaction
        q.borrarOperacion(id)
        base.respaldoQueries.anotarQuitado(id, "operacion")
        revisar(activo, "Hay una venta que depende de esta compra. Elimina primero la venta.")
    }

    /** Se va con todas sus operaciones; lo que movieron de tus tarjetas regresa. */
    fun borrar(activo: String) = base.transaction {
        for (id in q.idsDe(activo).executeAsList()) base.respaldoQueries.anotarQuitado(id, "operacion")
        q.borrarOperacionesDe(activo)
        q.borrarActivo(activo)
        base.respaldoQueries.anotarQuitado(activo, "activo")
    }

    /** Un precio escrito a mano; se respalda porque no se puede volver a descargar. */
    fun ponerPrecio(activo: String, valor: Double, fecha: LocalDate = LocalDate.now()) = base.transaction {
        require(valor.isFinite() && valor > 0) { "Escribe un precio" }
        require(q.existeActivo(activo).executeAsOne() > 0) { "Esa inversión ya no existe" }
        q.ponerPrecio(activo, fecha.toString(), valor, "manual")
        q.tocarActivo(activo)
    }

    private fun revisar(activo: String, siFalta: String) {
        val p = Posicion.de(q.operaciones(::operacion).executeAsList().filter { it.activo == activo })
        require(!p.seVendioDeMas) { siFalta }
    }

    /**
     * Trae precios de lo que [fuente] conoce y guarda uno por día. Completa la historia de pocos a la vez porque la consulta
     * gratuita tiene un tope por minuto. [yaSeIntento] dice si esa historia ya se pidió hoy.
     */
    fun actualizar(fuente: FuentePrecio, hoy: LocalDate = LocalDate.now(), yaSeIntento: (String) -> Boolean = { false }) {
        val suyos = q.deFuente(fuente.nombre).executeAsList().filter { CoinGecko.ID.matches(it.fuente_id) }
        if (suyos.isEmpty()) return
        val actuales = fuente.actuales(suyos.map { it.fuente_id })
        base.transaction {
            for (a in suyos) actuales[a.fuente_id]?.let { ponerDeFuente(a.id, hoy, it, fuente.nombre) }
        }
        var pedidas = 0
        for (a in suyos) {
            val primera = q.primeraFecha(a.id).executeAsOneOrNull()?.primera?.let(LocalDate::parse) ?: continue
            val desde = maxOf(primera, hoy.minusDays(CoinGecko.UN_ANIO - 1L))
            val dias = ChronoUnit.DAYS.between(desde, hoy)
            val hay = q.cuantosPrecios(a.id, fuente.nombre, desde.toString()).executeAsOne()
            if (dias - hay < 2 || pedidas == HISTORIAS || yaSeIntento("${a.id} $desde $hoy")) continue
            pedidas++
            val l = fuente.historia(a.fuente_id, dias.toInt() + 1)
            // El de hoy ya se tiene, y más reciente.
            base.transaction { for (p in l) if (p.fecha < hoy) ponerDeFuente(a.id, p.fecha, p.valor, fuente.nombre) }
        }
    }

    fun tieneDe(fuente: String): Boolean = q.deFuente(fuente).executeAsList().isNotEmpty()

    /** El activo pudo borrarse mientras llegaba la respuesta. */
    private fun ponerDeFuente(activo: String, fecha: LocalDate, valor: Double, fuente: String) {
        if (q.existeActivo(activo).executeAsOne() > 0) q.ponerPrecio(activo, fecha.toString(), valor, fuente)
    }

    private fun operacion(id: String, fecha: String, cuenta: String?, activo: String, tipo: String, cantidad: Long, centavos: Long, nota: String) =
        Operacion(id, activo, LocalDate.parse(fecha), TipoOperacion.valueOf(tipo.uppercase()), cantidad, centavos, cuenta.orEmpty(), nota)

    private companion object {
        const val HISTORIAS = 3
    }
}
