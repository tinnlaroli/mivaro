package io.github.tinnlaroli.mivaro

import app.cash.sqldelight.db.QueryResult
import app.cash.sqldelight.driver.jdbc.sqlite.JdbcSqliteDriver
import io.github.tinnlaroli.mivaro.datos.Esquema
import io.github.tinnlaroli.mivaro.datos.Extra
import io.github.tinnlaroli.mivaro.datos.Libro
import io.github.tinnlaroli.mivaro.datos.RespuestaHoja
import io.github.tinnlaroli.mivaro.datos.precios.CatalogoBolsa
import io.github.tinnlaroli.mivaro.datos.precios.CoinGecko
import io.github.tinnlaroli.mivaro.datos.precios.ConMemoria
import io.github.tinnlaroli.mivaro.datos.precios.DataBursatil
import io.github.tinnlaroli.mivaro.datos.precios.FallaDeFuente
import io.github.tinnlaroli.mivaro.datos.precios.FuentePrecio
import io.github.tinnlaroli.mivaro.datos.precios.Hallazgo
import io.github.tinnlaroli.mivaro.datos.precios.huboBolsa
import io.github.tinnlaroli.mivaro.datos.precios.huecos
import io.github.tinnlaroli.mivaro.dominio.diario.Cuenta
import io.github.tinnlaroli.mivaro.dominio.diario.TipoCuenta
import io.github.tinnlaroli.mivaro.dominio.inversion.Activo
import io.github.tinnlaroli.mivaro.dominio.inversion.Historia
import io.github.tinnlaroli.mivaro.dominio.inversion.Operacion
import io.github.tinnlaroli.mivaro.dominio.inversion.Posicion
import io.github.tinnlaroli.mivaro.dominio.inversion.Precio
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoActivo
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoOperacion
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoOperacion.COMPRA
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoOperacion.ENTRADA
import io.github.tinnlaroli.mivaro.dominio.inversion.TipoOperacion.VENTA
import io.github.tinnlaroli.mivaro.dominio.inversion.UNIDAD
import io.github.tinnlaroli.mivaro.dominio.inversion.valorDe
import io.github.tinnlaroli.mivaro.sistema.Turno
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException
import java.time.LocalDate
import java.time.ZoneOffset
import java.util.Properties
import kotlin.concurrent.thread

class InversionesTest {
    private fun base() = JdbcSqliteDriver(JdbcSqliteDriver.IN_MEMORY, Properties().apply { put("foreign_keys", "true") })
    private val db = base()
    private val libro by lazy { Esquema.create(db); Libro(db) }
    private val inv get() = libro.inversiones
    private val hoy = LocalDate.of(2027, 3, 10)
    private val btc = Activo("", TipoActivo.CRIPTO, "btc", "Bitcoin", "bitcoin")

    private fun op(dias: Long, cantidad: Long, centavos: Long, cuenta: String = "", tipo: TipoOperacion = COMPRA, id: String = "", activo: String = "") =
        Operacion(id, activo, hoy.minusDays(dias), tipo, cantidad, centavos, cuenta)

    private fun texto(sql: String): String? =
        db.executeQuery(null, sql, { c -> QueryResult.Value(if (c.next().value) c.getString(0) else null) }, 0).value

    private fun tarjeta(centavos: Long, l: Libro = libro) = l.cuentas.guardar(Cuenta(nombre = "Nu", tipo = TipoCuenta.DEBITO, centavos = centavos))
    private fun saldo(id: String, l: Libro = libro) = l.cuentas.todas().single { it.id == id }.centavos

    private inner class Falsa(val precios: Map<String, Double>, val dias: List<Precio> = emptyList(), override val nombre: String = "coingecko") : FuentePrecio {
        override val descanso = 1
        override val historias = 3
        override fun conoce(id: String) = true
        val pedidos = mutableListOf<String>()
        override fun actuales(ids: List<String>) = precios.filterKeys { it in ids }.mapValues { Precio(hoy, it.value, nombre) }
        override fun historia(id: String, dias: Int) = this.dias.also { pedidos += "$id $dias" }
    }

    // ---------- cuentas ----------

