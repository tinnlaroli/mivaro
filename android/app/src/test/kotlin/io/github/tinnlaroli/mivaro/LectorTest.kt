package io.github.tinnlaroli.mivaro

import io.github.tinnlaroli.mivaro.dominio.aviso.Tipo
import io.github.tinnlaroli.mivaro.dominio.aviso.lectores.LectorGeneral
import io.github.tinnlaroli.mivaro.dominio.aviso.lectores.Lectores
import io.github.tinnlaroli.mivaro.dominio.diario.CatalogoInicial
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Textos con el formato de los avisos de cada banco y datos inventados. */
class LectorTest {
    private fun ok(t: String, ahorro: Boolean = false, nombre: String = "") =
        Lectores.para(if (ahorro) "Finsus" else "Banco").leer(t, nombre) ?: throw AssertionError("No se detectó: $t")

    @Test fun compraConTarjeta() {
        val a = ok("Compraste con tarjeta $85.50\n12/Sep/2026, 16:30:37 Comercio: DLO DIDI RIDES MEXICO Tarjeta: Guardadito ***0000")
        assertEquals(Tipo.GASTO, a.tipo)
        assertEquals(8550L, a.monto.centavos)
        assertEquals("DLO DIDI RIDES MEXICO", a.lugar)
        assertEquals(CatalogoInicial.TRANSPORTE, a.categoria)
        assertFalse(a.enDolares)
    }

    @Test fun envioSpei() {
        val a = ok("Envío a otro banco $1,250.00 Beneficiario Juana Pérez Concepto pizza Comisión $0")
        assertEquals(Tipo.GASTO, a.tipo)
        assertEquals(125000L, a.monto.centavos)
        assertEquals("Juana Pérez", a.lugar)
    }

    @Test fun envioEntreMisCuentas() {
        val t = "Envío a otro banco $361 Beneficiario Ana López Concepto ahorro"
        assertTrue(ok(t, nombre = "ana lópez").entreMisCuentas)
        assertFalse(ok(t, nombre = "Otro Nombre").entreMisCuentas)
        assertFalse(ok(t).entreMisCuentas)
    }

    @Test fun ingresos() {
        val a = ok("Recibiste de otro banco $2,000 09/Nov/2026 Concepto Transferencia")
        assertEquals(Tipo.INGRESO, a.tipo)
        assertEquals(200000L, a.monto.centavos)
        assertEquals(CatalogoInicial.OTRO_INGRESO, a.categoria)
        assertEquals("", a.lugar)
        assertEquals(Tipo.INGRESO, ok("Ingresó dinero a tu cuenta\nTus $ 640.00 ya están disponibles").tipo)
        assertEquals(Tipo.INGRESO, ok("Luis te envió $ 300").tipo)
    }

    @Test fun retiroDeCajero() {
        val a = ok("Retiraste en cajero con código QR $500 Cajero MEGA CENTRO Estatus Aprobado")
        assertEquals(Tipo.RETIRO, a.tipo)
        assertEquals(50000L, a.monto.centavos)
    }

    @Test fun mercadoPago() {
        val a = ok("¡Enviamos tu transferencia!\nYa enviamos tu transferencia de $ 300 a Pedro Ruiz")
        assertEquals(Tipo.GASTO, a.tipo)
        assertEquals("Pedro Ruiz", a.lugar)
        val b = ok("Pagaste $120 en Tacos El Güero")
        assertEquals("Tacos El Güero", b.lugar)
        assertEquals(CatalogoInicial.COMIDA, b.categoria)
    }

    @Test fun appDeAhorroSiempreAdvierte() {
        val sale = ok("Transferencia enviada por $1,300.00", ahorro = true)
        assertEquals(Tipo.GASTO, sale.tipo)
        assertTrue(sale.entreMisCuentas)
        assertTrue(ok("Recibiste un depósito de $500", ahorro = true).entreMisCuentas)
    }

    @Test fun paypal() {
        val a = ok("Has pagado $20.49 USD a Hostinger")
        assertTrue(a.enDolares)
        assertEquals(2049L, a.monto.centavos)
        assertEquals("Hostinger", a.lugar)
        assertFalse(ok("Has pagado $62.11 MXN a Uber").enDolares)
    }

    @Test fun recarga() = assertEquals(CatalogoInicial.SALDO, ok("Recargaste tiempo aire $30 Compañía BAIT").categoria)

    @Test fun ignoraAnunciosYRechazos() {
        for (t in listOf(
            "¡Obtén hasta $1,500 de descuento con tu tarjeta!", "Paga $0 de comisión en tu cuenta",
            "La compra no se hizo con tu tarjeta $3,760", "Tu compra de $99 fue rechazada",
            "Tienes una línea de crédito de $2,070", "Recibiste de otro banco $0.01 Validación",
            "Tu saldo es $900", "Gana $500 en el sorteo", "Buenos días",
        )) assertNull(t, LectorGeneral.leer(t))
    }

    @Test fun pistasSoloAlInicioDePalabra() {
        assertEquals(CatalogoInicial.PERSONAL, CatalogoInicial.adivinar("Mercado Pago"))
        assertEquals(CatalogoInicial.TRANSPORTE, CatalogoInicial.adivinar("AUTOB ADO AHORR APP"))
    }

    @Test fun todaCategoriaDeGastoTieneGrupoValido() =
        CatalogoInicial.egresos.forEach { assertTrue(it, CatalogoInicial.grupoPara(it) in CatalogoInicial.grupos) }
}
