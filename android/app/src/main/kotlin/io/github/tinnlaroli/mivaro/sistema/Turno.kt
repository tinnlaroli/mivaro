package io.github.tinnlaroli.mivaro.sistema

/**
 * Un envío a la vez y sin cortar el que va en curso: lo que se pida mientras tanto se atiende al terminar.
 * Muchas peticiones seguidas cuentan como una.
 */
class Turno {
    private var corriendo = false
    private var otra = false

    /** `true` si hay que ponerlo en cola; `false` si el que va en curso se encarga. */
    @Synchronized
    fun pedir(): Boolean {
        if (corriendo) otra = true
        return !corriendo
    }

    /** Corre [envio] y lo repite si se pidió otro mientras tanto. Se detiene cuando devuelve `false`. */
    fun correr(envio: () -> Boolean) {
        synchronized(this) { corriendo = true; otra = false }
        var sigue = false
        try {
            do sigue = envio() && quedaOtra() while (sigue)
        } finally {
            if (!sigue) synchronized(this) { corriendo = false; otra = false }
        }
    }

    @Synchronized
    private fun quedaOtra(): Boolean = otra.also {
        otra = false
        if (!it) corriendo = false
    }
}