    @Test fun costoPromedioYGananciaRealizada() {
        val p = Posicion.de(listOf(op(1, UNIDAD, 60000, tipo = VENTA), op(3, UNIDAD, 30000), op(2, UNIDAD, 50000)))
        assertEquals(Posicion(UNIDAD, 40000, 20000), p)
        assertEquals("vender todo no deja centavos sueltos", Posicion(0, 0, 0),
            Posicion.de(listOf(op(2, 3, 100), op(1, 1, 33, tipo = VENTA), op(0, 2, 67, tipo = VENTA))))
        assertTrue(Posicion.de(listOf(op(3, UNIDAD, 1), op(2, UNIDAD + 1, 1, tipo = VENTA))).seVendioDeMas)
        assertFalse("el mismo día, primero lo que entra", Posicion.de(listOf(op(1, 5, 1, tipo = VENTA), op(1, 5, 1))).seVendioDeMas)
        assertEquals("lo que ya se tenía cuenta con su costo", 700L, Posicion.de(listOf(op(1, 5, 700, tipo = ENTRADA))).costo)
        assertEquals(1234L, valorDe(UNIDAD / 100, 1234.0))
    }

    @Test fun valorDeCadaDia() {
        val h = Historia(btc, listOf(op(3, 2 * UNIDAD, 20000), op(1, UNIDAD, 15000, tipo = VENTA)), listOf(Precio(hoy.minusDays(2), 120.0, "x"), Precio(hoy, 90.0, "x")))
        assertEquals(listOf(0L, 20000, 24000, 15000, 9000), h.valores(hoy.minusDays(4), 5).toList())
        assertNull(h.precio(hoy.minusDays(9)))
    }

    // ---------- base ----------

    @Test fun comprarSacaDineroPeroNoEsGasto() {
        val nu = tarjeta(100000)
        val total = libro.movimientos.saldo().centavos
        val id = inv.guardar(btc, op(5, UNIDAD / 100, 40000, nu))
        assertEquals(60000L, saldo(nu))
        assertEquals(total - 40000, libro.movimientos.saldo().centavos)
        assertTrue(libro.movimientos.todos().isEmpty())
        val h = inv.todas().single()
        assertEquals(listOf("cripto:bitcoin", "BTC", 40000L, COMPRA), listOf(h.activo.id, h.activo.simbolo, h.posicion.costo, h.operaciones.single().tipo))
        inv.guardar(h.activo, op(1, UNIDAD / 200, 25000, nu, VENTA))
        assertEquals(85000L, saldo(nu))
        assertEquals(5000L, inv.todas().single().posicion.realizado)
        assertThrows("la venta depende de ella", IllegalArgumentException::class.java) { inv.borrarOperacion(id) }
        assertThrows(IllegalArgumentException::class.java) { inv.guardar(h.activo, op(0, UNIDAD, 1, nu, VENTA)) }
        assertEquals("un error no deja nada a medias", 2, inv.todas().single().operaciones.size)
        inv.borrar(h.activo.id)
        assertEquals(100000L, saldo(nu))
        assertTrue(inv.todas().isEmpty())
    }

    @Test fun loQueYaTeniasNoMueveDinero() {
        val nu = tarjeta(100000)
        val total = libro.movimientos.saldo()
        val id = inv.guardar(btc, op(5, UNIDAD, 40000))
        assertEquals(total, libro.movimientos.saldo())
        val h = inv.todas().single()
        inv.guardar(h.activo, h.operaciones.single().copy(cuenta = nu))
        assertEquals(listOf(id), inv.todas().single().operaciones.map { it.id })
        assertEquals(60000L, saldo(nu))
        // Quitar la tarjeta conserva la compra, y editarla no regresa el dinero.
        libro.cuentas.quitar(nu)
        val suelta = inv.todas().single().operaciones.single()
        assertEquals("" to COMPRA, suelta.cuenta to suelta.tipo)
        inv.guardar(h.activo, suelta.copy(nota = "x"))
        assertEquals(COMPRA, inv.todas().single().operaciones.single().tipo)
        // Deshacer un borrado la deja igual.
        val antes = inv.todas().single().operaciones
        val quedaba = libro.movimientos.saldo()
        inv.borrarOperacion(id)
        inv.guardar(h.activo, antes.single())
        assertEquals(antes, inv.todas().single().operaciones)
        assertEquals(quedaba, libro.movimientos.saldo())
        assertNull(texto("SELECT 1 FROM pragma_foreign_key_check"))
    }

