# 5. Diccionario de datos

Se genera con `python docs/tecnica/generar.py` a partir de [Esquema.sq](../../android/app/src/main/sqldelight/io/github/tinnlaroli/mivaro/datos/sql/Esquema.sq). **No lo edites a mano.**

22 tablas, 4 vistas y 14 índices. Por qué son así: [Base de datos](4-base-de-datos.md).

- **Dinero:** entero en la unidad menor de su moneda. **Cantidad:** entero en cienmillonésimas.
- **PK** llave primaria, **FK** llave foránea, **UK** no se repite.

| Tabla | Para qué |
|---|---|
| [moneda](#moneda) | Monedas que se pueden usar. Las pantallas todavía solo usan pesos. |
| [grupo](#grupo) | Agrupa categorías de egreso. |
| [categoria](#categoria) | Clasifica cada movimiento. Las de ingreso y egreso van por separado. |
| [cuenta](#cuenta) | Tarjetas, ahorro y efectivo. |
| [mov](#mov) | Ingresos y egresos aprobados. |
| [pase](#pase) | Dinero que cambia de cuenta sin entrar ni salir. |
| [corte](#corte) | El día y el monto en que una cuenta coincidió con el banco (RF-34). |
| [limite](#limite) | Tope mensual de una categoría. |
| [fijo](#fijo) | Pagos e ingresos que se repiten (RF-22). |
| [fijo_vez](#fijo_vez) | Fechas de un fijo ya registradas o saltadas (RF-22). |
| [meta](#meta) | Para qué se ahorra (RF-40). |
| [aporte](#aporte) | Dinero apartado para una meta; no cambia el saldo de su cuenta (RF-41). |
| [activo](#activo) | Lo que se tiene o se sigue: acciones, fondos, índices y cripto. |
| [operacion](#operacion) | Compras, ventas y entradas de un activo. |
| [precio](#precio) | Un precio por activo y día. |
| [tipo_cambio](#tipo_cambio) | Tipos de cambio de referencia. **Todavía no se usa** (RF-39). |
| [app](#app) | Apps que avisaron y la cuenta que se propone para cada una. |
| [aviso](#aviso) | Notificaciones con monto y qué se decidió. |
| [regla](#regla) | Lo aprendido al corregir un comercio. |
| [pista](#pista) | Qué categoría actual corresponde a cada nombre del catálogo inicial. |
| [antes](#antes) | Nombres anteriores de categorías y grupos, hasta que la hoja deje de usarlos. |
| [quitado](#quitado) | Lo eliminado que falta avisar a la hoja. |

## moneda

Monedas que se pueden usar. Las pantallas todavía solo usan pesos.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `codigo` | TEXT | PK | No |  | Código ISO 4217 |
| `nombre` | TEXT |  | No |  | Nombre que se muestra |
| `simbolo` | TEXT |  | No |  | Cómo se muestra |
| `decimales` | INTEGER |  | No | `2` | Dígitos después del punto. Regla: `decimales BETWEEN 0 AND 4` |
| `activa` | INTEGER |  | No | `1` | 0 = archivada |

## grupo

Agrupa categorías de egreso.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | TEXT | PK | No |  | Identificador, creado en el teléfono |
| `nombre` | TEXT | UK | No |  | Sin emojis; la hoja puede llevarlos |
| `icono` | TEXT |  | No | `''` | Nombre en Phosphor |
| `orden` | INTEGER |  | No | `0` | Posición en las listas |
| `activo` | INTEGER |  | No | `1` | 0 = archivado |
| `revisar` | INTEGER |  | No | `0` | 1 = se creó por un nombre desconocido escrito en la hoja |
| `sync` | INTEGER |  | No | `1` | 0 igual que la copia, 1 por subir, 2 por borrar en la copia |
| `rev` | INTEGER |  | No | `0` | Sube con cada cambio local; evita dar por subido algo que cambió durante el envío |
| `error` | TEXT |  | No | `''` | Por qué la hoja no lo aceptó; vacío si no hay problema |

## categoria

Clasifica cada movimiento. Las de ingreso y egreso van por separado.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | TEXT | PK | No |  | Identificador, creado en el teléfono |
| `nombre` | TEXT |  | No |  | Sin emojis; la hoja puede llevarlos |
| `ingreso` | INTEGER |  | No |  | 1 ingreso, 0 egreso |
| `icono` | TEXT |  | No | `''` | Nombre en Phosphor |
| `grupo_id` | TEXT | FK [grupo](#grupo) | Sí |  | Grupo que se sugiere |
| `orden` | INTEGER |  | No | `0` | Posición en las listas |
| `activa` | INTEGER |  | No | `1` | 0 = archivada |
| `revisar` | INTEGER |  | No | `0` | 1 = se creó por un nombre desconocido escrito en la hoja |
| `sync` | INTEGER |  | No | `1` | 0 igual que la copia, 1 por subir, 2 por borrar en la copia |
| `rev` | INTEGER |  | No | `0` | Sube con cada cambio local; evita dar por subido algo que cambió durante el envío |
| `error` | TEXT |  | No | `''` | Por qué la hoja no lo aceptó; vacío si no hay problema |

**Reglas**

- `UNIQUE (ingreso, nombre)`
- `UNIQUE (id, ingreso)`

## cuenta

Tarjetas, ahorro y efectivo.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | TEXT | PK | No |  | Identificador, creado en el teléfono |
| `nombre` | TEXT | UK | No |  | Nombre que se muestra |
| `tipo` | TEXT |  | No |  | Clase de cuenta: `debito`, `credito`, `efectivo`, `ahorro`, `inversion`, `prestamo` |
| `moneda` | TEXT | FK [moneda](#moneda) | No |  | La única moneda de la cuenta |
| `color` | TEXT |  | No | `'azul'` | Color de la tarjeta |
| `digitos` | TEXT |  | No | `''` | Últimos 4 números, opcional. Regla: `length(digitos) <= 4` |
| `orden` | INTEGER |  | No | `0` | Posición en las listas |
| `activa` | INTEGER |  | No | `1` | 0 = archivada |
| `revisar` | INTEGER |  | No | `0` | 1 = se creó por un nombre desconocido escrito en la hoja |
| `sync` | INTEGER |  | No | `1` | 0 igual que la copia, 1 por subir, 2 por borrar en la copia |
| `rev` | INTEGER |  | No | `0` | Sube con cada cambio local; evita dar por subido algo que cambió durante el envío |
| `error` | TEXT |  | No | `''` | Por qué la hoja no lo aceptó; vacío si no hay problema |
| `diseno` | TEXT |  | No | `'monedas'` | Dibujo de fondo; ver `lib/disenos.dart` |

**Reglas**

- `UNIQUE (id, moneda)`

## mov

Ingresos y egresos aprobados.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | TEXT | PK | No |  | Identificador, creado en el teléfono |
| `fecha` | TEXT |  | No |  | Día, `AAAA-MM-DD` |
| `concepto` | TEXT |  | No |  | Qué fue |
| `ingreso` | INTEGER |  | No |  | 1 ingreso, 0 egreso |
| `categoria_id` | TEXT | FK [categoria](#categoria) | No |  | Su categoría |
| `grupo_id` | TEXT | FK [grupo](#grupo) | Sí |  | Su grupo |
| `cuenta_id` | TEXT | FK [cuenta](#cuenta) | Sí |  | Con qué se pagó o a dónde llegó; vacío = sin asignar |
| `moneda` | TEXT | FK [moneda](#moneda) | No |  | Moneda del monto |
| `centavos` | INTEGER |  | No |  | Monto, en la unidad menor de su moneda. Regla: `centavos > 0` |
| `moneda_original` | TEXT | FK [moneda](#moneda) | Sí |  | Compra en otra moneda: lo que decía el precio |
| `monto_original` | INTEGER |  | Sí |  | Precio en la moneda original. Regla: `monto_original > 0` |
| `notas` | TEXT |  | No | `''` | Texto libre |
| `sync` | INTEGER |  | No | `1` | 0 igual que la copia, 1 por subir, 2 por borrar en la copia |
| `rev` | INTEGER |  | No | `0` | Sube con cada cambio local; evita dar por subido algo que cambió durante el envío |
| `error` | TEXT |  | No | `''` | Por qué la hoja no lo aceptó; vacío si no hay problema |

**Reglas**

- `FOREIGN KEY (categoria_id, ingreso) REFERENCES categoria(id, ingreso)`
- `FOREIGN KEY (cuenta_id, moneda) REFERENCES cuenta(id, moneda)`
- `CHECK ((moneda_original IS NULL) = (monto_original IS NULL))`

**Índices:** `mov_fecha` (fecha), `mov_categoria` (categoria_id), `mov_cuenta` (cuenta_id), `mov_por_subir` (sync, solo sync <> 0)

## pase

Dinero que cambia de cuenta sin entrar ni salir.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | TEXT | PK | No |  | Identificador, creado en el teléfono |
| `fecha` | TEXT |  | No |  | Día, `AAAA-MM-DD` |
| `de` | TEXT | FK [cuenta](#cuenta) | Sí |  | Cuenta de la que sale; vacío = sin asignar |
| `a` | TEXT | FK [cuenta](#cuenta) | Sí |  | Cuenta a la que llega; vacío = sin asignar |
| `moneda_sale` | TEXT | FK [moneda](#moneda) | No |  | Moneda de lo que sale |
| `sale` | INTEGER |  | No |  | Cuánto sale. Regla: `sale > 0` |
| `moneda_llega` | TEXT | FK [moneda](#moneda) | No |  | Moneda de lo que llega |
| `llega` | INTEGER |  | No |  | Cuánto llega; igual a lo que sale si es la misma moneda. Regla: `llega > 0` |
| `motivo` | TEXT |  | No |  | Por qué se movió: `retiro`, `cambio`, `entre`, `asignar`, `pago`, `divisas` |
| `nota` | TEXT |  | No | `''` | Texto libre |
| `sync` | INTEGER |  | No | `1` | 0 igual que la copia, 1 por subir, 2 por borrar en la copia |
| `rev` | INTEGER |  | No | `0` | Sube con cada cambio local; evita dar por subido algo que cambió durante el envío |
| `error` | TEXT |  | No | `''` | Por qué la hoja no lo aceptó; vacío si no hay problema |

**Reglas**

- `FOREIGN KEY (de, moneda_sale) REFERENCES cuenta(id, moneda)`
- `FOREIGN KEY (a, moneda_llega) REFERENCES cuenta(id, moneda)`
- `CHECK (de IS NOT a)`
- `CHECK (moneda_sale <> moneda_llega OR sale = llega)`

**Índices:** `pase_de` (de), `pase_a` (a)

## corte

El día y el monto en que una cuenta coincidió con el banco (RF-34).

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | TEXT | PK | No |  | Identificador, creado en el teléfono |
| `cuenta_id` | TEXT | FK [cuenta](#cuenta) | No |  | Su cuenta |
| `momento` | INTEGER |  | No |  | Milisegundos desde 1970 |
| `contado` | INTEGER |  | No |  | Lo que hay de verdad |
| `esperado` | INTEGER |  | No |  | Lo que decía la app en ese momento |
| `nota` | TEXT |  | No | `''` | Texto libre |
| `sync` | INTEGER |  | No | `1` | 0 igual que la copia, 1 por subir, 2 por borrar en la copia |
| `rev` | INTEGER |  | No | `0` | Sube con cada cambio local; evita dar por subido algo que cambió durante el envío |
| `error` | TEXT |  | No | `''` | Por qué la hoja no lo aceptó; vacío si no hay problema |

**Índices:** `corte_cuenta` (cuenta_id, momento)

## limite

Tope mensual de una categoría.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | TEXT | PK | No |  | Identificador, creado en el teléfono |
| `categoria_id` | TEXT | FK [categoria](#categoria) | No |  | Su categoría |
| `moneda` | TEXT | FK [moneda](#moneda) | No |  | Moneda del monto |
| `centavos` | INTEGER |  | No |  | Monto, en la unidad menor de su moneda. Regla: `centavos > 0` |
| `sync` | INTEGER |  | No | `1` | 0 igual que la copia, 1 por subir, 2 por borrar en la copia |
| `rev` | INTEGER |  | No | `0` | Sube con cada cambio local; evita dar por subido algo que cambió durante el envío |
| `error` | TEXT |  | No | `''` | Por qué la hoja no lo aceptó; vacío si no hay problema |

**Reglas**

- `UNIQUE (categoria_id, moneda)`

## fijo

Pagos e ingresos que se repiten (RF-22).

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | TEXT | PK | No |  | Identificador, creado en el teléfono |
| `concepto` | TEXT |  | No |  | Qué fue |
| `ingreso` | INTEGER |  | No | `0` | 1 ingreso, 0 egreso |
| `categoria_id` | TEXT | FK [categoria](#categoria) | No |  | Su categoría |
| `cuenta_id` | TEXT | FK [cuenta](#cuenta) | Sí |  | Su cuenta |
| `moneda` | TEXT | FK [moneda](#moneda) | No |  | Moneda del monto |
| `centavos` | INTEGER |  | No |  | Monto, en la unidad menor de su moneda. Regla: `centavos > 0` |
| `cada` | TEXT |  | No | `'mes'` | Cada cuánto se repite: `semana`, `quincena`, `mes`, `anio` |
| `desde` | TEXT |  | No |  | Primera fecha; de ahí salen las demás |
| `activo` | INTEGER |  | No | `1` | 0 = archivado |
| `sync` | INTEGER |  | No | `1` | 0 igual que la copia, 1 por subir, 2 por borrar en la copia |
| `rev` | INTEGER |  | No | `0` | Sube con cada cambio local; evita dar por subido algo que cambió durante el envío |
| `error` | TEXT |  | No | `''` | Por qué la hoja no lo aceptó; vacío si no hay problema |

**Reglas**

- `FOREIGN KEY (categoria_id, ingreso) REFERENCES categoria(id, ingreso)`
- `FOREIGN KEY (cuenta_id, moneda) REFERENCES cuenta(id, moneda)`

## fijo_vez

Fechas de un fijo ya registradas o saltadas (RF-22).

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `fijo_id` | TEXT | PK, FK [fijo](#fijo) | No |  | Su fijo |
| `fecha` | TEXT | PK | No |  | Día, `AAAA-MM-DD` |

**Reglas**

- `PRIMARY KEY (fijo_id, fecha)`

## meta

Para qué se ahorra (RF-40).

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | TEXT | PK | No |  | Identificador, creado en el teléfono |
| `nombre` | TEXT |  | No |  | Nombre que se muestra |
| `icono` | TEXT |  | No | `''` | Nombre del icono en Phosphor |
| `moneda` | TEXT | FK [moneda](#moneda) | No |  | Moneda del monto |
| `objetivo` | INTEGER |  | Sí |  | Cuánto se quiere juntar; vacío = sin tope. Regla: `objetivo > 0` |
| `limite` | TEXT |  | Sí |  | Fecha deseada |
| `activa` | INTEGER |  | No | `1` | 0 = ya se cumplió: su dinero quedó libre |
| `sync` | INTEGER |  | No | `1` | 0 igual que la copia, 1 por subir, 2 por borrar en la copia |
| `rev` | INTEGER |  | No | `0` | Sube con cada cambio local; evita dar por subido algo que cambió durante el envío |
| `error` | TEXT |  | No | `''` | Por qué la hoja no lo aceptó; vacío si no hay problema |
| `color` | TEXT |  | No | `'mostaza'` | Color de su bolsillo |

**Reglas**

- `UNIQUE (id, moneda)`

## aporte

Dinero apartado para una meta; no cambia el saldo de su cuenta (RF-41).

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | TEXT | PK | No |  | Identificador, creado en el teléfono |
| `meta_id` | TEXT | FK [meta](#meta) | No |  | Su meta |
| `cuenta_id` | TEXT | FK [cuenta](#cuenta) | No |  | Dónde está ese dinero |
| `moneda` | TEXT |  | No |  | Moneda del monto |
| `fecha` | TEXT |  | No |  | Día, `AAAA-MM-DD` |
| `centavos` | INTEGER |  | No |  | Negativo = sacarlo de la meta. Regla: `centavos <> 0` |
| `sync` | INTEGER |  | No | `1` | 0 igual que la copia, 1 por subir, 2 por borrar en la copia |
| `rev` | INTEGER |  | No | `0` | Sube con cada cambio local; evita dar por subido algo que cambió durante el envío |
| `error` | TEXT |  | No | `''` | Por qué la hoja no lo aceptó; vacío si no hay problema |

**Reglas**

- `FOREIGN KEY (meta_id, moneda) REFERENCES meta(id, moneda)`
- `FOREIGN KEY (cuenta_id, moneda) REFERENCES cuenta(id, moneda)`

**Índices:** `aporte_meta` (meta_id), `aporte_cuenta` (cuenta_id)

## activo

Lo que se tiene o se sigue: acciones, fondos, índices y cripto.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | TEXT | PK | No |  | Identificador, creado en el teléfono |
| `tipo` | TEXT |  | No |  | Clase de inversión: `accion`, `etf`, `cripto`, `nft`, `fondo`, `bono`, `otro` |
| `simbolo` | TEXT |  | No |  | Clave con la que cotiza |
| `nombre` | TEXT |  | No |  | Nombre que se muestra |
| `moneda` | TEXT | FK [moneda](#moneda) | No |  | En la que se cotiza |
| `fuente` | TEXT |  | No | `'manual'` | Quién da el precio |
| `fuente_id` | TEXT |  | No | `''` | Cómo lo llama esa fuente |
| `activo` | INTEGER |  | No | `1` | 0 = archivado |
| `sync` | INTEGER |  | No | `1` | 0 igual que la copia, 1 por subir, 2 por borrar en la copia |
| `rev` | INTEGER |  | No | `0` | Sube con cada cambio local; evita dar por subido algo que cambió durante el envío |
| `error` | TEXT |  | No | `''` | Por qué la hoja no lo aceptó; vacío si no hay problema |

## operacion

Compras, ventas y entradas de un activo.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | TEXT | PK | No |  | Identificador, creado en el teléfono |
| `fecha` | TEXT |  | No |  | Día, `AAAA-MM-DD` |
| `cuenta_id` | TEXT | FK [cuenta](#cuenta) | Sí |  | NULL = no salió de ninguna cuenta, o ya se quitó |
| `activo_id` | TEXT | FK [activo](#activo) | No |  | Su activo |
| `tipo` | TEXT |  | No |  | Entrada y salida no mueven dinero: `compra`, `venta`, `dividendo`, `entrada`, `salida` |
| `cantidad` | INTEGER |  | No |  | Unidades, en cienmillonésimas. Regla: `cantidad >= 0` |
| `moneda` | TEXT |  | No |  | Moneda de lo pagado o recibido |
| `centavos` | INTEGER |  | No |  | Lo que salió o llegó, con comisión; en entrada, su costo. Regla: `centavos >= 0` |
| `comision` | INTEGER |  | No | `0` | Parte de centavos, solo informativa. Regla: `comision >= 0` |
| `nota` | TEXT |  | No | `''` | Texto libre |
| `sync` | INTEGER |  | No | `1` | 0 igual que la copia, 1 por subir, 2 por borrar en la copia |
| `rev` | INTEGER |  | No | `0` | Sube con cada cambio local; evita dar por subido algo que cambió durante el envío |
| `error` | TEXT |  | No | `''` | Por qué la hoja no lo aceptó; vacío si no hay problema |

**Reglas**

- `FOREIGN KEY (cuenta_id, moneda) REFERENCES cuenta(id, moneda)`
- `CHECK ((tipo = 'dividendo') = (cantidad = 0))`
- `CHECK (tipo IN ('entrada', 'salida') OR centavos > 0)`

**Índices:** `operacion_por` (cuenta_id, activo_id, fecha)

## precio

Un precio por activo y día.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `activo_id` | TEXT | PK, FK [activo](#activo) | No |  | Su activo |
| `fecha` | TEXT | PK | No |  | Día, `AAAA-MM-DD` |
| `valor` | REAL |  | No |  | Precio de una unidad. Solo para estimar. Regla: `valor >= 0` |
| `origen` | TEXT |  | No |  | Quién dio el valor |

**Reglas**

- `PRIMARY KEY (activo_id, fecha)`

## tipo_cambio

Tipos de cambio de referencia. **Todavía no se usa** (RF-39).

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `de` | TEXT | PK, FK [moneda](#moneda) | No |  | Moneda de origen |
| `a` | TEXT | PK, FK [moneda](#moneda) | No |  | Moneda de destino |
| `fecha` | TEXT | PK | No |  | Día, `AAAA-MM-DD` |
| `valor` | REAL |  | No |  | Cuántos "a" da un "de". Regla: `valor > 0` |
| `origen` | TEXT |  | No |  | Quién dio el valor |

**Reglas**

- `PRIMARY KEY (de, a, fecha)`
- `CHECK (de <> a)`

## app

Apps que avisaron y la cuenta que se propone para cada una.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `paquete` | TEXT | PK | No |  | Identificador de la app en Android |
| `nombre` | TEXT |  | No |  | Nombre que se muestra |
| `cuenta_id` | TEXT | FK [cuenta](#cuenta) | Sí |  | Cuenta que se propone |

## aviso

Notificaciones con monto y qué se decidió.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | INTEGER | PK | No |  | Número consecutivo |
| `clave` | TEXT | UK | No |  | Notificación y momento: no se guarda dos veces |
| `paquete` | TEXT |  | No | `''` | Identificador de la app que avisó |
| `app` | TEXT |  | No |  | Nombre de la app que avisó |
| `texto` | TEXT |  | Sí |  | Lo que decía; se borra 90 días después de decidir |
| `momento` | INTEGER |  | No |  | Milisegundos desde 1970 |
| `tipo` | TEXT |  | No |  | Qué parece ser: `gasto`, `ingreso`, `retiro` |
| `moneda` | TEXT | FK [moneda](#moneda) | No |  | Moneda del monto |
| `centavos` | INTEGER |  | No |  | 0 = no se entendió. Regla: `centavos >= 0` |
| `lugar` | TEXT |  | No | `''` | Comercio o persona |
| `categoria_id` | TEXT | FK [categoria](#categoria) | Sí |  | Categoría propuesta |
| `grupo_id` | TEXT | FK [grupo](#grupo) | Sí |  | Grupo propuesto |
| `cuenta_id` | TEXT | FK [cuenta](#cuenta) | Sí |  | Cuenta propuesta |
| `duda` | TEXT |  | No | `''` | Advertencia que se muestra |
| `estado` | TEXT |  | No |  | Qué se decidió: `pendiente`, `no_entendido`, `registrado`, `movido`, `descartado` |
| `motivo` | TEXT |  | Sí |  | Por qué se descartó; solo en descartados: `ajeno`, `repetido`, `sin_motivo` |
| `decidido` | INTEGER |  | Sí |  | Cuándo se decidió |
| `mov_id` | TEXT | FK [mov](#mov) | Sí |  | Movimiento que creó |
| `pase_id` | TEXT | FK [pase](#pase) | Sí |  | Pase que creó |

**Reglas**

- `CHECK ((estado = 'descartado') = (motivo IS NOT NULL))`
- `CHECK (mov_id IS NULL OR estado = 'registrado')`
- `CHECK (pase_id IS NULL OR estado = 'movido')`

**Índices:** `aviso_estado` (estado, momento), `aviso_repetido` (centavos, momento), `aviso_mov` (mov_id), `aviso_pase` (pase_id)

## regla

Lo aprendido al corregir un comercio.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `lugar` | TEXT | PK | No |  | En minúsculas |
| `concepto` | TEXT |  | No |  | Concepto que se propone |
| `categoria_id` | TEXT | FK [categoria](#categoria) | No |  | Categoría que se propone |
| `grupo_id` | TEXT | FK [grupo](#grupo) | Sí |  | Grupo que se propone |

## pista

Qué categoría actual corresponde a cada nombre del catálogo inicial.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `nombre` | TEXT | PK | No |  | Nombre en `CatalogoInicial` |
| `categoria_id` | TEXT | FK [categoria](#categoria) | No |  | Categoría que hoy cumple ese papel |

## antes

Nombres anteriores de categorías y grupos, hasta que la hoja deje de usarlos.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `tipo` | TEXT | PK | No |  | Qué se renombró: `ingreso`, `egreso`, `grupo` |
| `nombre` | TEXT | PK | No |  | Nombre anterior |
| `id` | TEXT |  | No |  | Categoría o grupo que lo tenía |

**Reglas**

- `PRIMARY KEY (tipo, nombre)`

## quitado

Lo eliminado que falta avisar a la hoja.

| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |
|---|---|---|---|---|---|
| `id` | TEXT | PK | No |  | Identificador de lo eliminado |
| `tipo` | TEXT |  | No |  | Qué era: `cuenta`, `pase`, `corte`, `limite`, `categoria`, `grupo`, `activo`, `operacion`, `meta`, `aporte`, `fijo` |

## Vistas

| Vista | Qué da |
|---|---|
| `saldo_cuenta` | Dinero por cuenta y moneda; sin cuenta = sin asignar. No incluye el valor de las inversiones. |
| `gasto_mes` | Egresos por mes, categoría y moneda. |
| `apartado` | Cuánto lleva cada meta y en qué cuenta está. |
| `posicion` | Cuánto hay de cada activo y su último precio. |
