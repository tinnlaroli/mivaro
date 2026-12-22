package io.github.tinnlaroli.mivaro.dominio.diario

private val emoji = Regex("[\\x{1F000}-\\x{1FAFF}\\x{2600}-\\x{27BF}\\x{2B00}-\\x{2BFF}\\x{E0020}-\\x{E007F}\\x{FE0F}\\x{200D}\\x{20E3}]")
private val espacios = Regex("\\s+")

/**
 * Nombre de categoría o grupo sin emojis: el dibujo va aparte, en `icono`.
 * La hoja puede seguir usándolos. Si no queda nada más, se conserva el nombre para no perderlo.
 */
fun sinEmoji(nombre: String): String =
    if (!emoji.containsMatchIn(nombre)) nombre
    else nombre.replace(emoji, "").replace(espacios, " ").trim().ifEmpty { nombre }
