# 3. Arquitectura

## Qué guía el diseño

| Objetivo | Cómo se logra |
|---|---|
| Privacidad | Sin servidor propio; todo empieza y se queda en el teléfono |
| Funcionar sin internet | La base local manda y la red va aparte |
| Detectar con la app cerrada | El núcleo es Kotlin, no Flutter |
| Saldos exactos | Dinero en enteros, saldos calculados y reglas dentro de la base |
| Que cualquiera pueda aportar | Pocas piezas, dominio sin Android y una clase por banco |

## Contexto

Quién usa MiVaro y con qué habla.

```mermaid
flowchart TB
  U(["Persona"])
  M["<b>MiVaro</b><br>App para Android"]
  B["Apps de los bancos"]
  G["Hoja de Google<br>de la persona"]
  C["CoinGecko"]
  D["DataBursatil"]
  H["GitHub Releases"]
  U -- "anota, decide y consulta" --> M
  B -- "notificaciones" --> M
  M <-- "copia, opcional" --> G
  M -- "qué cripto" --> C
  M -- "qué acción, con clave propia" --> D
  M -- "¿hay versión nueva?" --> H
```

## Capas

```mermaid
flowchart TB
  subgraph F["Presentación: Flutter, lib/"]
    PA["Pantallas y piezas"] --> PS["PrincipalState"]
    PS --> NA["Nativo y modelos"]
  end
  PU{{"MethodChannel mivaro"}}
  subgraph K["Núcleo: Kotlin"]
    MA["MainActivity<br>red y permisos"]
    PK["Puente<br>datos"]
    subgraph SI["sistema/"]
      ES["Escucha"]
      AV["Avisar y Respuesta"]
      SY["Sincronizar y Turno"]
      AC["Actualizar"]
      MO["Mosaico"]
    end
    subgraph DA["datos/"]
      LI["Libro"]
      RE["Movimientos, Cuentas, Catalogos,<br>Avisos, Inversiones, Respaldo"]
      HO["HojaRemota"]
      PR["precios/"]
      LI --> RE
    end
    subgraph DO["dominio/"]
      RG["dinero, diario,<br>inversion, aviso"]
    end
    BD[("SQLite")]
  end
  NA <--> PU
  PU <--> MA
  MA --> PK
  PK --> LI
  MA --> PR
  MA --> AC
  ES --> LI
  ES --> AV
  AV --> LI
  SY --> LI
  SY --> HO
  RE --> RG
  RE --> BD
```

