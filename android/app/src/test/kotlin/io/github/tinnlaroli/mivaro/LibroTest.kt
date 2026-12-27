package io.github.tinnlaroli.mivaro

import app.cash.sqldelight.db.QueryResult
import app.cash.sqldelight.driver.jdbc.sqlite.JdbcSqliteDriver
import io.github.tinnlaroli.mivaro.dominio.aviso.Textos
import io.github.tinnlaroli.mivaro.datos.ArchivoExcel
import io.github.tinnlaroli.mivaro.datos.ArchivoInvalido
import io.github.tinnlaroli.mivaro.datos.Cifrado
import io.github.tinnlaroli.mivaro.datos.Copia
import io.github.tinnlaroli.mivaro.datos.Esquema
import io.github.tinnlaroli.mivaro.datos.Extra
import io.github.tinnlaroli.mivaro.datos.HojaAppsScript
import io.github.tinnlaroli.mivaro.datos.HojaRechazo
import io.github.tinnlaroli.mivaro.datos.Libro
import io.github.tinnlaroli.mivaro.datos.Recibido
import io.github.tinnlaroli.mivaro.datos.RespuestaHoja
import io.github.tinnlaroli.mivaro.dominio.aviso.EstadoAviso
import io.github.tinnlaroli.mivaro.dominio.aviso.lectores.Lectores
import io.github.tinnlaroli.mivaro.dominio.diario.CatalogoInicial
import io.github.tinnlaroli.mivaro.dominio.diario.Cuenta
import io.github.tinnlaroli.mivaro.dominio.diario.Movimiento
import io.github.tinnlaroli.mivaro.dominio.diario.Sync
import io.github.tinnlaroli.mivaro.dominio.diario.TipoCuenta
import io.github.tinnlaroli.mivaro.dominio.diario.sinEmoji
import io.github.tinnlaroli.mivaro.dominio.dinero.DOLARES
import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero
import io.github.tinnlaroli.mivaro.datos.Categoria
import io.github.tinnlaroli.mivaro.dominio.plan.Aporte
import io.github.tinnlaroli.mivaro.dominio.plan.Cada
import io.github.tinnlaroli.mivaro.dominio.plan.Fijo
import io.github.tinnlaroli.mivaro.dominio.plan.Meta
import io.github.tinnlaroli.mivaro.dominio.plan.cuando
import io.github.tinnlaroli.mivaro.dominio.plan.fechas
import io.github.tinnlaroli.mivaro.dominio.plan.pendientes
import io.github.tinnlaroli.mivaro.sistema.Version
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate
import java.util.Properties

/** La base de verdad, en memoria: consultas, migración, avisos y la copia en la hoja. */
class LibroTest {
    private val db = JdbcSqliteDriver(JdbcSqliteDriver.IN_MEMORY, Properties().apply { put("foreign_keys", "true") })
    /** Sin la tarjeta de inicio, como quien ya la quitó. */
    private val libro by lazy { nuevo(db).also { db.execute(null, "DELETE FROM cuenta", 0) } }
    private val dia = 86_400_000L
    private val hoy = System.currentTimeMillis()
    private val fecha: LocalDate = LocalDate.now()

    private fun texto(sql: String): String? =
        db.executeQuery(null, sql, { c -> QueryResult.Value(if (c.next().value) c.getString(0) else null) }, 0).value

    private fun gasto(centavos: Long = 8500, categoria: String = CatalogoInicial.COMIDA, id: String = "", grupo: String = "") =
        Movimiento(id, fecha, "Tacos", categoria, false, Dinero(centavos), grupo = grupo)

    private fun avisar(texto: String, momento: Long = hoy, clave: String = "n", app: String = "Banco"): Long? =
        libro.avisos.recibir(Recibido(clave, "com.banco", app, texto, momento), Lectores.para(app).leer(texto))

    private fun hoja(vararg m: Movimiento, hechos: Set<String> = emptySet(), errores: Map<String, String> = emptyMap()) =
        RespuestaHoja(hechos, errores, m.toList())

    // ---------- movimientos ----------

    @Test fun guardarEditarYBorrar() {
        val m = libro.movimientos
        val sueldo = m.guardar(gasto(500000, CatalogoInicial.SUELDO).copy(ingreso = true))
        val id = m.guardar(gasto().copy(concepto = "  "))
        assertEquals(Dinero(491500), m.saldo())
        assertEquals("Sin concepto", m.todos().first { it.id == id }.concepto)
        m.guardar(gasto(10000, id = id, grupo = "Fiesta"))
        val editado = m.todos().first { it.id == id }
        assertEquals(listOf(10000L, "Fiesta", 2L), listOf(editado.monto.centavos, editado.grupo, editado.rev))
        m.borrar(sueldo)
        assertEquals(Dinero(-10000), m.saldo())
        assertEquals(1, m.todos().size)
        assertEquals("lo borrado también se sube", 2L, m.cuantosPorSubir())
        assertThrows(IllegalArgumentException::class.java) { m.guardar(gasto(0)) }
    }

    @Test fun saldoSinMovimientos() = assertEquals(Dinero(0), libro.movimientos.saldo())

    @Test fun ordenDelMasNuevoAlMasViejo() {
        val ids = listOf(0L, 5L, 0L).map { libro.movimientos.guardar(gasto().copy(fecha = fecha.minusDays(it))) }
        assertEquals(listOf(ids[2], ids[0], ids[1]), libro.movimientos.todos().map { it.id })
    }

    @Test fun categoriaNuevaQuedaDisponible() {
        assertEquals(CatalogoInicial.egresos, libro.catalogos.categorias().filter { !it.ingreso }.map { it.nombre })
        assertEquals(CatalogoInicial.grupos, libro.catalogos.grupos().map { it.nombre })
        assertTrue((libro.catalogos.categorias().map { it.icono } + libro.catalogos.grupos().map { it.icono }).none { it.isEmpty() })
        repeat(2) { libro.movimientos.guardar(gasto(categoria = "Mascotas")) }
        assertEquals(1, libro.catalogos.categorias().count { it.nombre == "Mascotas" })
        assertEquals("0", texto("SELECT revisar FROM categoria WHERE nombre='Mascotas'"))
    }

    @Test fun noSumaMonedasDistintas() {
        assertThrows(IllegalArgumentException::class.java) { Dinero(1) + Dinero(1, DOLARES) }
        assertEquals(Dinero(3), Dinero(1) + Dinero(2))
    }

    // ---------- cuentas ----------

    private fun tarjeta(nombre: String, centavos: Long, tipo: TipoCuenta = TipoCuenta.DEBITO) =
        libro.cuentas.guardar(Cuenta(nombre = nombre, tipo = tipo, digitos = "1234", centavos = centavos))

    private fun saldos() = libro.cuentas.todas().associate { it.nombre to it.centavos }

    @Test fun repartirNoCambiaElTotal() {
        libro.movimientos.guardar(gasto(500000, CatalogoInicial.SUELDO).copy(ingreso = true))
        val nu = tarjeta("Nu", 300000)
        val credito = tarjeta("Oro", -80000, TipoCuenta.CREDITO)
        assertEquals(mapOf("Nu" to 300000L, "Oro" to -80000L), saldos())
        assertEquals("la nueva va al frente", "Oro", libro.cuentas.todas().first().nombre)
        libro.cuentas.guardar(libro.cuentas.todas().first { it.id == nu }.copy(nombre = "Nu débito", centavos = 250000))
        libro.cuentas.pasar(nu, credito, 80000)
        assertEquals(mapOf("Nu débito" to 170000L, "Oro" to 0L), saldos())
        assertEquals(Dinero(500000), libro.movimientos.saldo())
        libro.cuentas.ordenar(listOf(credito, nu))
        assertEquals(listOf("Oro", "Nu débito"), libro.cuentas.todas().map { it.nombre })
    }

    @Test fun gastarConUnaTarjeta() {
        val nu = tarjeta("Nu", 100000)
        val id = libro.movimientos.guardar(gasto(25000).copy(cuenta = nu))
        assertEquals(mapOf("Nu" to 75000L), saldos())
        val m = libro.movimientos.todos().single()
        assertEquals(nu, m.cuenta)
        libro.movimientos.aplicar(listOf(m), hoja(m.copy(sync = Sync.LISTO, cuenta = "", concepto = "Desde la hoja"), hechos = setOf(id)))
        assertEquals("un script viejo no conoce la tarjeta y no debe borrarla", nu, libro.movimientos.todos().single().cuenta)
        libro.movimientos.guardar(m.copy(cuenta = ""))
        assertEquals(mapOf("Nu" to 100000L), saldos())
    }

    private fun cuadre(id: String, l: Libro = libro) = l.cuentas.cuadres().getValue(id)

    @Test fun cuadrarDiceLaDiferenciaSinCambiarNada() {
        val nu = tarjeta("Nu", 125000)
        assertEquals(-15000L, libro.cuentas.cuadrar(nu, 110000, false))
        assertEquals(mapOf("Nu" to 125000L), saldos())
        assertNull(cuadre(nu).cuando)
        libro.movimientos.guardar(gasto(15000).copy(cuenta = nu))
        assertEquals(0L, libro.cuentas.cuadrar(nu, 110000, false))
        assertEquals(LocalDate.now(), cuadre(nu).cuando)
        assertThrows(IllegalArgumentException::class.java) { libro.cuentas.cuadrar("no", 1, false) }
    }

    @Test fun loQueQuedaPorAclararNoTocaElTotalYSeVaAlAclararlo() {
        val nu = tarjeta("Nu", 125000)
        val total = libro.movimientos.saldo()
        assertEquals(-15000L, libro.cuentas.cuadrar(nu, 110000, true))
        assertEquals(listOf(mapOf("Nu" to 110000L), total, -15000L), listOf(saldos(), libro.movimientos.saldo(), cuadre(nu).diferencia))
        assertNull("no cuadró", cuadre(nu).cuando)
        assertEquals("no se muestra como un pase", 1, cuadre(nu).pases.size)
        val pases = { texto("SELECT COUNT(*) FROM pase") }
        val eran = pases()
        libro.cuentas.cuadrar(nu, 110000, true)
        assertEquals("repetir no la acumula", listOf(eran, "110000"), listOf(pases(), saldos()["Nu"].toString()))
        // Aparece una parte.
        libro.movimientos.guardar(gasto(10000).copy(cuenta = nu))
        assertEquals(-5000L, libro.cuentas.cuadrar(nu, 110000, true))
        assertEquals(listOf(110000L, -5000L), listOf(saldos()["Nu"], cuadre(nu).diferencia))
        libro.movimientos.guardar(gasto(5000).copy(cuenta = nu))
        assertEquals(0L, libro.cuentas.cuadrar(nu, 110000, false))
        assertEquals(listOf(110000L, 0L, LocalDate.now()), listOf(saldos()["Nu"], cuadre(nu).diferencia, cuadre(nu).cuando))
    }

