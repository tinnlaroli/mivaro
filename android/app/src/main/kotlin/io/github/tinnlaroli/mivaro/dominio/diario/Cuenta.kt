package io.github.tinnlaroli.mivaro.dominio.diario

/** Lugar donde está el dinero: una tarjeta, el ahorro o el efectivo. [centavos] es negativo si se debe. */
data class Cuenta(
    val id: String = "",
    val nombre: String,
    val tipo: TipoCuenta,
    val color: String = "azul",
    val digitos: String = "",
    val centavos: Long = 0,
    val diseno: String = "monedas",
)

/** Los que se pueden crear desde las pantallas. La base también conoce inversión y préstamo. */
enum class TipoCuenta { DEBITO, CREDITO, EFECTIVO, AHORRO, INVERSION, PRESTAMO }
