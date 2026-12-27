# 7. Interfaces

Todo lo que cruza un límite: entre Flutter y Kotlin, y entre el teléfono e internet.

| Interfaz | Con quién | Protocolo | ¿Obligatoria? |
|---|---|---|---|
| [Puente](#puente-entre-flutter-y-kotlin) | Flutter y Kotlin | `MethodChannel` "mivaro" | Sí |
| [Hoja](#hoja-de-google) | Apps Script de la persona | HTTPS, JSON | No |
| [Precios](#precios) | CoinGecko y DataBursatil | HTTPS, JSON | No |
| [Versiones](#versiones) | GitHub Releases | HTTPS, JSON | No; se apaga en Ajustes |
| [Sistema](#entradas-desde-android) | Android | Servicios e intents | Según la función |

## Puente entre Flutter y Kotlin

- El lado de Dart es la clase `Nativo`, en `lib/datos.dart`. El de Kotlin, `Puente.kt` y `MainActivity.kt`.
- Lo que tiene varios campos viaja como texto JSON. El dinero va en centavos enteros y las fechas como `AAAA-MM-DD`.
- Un error llega como `PlatformException` con un mensaje listo para mostrarse.
- Las acciones de datos corren en un solo hilo. Las de red, en otro, para que una descarga no detenga la app.

### Leer

| Acción | Recibe | Devuelve |
|---|---|---|
| `estado` | | Todo lo que las pantallas necesitan: movimientos, saldo, tarjetas, inversiones, avisos, catálogos, permisos y ajustes |
| `ruta` | | A dónde ir al abrir: `nuevo`, `archivo` o `aviso:7`. Se usa una vez |
| `tema` | | `sistema`, `claro` u `oscuro` |
| `apps` | | Apps instaladas, con las de dinero marcadas |

### Movimientos y avisos

| Acción | Recibe | Qué hace |
|---|---|---|
| `guardar` | Movimiento | Crea si no trae `id`; si no, cambia |
| `borrar` | Id | Marca para borrar también en la hoja |
| `aprobar` | `aviso` y, si se editó, `mov` | Registra el aviso. Devuelve `false` si ya estaba decidido |
| `ignorar` | Id del aviso | Lo descarta |
| `recuperar` | Id del aviso | Deshace lo anterior |

### Tarjetas, categorías y límites

| Acción | Recibe | Qué hace |
|---|---|---|
| `guardarCuenta` | Tarjeta, con cuánto hay de verdad | Crea o cambia, y ajusta con un pase |
| `quitarCuenta` | Id | La elimina y deja su dinero sin asignar |
| `ordenarCuentas` | Lista de ids | Guarda el orden de la cartera |
| `pasar` | `de`, `a`, `centavos` | Mueve dinero entre dos |
| `cuadrar` | `cuenta`, `contado`, `dejar` | Compara y devuelve la diferencia. Con cero guarda el corte; con `dejar`, la señala por aclarar |
| `guardarRubro` | Categoría o grupo | Crea o cambia |
| `borrarRubro` | `id`, `tipo`, `destino` | Elimina y pasa sus movimientos a otra |
| `ordenarRubros` | `tipo`, `ids` | Guarda el orden de las categorías de un tipo, o de los grupos |
| `limite` | `categoria`, `centavos` | Pone el límite; con 0 lo quita |

### Metas y pagos fijos

| Acción | Recibe | Qué hace |
|---|---|---|
| `guardarMeta` | Meta | Crea o cambia lo que la describe. Devuelve su id |
| `apartar` | `meta`, `cuenta`, `centavos` | Aparta; en negativo, saca. Devuelve el id del aporte |
| `quitarAporte` | Id | Deshace un aporte |
| `terminarMeta` | `meta`, `cumplida` | La da por cumplida y suelta su dinero, o la reabre |
| `quitarMeta` | Id | La elimina; el dinero sigue en su cuenta |
| `guardarFijo` | Pago fijo | Crea o cambia. Devuelve su id |
| `registrarFijo` | `fijo`, `fecha`, `mov` opcional | Anota esa vez. Devuelve el id del movimiento, o nada si ya estaba |
| `saltarFijo` | `fijo`, `fecha` | Da por atendida esa fecha sin anotar |
| `deshacerFijo` | `fijo`, `fecha`, `mov` | Vuelve a dejarla pendiente |
| `quitarFijo` | Id | Lo elimina; lo registrado se conserva |

### Inversiones

| Acción | Recibe | Qué hace | Red |
|---|---|---|---|
| `guardarOperacion` | Operación y su activo | Registra compra, venta o entrada | |
| `borrarOperacion` | Id | La elimina | |
| `seguir` | Activo | Lo agrega sin operaciones | |
| `borrarInversion` | Id del activo | Lo elimina con sus operaciones | |
| `ponerPrecio` | `activo`, `valor` | Guarda el precio de hoy, escrito a mano | |
| `buscarBolsa` | Texto | Busca en la lista guardada en el teléfono | |
| `buscarCripto` | Texto | Busca en CoinGecko | Sí |
| `mirar` | Activo | Precio y último año, sin guardar nada | Sí |
| `precios` | `true` para forzar | Actualiza lo que se sigue. Devuelve si algo cambió | Sí |
| `ponerClaveBolsa` | Clave | La comprueba, la guarda y baja la lista de la bolsa | Sí |
| `quitarClaveBolsa` | | La olvida | |
| `creditosBolsa` | | Créditos que quedan en el mes | Sí |

### Hoja, archivo y versiones

| Acción | Recibe | Qué hace | Red |
|---|---|---|---|
| `conectar` | Código de conexión | Lo valida y pide el primer envío | |
| `desconectar` | | Olvida el código; no borra datos | |
| `sincronizar` | | Pide un envío | En segundo plano |
| `elegirArchivo` | | Abre el explorador. Devuelve si se eligió uno | |
| `leerArchivo` | | Dice qué traería, sin guardar | |
| `importar` | | Guarda lo leído. Devuelve cuántos | |
| `crearArchivo` | Nombre | Pregunta dónde guardar. Devuelve si se eligió | |
| `respaldar` | Contraseña | Escribe ahí todo, cifrado, y lo relee para comprobarlo | |
| `exportar` | | Escribe ahí los movimientos en CSV | |
| `abrirRespaldo` | Contraseña | Abre el archivo elegido. Devuelve fecha y cuánto trae, sin cambiar nada | |
| `restaurar` | | Cambia todo por lo que se abrió. Devuelve el tema | |
| `buscarVersion` | `true` para forzar | Pregunta a GitHub | Sí |
| `actualizar` | | Descarga, comprueba e inicia la instalación | Sí |

### Permisos y ajustes

| Acción | Qué hace |
|---|---|
| `pedirLeer`, `pedirAvisar`, `pedirBateria` | Abren el permiso o el ajuste de Android |
| `reconectar` | Apaga y prende el servicio que lee avisos |
| `probar` | Simula el aviso de un banco |
| `elegirApps` | Guarda de qué apps se leen avisos |
| `nombre` | Guarda el nombre propio, para reconocer pases entre cuentas |
| `candado` | Dice si se pide la huella al abrir |
| `ponerCandado` | Lo activa o lo quita, después de pedir la huella |
| `desbloquear` | Pide huella, rostro o PIN. Devuelve si fue correcta |
| `fuera` | Milisegundos desde que la app dejó de verse |
| `bienvenida` | Los primeros pasos ya se vieron o se saltaron |
| `ponerTema`, `ocultar`, `verInversiones`, `verMetas`, `verFijos`, `recordarFijos`, `preciosSolos`, `buscarVersiones` | Guardan una preferencia |
| `abrir` | Abre un enlace en el navegador |

### De Kotlin a Flutter

| Aviso | Cuándo | Datos |
|---|---|---|
| `cambio` | Cambió algo fuera de la pantalla: un aviso, un envío o la lectura | |
| `avance` | Durante la descarga de una versión | 0 a 100 |
| `instalacion` | Android terminó o rechazó la instalación | Texto para mostrar |

## Archivo de respaldo

Extensión `.mivaro`. Empieza con la marca `MIVARO1`, seguida de los datos para derivar la llave, que no son secretos, y del contenido cifrado con AES-256-GCM. El encabezado también queda protegido: si se cambia un solo byte, no abre.

Adentro hay un JSON comprimido con la versión del esquema, la fecha, los ajustes y cada tabla. Se acepta desde la versión 8; uno más nuevo que la app se rechaza. Al recuperarlo se cambia todo en una sola transacción y se vuelve a subir a la hoja que esté conectada.

## Hoja de Google

`POST` a la dirección del script. Apps Script contesta con una redirección a `script.googleusercontent.com`, que se lee con `GET`; no se acepta otro destino. Espera hasta 20 segundos para conectar y 90 para responder.

El código de conexión tiene la forma `https://script.google.com/macros/s/ID/exec#CLAVE`. La clave nunca va en la dirección que se consulta, sino dentro del mensaje.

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
- `extras` viven en la pestaña oculta App. Hoy son cuentas, pases, cortes, límites, categorías, grupos, activos, operaciones, metas, aportes y fijos.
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

### Qué pasa si falla

| Respuesta | Qué hace la app |
|---|---|
| Sin conexión, 429 o 5xx | Reintenta desde los 30 segundos, cada vez más espaciado |
| `"ok": false` | Muestra el mensaje de la hoja y se detiene |
| Otra cosa | Pide revisar que el script esté implementado para "Cualquier usuario" |

## Precios

Las dos fuentes implementan `FuentePrecio`. Solo se envía qué se consulta, nunca cuánto se tiene.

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
- La clave de DataBursatil se guarda cifrada en los ajustes privados de la app. No va a la hoja, a las pantallas ni a los mensajes de error.
- Se descartaron Twelve Data, porque la bolsa mexicana es de pago; Google Finance, porque no deja leer el historial desde una app, y Yahoo Finance, porque su acceso no es oficial.
- El valor se muestra con "aprox.", su fecha y su origen.
- La ganancia usa costo promedio. No sirve como cálculo de impuestos.

## Versiones

| Paso | Dirección | Qué se comprueba |
|---|---|---|
| Buscar | `api.github.com/repos/tinnlaroli/mivaro/releases/latest` | Que el instalador sea de este repo y traiga huella |
| Descargar | La del archivo, que redirige a `githubusercontent.com` | Solo ese sitio, el tamaño y la huella SHA-256 |
| Instalar | `PackageInstaller` | Android exige la misma firma que la versión instalada |

## Entradas desde Android

| Entrada | Componente | Para qué |
|---|---|---|
| `NotificationListenerService` | `Escucha` | Leer avisos de las apps elegidas |
| `TileService` | `Mosaico` | Anotar desde el panel rápido |
| Accesos del icono | `res/xml/accesos.xml` | Anotar al dejar presionado el icono |
| `ACTION_SEND` de un `.xlsx` | `MainActivity` | Importar una hoja compartida |
| Botones de la notificación | `Respuesta` | Registrar o ignorar con la app cerrada. No es accesible desde otras apps |
| Resultado de instalar | `Instalacion` | Decir cómo terminó. No es accesible desde otras apps |

| Permiso | Para qué | Si no se da |
|---|---|---|
| Leer notificaciones | Detectar movimientos | Se anota a mano |
| Mostrar notificaciones | Pedir aprobación | Los avisos esperan en Inicio |
| Instalar apps | Actualizar desde la app | Se descarga desde GitHub |
| Internet | Hoja, precios y versiones | Todo lo demás funciona |
