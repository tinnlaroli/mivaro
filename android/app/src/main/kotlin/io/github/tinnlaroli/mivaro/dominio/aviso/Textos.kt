package io.github.tinnlaroli.mivaro.dominio.aviso

import io.github.tinnlaroli.mivaro.dominio.aviso.lectores.LectorGeneral

/** Lo que dice una notificación. [renglones] es cuando la app junta varios avisos en uno solo. */
class Textos(private val titulo: String, private val largo: String, private val corto: String, private val renglones: List<String> = emptyList()) {
    /** Los renglones con monto, cada uno como si fuera un aviso. Vacío si no viene así. */
    val juntos: List<String> get() = renglones.filter(LectorGeneral::tieneMonto).map { con(it) }

    /** El aviso completo. Algunas apps solo ponen el monto en el texto corto. */
    val unico: String
        get() {
            val l = con(largo.ifBlank { corto })
            return if (LectorGeneral.tieneMonto(l) || !LectorGeneral.tieneMonto(corto)) l else con("$corto\n$largo")
        }

    private fun con(cuerpo: String) = "$titulo\n$cuerpo".trim()
}
