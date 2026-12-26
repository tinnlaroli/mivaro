package io.github.tinnlaroli.mivaro.dominio.aviso.lectores

import io.github.tinnlaroli.mivaro.dominio.aviso.Lectura
import io.github.tinnlaroli.mivaro.dominio.aviso.Tipo
import io.github.tinnlaroli.mivaro.dominio.diario.CatalogoInicial
import io.github.tinnlaroli.mivaro.dominio.dinero.DOLARES
import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero
import io.github.tinnlaroli.mivaro.dominio.dinero.PESOS

/** Saca monto, tipo y lugar del texto de una notificación bancaria. No depende de Android. */
object LectorGeneral : Lector {
    /** Palabras completas. No usa \b porque con acentos cambia entre Android y Java. */
    private fun palabras(p: String) = Regex("(?<![\\p{L}\\d])(?:$p)(?![\\p{L}\\d])", RegexOption.IGNORE_CASE)

    private val monto = Regex("""(?:\$|MXN|USD)\s?(\d[\d,]*(?:\.\d{1,2})?)\s*(USD|MXN)?""", RegexOption.IGNORE_CASE)

    private val rechazo = palabras(
        "rechazad[ao]|declinad[ao]|fallid[ao]|no se hizo|no se realiz[oó]|no pudimos|no se pudo|cancelad[ao]"
    )
    private val anuncio = palabras(
        "descuentos?|promo|promoci[oó]n|promociones|cup[oó]n|cupones|ofertas?|aprovecha|pr[eé]stamo|" +
            "l[ií]nea de cr[eé]dito|sorteo|gana|meses sin|cashback|preaprobad[ao]|hasta \\$[\\d,.]+"
    )
    /** Ya pasó, aunque el banco le agregue publicidad: "Pagaste $120. Ganaste cashback". */
    private val hecho = palabras("compraste|pagaste|has pagado|recargaste|retiraste|recibiste|enviaste|transferiste|te enviaron|te transfirieron|te depositaron")
    private val retiro = palabras("retiraste|retiro")
    private val ingreso = palabras(
        "recibiste|te enviaron|te envi[oó]|te transfirieron|te transfiri[oó]|te depositaron|ingres[oó] dinero|" +
            "dep[oó]sito|devoluci[oó]n|reembolso|ya est[aá]n? disponibles?"
    )
    private val envio = palabras(
        "enviaste|env[ií]o a|transferiste|enviamos tu transferencia|" +
            "transferencia (?:fue )?(?:enviada|exitosa|realizada)|operaci[oó]n spei"
    )
    private val compra = palabras(
        "compraste|pagaste|compra|pago|cargo|has? pagado|recargaste|autoriz[oó] un pago|autorizaste"
    )

    private const val FIN =
        """(?=\s+(?:con|por|tarjeta|autorizaci[oó]n|comisi[oó]n|concepto|importe|estatus|fecha|referencia|desde|usando)(?![\p{L}])|\s+el\s+\d|\s*[.,;(\n]|\s+\d{2}/|\s+\$|\s*$)"""
    private val lugares = listOf(
        """(?:comercio|establecimiento)\s*:?\s+(.+?)$FIN""",
        """beneficiario\s*:?\s+(.+?)$FIN""",
        """(?:compraste|compra|pagaste|pago|cargo)\s[^\n]*?en\s+(.+?)$FIN""",
        """(?:enviaste|transferiste|pagaste|pagado|pago|transferencia)\s[^\n]*?\sa\s+(.+?)$FIN""",
        """(?:recibiste|dep[oó]sito|transferencia)\s[^\n]*?de\s+(.+?)$FIN""",
    ).map { Regex(it, RegexOption.IGNORE_CASE) }
    private val lugarVacio = Regex("""(?:otro banco|otra cuenta|una cuenta|tu .*|dinero|cajero.*|\$.*)""", RegexOption.IGNORE_CASE)

    override fun acepta(app: String) = true

    override fun leer(texto: String, miNombre: String): Lectura? {
        val t = texto.replace('\u00a0', ' ')
        if (rechazo.containsMatchIn(t) || (anuncio.containsMatchIn(t) && !hecho.containsMatchIn(t))) return null
        val m = monto.find(t) ?: return null
        val centavos = m.groupValues[1].replace(",", "").toBigDecimalOrNull()?.movePointRight(2)?.toLong() ?: return null
        if (centavos < 100) return null // validaciones de $0.01

        // Manda el verbo que aparece primero: "Recibiste… tipo de operación: retiro" es ingreso.
        val tipo = listOf(
            Tipo.RETIRO to retiro, Tipo.INGRESO to ingreso, Tipo.GASTO to envio, Tipo.GASTO to compra,
        ).mapNotNull { (k, r) -> r.find(t)?.let { k to it.range.first } }.minByOrNull { it.second }?.first
            ?: return null
        val esEnvio = envio.containsMatchIn(t)

        val lugar = buscarLugar(t)
        val categoria = when (tipo) {
            Tipo.INGRESO -> CatalogoInicial.OTRO_INGRESO
            Tipo.RETIRO -> CatalogoInicial.EFECTIVO
            Tipo.GASTO -> CatalogoInicial.adivinar(lugar.ifEmpty { t })
        }
        val propio = tipo == Tipo.GASTO && esEnvio && miNombre.isNotBlank() && t.contains(miNombre.trim(), true)
        val moneda = m.groupValues[2].ifEmpty { m.value.take(3) }.uppercase()
        return Lectura(tipo, Dinero(centavos, if (moneda == DOLARES) DOLARES else PESOS), lugar, categoria, propio)
    }

    fun tieneMonto(texto: String) = monto.containsMatchIn(texto)

    private fun buscarLugar(t: String): String {
        for (r in lugares) {
            val v = r.find(t)?.groupValues?.get(1)?.trim(' ', '-', ':', '¡', '!') ?: continue
            if (v.length in 2..60 && !lugarVacio.matches(v)) return v
        }
        return ""
    }
}
