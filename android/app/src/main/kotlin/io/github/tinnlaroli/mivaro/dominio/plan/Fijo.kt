package io.github.tinnlaroli.mivaro.dominio.plan

import java.time.LocalDate
import java.time.temporal.ChronoUnit

/** Pago o ingreso que se repite. La primera fecha es [desde] y de ahí salen las demás. */
data class Fijo(
    val id: String = "",
    val concepto: String,
    val ingreso: Boolean = false,
    val categoria: String,
    val cuenta: String = "",
    val centavos: Long,
    val cada: Cada = Cada.MES,
    val desde: LocalDate,
    val activo: Boolean = true,
    /** Las que faltan de registrar o saltar: las vencidas, las que vienen pronto y siempre al menos la siguiente. */
    val fechas: List<LocalDate> = emptyList(),
)

enum class Cada { SEMANA, QUINCENA, MES, ANIO }

/** Una vencida de hace más se da por olvidada: no tiene caso perseguirla. */
const val DIAS_ATRAS = 60L
const val DIAS_ADELANTE = 45L

/** Todas las fechas, en orden y sin fin. Un día que el mes no tiene pasa al último. */
fun Cada.fechas(desde: LocalDate): Sequence<LocalDate> = when (this) {
    Cada.SEMANA -> generateSequence(desde) { it.plusWeeks(1) }
    // Contar siempre desde la primera evita que el 31 se vuelva 28 para siempre después de febrero.
    Cada.MES -> generateSequence(0L) { it + 1 }.map { desde.plusMonths(it) }
    Cada.ANIO -> generateSequence(0L) { it + 1 }.map { desde.plusYears(it) }
    Cada.QUINCENA -> {
        val (uno, dos) = dias(desde.dayOfMonth)
        val mes = desde.withDayOfMonth(1)
        generateSequence(0L) { it + 1 }.flatMap { n ->
            val m = mes.plusMonths(n)
            sequenceOf(m.withDayOfMonth(uno), m.withDayOfMonth(minOf(dos, m.lengthOfMonth())))
        }.filter { it >= desde }
    }
}

/** Los dos días de cada mes de una quincena: 15 y último, o dos separados por quince. */
private fun dias(dia: Int) = when {
    dia == 15 || dia >= 30 -> 15 to 31
    dia < 15 -> dia to dia + 15
    else -> dia - 15 to dia
}

/** Las que no están en [hechas], alrededor de [hoy]. */
fun Cada.pendientes(desde: LocalDate, hechas: Set<LocalDate>, hoy: LocalDate): List<LocalDate> {
    val primera = hoy.minusDays(DIAS_ATRAS)
    val ultima = hoy.plusDays(DIAS_ADELANTE)
    val l = fechas(desde).dropWhile { it < primera }.filter { it !in hechas }
    val cerca = l.takeWhile { it <= ultima }.toList()
    return if (cerca.any { it >= hoy }) cerca else cerca + l.first { it > ultima }
}

/** "hoy", "mañana" o "en 5 días"; "hace 2 días" si ya pasó. */
fun cuando(fecha: LocalDate, hoy: LocalDate): String = when (val d = ChronoUnit.DAYS.between(hoy, fecha)) {
    0L -> "hoy"
    1L -> "mañana"
    -1L -> "ayer"
    else -> if (d > 0) "en $d días" else "hace ${-d} días"
}
