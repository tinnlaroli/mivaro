package io.github.tinnlaroli.mivaro.datos.precios

import io.github.tinnlaroli.mivaro.dominio.inversion.TipoActivo
import java.io.File
import java.io.IOException
import java.text.Normalizer

/** Lo que se puede seguir en la bolsa, guardado en el teléfono. Buscar aquí no manda a internet lo que se escribe. */
class CatalogoBolsa(private val archivo: File) {
    private var leido: Pair<Long, List<Entrada>>? = null

    private class Entrada(val h: Hallazgo) {
        val simbolo = llano(h.simbolo)
        val nombre = llano(h.nombre)
        val palabras = h.nombre.split(' ').map(::llano)
    }

    fun viejo(ahora: Long = System.currentTimeMillis()) = ahora - archivo.lastModified() !in 0..TRES_MESES

    fun guardar(l: List<Hallazgo>) {
        val nuevo = File(archivo.path + ".nuevo")
        nuevo.writeText(l.joinToString("\n") { h -> listOf(h.id, h.simbolo, h.nombre, h.tipo.name, h.lugar).joinToString("\t") { it.replace(Regex("[\t\r\n]"), " ") } })
        if (!nuevo.renameTo(archivo)) {
            archivo.delete()
            if (!nuevo.renameTo(archivo)) throw IOException("No se pudo guardar la lista de acciones")
        }
    }

    fun borrar() { archivo.delete() }

    /** Primero la clave exacta, luego lo que empieza así y al final lo que lo contiene. Sin texto, las más conocidas. */
    @Synchronized fun buscar(texto: String, cuantos: Int = 20): List<Hallazgo> {
        val todas = entradas()
        val t = llano(texto).let { b -> ALIAS.entries.firstOrNull { b.length >= 3 && it.key.startsWith(b) }?.value ?: b }
        if (t.isEmpty()) return CONOCIDAS.mapNotNull { id -> todas.firstOrNull { it.h.id == id }?.h }
        fun lugar(e: Entrada) = when {
            e.simbolo == t -> 0
            e.simbolo.startsWith(t) -> 1
            e.nombre.startsWith(t) -> 2
            e.palabras.any { it.startsWith(t) } -> 3
            t.length >= 3 && t in e.nombre -> 4
            else -> 9
        }
        return todas.map { lugar(it) to it }.filter { it.first < 9 }
            .sortedWith(compareBy({ it.first }, { it.second.simbolo.length }, { it.second.simbolo })).take(cuantos).map { it.second.h }
    }

    private fun entradas(): List<Entrada> {
        val fecha = archivo.lastModified()
        leido?.let { (f, l) -> if (f == fecha) return l }
        val l = if (!archivo.exists()) emptyList() else archivo.readLines().mapNotNull { r ->
            val c = r.split('\t')
            val tipo = TipoActivo.entries.firstOrNull { it.name == c.getOrNull(3) }
            if (c.size == 5 && tipo != null) Entrada(Hallazgo(c[0], c[1], c[2], tipo, c[4])) else null
        }
        leido = fecha to l
        return l
    }

    companion object {
        private const val TRES_MESES = 90L * 24 * 60 * 60_000
        private val CONOCIDAS = listOf("^IPC", "^SP500", "WALMEX*", "CEMEXCPO", "BIMBOA", "AAPL*", "NVDA*", "TSLA*")

        /** Se conocen por su marca, pero la empresa se llama de otro modo. */
        private val ALIAS = mapOf("google" to "alphabet", "facebook" to "meta", "instagram" to "meta")

        internal fun llano(s: String) = Normalizer.normalize(s, Normalizer.Form.NFD).filter { it.isLetterOrDigit() && it.code < 0x300 }.lowercase()
    }
}