    @Test fun datosInvalidosNoEntran() {
        for (a in listOf(btc.copy(simbolo = " "), btc.copy(fuenteId = "a/../b"), btc.copy(simbolo = "x".repeat(21)))) {
            assertThrows(IllegalArgumentException::class.java) { inv.guardar(a, op(0, 1, 1)) }
        }
        assertThrows(IllegalArgumentException::class.java) { inv.guardar(btc, op(0, 0, 1)) }
        assertThrows(IllegalArgumentException::class.java) { inv.guardar(btc, op(0, 1, 0)) }
        assertThrows(IllegalArgumentException::class.java) { inv.ponerPrecio("nada", 1.0) }
        assertTrue(inv.todas().isEmpty())
    }

    // ---------- precios ----------

    @Test fun actualizarTraeElPrecioYLaHistoriaQueFalta() {
        inv.guardar(btc, op(10, UNIDAD, 100000))
        inv.guardar(Activo("", TipoActivo.ACCION, "WALMEX", ""), op(10, UNIDAD, 6000))
        val f = Falsa(mapOf("bitcoin" to 1500.0), (0L..10).map { Precio(hoy.minusDays(it), 1000.0 + it, "coingecko") })
        val intentos = HashSet<String>()
        inv.actualizar(f, hoy, yaSePidio = intentos::contains, sePidio = intentos::add)
        val h = inv.todas().single { it.activo.simbolo == "BTC" }
        assertEquals(1500.0, h.precio(hoy)!!.valor, 0.0)
        assertEquals(1001.0, h.precio(hoy.minusDays(1))!!.valor, 0.0)
        assertEquals(listOf("bitcoin 365"), f.pedidos)
        inv.actualizar(f, hoy, yaSePidio = intentos::contains, sePidio = intentos::add)
        assertEquals("no la vuelve a pedir", 1, f.pedidos.size)
        assertEquals("la acción usa lo que costó", 60.0, inv.todas().single { it.activo.simbolo == "WALMEX" }.precio(hoy)!!.valor, 0.0)
    }

    @Test fun historiaIncompletaSePideUnaVez() {
        inv.guardar(btc, op(300, UNIDAD, 100000))
        val f = Falsa(emptyMap())
        val intentos = HashSet<String>()
        repeat(3) { inv.actualizar(f, hoy, yaSePidio = intentos::contains, sePidio = intentos::add) }
        assertEquals(listOf("bitcoin 365"), f.pedidos)
    }

    @Test fun coinGeckoSoloRecibeLaClave() {
        val urls = mutableListOf<String>()
        val g = CoinGecko(ZoneOffset.UTC) { u ->
            urls += u
            when {
                "simple/price" in u -> """{"bitcoin":{"mxn":939511.25},"solana":{}}"""
                "search" in u -> """{"coins":[{"id":"bitcoin","symbol":"btc","name":"Bitcoin"},{"id":"../x","symbol":"x","name":"X"}]}"""
                else -> """{"prices":[[1798070400000,10.5],[1798088880000,11.5],[1798156800000,12]]}"""
            }
        }
        assertEquals(mapOf("bitcoin" to 939511.25), g.actuales(listOf("bitcoin", "solana")).mapValues { it.value.valor })
        assertEquals(listOf(Hallazgo("bitcoin", "BTC", "Bitcoin")), g.buscar(" bit&ids=x "))
        assertEquals(listOf(11.5, 12.0), g.historia("bitcoin", 900).map { it.valor })
        assertTrue(urls.all { it.startsWith("https://api.coingecko.com/api/v3/") })
        assertTrue(urls[1].endsWith("query=bit%26ids%3Dx"))
        assertTrue(urls[2].endsWith("days=365"))
        assertThrows(IllegalArgumentException::class.java) { g.historia("a/b", 1) }
        assertThrows(IOException::class.java) { CoinGecko { "<html>" }.actuales(listOf("bitcoin")) }
    }

