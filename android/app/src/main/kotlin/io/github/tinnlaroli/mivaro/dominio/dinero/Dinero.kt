package io.github.tinnlaroli.mivaro.dominio.dinero

const val PESOS = "MXN"
const val DOLARES = "USD"

/** Monto exacto en la unidad menor de su moneda. Sumar monedas distintas falla en vez de dar un total falso. */
data class Dinero(val centavos: Long, val moneda: String = PESOS) {
    operator fun plus(otro: Dinero): Dinero {
        require(moneda == otro.moneda) { "No se puede sumar $moneda con ${otro.moneda}" }
        return copy(centavos = Math.addExact(centavos, otro.centavos))
    }
}
