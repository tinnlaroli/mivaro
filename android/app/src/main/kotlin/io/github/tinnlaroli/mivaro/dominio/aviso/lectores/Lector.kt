package io.github.tinnlaroli.mivaro.dominio.aviso.lectores

import io.github.tinnlaroli.mivaro.dominio.aviso.Lectura

/** Entiende los avisos de una o varias apps. Para un banco con formato propio, agrega el suyo a [Lectores]. */
interface Lector {
    /** [app] trae el nombre y el paquete de quien avisó. */
    fun acepta(app: String): Boolean

    /** null si el texto no describe un movimiento. */
    fun leer(texto: String, miNombre: String = ""): Lectura?
}

object Lectores {
    /** Del más específico al más general: gana el primero que acepte la app. */
    private val todos = listOf(LectorAhorro, LectorGeneral)

    fun para(app: String): Lector = todos.first { it.acepta(app) }
}