    @Test fun cuadrarUnaDeudaConDineroDeMas() {
        val oro = tarjeta("Oro", -80000, TipoCuenta.CREDITO)
        assertEquals(30000L, libro.cuentas.cuadrar(oro, -50000, true))
        assertEquals(listOf(-50000L, 30000L), listOf(saldos()["Oro"], cuadre(oro).diferencia))
        libro.cuentas.quitar(oro)
        assertEquals("0", texto("SELECT COUNT(*) FROM pase"))
    }

    @Test fun losCuadresPasanDeUnTelefonoAOtro() {
        val h = HojaFalsa()
        val nu = tarjeta("Nu", 125000)
        val oro = tarjeta("Oro", 9000)
        libro.cuentas.cuadrar(nu, 125000, false)
        libro.cuentas.cuadrar(oro, 8000, true)
        assertEquals("", libro.sincronizar(h))
        assertEquals(0L, libro.cuantosPorSubir())
        val b = otroTelefono()
        assertEquals("", b.sincronizar(h))
        assertEquals(libro.foto(), b.foto())
        assertEquals(LocalDate.now(), cuadre(nu, b).cuando)
        // Allá se aclara una y se quita la otra.
        b.movimientos.guardar(gasto(1000).copy(cuenta = oro))
        assertEquals(0L, b.cuentas.cuadrar(oro, 8000, false))
        b.cuentas.quitar(nu)
        assertEquals("", b.sincronizar(h))
        assertEquals("", libro.sincronizar(h))
        assertEquals(b.foto(), libro.foto())
        assertEquals(listOf(mapOf("Oro" to 8000L), 0L), listOf(saldos(), cuadre(oro).diferencia))
        assertEquals("1", texto("SELECT COUNT(*) FROM corte"))
        // Si la pestaña se pierde, se vuelve a llenar.
        h.extras.clear()
        libro.sincronizar(h)
        libro.sincronizar(h)
        assertEquals(1, h.extras.values.count { it.getString("tipo") == "corte" })
    }

    // ---------- metas ----------

    private fun meta(id: String, l: Libro = libro) = l.metas.todas().first { it.id == id }

    @Test fun apartarNoMueveElDinero() {
        val nu = tarjeta("Nu", 100000)
        val saldo = libro.movimientos.saldo()
        val viaje = libro.metas.guardar(Meta(nombre = " Viaje ", objetivo = 80000, limite = fecha.plusMonths(4)))
        libro.metas.apartar(viaje, nu, 30000)
        val otro = libro.metas.apartar(viaje, nu, 20000)
        assertEquals(listOf("Viaje", 50000L, 80000L), meta(viaje).let { listOf(it.nombre, it.lleva, it.objetivo) })
        assertEquals("el saldo no cambia", listOf(100000L, saldo), listOf(saldos()["Nu"], libro.movimientos.saldo()))
        assertEquals(50000L, libro.metas.libre(nu))
        assertThrows("no se aparta dos veces lo mismo", IllegalArgumentException::class.java) { libro.metas.apartar(viaje, nu, 50001) }
        libro.metas.apartar(viaje, nu, -10000)
        assertThrows(IllegalArgumentException::class.java) { libro.metas.apartar(viaje, nu, -40001) }
        libro.metas.quitarAporte(otro)
        assertEquals(20000L, meta(viaje).lleva)
        // Se gastó dinero apartado: se nota porque lo libre queda negativo.
        libro.movimientos.guardar(gasto(95000).copy(cuenta = nu))
        assertEquals(-15000L, libro.metas.libre(nu))
    }

    @Test fun cumplirUnaMetaSueltaSuDinero() {
        val nu = tarjeta("Nu", 100000)
        val bici = libro.metas.guardar(Meta(nombre = "Bici", objetivo = 60000))
        libro.metas.apartar(bici, nu, 60000)
        libro.metas.terminar(bici, true)
        assertEquals(listOf(false, 60000L), meta(bici).let { listOf(it.activa, it.lleva) })
        assertEquals(100000L, libro.metas.libre(nu))
        assertThrows(IllegalArgumentException::class.java) { libro.metas.apartar(bici, nu, 1) }
        libro.metas.terminar(bici, false)
        assertEquals(40000L, libro.metas.libre(nu))
        libro.metas.quitar(bici)
        assertEquals(listOf(100000L, 0L), listOf(libro.metas.libre(nu), libro.metas.todas().size.toLong()))
    }

    @Test fun unaMetaNecesitaNombreYPuedeNoTenerTope() {
        assertThrows(IllegalArgumentException::class.java) { libro.metas.guardar(Meta(nombre = " ")) }
        assertThrows(IllegalArgumentException::class.java) { libro.metas.guardar(Meta(nombre = "x", objetivo = -1)) }
        val id = libro.metas.guardar(Meta(nombre = "Colchón"))
        assertEquals(listOf(0L, null), meta(id).let { listOf(it.objetivo, it.limite) })
        assertThrows(IllegalArgumentException::class.java) { libro.metas.guardar(Meta("no", "x")) }
    }

    // ---------- pagos fijos ----------

    private fun fijo(l: Libro = libro) = l.fijos.todos().single()

    @Test fun lasFechasDeUnFijo() {
        fun f(cada: Cada, desde: String, n: Int) = cada.fechas(LocalDate.parse(desde)).take(n).joinToString(" ") { it.toString().substring(5) }
        assertEquals("01-31 02-28 03-31", f(Cada.MES, "2027-01-31", 3))
        assertEquals("01-04 01-11", f(Cada.SEMANA, "2027-01-04", 2))
        assertEquals("01-15 01-31 02-15 02-28", f(Cada.QUINCENA, "2027-01-15", 4))
        assertEquals("01-20 02-05 02-20", f(Cada.QUINCENA, "2027-01-20", 3))
        assertEquals("02-29 02-28", f(Cada.ANIO, "2028-02-29", 2))
        val hoy = LocalDate.parse("2027-03-10")
        fun p(cada: Cada, desde: String, vararg hechas: String) = cada.pendientes(LocalDate.parse(desde), hechas.map(LocalDate::parse).toSet(), hoy).map { it.toString() }
        assertEquals(listOf("2027-03-05", "2027-04-05"), p(Cada.MES, "2026-01-05", "2027-02-05"))
        assertEquals("aunque falte mucho, se sabe cuál sigue", listOf("2028-01-05"), p(Cada.ANIO, "2027-01-05"))
        assertEquals(listOf("hoy", "mañana", "ayer", "en 3 días", "hace 2 días"), listOf(0L, 1, -1, 3, -2).map { cuando(hoy.plusDays(it), hoy) })
    }

    @Test fun registrarSaltarYDeshacerUnFijo() {
        val nu = tarjeta("Nu", 500000)
        val id = libro.fijos.guardar(Fijo(concepto = "Renta", categoria = CatalogoInicial.COMIDA, cuenta = nu, centavos = 280000, desde = fecha))
        assertEquals(fecha, fijo().fechas.first())
        val mov = libro.fijos.registrar(id, fecha)!!
        assertNull("dos toques no lo anotan dos veces", libro.fijos.registrar(id, fecha))
        assertEquals(listOf("Renta", 280000L, nu), libro.movimientos.todos().single().let { listOf(it.concepto, it.monto.centavos, it.cuenta) })
        assertFalse(fecha in fijo().fechas)
        libro.fijos.deshacer(id, fecha, mov)
        assertEquals(listOf(0, fecha), listOf(libro.movimientos.todos().size, fijo().fechas.first()))
        // Llegó más caro y se paga por adelantado.
        val sigue = fijo().fechas.first { it > fecha }
        libro.fijos.registrar(id, sigue, gasto(300000).copy(concepto = "Renta y agua"))
        libro.fijos.saltar(id, fecha)
        assertEquals(300000L, libro.movimientos.todos().single().monto.centavos)
        assertTrue(fijo().fechas.all { it > sigue })
        libro.fijos.registrar(id, fijo().fechas.first())
        assertEquals("lo adelantado se anota hoy", fecha, libro.movimientos.todos().first().fecha)
        libro.fijos.quitar(id)
        assertEquals(listOf(0, 2), listOf(libro.fijos.todos().size, libro.movimientos.todos().size))
    }

    @Test fun quitarUnaTarjetaOUnaCategoriaNoRompeElPlan() {
        val nu = tarjeta("Nu", 50000)
        val viaje = libro.metas.guardar(Meta(nombre = "Viaje"))
        libro.metas.apartar(viaje, nu, 20000)
        val gatos = libro.catalogos.guardarCategoria(Categoria(nombre = "Gatos", ingreso = false))
        libro.fijos.guardar(Fijo(concepto = "Croquetas", categoria = "Gatos", cuenta = nu, centavos = 100, desde = fecha))
        libro.catalogos.borrarCategoria(gatos)
        libro.cuentas.quitar(nu)
        assertEquals(0L, meta(viaje).lleva)
        assertEquals("", fijo().cuenta)
        assertFalse(fijo().categoria == "Gatos")
        assertNotNull(libro.fijos.registrar(fijo().id, fecha))
    }

    @Test fun metasYFijosPasanDeUnTelefonoAOtro() {
        val h = HojaFalsa()
        val nu = tarjeta("Nu", 50000)
        val viaje = libro.metas.guardar(Meta(nombre = "Viaje", icono = "airplane", color = "azul", objetivo = 90000, limite = fecha.plusMonths(3)))
        val bici = libro.metas.guardar(Meta(nombre = "Bici"))
        val aporte = libro.metas.apartar(viaje, nu, 20000)
        libro.metas.apartar(bici, nu, 5000)
        libro.catalogos.guardarCategoria(Categoria(nombre = "Gatos", ingreso = false))
        val pago = libro.fijos.guardar(Fijo(concepto = "Croquetas", categoria = "Gatos", cuenta = nu, centavos = 100, cada = Cada.SEMANA, desde = fecha))
        libro.fijos.saltar(pago, fecha)
        assertEquals("", libro.sincronizar(h))
        assertEquals(0L, libro.cuantosPorSubir())
        val b = otroTelefono()
        assertEquals("", b.sincronizar(h))
        fun plan(l: Libro) = listOf(l.metas.todas().map { it.copy(aportes = it.aportes.sortedBy(Aporte::id)) }.toSet(), l.fijos.todos().toSet())
        assertEquals(plan(libro), plan(b))
        assertFalse(fecha in fijo(b).fechas)
        // Allá se saca dinero, se cumple una y se quita la otra.
        b.metas.quitarAporte(aporte)
        b.metas.terminar(viaje, true)
        b.metas.quitar(bici)
        b.fijos.deshacer(pago, fecha, "")
        assertEquals("", b.sincronizar(h))
        assertEquals("", libro.sincronizar(h))
        assertEquals(plan(b), plan(libro))
        assertEquals(listOf(fecha, 0L), listOf(fijo().fechas.first(), meta(viaje).lleva))
        // Si la pestaña se pierde, se vuelve a llenar.
        h.extras.clear()
        repeat(2) { libro.sincronizar(h) }
        assertEquals(setOf("meta", "fijo"), h.extras.values.map { it.getString("tipo") }.filter { it in setOf("meta", "fijo", "aporte") }.toSet())
        // Y si allá se quita la tarjeta, aquí no queda nada apartado en ella.
        libro.metas.terminar(viaje, false)
        libro.metas.apartar(viaje, nu, 700)
        libro.sincronizar(h)
        b.sincronizar(h)
        b.cuentas.quitar(nu)
        b.fijos.quitar(pago)
        b.sincronizar(h)
        assertEquals("", libro.sincronizar(h))
        assertEquals(listOf(0L, 0L), listOf(meta(viaje).lleva, libro.fijos.todos().size.toLong()))
    }