    @Test fun seguirSinComprar() {
        val total = libro.movimientos.saldo()
        val aapl = Activo("", TipoActivo.ACCION, "AAPL", "Apple", "AAPL*")
        assertEquals("accion:AAPL*", inv.seguir(aapl))
        assertEquals("seguirla dos veces no la repite", "accion:AAPL*", inv.seguir(aapl))
        val f = Falsa(mapOf("AAPL*" to 110.0), listOf(Precio(hoy.minusDays(1), 100.0, "databursatil")), "databursatil")
        inv.actualizar(f, hoy)
        val h = inv.todas().single()
        assertEquals(listOf(110.0, 100.0), listOf(h.precio(hoy)!!.valor, h.anterior(hoy)!!.valor))
        assertEquals(Posicion(), h.posicion)
        assertEquals(total, libro.movimientos.saldo())
        inv.guardar(aapl, op(0, UNIDAD, 11000))
        assertEquals("comprarla después usa la misma", 1, inv.todas().single().operaciones.size)
        inv.borrarOperacion(inv.todas().single().operaciones.single().id)
        assertEquals("sin compras se sigue siguiendo", 1, inv.todas().size)
    }

    @Test fun laEscritaAManoSeConecta() {
        inv.guardar(Activo("", TipoActivo.ACCION, "WALMEX", "Mi Walmex"), op(3, UNIDAD, 6000))
        assertEquals("accion:WALMEX", inv.seguir(Activo("", TipoActivo.ACCION, "WALMEX", "Walmart de México", "WALMEX*")))
        val a = inv.todas().single().activo
        assertEquals("Mi Walmex" to "WALMEX*", a.nombre to a.fuenteId)
        assertEquals("accion:WALMEX", inv.seguir(Activo("", TipoActivo.ACCION, "WALMEX", "", "WALMEX*")))
        assertTrue(inv.tieneDe("databursatil"))
    }

    @Test fun unIndiceSeSiguePeroNoSeCompra() {
        val ipc = Activo("", TipoActivo.OTRO, "IPC", "Índice de Precios", "^IPC")
        inv.seguir(ipc)
        assertThrows(IllegalArgumentException::class.java) { inv.guardar(ipc, op(0, 1, 1)) }
        assertThrows(IllegalArgumentException::class.java) { inv.guardar(inv.todas().single().activo, op(0, 1, 1)) }
        val b = base().let { Esquema.create(it); Libro(it) }
        libro.pasarA(b)
        assertEquals("lo que se sigue también se respalda", listOf("^IPC"), b.inversiones.todas().map { it.activo.fuenteId })
        inv.borrar("otro:^IPC")
        libro.pasarA(b)
        assertTrue(b.inversiones.todas().isEmpty())
    }

    @Test fun losDescansosNoSonHuecos() {
        val desde = hoy.minusDays(30)
        val habiles = (0L..30).map { desde.plusDays(it) }.filter { it.dayOfWeek.value < 6 }
        assertTrue(huecos(habiles, desde, hoy, 5).isEmpty())
        assertFalse(huecos(habiles, desde, hoy, 1).isEmpty())
        val antes = habiles.filter { it < hoy.minusDays(20) }
        assertEquals(listOf(antes.last()), huecos(antes + habiles.filter { it > hoy.minusDays(8) }, desde, hoy, 5))
        assertEquals(listOf(null), huecos(emptyList(), desde, hoy, 5))
    }

    @Test fun soloSePideLoQueFalta() {
        val pedidas = mutableSetOf<String>()
        inv.seguir(Activo("", TipoActivo.CRIPTO, "BTC", "Bitcoin", "bitcoin"))
        fun pide(dia: LocalDate, dias: List<Precio>) =
            Falsa(emptyMap(), dias).also { inv.actualizar(it, dia, yaSePidio = pedidas::contains, sePidio = pedidas::add) }.pedidos
        val cien = (0L..100).map { Precio(hoy.minusDays(it), 5.0, "coingecko") }
        assertEquals(listOf("bitcoin 365"), pide(hoy, cien))
        assertEquals(emptyList<String>(), pide(hoy, cien))
        val luego = hoy.plusDays(20)
        assertEquals("solo los días que no se abrió la app", listOf("bitcoin 20"), pide(luego, (0L..19).map { Precio(luego.minusDays(it), 6.0, "coingecko") }))
        assertEquals(emptyList<String>(), pide(luego, emptyList()))
    }

