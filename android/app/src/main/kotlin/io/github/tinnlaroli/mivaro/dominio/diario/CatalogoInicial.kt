package io.github.tinnlaroli.mivaro.dominio.diario

/**
 * Categorías y grupos con los que empieza una base nueva, y las pistas para proponer una.
 * Después de eso manda lo que haya en la base.
 */
object CatalogoInicial {
    const val SUELDO = "Sueldo"
    const val VENTAS = "Ventas"
    const val APOYO = "Regalos y apoyos"
    const val RENDIMIENTOS = "Rendimientos"
    const val OTRO_INGRESO = "Otros ingresos"

    const val COMIDA = "Comida"
    const val TRANSPORTE = "Transporte y viajes"
    const val CASA = "Casa y servicios"
    const val SALDO = "Saldo y recargas"
    const val SALUD = "Salud"
    const val ESCUELA = "Escuela y trámites"
    const val REPARACION = "Reparación y tecnología"
    const val PERSONAL = "Personal y salidas"
    const val EFECTIVO = "Efectivo"

    val ingresos = listOf(SUELDO, VENTAS, APOYO, RENDIMIENTOS, OTRO_INGRESO)
    val egresos = listOf(COMIDA, TRANSPORTE, CASA, SALDO, SALUD, ESCUELA, REPARACION, PERSONAL, EFECTIVO)
    val grupos = listOf("Casa y comida", "Salidas y transporte", "Escuela", "Salud", "Otros")

    /** Nombres de Phosphor; el dibujo de cada uno está en lib/iconos.dart. */
    val iconos = mapOf(
        SUELDO to "briefcase", VENTAS to "storefront", APOYO to "gift", RENDIMIENTOS to "trend-up", OTRO_INGRESO to "coins",
        COMIDA to "fork-knife", TRANSPORTE to "bus", CASA to "house-line", SALDO to "device-mobile", SALUD to "pill",
        ESCUELA to "graduation-cap", REPARACION to "wrench", PERSONAL to "confetti", EFECTIVO to "money",
    )
    val iconosGrupo = mapOf(
        "Casa y comida" to "shopping-cart", "Salidas y transporte" to "taxi", "Escuela" to "backpack",
        "Salud" to "pill", "Otros" to "package",
    )

    fun grupoPara(categoria: String): String = when (categoria) {
        COMIDA, CASA -> "Casa y comida"
        TRANSPORTE, PERSONAL -> "Salidas y transporte"
        ESCUELA -> "Escuela"
        SALUD -> "Salud"
        in egresos -> "Otros"
        else -> ""
    }

    private val pistas = listOf(
        SALDO to listOf("telcel", "at&t", "bait", "movistar", "recarga", "tiempo aire"),
        COMIDA to listOf("uber eats", "didi food", "rappi"),
        TRANSPORTE to listOf("didi", "uber", "ado ", "autob", "gasolin", "taxi", "pemex"),
        SALUD to listOf("farm", "similares", "consult", "doctor", "hospital"),
        CASA to listOf("cfe", "telmex", "gas ", "agua ", "ferreter", "home depot"),
        REPARACION to listOf("amazon", "steren", "google", "hostinger", "spotify", "hbo", "netflix"),
        ESCUELA to listOf("ofix", "papeler", "universidad", "colegio"),
        COMIDA to listOf(
            "oxxo", "7 eleven", "rest", "pizza", "caesars", "subway", "taco", "pollo", "sushi", "burger",
            "carls", "walmart", "aurrera", "soriana", "chedraui", "heb ", "comida", "hamburg",
        ),
    )

    fun adivinar(texto: String): String {
        val t = " ${texto.lowercase()} "
        // La pista debe empezar palabra: "ado " no debe coincidir con "mercado".
        return pistas.firstOrNull { (_, claves) ->
            claves.any { Regex("(?<![\\p{L}\\d])" + Regex.escape(it)).containsMatchIn(t) }
        }?.first ?: PERSONAL
    }
}