    @Test fun laVersion8AceptaMetasYFijos() {
        val nu = tarjeta("Nu", 5000)
        sinVersion8(db)
        db.execute(null, "DROP TABLE quitado", 0)
        db.execute(null, "CREATE TABLE quitado (id TEXT PRIMARY KEY NOT NULL, tipo TEXT NOT NULL CHECK (tipo IN ('cuenta', 'pase', 'corte', 'limite', 'categoria', 'grupo', 'activo', 'operacion')))", 0)
        db.execute(null, "INSERT INTO quitado VALUES ('p', 'pase')", 0)
        Esquema.migrate(db, 7, Esquema.version)
        val m = libro.metas.guardar(Meta(nombre = "Viaje", color = "azul"))
        libro.metas.apartar(m, nu, 100)
        libro.metas.quitar(m)
        libro.fijos.quitar(libro.fijos.guardar(Fijo(concepto = "Luz", categoria = CatalogoInicial.COMIDA, centavos = 1, desde = fecha)))
        assertEquals("aporte,fijo,meta,pase", texto("SELECT group_concat(tipo) FROM (SELECT DISTINCT tipo FROM quitado ORDER BY tipo)"))
        assertEquals(mapOf("Nu" to 5000L), saldos())
    }

    @Test fun laVersion7ConservaLoQuitadoYAceptaCortes() {
        val nu = tarjeta("Nu", 5000)
        db.execute(null, "DROP TABLE quitado", 0)
        db.execute(null, "CREATE TABLE quitado (id TEXT PRIMARY KEY NOT NULL, tipo TEXT NOT NULL CHECK (tipo IN ('cuenta', 'pase', 'limite', 'categoria', 'grupo', 'activo', 'operacion')))", 0)
        db.execute(null, "INSERT INTO quitado VALUES ('p', 'pase')", 0)
        sinVersion8(db)
        Esquema.migrate(db, 6, Esquema.version)
        assertEquals(mapOf("Nu" to 5000L), saldos())
        libro.cuentas.cuadrar(nu, 5000, false)
        libro.cuentas.quitar(nu)
        assertEquals("corte,cuenta,pase", texto("SELECT group_concat(tipo) FROM (SELECT DISTINCT tipo FROM quitado ORDER BY tipo)"))
    }

    @Test fun quitarUnaTarjetaConservaLoDemas() {
        val nu = tarjeta("Nu", 100000)
        val otra = tarjeta("Otra", 5000)
        libro.cuentas.pasar(nu, otra, 20000)
        libro.cuentas.pasar(otra, nu, 1000)
        val id = libro.movimientos.guardar(gasto(25000).copy(cuenta = nu))
        libro.cuentas.quitar(nu)
        assertEquals(mapOf("Otra" to 24000L), saldos())
        assertEquals(listOf(id, ""), libro.movimientos.todos().single().let { listOf(it.id, it.cuenta) })
        assertEquals(Dinero(-25000), libro.movimientos.saldo())
        libro.movimientos.guardar(gasto(id = id).copy(cuenta = nu))
        assertEquals("deshacer con una tarjeta que ya no existe", "", libro.movimientos.todos().single().cuenta)
    }

    @Test fun tarjetasConDatosInvalidos() {
        val nu = tarjeta("Nu", 0)
        assertThrows(IllegalArgumentException::class.java) { tarjeta(" nu ", 0) }
        assertThrows(IllegalArgumentException::class.java) { tarjeta("  ", 0) }
        assertThrows(IllegalArgumentException::class.java) { libro.cuentas.pasar(nu, nu, 100) }
        assertThrows(IllegalArgumentException::class.java) {
            libro.cuentas.guardar(Cuenta(nombre = "Otra", tipo = TipoCuenta.DEBITO, digitos = "4111111111111111"))
        }
        assertEquals(1, libro.cuentas.todas().size)
    }

    @Test fun elBancoRecuerdaSuTarjeta() {
        val nu = tarjeta("Nu", 100000)
        val a = avisar("Pagaste \$120 en Tacos")!!
        assertEquals("", libro.avisos.uno(a)!!.cuenta)
        libro.avisos.registrar(a, gasto(12000).copy(cuenta = nu))
        val b = avisar("Pagaste \$90 en Pizza", clave = "b")!!
        assertEquals(nu, libro.avisos.uno(b)!!.cuenta)
        libro.avisos.registrar(b)
        assertEquals(mapOf("Nu" to 79000L), saldos())
    }

    // ---------- avisos ----------

    @Test fun registrarUnaSolaVez() {
        val id = avisar("Compraste con tarjeta $85.00\nComercio: DIDI RIDES")!!
        val a = libro.avisos.en(EstadoAviso.PENDIENTE).single()
        assertEquals(listOf("DIDI RIDES", CatalogoInicial.TRANSPORTE, "Salidas y transporte", ""), listOf(a.lugar, a.categoria, a.grupo, a.duda))
        assertTrue(libro.avisos.registrar(id))
        assertFalse(libro.avisos.registrar(id))
        libro.avisos.descartar(id)
        assertEquals(EstadoAviso.REGISTRADO, libro.avisos.uno(id)!!.estado)
        val m = libro.movimientos.todos().single()
        assertEquals(listOf("DIDI RIDES", "Detectado de Banco", Dinero(8500)), listOf(m.concepto, m.notas, m.monto))
        assertEquals(m.id, texto("SELECT mov_id FROM aviso"))
        libro.movimientos.guardar(m.copy(concepto = "Taxi"))
        assertEquals("editar no rompe el enlace", m.id, texto("SELECT mov_id FROM aviso"))
    }

    @Test fun mismaNotificacionNoSeRepite() {
        val t = "Pagaste \$120 en Tacos El Güero"
        assertNotNull(avisar(t))
        assertNull(avisar(t))
        assertNull("actualizada un minuto después", avisar(t, hoy + 60_000))
        val otra = avisar(t, hoy + 60_000, clave = "otra")!!
        assertEquals("Puede estar repetido: hay otro por el mismo monto", libro.avisos.uno(otra)!!.duda)
        assertEquals("", libro.avisos.uno(avisar(t, hoy + 3 * dia)!!)!!.duda)
    }

    @Test fun repetidoDeAlgoYaAnotado() {
        libro.movimientos.guardar(gasto(12000))
        assertTrue(libro.avisos.uno(avisar("Pagaste \$120 en Tacos")!!)!!.duda.startsWith("Puede estar repetido"))
        assertEquals("", libro.avisos.uno(avisar("Recibiste de otro banco $120", clave = "b", momento = hoy + 2 * 3_600_000)!!)!!.duda)
    }

    @Test fun dolaresPidenElMontoEnPesos() {
        val id = avisar("Has pagado $20.49 USD a Hostinger")!!
        assertTrue(libro.avisos.uno(id)!!.enDolares)
        assertFalse(libro.avisos.registrar(id))
        assertTrue(libro.avisos.registrar(id, gasto(37000)))
        assertEquals(Dinero(-37000), libro.movimientos.saldo())
    }

    @Test fun recuerdaLaCorreccion() {
        val id = avisar("Pagaste \$120 en Tacos El Güero")!!
        libro.avisos.registrar(id, gasto(12000, "Antojos", grupo = "Fiesta").copy(concepto = "Cena"))
        val a = libro.avisos.uno(avisar("Pagaste \$90 en TACOS EL GÜERO".replace("Ü", "ü"), clave = "b")!!)!!
        assertEquals(listOf("Cena", "Antojos", "Fiesta"), listOf(a.lugar, a.categoria, a.grupo))
    }

    @Test fun ingresoRetiroYAhorro() {
        libro.avisos.registrar(avisar("Recibiste de otro banco $2,000")!!)
        val retiro = avisar("Retiraste en cajero $500", clave = "r")!!
        assertTrue(libro.avisos.uno(retiro)!!.duda.startsWith("Es retiro"))
        libro.avisos.registrar(retiro)
        assertEquals(Dinero(150000), libro.movimientos.saldo())
        assertEquals(listOf("Retiro de efectivo", "Movimiento de Banco"), libro.movimientos.todos().map { it.concepto })
        assertTrue(libro.avisos.uno(avisar("Transferencia enviada por $1,300", clave = "f", app = "Finsus")!!)!!.duda.startsWith("Parece un pase"))
    }

    @Test fun loNoEntendidoSeMuestraYSePuedeAnotar() {
        val id = avisar("Tu saldo es $900")!!
        assertEquals(id, libro.avisos.en(EstadoAviso.NO_ENTENDIDO).single().id)
        assertFalse(libro.avisos.registrar(id))
        libro.avisos.descartar(id)
        assertEquals("sin_motivo", texto("SELECT motivo FROM aviso"))
        assertTrue(libro.avisos.registrar(id, gasto()))
    }

    @Test fun elTextoSeOlvidaALos90Dias() {
        val decidido = avisar("Pagaste \$120 en Tacos", hoy - dia)!!
        val pendiente = avisar("Pagaste \$130 en Tacos", hoy - dia, clave = "b")!!
        libro.avisos.descartar(decidido)
        avisar("Pagaste \$1 en Tacos", hoy + 89 * dia, clave = "c")
        assertFalse(libro.avisos.uno(decidido)!!.texto.isEmpty())
        avisar("Pagaste \$2 en Tacos", hoy + 91 * dia, clave = "d")
        assertEquals("", libro.avisos.uno(decidido)!!.texto)
        assertFalse(libro.avisos.uno(pendiente)!!.texto.isEmpty())
    }

    // ---------- hoja ----------