    @Test fun sinCotizarNoPreguntaElPrecioQueYaTiene() {
        inv.seguir(Activo("", TipoActivo.CRIPTO, "BTC", "Bitcoin", "bitcoin"))
        inv.actualizar(Falsa(mapOf("bitcoin" to 10.0)), hoy, cotizar = false)
        inv.actualizar(Falsa(mapOf("bitcoin" to 20.0)), hoy, cotizar = false)
        assertEquals("el primero sí, aunque esté cerrado", 10.0, inv.todas().single().precio(hoy)!!.valor, 0.0)
    }

    @Test fun loVistoNoSePideOtraVez() {
        val f = Falsa(emptyMap(), listOf(Precio(hoy, 5.0, "coingecko")))
        val vistas = mutableMapOf<String, List<Precio>>()
        repeat(2) { assertEquals(1, ConMemoria(f, hoy, vistas).historia("bitcoin", 365).size) }
        assertEquals(listOf("bitcoin 365"), f.pedidos)
        ConMemoria(f, hoy.plusDays(1), vistas).historia("bitcoin", 365)
        assertEquals("al otro día sí", 2, f.pedidos.size)
    }

    @Test fun horarioDeLaBolsa() {
        // El 24 de diciembre de 2026 es jueves.
        fun m(s: String) = java.time.LocalDateTime.parse("2026-12-$s").atZone(java.time.ZoneId.of("America/Mexico_City")).toInstant()
        assertTrue(huboBolsa(m("24T10:00"), m("24T10:30")))
        assertTrue("el cierre", huboBolsa(m("24T14:50"), m("24T20:00")))
        assertFalse("de noche", huboBolsa(m("24T17:00"), m("24T23:00")))
        assertFalse("hasta que abra", huboBolsa(m("24T17:00"), m("25T06:00")))
        assertTrue(huboBolsa(m("24T17:00"), m("25T09:00")))
        assertFalse("en fin de semana", huboBolsa(m("25T17:00"), m("27T20:00")))
        assertTrue(huboBolsa(m("25T17:00"), m("28T09:00")))
        assertTrue("nunca se ha preguntado", huboBolsa(java.time.Instant.EPOCH, m("26T12:00")))
    }

    @Test fun dataBursatil() {
        val urls = mutableListOf<String>()
        val d = DataBursatil("k".repeat(30), hoy) { u ->
            urls += u
            when {
                "/cotizaciones" in u -> """{"AC*":{"bmv":{"u":206.31,"f":"2027-03-09 14:00:00"},"biva":{"u":206.45,"f":"2027-03-08 14:00:00"}},"BRK/B*":{"bmv":{"u":0}}}"""
                "/indices" in u -> """{"IPC":{"e":"Indice de Precios Y Cotizaciones","u":57777.49,"a":57487.81,"f":"2027-03-09 18:54:00"}}"""
                "/historicos" in u -> """{"2027-03-08":[49.8,101269539.43],"2027-03-05":[50.21,9.9],"x":[1,1],"2027-03-04":[0,0]}"""
                "local" in u -> """{"AC":{"*":{"razon_social":"ARCA CONTINENTAL, S.A.B. DE C.V.","tipo_valor_id":"1","estatus":"ACTIVA"}},
                    "NAFTRAC":{"ISHRS":{"razon_social":"NACIONAL FINANCIERA","tipo_valor_id":"1B","estatus":"ACTIVA"}},"VIEJA":{"*":{"razon_social":"X","estatus":"CANCELADA"}}}"""
                else -> """{"GOOGL":{"*":{"razon_social":"ALPHABET INC","tipo_valor_id":"1A","estatus":"ACTIVA"}}}"""
            }
        }
        val p = d.actuales(listOf("AC*", "BRK/B*", "^IPC"))
        assertEquals(mapOf("AC*" to Precio(hoy.minusDays(1), 206.31, "databursatil"), "^IPC" to Precio(hoy.minusDays(1), 57777.49, "databursatil")), p)
        assertEquals(listOf(50.21, 49.8), d.historia("AC*", 365).map { it.valor })
        assertTrue("de un índice no hay historia", d.historia("^IPC", 365).isEmpty())
        val c = d.catalogo()
        assertEquals(setOf("AC Arca Continental ACCION", "NAFTRACISHRS Nacional Financiera FONDO", "GOOGL Alphabet ACCION", "IPC Indice de Precios Y Cotizaciones OTRO"),
            c.map { "${it.simbolo} ${it.nombre} ${it.tipo}" }.toSet())
        assertTrue(urls.all { it.startsWith("https://api.databursatil.com/v2/") })
        assertThrows(IllegalArgumentException::class.java) { d.historia("a&token=x y", 1) }
        for (r in listOf("\"199,500\"", "199500", "\"199500.0\"")) assertEquals(r, 199500L, DataBursatil("k", hoy) { """{"disponibles":$r}""" }.creditos())

        val archivo = java.io.File.createTempFile("bolsa", ".tsv").apply { deleteOnExit() }
        val g = CatalogoBolsa(archivo)
        g.guardar(c)
        for ((texto, espera) in listOf("ac" to "AC*", "arca" to "AC*", "ÁRCA con" to "AC*", "google" to "GOOGL*", "ipc" to "^IPC", "precios" to "^IPC")) {
            assertEquals(texto, espera, g.buscar(texto).first().id)
        }
        assertTrue(g.buscar("zzz").isEmpty())
        assertEquals(listOf("^IPC"), g.buscar("").map { it.id })
        assertFalse(g.viejo())
        g.borrar()
        assertTrue(g.viejo() && g.buscar("ac").isEmpty())
    }

