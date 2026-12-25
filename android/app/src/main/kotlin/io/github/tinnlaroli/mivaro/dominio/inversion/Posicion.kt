package io.github.tinnlaroli.mivaro.dominio.inversion

import java.math.BigInteger
import java.time.LocalDate
import java.util.TreeMap
import kotlin.math.roundToLong

/** Las cantidades son enteros en cienmillonésimas: 1 bitcoin = 100 000 000. */
const val UNIDAD = 100_000_000L

enum class TipoActivo { ACCION, ETF, CRIPTO, NFT, FONDO, BONO, OTRO }

/** ENTRADA y SALIDA no mueven dinero de tus tarjetas: lo que ya tenías, un regalo o un cambio de cartera. */
enum class TipoOperacion(val suma: Int) { COMPRA(1), ENTRADA(1), VENTA(-1), SALIDA(-1), DIVIDENDO(0) }

data class Activo(val id: String, val tipo: TipoActivo, val simbolo: String, val nombre: String, val fuenteId: String = "") {
    /** Se guarda como "otro" para que las versiones anteriores de la app lo entiendan en el respaldo. */
    val esIndice get() = fuenteId.startsWith("^")
}

/** [centavos] es lo que se pagó o se recibió, con comisión. [cuenta] vacía si no salió de ninguna tarjeta. */
data class Operacion(
    val id: String, val activo: String, val fecha: LocalDate, val tipo: TipoOperacion, val cantidad: Long, val centavos: Long,
    val cuenta: String = "", val nota: String = "",
)

/** Una unidad en pesos. */
data class Precio(val fecha: LocalDate, val valor: Double, val origen: String)

/**
 * Lo que se tiene después de unas operaciones. El costo es promedio: al vender la mitad se va la mitad del costo.
 * [realizado] es lo que dejaron las ventas y los dividendos.
 */
data class Posicion(val cantidad: Long = 0, val costo: Long = 0, val realizado: Long = 0, val seVendioDeMas: Boolean = false) {
    fun con(o: Operacion): Posicion = when {
        o.tipo.suma > 0 -> copy(cantidad = Math.addExact(cantidad, o.cantidad), costo = Math.addExact(costo, o.centavos))
        o.tipo == TipoOperacion.DIVIDENDO -> copy(realizado = realizado + o.centavos)
        else -> {
            val van = minOf(o.cantidad, cantidad)
            val suCosto = if (cantidad == 0L) 0 else parte(costo, van, cantidad)
            Posicion(
                cantidad - van, costo - suCosto, if (o.tipo == TipoOperacion.VENTA) realizado + o.centavos - suCosto else realizado,
                seVendioDeMas || o.cantidad > cantidad,
            )
        }
    }

    companion object {
        /** El mismo día, primero lo que entra. */
        val ORDEN: Comparator<Operacion> = compareBy({ it.fecha }, { -it.tipo.suma }, { it.id })

        fun de(l: List<Operacion>): Posicion = l.sortedWith(ORDEN).fold(Posicion()) { p, o -> p.con(o) }

        private fun parte(total: Long, de: Long, entre: Long): Long =
            (BigInteger.valueOf(total) * BigInteger.valueOf(de) / BigInteger.valueOf(entre)).toLong()
    }
}

/** Valor estimado en centavos. */
fun valorDe(cantidad: Long, precio: Double): Long = (cantidad.toDouble() / UNIDAD * precio * 100).roundToLong()

/** Un activo con lo que se hizo con él y los precios que se conocen. */
class Historia(val activo: Activo, operaciones: List<Operacion>, private val conocidos: List<Precio>) {
    val operaciones = operaciones.sortedWith(Posicion.ORDEN)
    val posicion = Posicion.de(operaciones)

    /** Donde no hay un precio conocido sirve el de la compra o la venta de ese día. */
    private val precios = TreeMap<LocalDate, Precio>().apply {
        for (o in this@Historia.operaciones) if (o.cantidad > 0 && o.centavos > 0) {
            put(o.fecha, Precio(o.fecha, o.centavos / 100.0 / (o.cantidad.toDouble() / UNIDAD), "operacion"))
        }
        for (p in conocidos) put(p.fecha, p)
    }

    fun precio(dia: LocalDate): Precio? = precios.floorEntry(dia)?.value

    /** El precio de un día antes que el último, para decir cuánto cambió. Lo que se pagó no cuenta como precio. */
    fun anterior(hoy: LocalDate): Precio? {
        val ultimo = precio(hoy)?.takeIf { it.origen != "operacion" } ?: return null
        return conocidos.filter { it.fecha < ultimo.fecha }.maxByOrNull { it.fecha }?.takeIf { it.fecha >= ultimo.fecha.minusDays(7) }
    }

    /** Lo que valía al cierre de cada día. */
    fun valores(desde: LocalDate, dias: Int): LongArray {
        val r = LongArray(dias)
        var p = Posicion()
        var i = 0
        for (n in 0 until dias) {
            val dia = desde.plusDays(n.toLong())
            while (i < operaciones.size && operaciones[i].fecha <= dia) p = p.con(operaciones[i++])
            r[n] = precio(dia)?.let { valorDe(p.cantidad, it.valor) } ?: 0
        }
        return r
    }
}