- **Las dependencias van hacia el dominio.** El dominio no conoce Android, la base ni la red, y se prueba en la computadora.
- **Flutter solo pinta.** Pide datos y manda acciones por el [puente](7-interfaces.md#puente-entre-flutter-y-kotlin); no guarda dinero.
- **La base local manda.** Las pantallas nunca esperan a la red.
- **La hoja y los precios son opcionales.** Sin ellos la app funciona completa.

## Carpetas

```text
lib/                      pantallas en Flutter
  main.dart               arranque, navegación y PrincipalState
  datos.dart              Nativo (puente) y modelos
  inicio, movimientos, mes, tarjetas, inversiones .dart   secciones
  anotar, categoria, catalogos, ajustes, bolsa, importar, actualizar .dart   pantallas
  tema, piezas, iconos, graficas, disenos, menu .dart     aspecto y piezas comunes
  animar, carga, avisos, deslizar .dart                   movimiento y gestos
android/app/src/main/kotlin/io/github/tinnlaroli/mivaro/
  dominio/                reglas, sin Android
    dinero/  diario/  inversion/  aviso/  aviso/lectores/
  datos/                  repositorios, hoja, Excel y precios/
  sistema/                lo que Android llama o corre en segundo plano
  Puente.kt  MainActivity.kt
android/app/src/main/sqldelight/    esquema y consultas
android/app/src/main/resources/     migraciones
apps-script/              script de la hoja y su prueba
plantilla/                hoja vacía y ejemplo
tool/                     capturas, recorrido y llave de firma
```

## Hilos

| Hilo | Qué corre | Por qué |
|---|---|---|
| Principal | Pantallas y respuestas del puente | Android lo exige |
| `hilo`, uno solo | Acciones de datos del puente | Se atienden en orden y no traban la pantalla |
| `red`, uno solo | Precios, búsquedas y descarga de versiones | Una red lenta no detiene lo demás |
| WorkManager | `Sincronizar` | Sigue con la app cerrada y espera internet |
| Servicio de notificaciones | `Escucha` | Lo llama Android |

Todos comparten una conexión a la base, la de `Libro`. Un aviso se procesa a la vez (`@Synchronized`), y `Turno` evita dos envíos al mismo tiempo.

## Errores

| Dónde | Qué se hace |
|---|---|
| Dato inválido | El repositorio lanza un mensaje entendible, la transacción se deshace y la pantalla lo muestra |
| Un aviso que falla | Se anota solo el tipo de error; el servicio sigue con los demás |
| Red | No se pierde nada. Lo automático va en silencio y lo pedido a mano dice qué pasó |
| Una fila dañada en la hoja | Se salta y se avisa cuántas hubo |

No hay reportes automáticos de errores: mandarían datos fuera del teléfono.

## Patrones de diseño

| Patrón | Dónde | Qué resuelve | Hoy |
|---|---|---|---|
| **Capas** | Presentación, dominio, datos | Cambiar una pantalla o la hoja sin tocar las reglas | Hecho en Kotlin |
| **MVVM** | Un `ChangeNotifier` por pantalla | Probar la lógica de la pantalla sin dibujarla | Propuesto: hoy la lógica vive en los `State`, con `PrincipalState` como centro |
| **Observador** | Base → puente → pantallas | Un gasto aprobado desde la notificación aparece solo | Hecho con `Avisar.alCambiar` |
| **Repositorio** | `Movimientos`, `Cuentas`, `Catalogos`, `Metas`, `Inversiones`, `Avisos` | El dominio pide datos sin saber de SQL | Hechos, además de `Fijos` |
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

**SQLDelight:** con 22 tablas no conviene escribir las consultas a mano. El esquema sigue siendo SQL, con sus `CHECK` y llaves compuestas, y cada consulta se revisa al compilar. Room no permite declarar `CHECK`.

## Seguridad y privacidad

| Riesgo | Protección | Estado |
|---|---|---|
| Otra persona toma el teléfono desbloqueado | Huella con `BiometricPrompt`; de respaldo, el PIN o patrón del teléfono | Hecho, si se activa |
| Aprobar desde la pantalla bloqueada | En Android 12 o superior el botón pide desbloquear; en versiones anteriores no hace nada hasta que se desbloquee | Hecho; falta probarlo en un teléfono |
| Capturas o vista de apps recientes con montos | Con el candado activo: `FLAG_SECURE`, o desde Android 13 solo se tapa la vista de recientes | Hecho; desde Android 13 sí permite capturas |
| Alguien obtiene la clave de la hoja | Se puede cambiar con `cambiarClave`. Quien tenga dirección y clave puede leer y modificar la hoja | Hecho: cifrada con Android Keystore |
| El permiso da acceso a todas las notificaciones | Se descarta por app antes de leer el texto | Hecho |
| Datos personales en el repo | Ejemplos inventados y revisión en cada cambio | Parcial: la revisión busca claves y correos |
| Claves de fuentes de precios | Las pone cada persona; no van a la hoja, a las pantallas ni a los errores | Hecho: cifradas con Android Keystore |
| Respaldo en manos ajenas | AES-256-GCM, con la llave sacada de la contraseña por PBKDF2 (600,000 vueltas). Si se olvida, no se recupera | Hecho |
| Una versión alterada de la app | APK firmado, huella comprobada al descargar y [huella de la firma publicada](../../SECURITY.md) | Hecho |
| Robo de inversiones | La app nunca pide claves de casas de bolsa ni frases de recuperación | Por diseño |

La revisión completa está en [9. Seguridad](9-seguridad.md).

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
| **La hoja manda, salvo lo pendiente** | También se edita a mano y es la copia que sobrevive al teléfono | Un cambio simultáneo en la hoja puede perderse |

Las decisiones de producto están en el [índice de documentos](../README.md#decisiones).

## Riesgos

| Riesgo | Efecto | Respuesta |
|---|---|---|
| La app crece y anotar se vuelve lento | Se deja de usar | Anotar no cambia de pantalla ni de pasos; lo extra se apaga y llega al final |
| Una fuente gratuita cierra o cambia | Precios viejos | Siempre hay precio manual y se ve la fecha |
| El aviso real no trae monto o cambia de texto | No detecta | Etapa 1: recolectar avisos reales y convertirlos en pruebas |
| Android desconecta la lectura de avisos. **Ya pasó** en un teléfono real | Se dejan de detectar compras | Se avisa en Inicio, se reconecta con un toque y se repasa la barra al abrir. Se guía para quitar el límite de batería |
| Play Protect bloquea la instalación porque la app lee notificaciones y no viene de una tienda. **Ya pasó** con una persona | No se puede instalar sin apagar esa protección, y no se debe pedir eso | Explicarlo en el README, [solicitar revisión a Google](https://developers.google.com/android/play-protect/warning-dev-guidance) y evaluar una tienda |
| Google exigirá verificar a los desarrolladores [en todo el mundo en 2027](https://developer.android.com/developer-verification) | Una app sin verificar será más difícil de instalar | Decidir el tipo de cuenta antes de que aplique en México |
| Un aviso llega dos veces | Gasto doble | Advertencia de repetido y deshacer |
| Se cambia la estructura de la hoja | Falla la sincronización | Revisar encabezados y mostrar una causa clara |
| Se pierde la llave de firma | No se puede actualizar sin reinstalar | Existe una llave propia fuera del repo; hay que tener más de una copia |
