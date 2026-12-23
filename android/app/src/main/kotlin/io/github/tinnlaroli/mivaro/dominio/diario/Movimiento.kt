package io.github.tinnlaroli.mivaro.dominio.diario

import io.github.tinnlaroli.mivaro.dominio.dinero.Dinero
import java.time.LocalDate

/** Relación de una fila con su copia en la hoja. */
enum class Sync { LISTO, SUBIR, BORRAR }

/** Gasto o ingreso. La categoría y el grupo van por nombre, como en las pantallas y en la hoja. */
data class Movimiento(
    val id: String = "",
    val fecha: LocalDate,
    val concepto: String,
    val categoria: String,
    val ingreso: Boolean,
    val monto: Dinero,
    val notas: String = "",
    val grupo: String = "",
    val sync: Sync = Sync.SUBIR,
    val rev: Long = 0,
    val error: String = "",
    /** Id de la tarjeta o cuenta; vacío = sin asignar. Solo vive en el teléfono: la hoja todavía no la lleva. */
    val cuenta: String = "",
)
