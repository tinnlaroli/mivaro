package io.github.tinnlaroli.mivaro.dominio.aviso.lectores

/** Lo que entra o sale de una app de ahorro casi siempre es dinero propio que cambia de lugar: se advierte. */
object LectorAhorro : Lector {
    private val apps = Regex("finsus|cetes|supertasas", RegexOption.IGNORE_CASE)

    override fun acepta(app: String) = apps.containsMatchIn(app)

    override fun leer(texto: String, miNombre: String) = LectorGeneral.leer(texto, miNombre)?.copy(entreMisCuentas = true)
}
