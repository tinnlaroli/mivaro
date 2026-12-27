# 4. Base de datos

SQLite dentro del teléfono: 22 tablas y 4 vistas. Es la fuente de la app; la hoja de Google es una copia opcional. Cada columna está explicada en el [diccionario de datos](5-diccionario-de-datos.md). El esquema completo está en [Esquema.sq](../../android/app/src/main/sqldelight/io/github/tinnlaroli/mivaro/datos/sql/Esquema.sq).

Los diagramas omiten columnas de control. `sync`, `rev` y `error` están en todas las tablas que se copian.

## Movimientos y catálogos

```mermaid
erDiagram
  MONEDA ||--o{ CUENTA : "se lleva en"
  GRUPO |o--o{ CATEGORIA : "se sugiere"
  CATEGORIA ||--o{ MOV : clasifica
  GRUPO |o--o{ MOV : agrupa
  CUENTA |o--o{ MOV : "paga o recibe"
  CUENTA |o--o{ PASE : "sale de / llega a"
  CUENTA ||--o{ CORTE : "se cuenta"
  MONEDA {
    text codigo PK "MXN, USD"
    text simbolo
    int decimales
  }
  CATEGORIA {
    text id PK
    text nombre UK
    int ingreso "0 gasto, 1 ingreso"
    text icono
    text grupo_id FK
    int orden
    int activa
    int revisar
  }
  GRUPO {
    text id PK
    text nombre UK
    text icono
    int activo
  }
  CUENTA {
    text id PK
    text nombre UK
    text tipo "débito, crédito, efectivo, ahorro, inversión, préstamo"
    text moneda FK
    text digitos "hasta 4"
    int activa
  }
  MOV {
    text id PK
    text fecha
    text concepto
    int ingreso
    text categoria_id FK
    text grupo_id FK
    text cuenta_id FK "vacío = sin asignar"
    text moneda FK
    int centavos "mayor que 0"
    text moneda_original FK
    int monto_original
  }
  PASE {
    text id PK
    text fecha
    text de FK
    text a FK
    int sale
    text moneda_sale FK
    int llega
    text moneda_llega FK
    text motivo "retiro, cambio, entre, asignar, pago, divisas"
  }
  CORTE {
    text id PK
    text cuenta_id FK
    int momento
    int contado
    int esperado
  }
```

## Planear y ahorrar

```mermaid
erDiagram
  CATEGORIA ||--o{ LIMITE : tope
  CATEGORIA ||--o{ FIJO : clasifica
  CUENTA |o--o{ FIJO : "se paga con"
  FIJO ||--o{ FIJO_VEZ : "ya atendido"
  META ||--o{ APORTE : recibe
  CUENTA ||--o{ APORTE : "aparta en"
  LIMITE {
    text id PK
    text categoria_id FK
    text moneda FK
    int centavos
  }
  FIJO {
    text id PK
    text concepto
    int ingreso
    int centavos
    text cada "semana, quincena, mes, año"
    text desde
  }
  FIJO_VEZ {
    text fijo_id PK, FK
    text fecha PK
  }
  META {
    text id PK
    text nombre
    text moneda FK
    int objetivo "opcional"
    text limite "opcional"
    int activa "0 = cumplida"
    text color
  }
  APORTE {
    text id PK
    text meta_id FK
    text cuenta_id FK
    text fecha
    int centavos "negativo = sacar"
  }
```

## Inversiones y precios

```mermaid
erDiagram
  CUENTA |o--o{ OPERACION : "se hace desde"
  ACTIVO ||--o{ OPERACION : "de"
  ACTIVO ||--o{ PRECIO : "vale"
  MONEDA ||--o{ ACTIVO : "cotiza en"
  MONEDA ||--o{ TIPO_CAMBIO : convierte
  ACTIVO {
    text id PK
    text tipo "acción, ETF, cripto, NFT, fondo, bono, otro"
    text simbolo
    text nombre
    text moneda FK
    text fuente "manual u otra"
    text fuente_id
  }
  OPERACION {
    text id PK
    text fecha
    text cuenta_id FK "vacía si no movió dinero de una tarjeta"
    text activo_id FK
    text tipo "compra, venta, dividendo, entrada, salida"
    int cantidad "cienmillonésimas"
    int centavos "con comisión"
    int comision
  }
  PRECIO {
    text activo_id PK, FK
    text fecha PK
    real valor
    text origen
  }
  TIPO_CAMBIO {
    text de PK, FK
    text a PK, FK
    text fecha PK
    real valor
    text origen
  }
```

## Detección