    @Test fun subirYBajar() {
        val m = libro.movimientos
        val aviso = avisar("Pagaste \$120 en Tacos El Güero")!!
        libro.avisos.registrar(aviso)
        val a = m.todos().single().id
        val b = m.guardar(gasto(200))
        val c = m.guardar(gasto(300))
        m.borrar(c)
        val enviados = m.porSubir()
        m.guardar(gasto(999, id = b)) // cambia mientras viajaba
        m.aplicar(
            enviados,
            hoja(gasto(12000, "Comda", a), gasto(200, id = b), gasto(400, id = "nuevo", grupo = "Casa"), hechos = setOf(a, b, c)),
        )
        val quedan = m.todos().associateBy { it.id }
        assertEquals(setOf(a, b, "nuevo"), quedan.keys)
        assertEquals("gana lo cambiado aquí", listOf(999L, Sync.SUBIR), quedan[b]!!.let { listOf(it.monto.centavos, it.sync) })
        assertEquals("Comda", quedan[a]!!.categoria)
        assertEquals("1", texto("SELECT revisar FROM categoria WHERE nombre='Comda'"))
        assertEquals("bajar no rompe el enlace", a, texto("SELECT mov_id FROM aviso"))
        assertEquals(listOf(b), m.porSubir().map { it.id })
        m.aplicar(emptyList(), hoja())
        assertEquals("lo quitado en la hoja se quita aquí, salvo lo que falta subir", listOf(b), m.todos().map { it.id })
        assertEquals("la decisión se conserva", EstadoAviso.REGISTRADO, libro.avisos.uno(aviso)!!.estado)
    }

    @Test fun elErrorQuedaEnSuMovimiento() {
        val m = libro.movimientos
        val id = m.guardar(gasto())
        m.aplicar(m.porSubir(), hoja(errores = mapOf(id to "La pestaña está llena")))
        assertEquals(listOf("La pestaña está llena", Sync.SUBIR), m.todos().single().let { listOf(it.error, it.sync) })
    }

    @Test fun contratoConLaHoja() {
        val c = HojaAppsScript.escribir("k", listOf(gasto(id = "a").copy(sync = Sync.BORRAR))).getJSONArray("cambios").getJSONObject(0)
        assertEquals(setOf("id", "borrar", "fecha", "concepto", "categoria", "grupo", "ingreso", "centavos", "notas", "cuenta"), c.keys().asSequence().toSet())
        assertTrue(c.getBoolean("borrar"))
        val r = HojaAppsScript.leer(JSONObject("""{"ok":true,"hechos":["a"],"errores":{"b":"causa"},"movimientos":[
            {"id":"x","fecha":"2027-01-15","concepto":"Taxi","categoria":"T","ingreso":false,"centavos":8500,"notas":"","grupo":"","cuenta":""}]}"""))
        assertEquals(setOf("a"), r.hechos)
        assertEquals(mapOf("b" to "causa"), r.errores)
        assertEquals(Sync.LISTO, r.movimientos.single().sync)
        assertThrows(HojaRechazo::class.java) { HojaAppsScript.leer(JSONObject("""{"ok":false,"error":"clave"}""")) }
    }

    @Test fun contratoConLasPantallas() {
        libro.movimientos.guardar(movimientoDe(JSONObject(
            """{"id":"","fecha":"2027-01-15","concepto":"Pan","categoria":"Comida","ingreso":false,"centavos":500,"notas":"","grupo":""}""")))
        val m = libro.movimientos.todos().single().aJson()
        assertEquals(setOf("id", "fecha", "concepto", "categoria", "ingreso", "centavos", "notas", "grupo", "sync", "error", "cuenta"), m.keys().asSequence().toSet())
        assertEquals(listOf<Any>(0, 1, 500L), listOf(m["ingreso"], m["sync"], m["centavos"]))
        val a = libro.avisos.uno(avisar("Has pagado $20.49 USD a Hostinger")!!)!!.aJson()
        assertEquals(listOf<Any>("GASTO", 1, 2049L), listOf(a["tipo"], a["dolares"], a["centavos"]))
        assertEquals(
            setOf("id", "app", "texto", "momento", "tipo", "centavos", "lugar", "categoria", "grupo", "dolares", "aviso", "cuenta"), a.keys().asSequence().toSet())
    }

    // ---------- versiones ----------

    @Test fun compararVersiones() {
        for ((a, b) in listOf("0.3.0" to "0.2.0", "0.10.0" to "0.9.9", "1.0" to "0.9.9", "0.3.1" to "0.3")) {
            assertTrue("$a > $b", Version.esPosterior(a, b))
            assertFalse("$b > $a", Version.esPosterior(b, a))
        }
        assertFalse(Version.esPosterior("0.3", "0.3.0"))
    }

    @Test fun soloAceptaInstaladoresDeEsteRepo() {
        val huella = "a".repeat(64)
        fun respuesta(url: String, digest: String = "sha256:$huella", tag: String = "v0.3.0") = Version.deGitHub(JSONObject(
            """{"tag_name":"$tag","body":"Cambios","assets":[{"browser_download_url":"$url.sha256","digest":"$digest","size":1},
            {"browser_download_url":"$url","digest":"$digest","size":9}]}"""))
        val bueno = "https://github.com/tinnlaroli/mivaro/releases/download/v0.3.0/mivaro-0.3.0.apk"
        val v = respuesta(bueno)!!
        assertEquals(listOf("0.3.0", "Cambios", bueno, 9L, huella), listOf(v.numero, v.notas, v.url, v.bytes, v.sha256))
        assertEquals(v, Version.deJson(v.aJson()))
        assertNull(respuesta("https://github.com/otra/mivaro/releases/download/v0.3.0/mivaro.apk"))
        assertNull("sin huella no se puede comprobar", respuesta(bueno, digest = ""))
        assertNull(respuesta(bueno, tag = "prueba"))
    }

    // ---------- migración ----------

    @Test fun migraLaVersion1() {
        val v1 = LibroTest::class.java.getResource("/esquema-1.sql")!!.readText().lines().filterNot { it.startsWith("--") }.joinToString("\n")
        (v1.split(';') + listOf(
            "INSERT INTO mov VALUES('a','2026-12-01','Nómina','\uD83D\uDCBC Sueldo',1,500000,'nota','',0,4,'')",
            "INSERT INTO mov VALUES('b','2026-12-02','Tacos','\uD83C\uDF57 Comida',0,12000,'','Fiesta',1,2,'falló')",
            "INSERT INTO mov VALUES('c','2026-12-03','Croquetas','Mascotas',0,3000,'','',2,1,'')",
            "INSERT INTO det(clave,app,texto,momento,tipo,centavos,lugar,categoria,grupo,dolares,estado) VALUES('k','B','t',5,'GASTO',100,'X','\uD83C\uDF57 Comida','',1,'pendiente')",
            "INSERT INTO det(clave,app,texto,momento,tipo,centavos,lugar,categoria,grupo,dolares,estado) VALUES('l','B','t',6,'RETIRO',100,'','\uD83D\uDCB8 Efectivo','',0,'ignorado')",
            "INSERT INTO regla VALUES('tacos el güero','Cena','\uD83C\uDF57 Comida','Fiesta')",
        )).filter { it.isNotBlank() }.forEach { db.execute(null, it, 0) }
        Esquema.migrate(db, 1, Esquema.version)
        val l = Libro(db)
        assertEquals(Dinero(488000), l.movimientos.saldo())
        val b = l.movimientos.todos().first { it.id == "b" }
        assertEquals(listOf("Comida", "Fiesta", Sync.SUBIR, 2L, "falló"), listOf(b.categoria, b.grupo, b.sync, b.rev, b.error))
        assertEquals("lo borrado sin subir se conserva", 2L, l.movimientos.cuantosPorSubir())
        assertTrue(l.avisos.en(EstadoAviso.PENDIENTE).single().enDolares)
        assertEquals(CatalogoInicial.egresos + "Mascotas", l.catalogos.categorias().filter { !it.ingreso }.map { it.nombre })
        val comida = l.catalogos.categorias().first { it.nombre == "Comida" }
        assertEquals(listOf("Casa y comida", "fork-knife"), listOf(comida.grupo, comida.icono))
        val t = "Pagaste \$90 en Tacos El Güero"
        val id = l.avisos.recibir(Recibido("n", "p", "Banco", t, hoy), Lectores.para("Banco").leer(t))!!
        assertEquals("Cena", l.avisos.uno(id)!!.lugar)
        assertNull(texto("SELECT 1 FROM sqlite_master WHERE substr(name, -3) = '_v1'"))
        assertNull(texto("SELECT 1 FROM pragma_foreign_key_check"))
    }

    @Test fun laVersion3SeparaElEmojiSinPerderNada() {
        val tacos = libro.movimientos.guardar(gasto())
        val perro = libro.movimientos.guardar(gasto(300, "Mascotas"))
        val id = avisar("Pagaste \$120 en Tacos El Güero")!!
        // Como quedaba en la versión 2: el emoji dentro del nombre y sin icono.
        listOf(
            "DROP TABLE antes", "DROP TABLE quitado", "DROP TABLE pista", "ALTER TABLE cuenta DROP COLUMN diseno",
            "UPDATE categoria SET icono = ''", "UPDATE grupo SET icono = ''",
            "UPDATE categoria SET nombre = '\uD83C\uDF57 Comida' WHERE nombre = 'Comida'",
            "UPDATE grupo SET nombre = '\uD83D\uDED2 Casa y comida' WHERE nombre = 'Casa y comida'",
            "INSERT INTO categoria (id, nombre, ingreso) VALUES ('doble', '\uD83D\uDC36 Mascotas', 0)",
            "INSERT INTO limite (id, categoria_id, moneda, centavos) SELECT 'l' || id, id, 'MXN', 100 FROM categoria WHERE nombre LIKE '%Mascotas'",
        ).forEach { db.execute(null, it, 0) }
        db.execute(null, "UPDATE mov SET categoria_id = 'doble' WHERE id = '$perro'", 0)
        sinVersion8(db)
        Esquema.migrate(db, 2, Esquema.version)
        val porId = libro.movimientos.todos().associate { it.id to it.categoria }
        assertEquals(mapOf(tacos to "Comida", perro to "Mascotas"), porId)
        assertEquals("Casa y comida", libro.catalogos.categorias().first { it.nombre == "Comida" }.grupo)
        assertEquals(CatalogoInicial.egresos + "Mascotas", libro.catalogos.categorias().filter { !it.ingreso }.map { it.nombre })
        assertEquals("1", texto("SELECT COUNT(*) FROM limite"))
        assertTrue(libro.avisos.registrar(id))
        assertNull(texto("SELECT 1 FROM pragma_foreign_key_check"))
    }

    @Test fun laHojaPuedeSeguirConEmojis() {
        val antes = libro.catalogos.categorias().size
        libro.movimientos.aplicar(emptyList(), hoja(gasto(categoria = "\uD83C\uDF57 Comida", id = "x", grupo = "\uD83D\uDED2 Casa y comida")))
        assertEquals(listOf("Comida", "Casa y comida"), libro.movimientos.todos().single().let { listOf(it.categoria, it.grupo) })
        assertEquals("no se repite la categoría", antes, libro.catalogos.categorias().size)
        assertEquals(listOf("Regalos", "Café & más", "\uD83C\uDF81"), listOf("\uD83C\uDF81 Regalos", "Café & más", "\uD83C\uDF81").map(::sinEmoji))
    }

