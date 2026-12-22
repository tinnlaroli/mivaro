package io.github.tinnlaroli.mivaro

import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import org.json.JSONArray
import org.json.JSONObject
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.util.UUID

/** Base local. Es la fuente de la app: la red nunca hace falta para leer ni para anotar. */
class Datos private constructor(ctx: Context) : SQLiteOpenHelper(ctx, "mivaro.db", null, 1) {

    companion object {
        const val LISTO = 0
        const val SUBIR = 1
        const val BORRAR = 2

        @Volatile private var unica: Datos? = null
        fun de(ctx: Context): Datos =
            unica ?: synchronized(this) { unica ?: Datos(ctx.applicationContext).also { unica = it } }
    }

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """CREATE TABLE mov(id TEXT PRIMARY KEY, fecha TEXT NOT NULL, concepto TEXT NOT NULL,
               categoria TEXT NOT NULL, ingreso INTEGER NOT NULL, centavos INTEGER NOT NULL,
               notas TEXT NOT NULL DEFAULT '', grupo TEXT NOT NULL DEFAULT '',
               sync INTEGER NOT NULL DEFAULT 0, rev INTEGER NOT NULL DEFAULT 0, error TEXT NOT NULL DEFAULT '')"""
        )
        db.execSQL("CREATE INDEX mov_fecha ON mov(fecha)")
        db.execSQL(
            """CREATE TABLE det(id INTEGER PRIMARY KEY AUTOINCREMENT, clave TEXT UNIQUE, app TEXT NOT NULL,
               texto TEXT NOT NULL, momento INTEGER NOT NULL, tipo TEXT NOT NULL, centavos INTEGER NOT NULL,
               lugar TEXT NOT NULL, categoria TEXT NOT NULL, grupo TEXT NOT NULL, dolares INTEGER NOT NULL,
               aviso TEXT NOT NULL DEFAULT '', estado TEXT NOT NULL)"""
        )
        db.execSQL("CREATE TABLE regla(lugar TEXT PRIMARY KEY, concepto TEXT, categoria TEXT, grupo TEXT)")
    }

    override fun onUpgrade(db: SQLiteDatabase, v: Int, n: Int) = Unit

    // ---------- movimientos ----------

    fun movimientos(): JSONArray =
        readableDatabase.rawQuery("SELECT * FROM mov WHERE sync<>$BORRAR ORDER BY fecha DESC, rowid DESC", null).aJson()

    fun saldo(): Long = readableDatabase.rawQuery(
        "SELECT COALESCE(SUM(CASE WHEN ingreso=1 THEN centavos ELSE -centavos END),0) FROM mov WHERE sync<>$BORRAR", null
    ).use { it.moveToFirst(); it.getLong(0) }

    @Synchronized
    fun guardar(m: JSONObject): String {
        val id = m.optString("id").ifEmpty { UUID.randomUUID().toString() }
        val centavos = m.getLong("centavos")
        require(centavos > 0) { "El monto debe ser mayor que cero" }
        val v = ContentValues().apply {
            put("id", id)
            put("fecha", LocalDate.parse(m.getString("fecha")).toString())
            put("concepto", m.getString("concepto").trim().ifEmpty { "Sin concepto" })
            put("categoria", m.getString("categoria"))
            put("ingreso", if (m.getBoolean("ingreso")) 1 else 0)
            put("centavos", centavos)
            put("notas", m.optString("notas"))
            put("grupo", m.optString("grupo"))
            put("sync", SUBIR)
            put("rev", rev(id) + 1)
            put("error", "")
        }
        writableDatabase.insertWithOnConflict("mov", null, v, SQLiteDatabase.CONFLICT_REPLACE)
        return id
    }

    @Synchronized
    fun borrar(id: String) {
        writableDatabase.execSQL("UPDATE mov SET sync=$BORRAR, rev=rev+1, error='' WHERE id=?", arrayOf(id))
    }

    private fun rev(id: String): Long =
        readableDatabase.rawQuery("SELECT rev FROM mov WHERE id=?", arrayOf(id)).use { if (it.moveToFirst()) it.getLong(0) else 0 }

    fun porSubir(): JSONArray =
        readableDatabase.rawQuery("SELECT * FROM mov WHERE sync<>$LISTO ORDER BY rowid", null).aJson()

    /** Aplica la respuesta de la hoja sin pisar lo que se haya cambiado aquí mientras tanto. */
    @Synchronized
    fun aplicar(enviados: JSONArray, hechos: Set<String>, errores: Map<String, String>, hoja: JSONArray) {
        val db = writableDatabase
        db.beginTransaction()
        try {
            for (i in 0 until enviados.length()) {
                val e = enviados.getJSONObject(i)
                val id = e.getString("id")
                val args = arrayOf<Any>(id, e.getLong("rev"))
                if (id in hechos) {
                    if (e.getInt("sync") == BORRAR) db.execSQL("DELETE FROM mov WHERE id=? AND rev=?", args)
                    else db.execSQL("UPDATE mov SET sync=$LISTO, error='' WHERE id=? AND rev=?", args)
                } else errores[id]?.let { db.execSQL("UPDATE mov SET error=? WHERE id=?", arrayOf(it, id)) }
            }
            db.execSQL("DELETE FROM mov WHERE sync=$LISTO")
            for (i in 0 until hoja.length()) {
                val h = hoja.getJSONObject(i)
                val v = ContentValues().apply {
                    for (k in listOf("id", "fecha", "concepto", "categoria", "notas", "grupo")) put(k, h.getString(k))
                    put("ingreso", if (h.getBoolean("ingreso")) 1 else 0)
                    put("centavos", h.getLong("centavos"))
                }
                db.insertWithOnConflict("mov", null, v, SQLiteDatabase.CONFLICT_IGNORE)
            }
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }

    // ---------- avisos detectados ----------

    /**
     * Guarda el aviso y devuelve su id, o null si ya se había visto.
     * [origen] identifica la notificación: si el banco solo la actualiza con el mismo texto, no se repite.
     */
    @Synchronized
    fun nuevoAviso(origen: String, app: String, texto: String, momento: Long, a: Aviso?): Long? {
        val clave = "$origen|$momento"
        val repetido = readableDatabase.rawQuery(
            "SELECT 1 FROM det WHERE clave=? OR (substr(clave,1,length(?))=? AND texto=? AND ABS(momento-CAST(? AS INTEGER))<120000)",
            arrayOf(clave, "$origen|", "$origen|", texto, momento.toString()),
        ).use { it.moveToFirst() }
        if (repetido) return null
        val regla = a?.takeIf { it.tipo == Tipo.GASTO && it.lugar.isNotEmpty() }?.let { regla(it.lugar) }
        val categoria = regla?.optString("categoria") ?: a?.categoria ?: ""
        val v = ContentValues().apply {
            put("clave", clave)
            put("app", app)
            put("texto", texto)
            put("momento", momento)
            put("tipo", (a?.tipo ?: Tipo.GASTO).name)
            put("centavos", a?.centavos ?: 0)
            put("lugar", regla?.optString("concepto") ?: a?.lugar ?: "")
            put("categoria", categoria)
            put("grupo", regla?.optString("grupo") ?: Catalogo.grupoPara(categoria))
            put("dolares", if (a?.enDolares == true) 1 else 0)
            put("aviso", if (a == null) "" else advertencia(a, momento))
            put("estado", if (a == null) "sin_leer" else "pendiente")
        }
        return writableDatabase.insertWithOnConflict("det", null, v, SQLiteDatabase.CONFLICT_IGNORE).takeIf { it >= 0 }
    }

    private fun advertencia(a: Aviso, momento: Long): String {
        if (a.entreMisCuentas) return "Parece un pase entre cuentas, no un movimiento nuevo"
        if (a.enDolares) return "Está en dólares: pon el monto en pesos"
        val otroAviso = readableDatabase.rawQuery(
            "SELECT 1 FROM det WHERE centavos=CAST(? AS INTEGER) AND estado<>'sin_leer' AND ABS(momento-CAST(? AS INTEGER))<3600000",
            arrayOf(a.centavos.toString(), momento.toString()),
        ).use { it.moveToFirst() }
        val yaAnotado = readableDatabase.rawQuery(
            "SELECT 1 FROM mov WHERE centavos=CAST(? AS INTEGER) AND ingreso=CAST(? AS INTEGER) AND fecha>=? AND sync<>$BORRAR",
            arrayOf(a.centavos.toString(), if (a.tipo == Tipo.INGRESO) "1" else "0", LocalDate.parse(fechaDe(momento)).minusDays(1).toString()),
        ).use { it.moveToFirst() }
        return when {
            otroAviso || yaAnotado -> "Puede estar repetido: hay otro por el mismo monto"
            a.tipo == Tipo.RETIRO -> "Es retiro de efectivo: si luego anotas lo que compras con él, ignóralo"
            else -> ""
        }
    }

    fun avisos(estado: String): JSONArray = readableDatabase.rawQuery(
        "SELECT * FROM det WHERE estado=? ORDER BY momento DESC LIMIT 100", arrayOf(estado)
    ).aJson()

    fun aviso(id: Long): JSONObject? =
        readableDatabase.rawQuery("SELECT * FROM det WHERE id=CAST(? AS INTEGER)", arrayOf(id.toString())).aJson().optJSONObject(0)

    /** Registra el aviso una sola vez, aunque se toque dos veces el botón. */
    @Synchronized
    fun aprobar(id: Long, editado: JSONObject? = null): Boolean {
        val d = aviso(id) ?: return false
        val estado = d.getString("estado")
        if (estado == "aprobado" || (editado == null && (estado != "pendiente" || d.getInt("dolares") == 1))) return false
        val m = editado ?: JSONObject()
            .put("fecha", fechaDe(d.getLong("momento")))
            .put("concepto", d.getString("lugar").ifEmpty {
                if (d.getString("tipo") == Tipo.RETIRO.name) "Retiro de efectivo" else "Movimiento de ${d.getString("app")}"
            })
            .put("categoria", d.getString("categoria"))
            .put("ingreso", d.getString("tipo") == Tipo.INGRESO.name)
            .put("centavos", d.getLong("centavos"))
            .put("grupo", d.getString("grupo"))
            .put("notas", "Detectado de ${d.getString("app")}")
        val db = writableDatabase
        db.beginTransaction()
        try {
            guardar(m)
            db.execSQL("UPDATE det SET estado='aprobado' WHERE id=?", arrayOf<Any>(id))
            val original = Lector.leer(d.getString("texto"))?.takeIf { it.tipo == Tipo.GASTO }?.lugar.orEmpty()
            if (editado != null && original.isNotEmpty() && !m.getBoolean("ingreso")) {
                db.execSQL(
                    "INSERT OR REPLACE INTO regla VALUES(?,?,?,?)",
                    arrayOf(original.lowercase(), m.getString("concepto"), m.getString("categoria"), m.optString("grupo")),
                )
            }
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
        return true
    }

    @Synchronized
    fun ignorar(id: Long) {
        writableDatabase.execSQL("UPDATE det SET estado='ignorado' WHERE id=? AND estado<>'aprobado'", arrayOf<Any>(id))
    }

    private fun regla(lugar: String): JSONObject? =
        readableDatabase.rawQuery("SELECT * FROM regla WHERE lugar=?", arrayOf(lugar.lowercase())).aJson().optJSONObject(0)

    private fun fechaDe(ms: Long) = Instant.ofEpochMilli(ms).atZone(ZoneId.systemDefault()).toLocalDate().toString()

    private fun Cursor.aJson(): JSONArray = use { c ->
        JSONArray().also { lista ->
            while (c.moveToNext()) {
                val o = JSONObject()
                for (i in 0 until c.columnCount) {
                    if (c.getType(i) == Cursor.FIELD_TYPE_INTEGER) o.put(c.getColumnName(i), c.getLong(i))
                    else o.put(c.getColumnName(i), c.getString(i) ?: "")
                }
                lista.put(o)
            }
        }
    }
}