```mermaid
erDiagram
  CUENTA |o--o{ APP : "se propone"
  APP |o..o{ AVISO : envia
  MOV |o--o| AVISO : "nace de"
  PASE |o--o| AVISO : "nace de"
  CATEGORIA ||--o{ REGLA : "se propone"
  CATEGORIA ||--o{ PISTA : "hace el papel de"
  PISTA {
    text nombre PK "el del catálogo inicial"
    text categoria_id FK
  }
  APP {
    text paquete PK
    text nombre
    text cuenta_id FK
  }
  AVISO {
    int id PK
    text clave UK
    text app
    text texto "vacío a los 90 días"
    text tipo "gasto, ingreso, retiro"
    text moneda FK
    int centavos
    text lugar
    text duda
    text estado "pendiente, no entendido, registrado, movido, descartado"
    text motivo "ajeno, repetido, sin motivo"
    text mov_id FK
    text pase_id FK
  }
  REGLA {
    text lugar PK
    text concepto
    text categoria_id FK
    text grupo_id FK
  }
```

Dos tablas no se dibujan porque no tienen llaves foráneas: `antes` y `quitado`. Línea punteada: relación que resuelve la app; un aviso se conserva aunque se deje de leer esa app.

## Qué guarda cada tabla

| Tabla | Para qué | ¿Se copia? |
|---|---|---|
| `moneda` | Monedas disponibles y sus decimales | No; trae una lista inicial |
| `categoria`, `grupo` | Catálogos que administra la persona | Sí |
| `cuenta` | Tarjetas, efectivo, ahorro, inversión y deudas | Sí |
| `mov` | Gastos e ingresos | Sí, en la pestaña de su mes |
| `pase` | Dinero que cambia de lugar o de moneda | Sí |
| `corte` | El día y el monto en que una cuenta coincidió con el banco | Sí |
| `limite` | Tope mensual por categoría | Sí |
| `quitado` | Lo que se quitó aquí y falta avisar a la hoja | Va como marca de quitado |
| `antes` | El nombre anterior de una categoría o un grupo, mientras la hoja todavía lo use | No |
| `fijo`, `fijo_vez` | Lo que se repite y las fechas ya atendidas | Sí; las fechas van con su `fijo` |
| `meta`, `aporte` | Para qué se ahorra y cuánto se ha apartado | Sí |
| `activo`, `operacion` | Qué se tiene invertido y cómo se llegó ahí | Sí |
| `precio`, `tipo_cambio` | Últimos valores de referencia. `tipo_cambio` todavía no se usa | No; se vuelven a descargar. El último escrito a mano va con su `activo` |
| `aviso`, `app`, `regla`, `pista` | Detección y lo aprendido | No |

Las vistas dan los resultados: `saldo_cuenta`, `gasto_mes`, `apartado` y `posicion`.

## Qué es catálogo y qué no

| Lista | Cómo vive | Por qué |
|---|---|---|
| Categorías, grupos, cuentas, metas, activos, apps | Tabla | Cada persona tiene las suyas |
| Monedas | Tabla con lista inicial | Son datos, no lógica |
| Gasto o ingreso, tipo de cuenta, tipo de operación, motivo, estado | `CHECK` en la columna | El código actúa distinto con cada uno; agregar uno siempre pide programar |

## Decisiones

- **Gastos, pases y operaciones van en tablas distintas.** Así un retiro o una inversión no puede contarse como gasto por error.
- **El saldo se calcula, no se guarda.** Con miles de movimientos es inmediato y nunca se desajusta.
- **Dinero y cantidades en enteros; precios en decimales.** Un saldo debe ser exacto. Un valor de mercado es una estimación y se muestra como tal.
- **La cantidad guarda 8 decimales,** como Bitcoin. Las monedas con más decimales se redondean ahí.
- **Categoría desconocida en la hoja: se crea marcada `revisar`.** Se ve y se corrige o se une a otra, sin detener la sincronización. Lo mismo para grupos y cuentas.
- **Eliminar una categoría usada pide a dónde pasan sus movimientos.** La base impide borrarla mientras tenga alguno.
- **`pista` recuerda qué categoría hace el papel de "Comida" o "Salud"** al leer un aviso, aunque ya tenga otro nombre o se haya unido a otra.
- **Cada movimiento guarda su grupo.** La categoría solo lo sugiere.
- **Una base por libro (RF-51).** Separar "Mi dinero" y "El de la casa" en archivos distintos evita filtrar por libro en cada consulta y que algo se mezcle.
- **La cola de subida es la propia fila** (`sync`). Solo las tarjetas, pases, límites, categorías, grupos e inversiones que se quitan se anotan aparte, en `quitado`, hasta que la hoja lo sabe.
- **Renombrar sube un solo cambio.** `antes` recuerda el nombre viejo, y si la hoja todavía lo manda se entiende que es la misma. Con un script anterior, que no cambia las filas, los movimientos se vuelven a subir.
- **Seguir algo es tener su `activo` sin operaciones.** Por eso no hace falta otra tabla y también se respalda en la hoja. Un índice se guarda como `otro`, con un `fuente_id` que empieza con `^`.
- **Una compra sin tarjeta es una `entrada`.** Ya se tenía: suma a la inversión sin tocar lo que queda. Con tarjeta es una `compra` y sí lo baja.
- **Al bajar la hoja se actualiza fila por fila.** Borrar todo y volver a insertarlo rompería los enlaces con los avisos.

