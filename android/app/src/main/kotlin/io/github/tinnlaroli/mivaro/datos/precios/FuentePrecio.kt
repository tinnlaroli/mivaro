package io.github.tinnlaroli.mivaro.datos.precios

import io.github.tinnlaroli.mivaro.dominio.inversion.Precio

/** Algo que se puede agregar, como lo llama la fuente. */
data class Hallazgo(val id: String, val simbolo: String, val nombre: String)

/** Quién da los precios. Solo recibe qué se consulta, nunca cuánto se tiene. Los precios vienen en pesos. */
interface FuentePrecio {
    val nombre: String
    fun actuales(ids: List<String>): Map<String, Double>

    /** Un precio por día de los últimos [dias]. */
    fun historia(id: String, dias: Int): List<Precio>
    fun buscar(texto: String): List<Hallazgo>
}