    @Test fun laClaveDeLaBolsaNoSaleEnLosErrores() {
        val clave = "abcde12345".repeat(3)
        fun falla(f: (String) -> String) = assertThrows(IOException::class.java) { DataBursatil(clave, hoy, f).actuales(listOf("AC*")) }.message!!
        assertEquals("DataBursatil no reconoce tu clave", falla { throw FallaDeFuente(400, """{"Error":{"token":["malo"]}}""") })
        assertEquals("DataBursatil no reconoce tu clave", falla { """{"Error":{"token":["malo"]}}""" })
        for (m in listOf(falla { throw FallaDeFuente(500, "<html>$clave") }, falla { "<html>" }, falla { """{"Error":"$clave"}""" })) assertFalse(m, clave in m)
        assertEquals(clave, DataBursatil.revisar(" $clave\n"))
        assertThrows(IllegalArgumentException::class.java) { DataBursatil.revisar("$clave&x=1") }
    }

    // ---------- respaldo ----------

    /** Sincroniza los dos por turnos hasta que nadie tenga nada nuevo que contar. */
    private fun Libro.pasarA(b: Libro) = repeat(3) {
        for (l in listOf(this, b)) {
            val e = l.respaldo.porSubir()
            todasLasFilas = e + todasLasFilas.filter { f -> e.none { it.id == f.id } }
            l.aplicar(emptyList(), e, RespuestaHoja(e.map { it.id }.toSet(), emptyMap(), emptyList(), todasLasFilas))
        }
    }
    private var todasLasFilas = emptyList<Extra>()

    private fun Libro.foto() = inversiones.todas().map { Triple(it.activo, it.operaciones, it.precio(LocalDate.now())) } to movimientos.saldo()

    @Test fun lasInversionesPasanDeUnTelefonoAOtro() {
        val b = base().let { Esquema.create(it); Libro(it) }
        val nu = tarjeta(100000)
        val compra = inv.guardar(btc, op(5, UNIDAD, 40000, nu))
        val accion = Activo("", TipoActivo.ACCION, "WALMEX", "Walmart de México")
        inv.guardar(accion, op(5, 3 * UNIDAD, 18000))
        inv.ponerPrecio("accion:WALMEX", 61.5)
        libro.pasarA(b)
        assertEquals(libro.foto(), b.foto())
        assertEquals(0L, libro.cuantosPorSubir() + b.cuantosPorSubir())

        inv.borrarOperacion(compra)
        inv.borrar("accion:WALMEX")
        libro.pasarA(b)
        assertEquals(libro.foto(), b.foto())
        assertEquals(0L, b.cuantosPorSubir())

        // Se quita aquí, pero allá se le acaba de agregar algo: se conserva.
        inv.borrar("cripto:bitcoin")
        b.inversiones.guardar(b.inversiones.todas().single().activo, op(1, UNIDAD, 500))
        libro.pasarA(b)
        b.pasarA(libro)
        assertEquals(libro.foto(), b.foto())
        assertEquals(500L, inv.todas().single().posicion.costo)
    }