## Lo que la base impide

| Regla | Cómo |
|---|---|
| Montos en cero o negativos | `CHECK (centavos > 0)` |
| Un gasto con categoría de ingreso | Llave foránea `(categoria_id, ingreso)` |
| Un monto en pesos en una cuenta de dólares | Llave foránea `(cuenta_id, moneda)` |
| Borrar una categoría o cuenta con movimientos | Llave foránea |
| Mover dinero a la misma cuenta | `CHECK (de IS NOT a)` |
| Un pase en la misma moneda donde llega otro monto | `CHECK` entre `sale` y `llega` |
| Una compra de inversión sin cantidad o sin monto | `CHECK` por tipo de operación |
| Descartar un aviso sin decir por qué | `CHECK` entre `estado` y `motivo` |
| Registrar dos veces la misma notificación | `clave` única |

**No lo impide la base, lo revisa el dominio:** vender más de lo que se tiene, archivar una cuenta con dinero y apartar más de lo disponible. Dependen de una suma.

## Fuera de la base

Van en `SharedPreferences`, en el espacio privado de la app y sin copia en la nube (`allowBackup="false"`):

| Qué | Por qué no en la base |
|---|---|
| Tema, ocultar montos, qué funciones se ven | Son de este teléfono |
| Apps elegidas y nombre propio | Son de este teléfono y privadas |
| Dirección y clave de la hoja, clave de DataBursatil | Secretos: no deben copiarse. Hoy no tienen cifrado adicional |
| Último envío, último aviso, última búsqueda de versión y de precios | Se pueden perder sin consecuencias |

La lista de la bolsa es un archivo aparte que se vuelve a descargar.

La diferencia que se deja por aclarar no tiene tabla: es un `pase` hacia o desde "sin asignar" con la nota `diferencia`. Así la cuenta dice lo mismo que el banco, el total no cambia y se copia a la hoja como cualquier pase. Se borra al aclararla.

## Migraciones

`Esquema.kt` trae cualquier base hasta la versión actual dentro de una sola transacción: si algo falla, queda como estaba.

| Paso | Qué cambió | Cómo |
|---|---|---|
| 1 a 2 | Tablas nuevas para cuentas, pases, metas, inversiones y catálogos | `migracion-1-a-2.sql` |
| 2 a 3 | El emoji deja de ser parte del nombre; los repetidos se juntan | Código en `Esquema.kt` |
| 3 a 4 | Las tarjetas y los límites se copian a la hoja | `migracion-3-a-4.sql` |
| 4 a 5 | Se copian categorías y grupos; llegan `pista` y `antes` | `migracion-4-a-5.sql` |
| 5 a 6 | Se copian las inversiones; una operación puede no tener tarjeta | `migracion-5-a-6.sql` |
| 6 a 7 | Se copian los cortes | `migracion-6-a-7.sql` |
| 7 a 8 | Se usan y se copian metas, aportes y fijos; la meta lleva color | `migracion-7-a-8.sql` |

Para cambiar el esquema:
1. Edita `Esquema.sq` y sube `version` en `Esquema.kt`.
2. Escribe `migracion-N-a-M.sql` en `android/app/src/main/resources` y llámala desde `migrate`.
3. Agrega una prueba que parta de una base con datos de la versión anterior.
4. Corre `python docs/tecnica/generar.py` para actualizar el diccionario.

No se baja de versión: una app anterior no abre una base más nueva.

## Comprobación

```powershell
python docs/probar_esquema.py
```

Crea la base, revisa saldos, monedas, metas, inversiones y restricciones, y migra una base hecha con las tablas de la versión 1. `LibroTest.kt` prueba lo mismo con el código de la app.