    // ---------- archivo de Excel ----------

    private fun excel(nombre: String) = java.io.File("../../plantilla/$nombre").inputStream().use(ArchivoExcel::leer)

    @Test fun laPlantillaSeEntiendeYEmpiezaVacia() {
        val c = excel("MiVaro-plantilla.xlsx")
        assertEquals(0, c.movimientos.size)
        assertEquals(0L, c.inicial)
    }

    @Test fun importaElEjemploUnaSolaVez() {
        val c = excel("MiVaro-ejemplo.xlsx")
        val n = c.movimientos.size
        assertTrue("$n movimientos", n > 100)
        assertEquals(n, libro.movimientos.importar(c.movimientos, conectado = false))
        assertEquals("sin hoja no queda nada por subir", 0L, libro.movimientos.cuantosPorSubir())
        assertEquals(0, libro.movimientos.importar(c.movimientos, conectado = false))
        val primero = libro.movimientos.todos().last { it.ingreso }
        assertEquals(listOf(LocalDate.of(2027, 1, 1), "Sueldo", 650000L), listOf(primero.fecha, primero.categoria, primero.monto.centavos))
        assertTrue("no crea categorías", libro.catalogos.categorias().size == CatalogoInicial.ingresos.size + CatalogoInicial.egresos.size)
    }

    private fun excelTramposo(celdas: String, antes: String = "", juego: java.nio.charset.Charset = Charsets.UTF_8): java.io.InputStream {
        val s = java.io.ByteArrayOutputStream()
        java.util.zip.ZipOutputStream(s).use { z ->
            fun parte(n: String, x: String, j: java.nio.charset.Charset = Charsets.UTF_8) { z.putNextEntry(java.util.zip.ZipEntry(n)); z.write(x.toByteArray(j)) }
            parte("xl/workbook.xml", "<workbook><sheets><sheet name='Enero 2027' r:id='a'/></sheets></workbook>")
            parte("xl/_rels/workbook.xml.rels", "<Relationships><Relationship Id='a' Target='h.xml'/></Relationships>")
            parte("xl/h.xml", "$antes<worksheet><row>$celdas</row></worksheet>", juego)
        }
        return s.toByteArray().inputStream()
    }

    @Test(timeout = 20_000) fun unExcelTramposoNoTrabaLaApp() {
        fun celda(r: String, v: String) = "<c r='$r' t='str'><v>$v</v></c>"
        assertEquals(1250L, ArchivoExcel.leer(excelTramposo(celda("E7", "12.50"))).movimientos.single().monto.centavos)
        // Un número que ocupa pocas letras, pero que escrito completo no cabe en el teléfono.
        for (n in listOf("1E999999999", "1E-999999999", "9".repeat(30))) assertTrue(ArchivoExcel.leer(excelTramposo(celda("E7", n))).movimientos.isEmpty())
        assertTrue(ArchivoExcel.leer(excelTramposo(celda("E99999999999", "5"))).movimientos.isEmpty())
        val bomba = "<!DOCTYPE x [<!ENTITY a 'ja'><!ENTITY b '&a;&a;&a;'>]>"
        for (j in listOf(Charsets.UTF_8, Charsets.UTF_16)) assertThrows(ArchivoInvalido::class.java) { ArchivoExcel.leer(excelTramposo(celda("B7", "&b;"), bomba, j)) }
    }

    @Test(timeout = 60_000) fun unRespaldoInfladoNoLlenaLaMemoria() {
        val s = java.io.ByteArrayOutputStream()
        java.util.zip.GZIPOutputStream(s).use { z -> val b = ByteArray(1 shl 20); repeat(200) { z.write(b) } }
        assertThrows(ArchivoInvalido::class.java) { libro.copia.abrir(io.github.tinnlaroli.mivaro.datos.Cifrado.cerrar(s.toByteArray(), "caballo azul", 1000), "caballo azul") }
    }

    @Test fun lasClavesSeGuardanCifradas() {
        fun llave() = javax.crypto.KeyGenerator.getInstance("AES").apply { init(256) }.generateKey()
        val una = llave()
        val caja = io.github.tinnlaroli.mivaro.datos.Caja { una }
        val c = caja.cerrar("clave ñ")
        assertFalse("clave" in c)
        assertEquals("clave ñ", caja.abrir(c))
        assertFalse("dos veces lo mismo no se ve igual", c == caja.cerrar("clave ñ"))
        assertThrows(Exception::class.java) { io.github.tinnlaroli.mivaro.datos.Caja(::llave).abrir(c) }
        assertThrows(Exception::class.java) { caja.abrir(c.replaceRange(20, 21, if (c[20] == 'A') "B" else "A")) }
    }

    @Test fun archivosQueNoSirven() {
        assertThrows(ArchivoInvalido::class.java) { ArchivoExcel.leer("hola".byteInputStream()) }
        assertThrows(ArchivoInvalido::class.java) { ArchivoExcel.leer(java.io.File("build.gradle.kts").inputStream()) }
    }

    @Test fun conectarLaHojaNoRepiteLoImportado() {
        val m = libro.movimientos
        val pan = gasto(500, "\uD83C\uDF57 Comida").copy(concepto = "Pan")
        val archivo = listOf(pan, pan, gasto(900), gasto(1000), gasto(1100), gasto(1200))
        assertEquals(6, m.importar(archivo, conectado = false))
        fun con(c: Long) = m.todos().first { it.monto.centavos == c }
        m.guardar(con(900).copy(concepto = "Editado")) // antes de conectar
        m.borrar(con(1000).id)
        assertTrue(m.faltaUnir())
        // La hoja tiene todo menos el de 1200, con sus propios ids.
        val hoja = archivo.dropLast(1).mapIndexed { i, x -> x.copy(id = "h$i", sync = Sync.LISTO) }
        m.aplicar(emptyList(), hoja(*hoja.toTypedArray()))
        assertFalse(m.faltaUnir())
        assertEquals(listOf("h0", "h1"), m.todos().filter { it.concepto == "Pan" }.map { it.id }.sorted())
        val suben = m.porSubir().associateBy { it.monto.centavos }
        assertEquals(setOf(900L, 1000L, 1200L), suben.keys)
        assertEquals(listOf("h2", "Editado"), suben[900L]!!.let { listOf(it.id, it.concepto) })
        assertEquals(listOf("h3", Sync.BORRAR), suben[1000L]!!.let { listOf(it.id, it.sync) })
        assertEquals(5, m.todos().size)
        assertEquals("ya estaba todo", 0, m.importar(hoja.take(2) + hoja[4], conectado = true))
    }

    // ---------- respaldo de tarjetas, pases y límites ----------

    /** Se porta como Codigo.gs: guarda lo que llega y devuelve todo. El JSON va y viene de verdad. */
    /** [renombra]: como el script actual, que cambia el nombre en las filas; los anteriores no lo hacían. */
    private class HojaFalsa(val renombra: Boolean = false) {
        val recibidos = mutableListOf<String>()
        val movs = LinkedHashMap<String, JSONObject>()
        val extras = LinkedHashMap<String, JSONObject>()

        private fun filas(p: JSONObject, clave: String) = p.getJSONArray(clave).let { l -> (0 until l.length()).map(l::getJSONObject) }

        fun recibir(p: JSONObject): RespuestaHoja {
            val hechos = org.json.JSONArray()
            if (renombra) for (e in filas(p, "extras")) if (e.getString("tipo") in listOf("categoria", "grupo")) {
                val antes = extras[e.getString("id")]?.getJSONObject("datos")?.optString("nombre").orEmpty()
                val ahora = e.getJSONObject("datos").optString("nombre")
                if (antes.isNotEmpty() && ahora.isNotEmpty()) for (m in movs.values) if (m.getString(e.getString("tipo")) == antes) m.put(e.getString("tipo"), ahora)
            }
            filas(p, "cambios").mapTo(recibidos) { it.getString("id") }
            for (c in filas(p, "cambios")) c.let {
                if (it.getBoolean("borrar")) movs.remove(it.getString("id")) else movs[it.getString("id")] = it
                hechos.put(it["id"])
            }
            for (e in filas(p, "extras")) e.let { extras[it.getString("id")] = it; hechos.put(it["id"]) }
            return HojaAppsScript.leer(JSONObject(JSONObject().put("ok", true).put("hechos", hechos).put("errores", JSONObject())
                .put("movimientos", org.json.JSONArray(movs.values)).put("extras", org.json.JSONArray(extras.values)).toString()))
        }
    }

    private fun otroTelefono(): Libro {
        return nuevo()
    }

    private fun Libro.sincronizar(h: HojaFalsa): String =
        sincronizar({ m, e -> h.recibir(HojaAppsScript.escribir("k", m, e)) })!!

    private fun Libro.foto() = listOf(
        cuentas.cuadres().mapValues { (_, q) -> listOf(q.cuando, q.diferencia, q.pases.map { listOf(it.fecha, it.centavos, it.otra) }.toSet()) },
        cuentas.todas().map { listOf(it.id, it.nombre, it.tipo, it.color, it.digitos, it.centavos, it.diseno) }.toSet(),
        catalogos.categorias().map { it.copy(revisar = false) }.toSet(), catalogos.grupos().map { it.copy(revisar = false) }.toSet(),
        catalogos.limites(), movimientos.saldo(), movimientos.todos().map { listOf(it.id, it.cuenta, it.categoria, it.grupo) }.toSet(),
    )

    @Test fun unTelefonoNuevoRecuperaTodo() {
        val h = HojaFalsa()
        val nu = tarjeta("Nu", 300000)
        val oro = tarjeta("Oro", -80000, TipoCuenta.CREDITO)
        libro.cuentas.pasar(nu, oro, 5000)
        libro.catalogos.ponerLimite("Comida", 150000)
        libro.movimientos.guardar(gasto(25000).copy(cuenta = nu))
        assertTrue(libro.cuantosPorSubir() > 0)
        assertEquals("", libro.sincronizar(h))
        assertEquals(0L, libro.cuantosPorSubir())
        assertEquals("Nu", h.movs.values.single().getString("cuenta"))

        val nuevo = otroTelefono()
        assertEquals("", nuevo.sincronizar(h))
        assertEquals(libro.foto(), nuevo.foto())
        assertEquals(mapOf("Nu" to 270000L, "Oro" to -75000L), saldos())
        assertEquals("recuperar no deja nada por subir", 0L, nuevo.cuantosPorSubir())
        nuevo.sincronizar(h)
        assertEquals("repetir no cambia nada", libro.foto(), nuevo.foto())
    }

