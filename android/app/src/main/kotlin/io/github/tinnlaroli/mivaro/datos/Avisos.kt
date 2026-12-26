package io.github.tinnlaroli.mivaro.datos

import io.github.tinnlaroli.mivaro.datos.sql.Base
import io.github.tinnlaroli.mivaro.dominio.aviso.Aviso
import io.github.tinnlaroli.mivaro.dominio.aviso.Dudas
import io.github.tinnlaroli.mivaro.dominio.aviso.EstadoAviso
import io.github.tinnlaroli.mivaro.dominio.aviso.Lectura
import io.github.tinnlaroli.mivaro.dominio.aviso.Motivo
import io.github.tinnlaroli.mivaro.dominio.aviso.Tipo
import io.github.tinnlaroli.mivaro.dominio.aviso.lectores.LectorGeneral
import io.github.tinnlaroli.mivaro.dominio.diario.Movimiento
import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero
import io.github.tinnlaroli.mivaro.dominio.dinero.PESOS
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.util.concurrent.TimeUnit

/** Notificación tal como llegó. [clave] la identifica: si el banco solo la actualiza con el mismo texto, no se repite,
 * salvo que [revisado] diga que ya se comprobó que es otro. */
data class Recibido(val clave: String, val paquete: String, val app: String, val texto: String, val momento: Long, val revisado: Boolean = false)

