package io.github.tinnlaroli.mivaro.dominio.plan

import java.time.LocalDate

/** Algo para lo que se ahorra. [objetivo] en 0 es ahorrar sin tope. [activa] es falso cuando ya se cumplió. */
data class Meta(
    val id: String = "",
    val nombre: String,
    val icono: String = "",
    val color: String = "mostaza",
    val objetivo: Long = 0,
    val limite: LocalDate? = null,
    val activa: Boolean = true,
    val aportes: List<Aporte> = emptyList(),
) {
    val lleva get() = aportes.sumOf { it.centavos }
}

/** Dinero de una cuenta que se apartó para una meta; negativo si se sacó. */
data class Aporte(val id: String, val cuenta: String, val fecha: LocalDate, val centavos: Long)
