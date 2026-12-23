package io.github.tinnlaroli.mivaro.dominio.aviso

import io.github.tinnlaroli.mivaro.dominio.dinero.DOLARES
import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero

enum class Tipo { GASTO, INGRESO, RETIRO }

/** PENDIENTE y NO_ENTENDIDO esperan una decisión; los demás ya la tienen. */
enum class EstadoAviso { PENDIENTE, NO_ENTENDIDO, REGISTRADO, MOVIDO, DESCARTADO }

enum class Motivo { AJENO, REPETIDO, SIN_MOTIVO }

/** Lo que un lector entendió del texto. */
data class Lectura(
    val tipo: Tipo,
    val monto: Dinero,
    val lugar: String,
    val categoria: String,
    /** Dinero que solo cambia de cuenta: no es gasto ni ingreso. */
    val entreMisCuentas: Boolean,
) {
    val enDolares get() = monto.moneda == DOLARES
}

/** Notificación guardada, con lo que se propone registrar. */
data class Aviso(
    val id: Long,
    val app: String,
    /** Vacío si ya se borró por antigüedad. */
    val texto: String,
    val momento: Long,
    val tipo: Tipo,
    val monto: Dinero,
    val lugar: String,
    val categoria: String,
    val grupo: String,
    val duda: String,
    val estado: EstadoAviso,
    /** Tarjeta que se propone según el banco que avisó; vacío si no se sabe. */
    val cuenta: String = "",
) {
    val enDolares get() = monto.moneda == DOLARES
}
