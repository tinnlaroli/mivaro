# 4. Arquitectura y patrones

## Vista general

```mermaid
flowchart TB
  subgraph Tel["Teléfono Android"]
    BN["Apps de los bancos"]
    subgraph P["Presentación: Flutter"]
      PA["Pantallas"] --> MO["Modelos de pantalla"]
    end
    PU{{"Puente: MethodChannel"}}
    subgraph N["Núcleo: Kotlin"]
      SI["Sistema: detector, notificaciones,<br>panel rápido, tareas"]
      DO["Dominio: reglas de dinero,<br>lectores de avisos, decisiones"]
      DA["Datos: repositorios"]
      BD[("SQLite")]
    end
  end
  subgraph Goo["Cuenta de Google de la persona"]
    AS["Apps Script"] <--> SH[("Hoja de cálculo")]
  end
  PR["Fuentes de precios<br>(opcionales)"]
  MO <--> PU
  PU <--> DO
  BN -- "texto del aviso" --> SI
  SI --> DO
  DO --> DA
  DA <--> BD
  DA <-- "HTTPS y clave, opcional" --> AS
  PR -- "precio y tipo de cambio" --> DA
```

- **La base local manda.** Las pantallas nunca esperan a la red.
- **El núcleo es Kotlin** porque debe detectar y aprobar con la app cerrada, cuando Flutter no está corriendo.
- **Flutter solo pinta.** Pide datos y manda acciones por el puente; no guarda dinero ni decide reglas.
- **El dominio no conoce Android.** Se prueba en la computadora, sin teléfono.
- **No hay servidor propio.** La hoja de Google y las fuentes de precios son opcionales; sin ellas la app funciona completa.
- **Cada función extra es un módulo que se apaga:** metas, inversiones, monedas y detección. Apagada no aparece ni corre (RF-52).

## Carpetas

Es el destino. En Kotlin ya existen `dominio/`, `datos/` y `sistema/` con lo que la app hace hoy; lo demás llega con su etapa. Flutter sigue en 5 archivos.

```text
android/.../mivaro/
  dominio/
    dinero/    Dinero, Moneda, Cambio, Patrimonio
    diario/    Movimiento, Pase, Cuenta, Categoria, Corte
    ahorro/    Meta, Limite, Fijo
    inversion/ Activo, Operacion, CostoPromedio
    aviso/     Aviso, Decision, Dudas, lectores/ (uno por banco)
  datos/     Libro, Movimientos, Avisos, Catalogos, HojaRemota, precios/, Respaldo, Preferencias
  sistema/   Escucha, Notificador, Respuesta, Sincronizar, ActualizarPrecios, Recordar, Mosaico, Candado
  Puente.kt  MainActivity.kt
android/app/src/main/sqldelight/   Esquema.sq y las consultas
lib/
  tema/      colores, letra y movimiento de DESIGN.md
  datos/     puente y modelos
  pantallas/ inicio, anotar, decidir, movimientos, mes, patrimonio, metas, inversiones,
             catalogos, cuadrar, avisos, ajustes, bienvenida
  piezas/    vale, cartera, monto, teclado, fila
  l10n/      textos por idioma
```

## Patrones de diseño

| Patrón | Dónde | Qué resuelve | Hoy |
|---|---|---|---|
| **Capas** | Presentación, dominio, datos | Cambiar una pantalla o la hoja sin tocar las reglas | Hecho en Kotlin |
| **MVVM** | Un `ChangeNotifier` por pantalla | Probar la lógica de la pantalla sin dibujarla | Falta: todo vive en los `State` |
| **Observador** | Base → puente → pantallas | Un gasto aprobado desde la notificación aparece solo | Hecho con `Avisar.alCambiar` |
| **Repositorio** | `Movimientos`, `Cuentas`, `Catalogos`, `Metas`, `Inversiones`, `Avisos` | El dominio pide datos sin saber de SQL | Hechos los tres que se usan: `Movimientos`, `Avisos` y `Catalogos` |
| **Fachada** | `Puente` | Una sola entrada para Flutter, con pocas acciones claras | Hecho |
| **Estrategia** | `LectorAhorro`, `LectorGeneral` y uno por banco si hace falta | Agregar un banco sin tocar a los demás | Hecho |
| **Estrategia** | `FuentePrecio`: una por proveedor, más la manual | Cambiar o sumar un proveedor sin tocar inversiones | Hecho con CoinGecko y DataBursatil |
| **Objeto de valor** | `Dinero(centavos, moneda)`, `Cantidad` | Sumar pesos con dólares no compila o falla de inmediato | Hecho `Dinero`; falta `Cantidad` |
| **Cadena de reglas** | `Dudas`: pase, dólares, repetido, retiro | Orden claro de advertencias; cada una se prueba sola | Hecho |
| **Comando con deshacer** | `Decision`: aplicar y revertir | Deshacer retira justo lo que se creó | Falta |
| **Máquina de estados** | Estados de `aviso` | Solo se permiten cambios válidos; tocar dos veces no duplica | Parcial: falta el camino de regreso, para deshacer |
| **Bandeja de salida** | Columnas `sync` y `rev` | Nada se pierde sin internet | Hecho |
| **Operación idempotente** | `id` único en la hoja | Reintentar no duplica | Hecho |
| **Adaptador** | `HojaRemota` | Aísla el formato de Apps Script y permite una hoja falsa en pruebas | Hecho |
| **Instancia única** | `Libro` | Una sola conexión a SQLite para app, servicio y tareas | Hecho |