    @Test fun quitarLaTarjetaEnOtroTelefonoConservaLaCompra() {
        val b = base().let { Esquema.create(it); Libro(it) }
        val nu = tarjeta(100000)
        inv.guardar(btc, op(5, UNIDAD, 40000, nu))
        libro.pasarA(b)
        b.cuentas.quitar(nu)
        b.pasarA(libro)
        assertEquals(b.foto(), libro.foto())
        assertEquals("", inv.todas().single().operaciones.single().cuenta)
        assertNull(texto("SELECT 1 FROM pragma_foreign_key_check"))
    }

    @Test fun desdeLaVersion5() {
        val nu = tarjeta(100000)
        libro.cuentas.quitar(tarjetaExtra())
        val antes = libro.movimientos.saldo()
        listOf(
            "DROP TABLE antes", "ALTER TABLE quitado RENAME TO q", "CREATE TABLE quitado (id TEXT PRIMARY KEY NOT NULL, tipo TEXT NOT NULL CHECK (tipo IN ('cuenta', 'pase')))",
            "INSERT INTO quitado SELECT id, tipo FROM q", "DROP TABLE q",
            "INSERT INTO activo (id, tipo, simbolo, nombre, moneda) VALUES ('x', 'otro', 'X', 'X', 'MXN')",
            "INSERT INTO operacion (id, fecha, cuenta_id, activo_id, tipo, cantidad, moneda, centavos) VALUES ('o', '2027-01-01', '$nu', 'x', 'compra', 100, 'MXN', 500)",
        ).forEach { db.execute(null, it, 0) }
        sinVersion8(db)
        Esquema.migrate(db, 5, Esquema.version)
        assertEquals(antes.centavos - 500, libro.movimientos.saldo().centavos)
        assertEquals("o", inv.todas().single().operaciones.single().id)
        inv.guardar(btc, op(1, 1, 1))
        inv.borrar("x")
        assertEquals(antes, libro.movimientos.saldo())
        assertTrue(libro.respaldo.porSubir().any { it.tipo == "cuenta" && it.datos == null })
        assertNull(texto("SELECT 1 FROM pragma_foreign_key_check"))
    }
    private fun tarjetaExtra() = libro.cuentas.guardar(Cuenta(nombre = "Otra", tipo = TipoCuenta.DEBITO, centavos = 5))

    // ---------- turno ----------

    @Test fun elEnvioEnCursoNoSeCorta() {
        val t = Turno()
        assertTrue(t.pedir())
        var vueltas = 0
        t.correr {
            vueltas++
            if (vueltas == 1) repeat(5) { assertFalse(t.pedir()) }
            true
        }
        assertEquals("cinco peticiones son una vuelta más", 2, vueltas)
        assertTrue("al terminar hay que ponerlo en cola", t.pedir())
        t.correr { vueltas++; t.pedir(); false }
        assertEquals("si falla, se detiene", 3, vueltas)
        assertTrue(t.pedir())
        assertThrows(IllegalStateException::class.java) { t.correr { error("x") } }
        assertTrue(t.pedir())
    }

    @Test fun ningunaPeticionSePierde() {
        val t = Turno()
        var pendientes = 0
        val candado = Any()
        val fila = java.util.concurrent.Semaphore(0)
        val obrero = thread { while (true) { fila.acquire(); if (pendientes < 0) return@thread; t.correr { synchronized(candado) { pendientes = 0 }; true } } }
        repeat(20_000) { synchronized(candado) { pendientes++ }; if (t.pedir()) fila.release() }
        val limite = System.currentTimeMillis() + 5_000
        while (synchronized(candado) { pendientes } != 0 && System.currentTimeMillis() < limite) Thread.sleep(2)
        assertEquals(0, synchronized(candado) { pendientes })
        synchronized(candado) { pendientes = -1 }
        fila.release()
        obrero.join(1_000)
    }
}