    @Test fun losCambiosPasanDeUnTelefonoAOtro() {
        val h = HojaFalsa()
        val nu = tarjeta("Nu", 300000)
        val otra = tarjeta("Otra", 1000)
        libro.cuentas.pasar(nu, otra, 20000)
        val gasto = libro.movimientos.guardar(gasto(25000).copy(cuenta = nu))
        libro.catalogos.ponerLimite("Comida", 100)
        libro.sincronizar(h)
        val b = otroTelefono().also { it.sincronizar(h) }

        b.cuentas.guardar(b.cuentas.todas().first { it.id == otra }.copy(nombre = "Ahorro", centavos = 50000))
        b.cuentas.quitar(nu)
        b.catalogos.ponerLimite("Comida", 0)
        b.sincronizar(h)
        libro.sincronizar(h)
        assertEquals(b.foto(), libro.foto())
        assertEquals(mapOf("Ahorro" to 50000L), saldos())
        assertEquals("", libro.movimientos.todos().single { it.id == gasto }.cuenta)
        assertEquals("", h.movs.getValue(gasto).getString("cuenta"))
        assertTrue(libro.catalogos.limites().isEmpty())
        // Volver a poner un límite que se había quitado.
        libro.catalogos.ponerLimite("Comida", 200)
        libro.sincronizar(h)
        b.sincronizar(h)
        assertEquals(mapOf("Comida" to 200L), b.catalogos.limites())
        assertNull(texto("SELECT 1 FROM pragma_foreign_key_check"))
    }

    @Test fun siLaPestanaAppSePierdeElTelefonoLaVuelveALlenar() {
        val h = HojaFalsa()
        val nu = tarjeta("Nu", 300000)
        libro.movimientos.guardar(gasto(100).copy(cuenta = nu))
        libro.catalogos.ponerLimite("Comida", 100)
        libro.sincronizar(h)
        val antes = libro.foto()
        val extras = h.extras.size
        h.extras.clear()
        libro.sincronizar(h)
        assertEquals(antes, libro.foto())
        assertEquals(extras, h.extras.size)
        assertEquals(0L, libro.cuantosPorSubir())
    }

    @Test fun conUnScriptViejoNoSePierdeNadaYSeAvisa() {
        tarjeta("Nu", 300000)
        val antes = libro.foto()
        val e = libro.respaldo.porSubir()
        val r = libro.aplicar(emptyList(), e, RespuestaHoja(e.map { it.id }.toSet(), emptyMap(), emptyList(), null))
        assertTrue(r.error.contains("script"))
        assertEquals(antes, libro.foto())
        assertEquals(e.size, libro.respaldo.porSubir().size)
    }

    @Test fun loQueCambiaDuranteElEnvioSeVuelveASubir() {
        val h = HojaFalsa()
        val nu = tarjeta("Nu", 1000)
        libro.catalogos.ponerLimite("Comida", 100)
        val gasto = libro.movimientos.guardar(gasto(100).copy(cuenta = nu))
        val e = libro.respaldo.porSubir()
        val m = libro.movimientos.porSubir()
        val r = h.recibir(HojaAppsScript.escribir("k", m, e))
        libro.cuentas.guardar(libro.cuentas.todas().single().copy(nombre = "Nu nueva"))
        Thread.sleep(2)
        libro.catalogos.ponerLimite("Comida", 200)
        libro.aplicar(m, e, r)
        assertEquals("el gasto también, con el nombre nuevo", listOf(gasto to "Nu nueva"), libro.movimientos.porSubir().map { it.id to it.nombreCuenta })
        assertEquals("Nu nueva", libro.cuentas.todas().single().nombre)
        assertEquals(setOf(nu, "limite:MXN:Comida"), libro.respaldo.porSubir(catalogo = false).map { it.id }.toSet())
    }

    @Test fun dosTarjetasConElMismoNombreSeConservan() {
        val h = HojaFalsa()
        val aqui = tarjeta("Nu", 1000)
        libro.sincronizar(h)
        val b = otroTelefono()
        val suya = b.cuentas.guardar(Cuenta(nombre = "nu", tipo = TipoCuenta.AHORRO, centavos = 500))
        val m = b.movimientos.guardar(gasto(100).copy(cuenta = suya))
        b.sincronizar(h)
        assertEquals(mapOf(aqui to "Nu", suya to "nu (2)"), b.cuentas.todas().associate { it.id to it.nombre })
        assertEquals(suya, b.movimientos.todos().single { it.id == m }.cuenta)
        assertEquals("nu (2)", h.movs.getValue(m).getString("cuenta"))
        libro.sincronizar(h)
        assertEquals(b.foto(), libro.foto())
    }

    @Test fun filasDanadasOEscritasAManoNoRompenNada() {
        val h = HojaFalsa()
        val nu = tarjeta("Nu", 1000)
        val m = libro.movimientos.guardar(gasto(100).copy(cuenta = nu))
        libro.sincronizar(h)
        val antes = libro.foto()
        fun fila(id: String, tipo: String, datos: String) { h.extras[id] = JSONObject().put("id", id).put("tipo", tipo).put("datos", JSONObject(datos)) }
        fila("x", "cuenta", "{}")
        fila("y", "pase", """{"fecha":"2027-01-01","de":"nadie","a":"","monedaSale":"MXN","sale":5,"monedaLlega":"MXN","llega":5,"motivo":"asignar"}""")
        fila("z", "limite", """{"categoria":"Comida","moneda":"MXN","centavos":-1}""")
        fila("w", "algo del futuro", "{}")
        h.movs.getValue(m).put("cuenta", "Nuu")
        assertTrue(libro.sincronizar(h).contains("3 datos"))
        assertEquals(antes, libro.foto())
        // Quitar el nombre en la hoja sí deja el gasto sin tarjeta.
        h.movs.getValue(m).put("cuenta", "")
        libro.sincronizar(h)
        assertEquals("", libro.movimientos.todos().single().cuenta)
    }

    @Test fun laVersion4SubeLoQueSoloEstabaEnElTelefono() {
        val nu = tarjeta("Nu", 1000)
        val con = libro.movimientos.guardar(gasto(100).copy(cuenta = nu))
        libro.movimientos.guardar(gasto(200))
        libro.catalogos.ponerLimite("Comida", 100)
        val antes = libro.foto()
        listOf("DROP TABLE antes", "DROP TABLE quitado", "DROP TABLE pista", "ALTER TABLE cuenta DROP COLUMN diseno", "UPDATE mov SET sync = 0", "UPDATE limite SET id = 'uno'").forEach { db.execute(null, it, 0) }
        sinVersion8(db)
        Esquema.migrate(db, 3, Esquema.version)
        assertEquals(antes, libro.foto())
        assertEquals(listOf(con), libro.movimientos.porSubir().map { it.id })
        assertEquals(setOf("cuenta", "pase", "limite"), libro.respaldo.porSubir().map { it.tipo }.toSet())
        assertEquals("limite:MXN:Comida", texto("SELECT id FROM limite"))
    }

    // ---------- administrar categorías y grupos ----------

    private fun cat(nombre: String, l: Libro = libro) = l.catalogos.categorias().first { it.nombre == nombre }
    private fun gru(nombre: String, l: Libro = libro) = l.catalogos.grupos().first { it.nombre == nombre }

    @Test fun renombrarUnaCategoriaConservaTodo() {
        val c = libro.catalogos
        val m = libro.movimientos.guardar(gasto())
        c.ponerLimite("Comida", 5000)
        db.execute(null, "UPDATE mov SET sync = 0", 0)
        c.guardarCategoria(cat("Comida").copy(nombre = " \uD83C\uDF57 Alimentos ", icono = "pizza", grupo = "Salud"))
        assertEquals(listOf("Salud", "pizza"), cat("Alimentos").let { listOf(it.grupo, it.icono) })
        assertEquals(listOf(m to "Alimentos"), libro.movimientos.todos().map { it.id to it.categoria })
        assertEquals("la hoja cambia sus movimientos", 0L, libro.movimientos.cuantosPorSubir())
        assertEquals(mapOf("Alimentos" to 5000L), c.limites())
        // Los avisos la siguen encontrando y no reviven el nombre anterior.
        val a = libro.avisos.uno(avisar("Compraste \$85.00 en OXXO NORTE")!!)!!
        assertEquals(listOf("Alimentos", "Salud"), listOf(a.categoria, a.grupo))
        assertEquals(CatalogoInicial.egresos.size, c.categorias().count { !it.ingreso })
        // Cambiar solo el icono no vuelve a subir los movimientos.
        db.execute(null, "UPDATE mov SET sync = 0", 0)
        c.guardarCategoria(cat("Alimentos").copy(icono = "egg"))
        assertEquals(0L, libro.movimientos.cuantosPorSubir())
    }

    @Test fun ordenarSoloSubeLoQueSeMovioYLlegaAOtroTelefono() {
        val l = otroTelefono()
        val h = HojaFalsa()
        l.catalogos.guardarCategoria(cat("Comida", l).copy(id = "", nombre = "Mascotas"))
        l.sincronizar(h)
        fun egresos(x: Libro) = x.catalogos.categorias().filter { !it.ingreso }
        val antes = egresos(l).map { it.id }
        l.catalogos.ordenar(antes, grupos = false)
        l.sincronizar(h)
        l.catalogos.ordenar(listOf(antes[1], antes[0]) + antes.drop(2), grupos = false)
        assertEquals("solo las dos que cambiaron", 2L, l.cuantosPorSubir())
        val grupos = l.catalogos.grupos().map { it.id }.reversed()
        l.catalogos.ordenar(grupos, grupos = true)
        l.sincronizar(h)
        assertEquals(0L, l.cuantosPorSubir())
        val b = otroTelefono().also { it.sincronizar(h) }
        assertEquals(egresos(l).map { it.nombre }, egresos(b).map { it.nombre })
        assertEquals(l.catalogos.grupos().map { it.nombre }, b.catalogos.grupos().map { it.nombre })
        assertEquals(grupos, l.catalogos.grupos().map { it.id })
        // La que se crea después va al final.
        l.catalogos.guardarCategoria(cat("Mascotas", l).copy(id = "", nombre = "Antojos"))
        assertEquals("Antojos", egresos(l).last().nombre)
    }

    @Test fun laSugeridaSigueAUnaRenombrada() {
        libro.catalogos.guardarCategoria(cat("Comida").copy(nombre = "Alimentos"))
        assertEquals("Alimentos", libro.catalogos.sugeridas()["Comida"])
        assertEquals("Sueldo", libro.catalogos.sugeridas()["Sueldo"])
    }