**Lo que no se usará:** BLoC, inyección con Hilt, Room, módulos de Gradle separados ni guardar cada evento. Agregan más piezas de las que quitan. Las dependencias se pasan por constructor.

**Cambio por el nuevo tamaño:** con 19 tablas ya no conviene escribir las consultas a mano. Se usa **SQLDelight**: el esquema sigue siendo SQL, con sus `CHECK` y llaves compuestas, y cada consulta se revisa al compilar. Room no permite declarar `CHECK`.

## Precios y tipos de cambio

| Qué | Fuente propuesta | Condiciones | Si falla |
|---|---|---|---|
| Divisas | [Frankfurter](https://frankfurter.dev/) | Sin clave. Un valor por día hábil, no en vivo | Último guardado o a mano |
| Cripto | [CoinGecko](https://www.coingecko.com/en/api/pricing) | Sin clave, con tope de consultas por minuto y mención de la fuente. Hasta un año de historia | Último guardado o a mano |
| Acciones, fondos e índices | [DataBursatil](https://databursatil.com/docs.html) | Clave gratuita por persona, 200,000 créditos al mes, uno por KB. Precios en pesos de la bolsa mexicana y del mercado global. Sin historial de índices | Último guardado o a mano |
| NFT, bonos y otros | Ninguna | No hay un precio único confiable | A mano |

- El 22 de diciembre de 2026 Frankfurter y CoinGecko respondieron a una consulta de prueba, los dos con pesos mexicanos. No se ha probado el uso continuo.
- Si una fuente pide clave, cada persona pone la suya. Una clave compartida en un proyecto abierto quedaría a la vista y se agotaría.
- Se consulta al abrir la app, a lo mucho cada media hora, y nunca en segundo plano. Jalar la lista de inversiones consulta en ese momento.
- Solo viaja la clave de la acción o la cripto, nunca la cantidad. Aun así, la fuente puede saber cuáles interesan; por eso no se consulta nada hasta que alguien busca o sigue una, y se apaga en Ajustes.
- La lista de la bolsa se baja cada tres meses y se busca en el teléfono (`CatalogoBolsa`). El buscador de cripto sí pregunta a CoinGecko, después de una pausa al escribir.
- Para gastar pocos créditos: con la bolsa cerrada no se pregunta, todas las acciones van en una consulta, de la historia solo se piden los días que faltan y lo recién visto no se repite. Lo que la fuente tampoco tiene se recuerda para no insistir. Ajustes muestra cuántos quedan.
- La clave de DataBursatil se guarda en los ajustes privados de la app. No va a la hoja, a las pantallas ni a los mensajes de error.
- Se descartaron Twelve Data, porque la bolsa mexicana es de pago; Google Finance, porque no deja leer el historial desde una app, y Yahoo Finance, porque su acceso no es oficial.
- El valor se muestra con "aprox.", su fecha y su origen.
- La ganancia usa costo promedio. No sirve como cálculo de impuestos.

## Contrato con la hoja

Una sola operación, `POST`, que sube cambios y devuelve todo.

```json
{
  "clave": "…",
  "cambios": [
    { "id": "uuid", "borrar": false, "fecha": "2027-01-15", "concepto": "Taxi",
      "categoria": "Transporte y viajes", "grupo": "Salidas y transporte",
      "ingreso": false, "centavos": 8500, "notas": "", "cuenta": "Efectivo" }
  ],
  "extras": [
    { "id": "uuid", "tipo": "pase",
      "datos": { "fecha": "2027-01-15", "de": "uuid", "a": "uuid", "monedaSale": "MXN", "sale": 100000,
                 "monedaLlega": "MXN", "llega": 100000, "motivo": "retiro", "nota": "" } },
    { "id": "uuid", "tipo": "cuenta", "datos": { "quitado": true } }
  ]
}
```

```json
{ "ok": true, "hechos": ["uuid"], "errores": { "otro-uuid": "causa" }, "movimientos": [], "extras": [] }
```

- El `id` va en la columna I, oculta, y la cuenta en la J. Repetir un envío actualiza la fila.
- `extras` viven en la pestaña oculta App. Hoy son cuentas, pases, límites, categorías, grupos, activos y operaciones; después irán cortes, fijos y metas.
- Lo que se quita se marca con `quitado` en lugar de borrarse. Si la pestaña App se pierde, el teléfono la vuelve a llenar; no entiende que todo se quitó.
- Una fila dañada de App se salta y se avisa. Dos tarjetas con el mismo nombre se conservan: la que llegó después queda como "Nu (2)". Dos categorías o grupos con el mismo nombre se juntan en uno.
- Solo hay un envío a la vez. Lo que se pida mientras tanto no lo corta: al terminar, el mismo envío da otra vuelta (`Turno.kt`).
- Los movimientos suben en tandas de 15, y las categorías al final. Así, cuando otro teléfono ve un nombre nuevo, sus movimientos ya lo traen.
- Si cambia el nombre de una categoría o un grupo, el script lo cambia también en las listas de la hoja y en sus movimientos, y conserva su emoji. Por eso la app solo manda el nombre nuevo, no cada movimiento.
- Los movimientos usan **nombres** de categoría y cuenta; la app los convierte a `id`. Una categoría desconocida se crea marcada por revisar; una cuenta desconocida se ignora y el movimiento conserva la que tenía.
- Las pestañas de cada mes solo reciben la moneda principal, porque sus fórmulas suman todo junto. Lo demás va a una pestaña "Otras monedas".
- Un error en un movimiento no detiene a los demás.
- Conflictos: lo que está por subir desde el teléfono gana; en lo demás gana la hoja.
- Los avisos **no** se envían.
- El script ya acepta este formato. **Por agregar:** sumar el mes nuevo en Resumen y Grupos (RF-27), poner las categorías nuevas en sus listas (RF-29) y la pestaña "Otras monedas". Antes hay que revisar las fórmulas de la hoja.

## Seguridad y privacidad

| Riesgo | Protección | Estado |
|---|---|---|
| Otra persona toma el teléfono desbloqueado | Huella con `BiometricPrompt`; de respaldo, el PIN o patrón del teléfono | Falta |
| Aprobar desde la pantalla bloqueada | En Android 12 o superior el botón pide desbloquear; en versiones anteriores abre la app | Falta |
| Capturas o vista de apps recientes con montos | `FLAG_SECURE` cuando el bloqueo está activo | Falta |
| Alguien obtiene la clave de la hoja | Se cifra con Android Keystore y se puede cambiar. Quien tenga URL y clave puede leer y modificar la hoja | Parcial: se guarda sin cifrar |
| El permiso da acceso a todas las notificaciones | Se descarta por app antes de leer el texto; se explica al pedirlo | Hecho; falta explicarlo |
| Datos personales en el repo | Ejemplos inventados y revisión en cada cambio | Parcial: la revisión busca claves y correos |
| Claves de fuentes de precios | Las pone cada persona; cifradas con Android Keystore | Falta |
| Respaldo en manos ajenas | Cifrado con una contraseña que elige la persona; si la olvida, no se recupera | Falta |
| Una versión alterada de la app | APK firmado y huella de la firma publicada | Falta |
| Robo de inversiones | La app nunca pide claves de casas de bolsa ni frases de recuperación | Por diseño |

La huella evita miradas; no cifra la base. De eso se encargan el espacio privado de la app y el cifrado del teléfono.

## Decisiones

| Decisión | Por qué | Costo |
|---|---|---|
| **Solo Android** | Una página web no puede leer las notificaciones del banco | No se usa desde la computadora; para eso está la hoja |
| **Flutter y Kotlin** | Las pantallas ya existen en Flutter; lo que corre en segundo plano debe ser Kotlin | Un puente entre los dos |
| **PIN del teléfono, no uno propio** | Android ya lo guarda y limita los intentos | Quien conozca el PIN del teléfono también entra |
| **Apps Script, no la API de Google** | Evita un proyecto en Google Cloud | Hay que publicar el script a mano |
| **Reglas de texto, no IA, para leer avisos** | Gratis, sin internet y se pueden probar | Cada formato nuevo se agrega a mano |
| **SQLDelight, no Room** | Conserva las reglas de la base y revisa consultas al compilar | Una herramienta más para aprender |
| **Precios opcionales y con clave propia** | Privacidad, y nadie paga un servidor | Un paso más para quien quiera precios automáticos |
| **Seguimiento, no operaciones** | Mover dinero exige permisos, seguridad y regulación de otro nivel | Hay que anotar cada compra |
| **Un archivo por libro** | Nada se mezcla y las consultas no cambian | No hay un total entre libros |

## Riesgos

| Riesgo | Efecto | Respuesta |
|---|---|---|
| La app crece y anotar se vuelve lento | Se deja de usar | Anotar no cambia de pantalla ni de pasos; lo extra se apaga y llega al final |
| Una fuente gratuita cierra o cambia | Precios viejos | Siempre hay precio manual y se ve la fecha |
| El aviso real no trae monto o cambia de texto | No detecta | Etapa 1: recolectar avisos reales y convertirlos en pruebas |
| Samsung duerme la app para ahorrar batería | Avisos tardíos o perdidos | Pedir excluirla del ahorro y probar varios días |
| Un aviso llega dos veces | Gasto doble | Advertencia de repetido y deshacer |
| Se cambia la estructura de la hoja | Falla la sincronización | Revisar encabezados y mostrar una causa clara |
| Se pierde la llave de firma | No se puede actualizar sin reinstalar | Crear una llave propia y respaldarla fuera del repo |