class Avisos(
    private val base: Base, private val movimientos: Movimientos, private val catalogos: Catalogos, private val cuentas: Cuentas,
) {
    private val q = base.avisosQueries

    fun en(estado: EstadoAviso): List<Aviso> = q.porEstado(estado.enBase(), ::leer).executeAsList()

    fun uno(id: Long): Aviso? = q.uno(id, ::leer).executeAsOneOrNull()

    /** Guarda el aviso y devuelve su id, o null si ya se había visto. [l] es null si no se entendió. */
    fun recibir(r: Recibido, l: Lectura?): Long? = base.transactionWithResult {
        q.olvidarTextos(r.momento - TimeUnit.DAYS.toMillis(90))
        val origen = "${r.clave}|"
        val clave = "$origen${r.momento}"
        val cerca = if (r.revisado) 0 else TimeUnit.MINUTES.toMillis(2)
        // De "x|" a "x}" caen justo las claves que empiezan con "x|".
        val visto = q.yaVisto(clave, r.momento - cerca, r.momento + cerca, r.texto, origen, fin = "${r.clave}}")
        if (visto.executeAsOne() > 0) return@transactionWithResult null

        val regla = l?.takeIf { it.tipo == Tipo.GASTO && it.lugar.isNotEmpty() }
            ?.let { q.reglaDe(it.lugar.lowercase()).executeAsOneOrNull() }
        val (categoria, grupo) = when {
            regla != null -> catalogos.categoria(regla.categoria, ingreso = false) to catalogos.grupo(regla.grupo.orEmpty())
            l == null || l.categoria.isEmpty() -> null to null
            else -> catalogos.paraAviso(l.categoria, l.tipo == Tipo.INGRESO)
        }
        q.insertar(
            clave = clave, paquete = r.paquete, app = r.app, texto = r.texto, momento = r.momento,
            tipo = (l?.tipo ?: Tipo.GASTO).enBase(),
            moneda = l?.monto?.moneda ?: PESOS, centavos = l?.monto?.centavos ?: 0,
            lugar = regla?.concepto ?: l?.lugar.orEmpty(),
            categoria_id = categoria,
            grupo_id = grupo,
            duda = l?.let { Dudas.de(it) { repetido(it, r.momento) } }.orEmpty(),
            estado = (if (l == null) EstadoAviso.NO_ENTENDIDO else EstadoAviso.PENDIENTE).enBase(),
            cuenta_id = cuentas.deApp(r.paquete),
        )
        q.idDe(clave).executeAsOne()
    }

    /** De los avisos que llegaron juntos en una notificación, los que faltan por guardar. Dos iguales son dos compras. */
    fun sinVer(clave: String, textos: List<String>, momento: Long): List<String> = textos.groupBy { it.take(1000) }.flatMap { (t, l) ->
        val vistos = q.cuantosIguales(t, momento - TimeUnit.HOURS.toMillis(12), "$clave|", fin = "$clave}").executeAsOne()
        l.drop(vistos.toInt())
    }

    private fun repetido(l: Lectura, momento: Long): Boolean {
        val cerca = TimeUnit.HOURS.toMillis(1)
        return q.mismoMonto(l.monto.centavos, momento - cerca, momento + cerca).executeAsOne() > 0 ||
            movimientos.hayParecido(l.monto.centavos, l.tipo == Tipo.INGRESO, fechaDe(momento).minusDays(1))
    }

    /** Registra el aviso una sola vez, aunque se toque dos veces el botón. Sin [editado] usa lo que se propuso. */
    fun registrar(id: Long, editado: Movimiento? = null): Boolean = base.transactionWithResult {
        val a = uno(id) ?: return@transactionWithResult false
        val puede = when (a.estado) {
            EstadoAviso.PENDIENTE -> editado != null || !a.enDolares // falta el monto en pesos
            EstadoAviso.NO_ENTENDIDO, EstadoAviso.DESCARTADO -> editado != null
            EstadoAviso.REGISTRADO, EstadoAviso.MOVIDO -> false
        }
        if (!puede) return@transactionWithResult false
        val m = editado ?: propuesto(a)
        q.registrar(System.currentTimeMillis(), movimientos.guardar(m), id)
        if (editado != null && !m.ingreso) aprender(a, m)
        // El siguiente aviso de este banco ya traerá la tarjeta elegida.
        if (editado != null) cuentas.valida(m.cuenta)?.let { c ->
            q.origenDe(id).executeAsOne().let { if (it.paquete.isNotEmpty()) cuentas.aprenderApp(it.paquete, it.app, c) }
        }
        true
    }

    private fun propuesto(a: Aviso) = Movimiento(
        fecha = fechaDe(a.momento),
        concepto = a.lugar.ifEmpty { if (a.tipo == Tipo.RETIRO) "Retiro de efectivo" else "Movimiento de ${a.app}" },
        categoria = a.categoria, ingreso = a.tipo == Tipo.INGRESO, monto = a.monto, grupo = a.grupo,
        notas = "Detectado de ${a.app}", cuenta = a.cuenta,
    )

    /** La próxima compra en el mismo lugar propondrá lo que se corrigió. */
    private fun aprender(a: Aviso, m: Movimiento) {
        val lugar = LectorGeneral.leer(a.texto)?.takeIf { it.tipo == Tipo.GASTO }?.lugar.orEmpty()
        if (lugar.isEmpty()) return
        q.aprender(
            lugar.lowercase(), m.concepto.trim().ifEmpty { lugar }, catalogos.categoria(m.categoria, ingreso = false),
            catalogos.grupo(m.grupo),
        )
    }

    fun descartar(id: Long, motivo: Motivo = Motivo.SIN_MOTIVO) {
        q.descartar(motivo.enBase(), System.currentTimeMillis(), id)
    }

    /** Deshace [descartar]. */
    fun recuperar(id: Long) { q.recuperar(id) }

    private fun leer(
        id: Long, app: String, texto: String?, momento: Long, tipo: String, moneda: String, centavos: Long, lugar: String,
        categoria: String?, grupo: String?, duda: String, estado: String, cuenta: String?,
    ) = Aviso(
        id, app, texto.orEmpty(), momento, Tipo.valueOf(tipo.uppercase()), Dinero(centavos, moneda), lugar,
        categoria.orEmpty(), grupo.orEmpty(), duda, EstadoAviso.valueOf(estado.uppercase()), cuenta.orEmpty(),
    )

    private fun fechaDe(ms: Long): LocalDate = Instant.ofEpochMilli(ms).atZone(ZoneId.systemDefault()).toLocalDate()
    private fun Enum<*>.enBase() = name.lowercase()
}
