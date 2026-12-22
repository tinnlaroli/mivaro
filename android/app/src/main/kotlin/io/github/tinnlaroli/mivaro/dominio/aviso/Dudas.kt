package io.github.tinnlaroli.mivaro.dominio.aviso

/** Advertencias que se muestran antes de registrar. Gana la primera que aplique. */
object Dudas {
    private class Regla(val texto: String, val aplica: (Lectura, () -> Boolean) -> Boolean)

    private val reglas = listOf(
        Regla("Parece un pase entre cuentas, no un movimiento nuevo") { l, _ -> l.entreMisCuentas },
        Regla("Está en dólares: pon el monto en pesos") { l, _ -> l.enDolares },
        Regla("Puede estar repetido: hay otro por el mismo monto") { _, repetido -> repetido() },
        Regla("Es retiro de efectivo: si luego anotas lo que compras con él, ignóralo") { l, _ -> l.tipo == Tipo.RETIRO },
    )

    /** [repetido] consulta la base, así que solo se llama si hace falta. */
    fun de(l: Lectura, repetido: () -> Boolean): String = reglas.firstOrNull { it.aplica(l, repetido) }?.texto.orEmpty()
}