    @Test fun borrarUnaCategoriaPasaSusMovimientos() {
        val c = libro.catalogos
        val m = libro.movimientos.guardar(gasto())
        val aviso = avisar("Compraste \$85.00 en OXXO NORTE")!!
        c.ponerLimite("Comida", 5000)
        val comida = cat("Comida").id
        assertThrows(IllegalArgumentException::class.java) { c.borrarCategoria(comida) }
        assertThrows(IllegalArgumentException::class.java) { c.borrarCategoria(comida, cat("Sueldo").id) }
        assertThrows(IllegalArgumentException::class.java) { c.borrarCategoria(comida, comida) }
        c.borrarCategoria(comida, cat("Salud").id)
        assertEquals("Salud", libro.movimientos.todos().single { it.id == m }.categoria)
        assertEquals("Salud", libro.avisos.uno(aviso)!!.categoria)
        assertEquals(emptyMap<String, Long>(), c.limites())
        assertEquals("lo que era comida ahora se propone ahí", "Salud", libro.avisos.uno(avisar("Compraste \$90.00 en OXXO SUR", clave = "x")!!)!!.categoria)
        // Una sin movimientos se borra sin preguntar a dónde van, y los avisos caen en la general.
        libro.movimientos.borrar(m)
        c.borrarCategoria(cat("Transporte y viajes").id)
        assertEquals("Personal y salidas", libro.avisos.uno(avisar("Compraste \$70.00 en DIDI RIDES", clave = "y")!!)!!.categoria)
        assertNull(texto("SELECT 1 FROM pragma_foreign_key_check"))
    }

    @Test fun siempreQuedaUnaCategoria() {
        val ingresos = libro.catalogos.categorias().filter { it.ingreso }
        ingresos.drop(1).forEach { libro.catalogos.borrarCategoria(it.id) }
        assertThrows(IllegalArgumentException::class.java) { libro.catalogos.borrarCategoria(ingresos.first().id) }
        assertEquals(ingresos.first().nombre, libro.avisos.uno(avisar("Recibiste \$500.00 de Ana")!!)!!.categoria)
    }

    @Test fun nombresDeCatalogoInvalidos() {
        val c = libro.catalogos
        for (malo in listOf("", "  ", "\uD83C\uDF57", "...", "x".repeat(41), "comida")) {
            assertThrows(malo, IllegalArgumentException::class.java) { c.guardarCategoria(cat("Salud").copy(id = "", nombre = malo)) }
        }
        assertThrows(IllegalArgumentException::class.java) { c.guardarGrupo(gru("Salud").copy(id = "", nombre = "salud")) }
        c.guardarCategoria(cat("Salud").copy(id = "", nombre = "Comida", ingreso = true, grupo = "Salud"))
        assertEquals("un ingreso puede llamarse igual y no lleva grupo", setOf("", "Casa y comida"), c.categorias().filter { it.nombre == "Comida" }.map { it.grupo }.toSet())
    }

    @Test fun gruposSeRenombranYSeBorran() {
        val c = libro.catalogos
        val m = libro.movimientos.guardar(gasto(grupo = "Casa y comida"))
        c.guardarGrupo(gru("Casa y comida").copy(nombre = "Hogar"))
        assertEquals("Hogar", libro.movimientos.todos().single().grupo)
        assertEquals("Hogar", cat("Comida").grupo)
        c.borrarGrupo(gru("Hogar").id, gru("Otros").id)
        assertEquals(listOf("Otros", "Otros"), listOf(libro.movimientos.todos().single { it.id == m }.grupo, cat("Comida").grupo))
        c.borrarGrupo(gru("Otros").id)
        assertEquals(listOf("", ""), listOf(libro.movimientos.todos().single().grupo, cat("Comida").grupo))
        assertNull(texto("SELECT 1 FROM pragma_foreign_key_check"))
    }

    @Test fun elCatalogoPasaDeUnTelefonoAOtro() {
        val h = HojaFalsa()
        repeat(40) { libro.movimientos.guardar(gasto(100L + it, grupo = "Casa y comida")) }
        val nu = libro.cuentas.guardar(Cuenta(nombre = "Nu", tipo = TipoCuenta.DEBITO, diseno = "olas"))
        assertEquals("", libro.sincronizar(h))
        val b = otroTelefono().also { it.sincronizar(h) }
        assertEquals(libro.foto(), b.foto())

        val c = libro.catalogos
        c.ponerLimite("Comida", 700)
        c.guardarCategoria(cat("Comida").copy(nombre = "Alimentos", icono = "pizza"))
        c.guardarGrupo(gru("Casa y comida").copy(nombre = "Hogar"))
        c.borrarCategoria(cat("Escuela y trámites").id)
        c.borrarGrupo(gru("Escuela").id)
        c.guardarCategoria(cat("Salud").copy(id = "", nombre = "Mascotas", icono = "dog"))
        libro.cuentas.guardar(libro.cuentas.todas().single { it.id == nu }.copy(diseno = "greca"))
        libro.sincronizar(h)
        b.sincronizar(h)
        assertEquals(libro.foto(), b.foto())
        assertEquals(0L, libro.cuantosPorSubir() + b.cuantosPorSubir())
        assertTrue(h.movs.values.all { it.getString("categoria") == "Alimentos" && it.getString("grupo") == "Hogar" })
        // Un teléfono recién instalado no revive los nombres de inicio.
        val nuevo = otroTelefono().also { it.sincronizar(h) }
        assertEquals(libro.foto(), nuevo.foto())
        assertTrue(nuevo.catalogos.categorias().none { it.nombre == "Comida" || it.nombre == "Escuela y trámites" })
        assertEquals(0L, nuevo.cuantosPorSubir())
        // Intercambiar dos nombres.
        c.guardarCategoria(cat("Mascotas").copy(nombre = "Provisional"))
        c.guardarCategoria(cat("Salud").copy(nombre = "Mascotas"))
        c.guardarCategoria(cat("Provisional").copy(nombre = "Salud"))
        libro.sincronizar(h)
        b.sincronizar(h)
        assertEquals(libro.foto(), b.foto())
    }

    @Test fun renombrarSubeUnSoloCambio() {
        for (renombra in listOf(true, false)) {
            val l = otroTelefono()
            val h = HojaFalsa(renombra)
            repeat(20) { l.movimientos.guardar(gasto(100L + it, grupo = "Casa y comida")) }
            l.sincronizar(h)
            val b = otroTelefono().also { it.sincronizar(h) }
            h.recibidos.clear()
            l.catalogos.guardarCategoria(cat("Comida", l).copy(nombre = "Alimentos"))
            l.catalogos.guardarGrupo(gru("Casa y comida", l).copy(nombre = "Hogar"))
            assertEquals(2L, l.cuantosPorSubir())
            // Una respuesta que ya venía en camino trae los nombres de antes.
            l.aplicar(emptyList(), emptyList(), h.recibir(HojaAppsScript.escribir("k", emptyList())))
            assertEquals(2L, l.cuantosPorSubir())
            assertTrue(l.catalogos.categorias().none { it.nombre == "Comida" })
            l.sincronizar(h)
            assertEquals("con un script viejo se suben uno por uno", if (renombra) 0 else 20, h.recibidos.size)
            assertEquals(0L, l.cuantosPorSubir())
            assertTrue(h.movs.values.all { it.getString("categoria") == "Alimentos" && it.getString("grupo") == "Hogar" })
            b.sincronizar(h)
            assertEquals(l.foto(), b.foto())
            // Ya se puede usar otra vez el nombre anterior para algo distinto.
            l.catalogos.guardarCategoria(cat("Salud", l).copy(id = "", nombre = "Comida"))
            val nuevo = l.movimientos.guardar(gasto(5))
            l.sincronizar(h)
            assertEquals(listOf(nuevo), l.movimientos.todos().filter { it.categoria == "Comida" }.map { it.id })
        }
    }

    @Test fun usarElNombreAnteriorAntesDeSincronizarNoRevuelveNada() {
        for (renombra in listOf(true, false)) {
            val l = otroTelefono()
            val h = HojaFalsa(renombra)
            val viejos = List(3) { l.movimientos.guardar(gasto(100L + it)) }.toSet()
            l.sincronizar(h)
            l.catalogos.guardarCategoria(cat("Comida", l).copy(nombre = "Alimentos"))
            val nuevo = l.movimientos.guardar(gasto(7))
            assertEquals(1, l.catalogos.categorias().count { it.nombre == "Comida" })
            l.sincronizar(h)
            l.sincronizar(h)
            val por = l.movimientos.todos().groupBy({ it.categoria }, { it.id }).mapValues { it.value.toSet() }
            assertEquals(mapOf("Alimentos" to viejos, "Comida" to setOf(nuevo)), por)
            assertEquals(0L, l.cuantosPorSubir())
        }
    }

    @Test fun borrarAquiLoQueAllaSeUsa() {
        val h = HojaFalsa()
        libro.sincronizar(h)
        val b = otroTelefono().also { it.sincronizar(h) }
        libro.catalogos.borrarCategoria(cat("Comida").id)
        libro.sincronizar(h)
        val m = b.movimientos.guardar(gasto())
        b.sincronizar(h)
        assertEquals("Comida", b.movimientos.todos().single { it.id == m }.categoria)
        libro.sincronizar(h)
        b.sincronizar(h)
        assertEquals(libro.foto(), b.foto())
        assertEquals("Comida", libro.movimientos.todos().single().categoria)
    }

    @Test fun laMismaCategoriaCreadaEnDosTelefonosSeJunta() {
        val h = HojaFalsa()
        libro.sincronizar(h)
        val b = otroTelefono().also { it.sincronizar(h) }
        for ((l, monto) in listOf(libro to 100L, b to 200L)) {
            l.catalogos.guardarGrupo(gru("Salud", l).copy(id = "", nombre = "Casa nueva"))
            l.catalogos.guardarCategoria(cat("Salud", l).copy(id = "", nombre = "Mascotas", grupo = "Casa nueva"))
            l.movimientos.guardar(gasto(monto, "Mascotas", grupo = "Casa nueva"))
            l.catalogos.ponerLimite("Mascotas", monto)
        }
        libro.sincronizar(h)
        b.sincronizar(h)
        libro.sincronizar(h)
        b.sincronizar(h)
        assertEquals(libro.foto(), b.foto())
        assertEquals(1, b.catalogos.categorias().count { it.nombre == "Mascotas" })
        assertEquals(1, b.catalogos.grupos().count { it.nombre == "Casa nueva" })
        assertEquals(0L, libro.cuantosPorSubir() + b.cuantosPorSubir())
    }

    @Test fun losMovimientosSubenEnTandasYUnErrorNoLasDetiene() {
        val h = HojaFalsa()
        repeat(33) { libro.movimientos.guardar(gasto(100L + it)) }
        val tandas = mutableListOf<Int>()
        val malo = libro.movimientos.porSubir().first().id
        val error = libro.sincronizar({ m, e ->
            tandas += m.size
            val r = h.recibir(HojaAppsScript.escribir("k", m.filter { it.id != malo }, e))
            RespuestaHoja(r.hechos, if (m.any { it.id == malo }) mapOf(malo to "llena") else emptyMap(), r.movimientos, r.extras)
        })
        assertEquals("llena", error)
        assertEquals(listOf(15, 15, 3), tandas.take(3))
        assertEquals(listOf(malo), libro.movimientos.porSubir().map { it.id })
    }

