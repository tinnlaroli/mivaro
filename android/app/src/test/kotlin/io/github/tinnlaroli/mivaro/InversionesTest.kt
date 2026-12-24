package io.github.tinnlaroli.mivaro

import app.cash.sqldelight.db.QueryResult
import app.cash.sqldelight.driver.jdbc.sqlite.JdbcSqliteDriver
import io.github.tinnlaroli.mivaro.datos.Esquema
import io.github.tinnlaroli.mivaro.datos.Extra
import io.github.tinnlaroli.mivaro.datos.Libro
import io.github.tinnlaroli.mivaro.datos.RespuestaHoja
import io.github.tinnlaroli.mivaro.datos.precios.CoinGecko
import io.github.tinnlaroli.mivaro.datos.precios.FuentePrecio
import io.github.tinnlaroli.mivaro.datos.precios.Hallazgo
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

    private inner class Falsa(val precios: Map<String, Double>, val dias: List<Precio> = emptyList()) : FuentePrecio {
        override val nombre = "coingecko"
        val pedidos = mutableListOf<String>()
        override fun actuales(ids: List<String>) = precios.filterKeys { it in ids }
        override fun historia(id: String, dias: Int) = this.dias.also { pedidos += "$id $dias" }
        override fun buscar(texto: String) = emptyList<Hallazgo>()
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
        inv.actualizar(f, hoy) { !intentos.add(it) }
        val h = inv.todas().single { it.activo.simbolo == "BTC" }
        assertEquals(1500.0, h.precio(hoy)!!.valor, 0.0)
        assertEquals(1001.0, h.precio(hoy.minusDays(1))!!.valor, 0.0)
        assertEquals(listOf("bitcoin 11"), f.pedidos)
        inv.actualizar(f, hoy) { !intentos.add(it) }
        assertEquals("no la vuelve a pedir", 1, f.pedidos.size)
        assertEquals("la acción usa lo que costó", 60.0, inv.todas().single { it.activo.simbolo == "WALMEX" }.precio(hoy)!!.valor, 0.0)
    }

    @Test fun historiaIncompletaSePideUnaVez() {
        inv.guardar(btc, op(300, UNIDAD, 100000))
        val f = Falsa(emptyMap())
        val intentos = HashSet<String>()
        repeat(3) { inv.actualizar(f, hoy) { !intentos.add(it) } }
        assertEquals(listOf("bitcoin 301"), f.pedidos)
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
        assertEquals(mapOf("bitcoin" to 939511.25), g.actuales(listOf("bitcoin", "solana")))
        assertEquals(listOf(Hallazgo("bitcoin", "BTC", "Bitcoin")), g.buscar(" bit&ids=x "))
        assertEquals(listOf(11.5, 12.0), g.historia("bitcoin", 900).map { it.valor })
        assertTrue(urls.all { it.startsWith("https://api.coingecko.com/api/v3/") })
        assertTrue(urls[1].endsWith("query=bit%26ids%3Dx"))
        assertTrue(urls[2].endsWith("days=365"))
        assertThrows(IllegalArgumentException::class.java) { g.historia("a/b", 1) }
        assertThrows(IOException::class.java) { CoinGecko { "<html>" }.actuales(listOf("bitcoin")) }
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