    // ---------- límites y deshacer ----------

    @Test fun limitePorCategoria() {
        val c = libro.catalogos
        c.ponerLimite("Comida", 120000)
        c.ponerLimite("Comida", 150000)
        c.ponerLimite("Salud", 100)
        c.ponerLimite("Salud", 0)
        assertEquals(mapOf("Comida" to 150000L), c.limites())
    }

    @Test fun deshacerIgnorarYBorrar() {
        val id = avisar("Pagaste \$120 en Tacos El Güero")!!
        libro.avisos.descartar(id)
        libro.avisos.recuperar(id)
        assertEquals(EstadoAviso.PENDIENTE, libro.avisos.uno(id)!!.estado)
        val m = libro.movimientos.let { it.guardar(gasto()); it.todos().single() }
        libro.movimientos.borrar(m.id)
        libro.movimientos.guardar(m)
        assertEquals(m.id, libro.movimientos.todos().single().id)
    }

    // ---------- varios avisos en una notificación ----------

    @Test fun losAvisosJuntosSeLeenUnoPorUno() {
        val ahora = 1_800_000_000_000
        fun llega(minutos: Long, vararg r: String): Int {
            val m = ahora + minutos * 60_000
            val faltan = libro.avisos.sinVer("k", Textos("Banco", "", "${r.size} avisos", r.toList()).juntos, m)
            return faltan.withIndex().count { (i, t) -> libro.avisos.recibir(Recibido("k", "p", "Banco", t, m + i, revisado = true), Lectores.para("Banco").leer(t)) != null }
        }
        assertEquals(1, llega(0, "Compraste \$50.00 en OXXO"))
        assertEquals("solo la nueva", 1, llega(30, "Compraste \$50.00 en OXXO", "Compraste \$80.00 en DIDI"))
        assertEquals("al volver a revisar no se repiten", 0, llega(30, "Compraste \$50.00 en OXXO", "Compraste \$80.00 en DIDI"))
        assertEquals("dos iguales son dos compras", 1, llega(40, "Compraste \$50.00 en OXXO", "Compraste \$50.00 en OXXO", "Compraste \$80.00 en DIDI"))
        assertEquals(3, libro.avisos.en(EstadoAviso.PENDIENTE).size)
    }

    @Test fun elMontoPuedeVenirSoloEnElTextoCorto() {
        assertTrue("\$20" in Textos("Banco", "Toca para ver el detalle", "Pagaste \$20 en OXXO").unico)
        assertEquals("Banco\nPagaste \$20 en OXXO", Textos("Banco", "", "Pagaste \$20 en OXXO").unico)
        assertTrue(Textos("Banco", "", "", listOf("Hola", "Tu estado de cuenta")).juntos.isEmpty())
    }

    @Test fun unaCompraConPublicidadSigueSiendoCompra() {
        val l = Lectores.para("Banco").leer("Pagaste \$120.00 en OXXO. Ganaste 2% de cashback, aprovecha más promociones")!!
        assertEquals(12000L to "OXXO", l.monto.centavos to l.lugar)
        assertNull(Lectores.para("Banco").leer("Aprovecha: compra con \$200 de descuento"))
    }

    // ---------- la tarjeta de inicio ----------

    private fun nuevo(d: JdbcSqliteDriver = JdbcSqliteDriver(JdbcSqliteDriver.IN_MEMORY, Properties().apply { put("foreign_keys", "true") })): Libro {
        Esquema.create(d)
        return Libro(d)
    }

    /** Lo que hay en una hoja donde ya existía otra tarjeta llamada Efectivo. */
    private val deLaHoja = RespuestaHoja(emptySet(), emptyMap(), emptyList(), listOf(
        Extra("otra", "cuenta", JSONObject("""{"nombre":"Efectivo","tipo":"debito","moneda":"MXN","color":"vino","digitos":"","diseno":"sol","orden":0}""")),
    ))

    @Test fun unaInstalacionNuevaEmpiezaConEfectivo() {
        val c = nuevo().cuentas.todas().single()
        assertEquals(listOf("Efectivo", TipoCuenta.EFECTIVO, 0L), listOf(c.nombre, c.tipo, c.centavos))
    }

    @Test fun laDeInicioSinUsarNoSeDuplicaAlConectarLaHoja() {
        val l = nuevo()
        l.aplicar(emptyList(), emptyList(), deLaHoja)
        assertEquals(listOf("otra" to "Efectivo"), l.cuentas.todas().map { it.id to it.nombre })
    }

    @Test fun laDeInicioConDineroSeConservaAlConectarLaHoja() {
        val l = nuevo()
        l.cuentas.guardar(l.cuentas.todas().single().copy(centavos = 5000))
        l.aplicar(emptyList(), emptyList(), deLaHoja)
        assertEquals(mapOf("Efectivo" to 0L, "Efectivo (2)" to 5000L), l.cuentas.todas().associate { it.nombre to it.centavos })
    }

    private fun todo(b: JdbcSqliteDriver, conSync: Boolean = false) = Copia.TABLAS.associateWith { t ->
        b.executeQuery(null, "SELECT * FROM $t ORDER BY 1, 2", { c ->
            val n = b.executeQuery(null, "SELECT group_concat(name) FROM pragma_table_info('$t')", { x -> x.next(); QueryResult.Value(x.getString(0)!!.split(',')) }, 0).value
            QueryResult.Value(buildList { while (c.next().value) add(n.indices.filter { conSync || n[it] != "sync" && n[it] != "rev" }.map { c.getString(it) }) })
        }, 0).value
    }

    @Test
    fun elRespaldoLlevaCadaTabla() {
        libro
        val hay = db.executeQuery(null, "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'", { c ->
            QueryResult.Value(buildSet { while (c.next().value) add(c.getString(0)!!) })
        }, 0).value
        assertEquals(hay, Copia.TABLAS.toSet())
    }

    @Test
    fun respaldarYRecuperarEnOtroTelefono() {
        val nu = libro.cuentas.guardar(Cuenta("", "Nu", TipoCuenta.DEBITO, "azul", "1234", 500000))
        val meta = libro.metas.guardar(Meta("", "Viaje", "airplane", "azul", 900000, null))
        libro.metas.apartar(meta, nu, 100000)
        libro.fijos.guardar(Fijo("", "Luz", false, CatalogoInicial.CASA, nu, 40000, Cada.MES, fecha))
        libro.movimientos.guardar(gasto().copy(cuenta = nu, notas = "con \"comillas\" y ñ"))
        libro.movimientos.guardar(gasto(id = "imp-1"))
        db.execute(null, "UPDATE mov SET sync = 0", 0)
        avisar("Compraste con tarjeta $85.00")
        val archivo = libro.copia.crear("caballo azul", JSONObject().put("nombre", "Ana"))
        assertFalse(archivo.decodeToString().contains("Viaje"))

        val b = JdbcSqliteDriver(JdbcSqliteDriver.IN_MEMORY, Properties().apply { put("foreign_keys", "true") })
        val otro = nuevo(b)
        otro.movimientos.guardar(gasto(99900))
        assertThrows(ArchivoInvalido::class.java) { otro.copia.abrir(archivo, "caballo rojo") }
        val c = otro.copia.abrir(archivo, "caballo azul")
        assertEquals(listOf(fecha.toString(), "Ana", 2, 1), listOf(c.fecha, c.ajustes.getString("nombre"), c.cuantos("mov"), c.cuantos("meta")))
        otro.copia.restaurar(c)
        assertEquals(todo(db), todo(b))
        assertEquals(libro.movimientos.saldo(), otro.movimientos.saldo())
        // Se vuelve a subir, salvo lo importado, que primero se busca en la hoja.
        assertEquals(listOf("1", "0"), b.executeQuery(null, "SELECT sync FROM mov ORDER BY id LIKE 'imp-%'", { x ->
            QueryResult.Value(buildList { while (x.next().value) add(x.getString(0)) })
        }, 0).value)
    }

    @Test
    fun unRespaldoMaloNoCambiaNada() {
        libro.movimientos.guardar(gasto())
        val antes = todo(db, conSync = true)
        val bueno = libro.copia.crear("caballo azul", JSONObject())
        val tocado = bueno.copyOf().also { it[it.size - 1] = (it[it.size - 1] + 1).toByte() }
        val cabeza = bueno.copyOf().also { it[12] = (it[12] + 1).toByte() }
        for (x in listOf(tocado, cabeza, "hola".toByteArray(), ByteArray(500))) assertThrows(ArchivoInvalido::class.java) { libro.copia.abrir(x, "caballo azul") }
        // Trae un movimiento de una categoría que no existe: se deshace completo.
        val c = libro.copia.abrir(bueno, "caballo azul")
        c.datos.getJSONObject("tablas").getJSONObject("categoria").put("filas", org.json.JSONArray())
        assertThrows(Exception::class.java) { libro.copia.restaurar(c) }
        assertEquals(antes, todo(db, conSync = true))
    }

    @Test
    fun deUnaVersionMasNuevaNoSeAbre() {
        val j = JSONObject().put("version", Esquema.version + 1).put("tablas", JSONObject())
        val zip = java.io.ByteArrayOutputStream().also { s -> java.util.zip.GZIPOutputStream(s).use { it.write(j.toString().toByteArray()) } }
        val e = assertThrows(ArchivoInvalido::class.java) { libro.copia.abrir(Cifrado.cerrar(zip.toByteArray(), "caballo azul", 1000), "caballo azul") }
        assertTrue(e.message!!.contains("Actualiza"))
    }

    @Test
    fun laContrasenaVaCompletaYConAcentos() {
        assertThrows(IllegalArgumentException::class.java) { Cifrado.cerrar(ByteArray(3), "corta") }
        val x = Cifrado.cerrar("hola".toByteArray(), "canci\u00f3n larga", 1000)
        assertEquals("hola", Cifrado.abrir(x, "cancio\u0301n larga").decodeToString())
        assertFalse(x.contentEquals(Cifrado.cerrar("hola".toByteArray(), "canci\u00f3n larga", 1000)))
    }

    @Test
    fun csvParaExcel() {
        val s = Copia.csv(listOf(gasto(8550).copy(concepto = "=1+1", notas = "a, \"b\"", cuenta = "x")), mapOf("x" to "Nu"))
        assertEquals("\uFEFFFecha,Tipo,Monto,Concepto,Categoría,Grupo,Tarjeta,Notas\r\n$fecha,Egreso,85.50,'=1+1,Comida,,Nu,\"a, \"\"b\"\"\"\r\n", s)
    }
}

/** Una base de prueba nace como es hoy: esto le quita lo que trajo la versión 8. */
internal fun sinVersion8(db: JdbcSqliteDriver) {
    db.execute(null, "DROP INDEX aporte_cuenta", 0)
    db.execute(null, "ALTER TABLE meta DROP COLUMN color", 0)
}
