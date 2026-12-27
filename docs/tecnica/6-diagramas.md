# 6. Diagramas

Cómo está construida la app en la versión 0.4.2. Lo que falta construir está al final, en [Propuestos](#propuestos).

| Vista | Diagramas |
|---|---|
| Uso | [Casos de uso](2-casos-de-uso.md#diagrama) |
| Contexto y capas | [Contexto](3-arquitectura.md#contexto) y [capas](3-arquitectura.md#capas) |
| Datos | [Entidad-relación](4-base-de-datos.md) |
| Estructura | [Dominio](#clases-dominio), [datos](#clases-datos), [sistema](#clases-sistema) |
| Comportamiento | [Detectar](#secuencia-detectar-y-aprobar), [reconectar](#secuencia-reconectar-la-lectura), [sincronizar](#secuencia-sincronizar), [precios](#secuencia-actualizar-precios), [actualizar la app](#secuencia-actualizar-la-app), [estados](#estados-de-un-aviso), [detección](#actividad-detección) |
| Entorno | [Despliegue](#despliegue), [navegación](#navegación) |

Los diagramas de clases muestran lo principal, no cada método.

## Clases: dominio

Kotlin puro: no conoce Android, la base ni la red.

```mermaid
classDiagram
  direction LR
  class Dinero {
    <<value>>
    +Long centavos
    +String moneda
    +plus(Dinero) Dinero
  }
  class Movimiento {
    +String id
    +LocalDate fecha
    +String concepto
    +String categoria
    +String grupo
    +Boolean ingreso
    +String cuenta
    +Sync sync
    +Long rev
  }
  class Cuenta {
    +String nombre
    +TipoCuenta tipo
    +Dinero saldo
  }
  class Aviso {
    +Long id
    +String app
    +String texto
    +Long momento
    +String lugar
    +String duda
    +EstadoAviso estado
  }
  class Lectura {
    +Tipo tipo
    +String lugar
    +String categoria
    +Boolean entreMisCuentas
  }
  class Lector {
    <<interface>>
    +leer(texto, nombre) Lectura
  }
  class Lectores {
    <<object>>
    +para(app) Lector
  }
  class Dudas {
    <<object>>
    +de(Lectura, repetido) String
  }
  class Textos {
    +unico
    +juntos
  }
  Movimiento --> Dinero : monto
  Cuenta --> Dinero : saldo
  Aviso --> Dinero : monto
  Lectura --> Dinero : monto
  Lector <|.. LectorGeneral
  Lector <|.. LectorAhorro
  Lectores ..> Lector : elige
  Lector ..> Lectura : entiende
  Dudas ..> Lectura : revisa
  Textos ..> Lectura : da el texto
```

`Dinero` falla al sumar monedas distintas, en vez de dar un total falso.

## Clases: inversiones

```mermaid
classDiagram
  direction LR
  class Activo {
    +String id
    +TipoActivo tipo
    +String simbolo
    +String nombre
    +String fuenteId
    +esIndice Boolean
  }
  class Operacion {
    +LocalDate fecha
    +TipoOperacion tipo
    +Long cantidad
    +Long centavos
    +String cuenta
  }
  class Precio {
    +LocalDate fecha
    +Double valor
    +String origen
  }
  class Posicion {
    <<value>>
    +Long cantidad
    +Long costo
    +Long realizado
    +con(Operacion) Posicion
  }
  class Historia {
    +Posicion posicion
  }
  class FuentePrecio {
    <<interface>>
    +conoce(id) Boolean
    +actuales(ids) Map
    +historia(id, dias) List
  }
  class ConMemoria {
    <<decorator>>
  }
  Historia --> Activo
  Historia --> "*" Operacion
  Historia --> "*" Precio
  Historia --> Posicion : calcula
  Posicion ..> Operacion : acumula
  FuentePrecio <|.. CoinGecko
  FuentePrecio <|.. DataBursatil
  FuentePrecio <|.. ConMemoria
  ConMemoria o-- FuentePrecio : envuelve
  FuentePrecio ..> Precio : trae
```

La cantidad se guarda en cienmillonésimas. El costo es promedio: al vender la mitad, se va la mitad del costo.

## Clases: metas y pagos fijos

```mermaid
classDiagram
  direction LR
  class Meta {
    +String nombre
    +Long objetivo
    +LocalDate limite
    +Boolean activa
  }
  class Aporte {
    +String cuenta
    +LocalDate fecha
    +Long centavos
  }
  class Fijo {
    +String concepto
    +Boolean ingreso
    +Long centavos
    +LocalDate desde
    +List~LocalDate~ fechas
  }
  class Cada {
    <<enumeration>>
    SEMANA
    QUINCENA
    MES
    ANIO
    +pendientes(desde, hechas, hoy) List~LocalDate~
  }
  class Metas {
    +guardar(meta) String
    +apartar(meta, cuenta, centavos) String
    +libre(cuenta) Long
    +terminar(id, cumplida)
  }
  class Fijos {
    +guardar(fijo) String
    +registrar(id, fecha, movimiento) String
    +saltar(id, fecha)
    +deshacer(id, fecha, movimiento)
  }
  class Recordar {
    <<Worker>>
  }
  class Movimientos
  Meta "1" --> "*" Aporte
  Fijo --> Cada
  Metas ..> Meta
  Fijos ..> Fijo
  Fijos --> Movimientos : anota en
  Recordar ..> Fijos : cada mañana
```

Las fechas de un fijo no se guardan: salen de `desde` y `cada`, menos las ya atendidas.

## Clases: datos

```mermaid
classDiagram
  direction LR
  class Libro {
    <<singleton>>
    +sincronizar(HojaRemota, detener) String
    +cuantosPorSubir()
  }
  class Movimientos {
    +guardar(Movimiento)
    +borrar(id)
    +saldo() Dinero
    +importar(lista, conHoja)
  }
  class Cuentas {
    +guardar(Cuenta)
    +pasar(de, a, centavos)
    +quitar(id)
    +ordenar(ids)
  }
  class Catalogos {
    +guardarCategoria(Categoria)
    +guardarGrupo(Grupo)
    +borrarCategoria(id, destino)
    +ponerLimite(categoria, centavos)
  }
  class Avisos {
    +recibir(Recibido, Lectura) Long
    +registrar(id, Movimiento) Boolean
    +descartar(id)
    +recuperar(id)
  }
  class Inversiones {
    +guardar(Activo, Operacion)
    +seguir(Activo)
    +ponerPrecio(id, valor)
    +actualizar(FuentePrecio)
  }
  class Respaldo {
    +porSubir() List~Extra~
  }
  class HojaRemota {
    <<interface>>
    +enviar(cambios, extras) RespuestaHoja
  }
  class Esquema {
    +create()
    +migrate()
  }
  class ArchivoExcel {
    <<object>>
    +leer(entrada) Contenido
  }
  class Ajustes {
    +tema
    +apps
    +url y clave
    +claveBolsa
  }
  Libro *-- Movimientos
  Libro *-- Cuentas
  Libro *-- Catalogos
  Libro *-- Avisos
  Libro *-- Inversiones
  Libro *-- Respaldo
  Libro ..> HojaRemota
  Libro ..> Esquema : abre la base
  HojaRemota <|.. HojaAppsScript
  Movimientos ..> ArchivoExcel : recibe lo leído
```

`Ajustes` no usa la base: guarda en `SharedPreferences`.

## Clases: sistema

```mermaid
classDiagram
  direction LR
  class MainActivity {
    <<FlutterActivity>>
  }
  class Puente {
    +atender(MethodCall)
  }
  class Escucha {
    <<NotificationListenerService>>
    +conectada
    +repasar()
    +reconectar()
    +procesar()
  }
  class Avisar {
    <<object>>
    +preguntar(Aviso)
    +quitar(id)
    +cambio()
  }
  class Respuesta {
    <<BroadcastReceiver>>
  }
  class Sincronizar {
    <<Worker>>
    +pedirla(Context)
  }
  class Turno {
    +pedir() Boolean
    +correr(tarea)
  }
  class Actualizar {
    +buscar(forzar) Boolean
    +instalar(avance)
  }
  class Instalacion {
    <<BroadcastReceiver>>
  }
  class Mosaico {
    <<TileService>>
  }
  class Libro
  MainActivity *-- Puente
  MainActivity ..> Actualizar
  Puente ..> Libro
  Puente ..> Sincronizar
  Escucha ..> Libro
  Escucha ..> Avisar
  Avisar ..> Respuesta : botones
  Respuesta ..> Libro
  Respuesta ..> Sincronizar
  Sincronizar *-- Turno
  Sincronizar ..> Libro
  Actualizar ..> Instalacion : resultado
  Mosaico ..> MainActivity : abre
```

## Secuencia: detectar y aprobar

```mermaid
sequenceDiagram
  actor U as Persona
  participant B as App del banco
  participant E as Escucha
  participant L as Lectores
  participant D as Avisos
  participant N as Avisar
  participant P as Puente o Respuesta
  participant S as Sincronizar
  B->>E: Notificación
  E->>E: ¿App elegida? ¿Tiene monto?
  E->>L: leer(texto)
  L-->>E: Lectura, o nada si no se entiende
  E->>D: recibir(aviso, lectura)
  D-->>E: id, o nada si ya existía
  opt Se entendió
    E->>N: preguntar(aviso)
    N-->>U: Registrar, Editar o Ignorar
  end
  alt Registrar
    U->>P: Registrar
    P->>D: registrar(id)
    D->>D: Crea el movimiento y lo enlaza, en una transacción
    P->>S: pedirla()
  else Editar
    U->>P: Corrige en el formulario y guarda
    P->>D: registrar(id, movimiento)
    D->>D: Además aprende la corrección del comercio
    P->>S: pedirla()
  else Ignorar
    U->>P: Ignorar
    P->>D: descartar(id)
  end
```

## Secuencia: reconectar la lectura

```mermaid
sequenceDiagram
  actor U as Persona
  participant A as Inicio
  participant E as Escucha
  participant T as Android
  T--xE: Desconecta el servicio
  E->>T: requestRebind()
  U->>A: Abre la app
  A->>E: ¿Conectada? (tras 15 segundos)
  alt Sigue sin conectarse
    A-->>U: "Dejé de recibir los avisos de tu banco"
    U->>A: Toca para reconectar
    A->>T: Apaga y prende el servicio
  end
  T->>E: onListenerConnected()
  E->>E: Revisa los avisos que siguen en la barra
```

## Secuencia: sincronizar

```mermaid
sequenceDiagram
  participant P as Puente o Respuesta
  participant W as Sincronizar
  participant L as Libro
  participant G as Apps Script
  participant H as Hoja
  P->>W: pedirla()
  Note over W: Si ya hay un envío, solo pide otra vuelta
  W->>L: sincronizar(hoja)
  loop Hasta que no falte nada
    L->>L: Toma hasta 15 movimientos, y los extras en la última tanda
    L->>G: POST con clave, cambios y extras
    G->>H: Escribe, buscando por id
    G-->>L: hechos, errores y todo el contenido
    L->>L: Marca lo subido si rev no cambió
    L->>L: Aplica lo de la hoja, salvo lo pendiente
  end
  L-->>W: Mensaje de error, o vacío
  alt Sin conexión
    W->>W: Reintenta desde 30 s, cada vez más espaciado
  end
```

## Secuencia: actualizar precios

```mermaid
sequenceDiagram
  participant A as Pantalla
  participant M as MainActivity
  participant I as Inversiones
  participant C as CoinGecko
  participant D as DataBursatil
  A->>M: precios(forzar)
  M->>M: ¿Pasó media hora o se pidió a mano?
  opt Hay cripto
    M->>I: actualizar(CoinGecko)
    I->>C: Qué cripto
    C-->>I: Precios en pesos
  end
  opt Hay clave y algo de la bolsa
    M->>M: ¿Abrió la bolsa desde la última vez?
    M->>I: actualizar(DataBursatil)
    I->>D: Qué emisoras y los días que faltan
    D-->>I: Precios en pesos, índices en puntos
  end
  I->>I: Guarda un precio por día
  M-->>A: Listo, o la primera falla
```

Va una fuente tras otra. Si una falla, la otra sigue.

## Secuencia: actualizar la app

```mermaid
sequenceDiagram
  actor U as Persona
  participant A as Actualizar
  participant G as GitHub
  participant T as Android
  A->>G: ¿Última versión? (una vez al día)
  G-->>A: Número, novedades, tamaño y SHA-256
  A-->>U: Hay una versión nueva
  U->>A: Actualizar
  opt Falta el permiso de instalar
    A->>T: Abre el ajuste
  end
  A->>G: Descarga el instalador
  A->>A: Compara tamaño y huella
  A->>T: PackageInstaller
  T->>T: Compara la firma
  T-->>U: Pide confirmar
```

## Secuencia: abrir con huella

```mermaid
sequenceDiagram
  actor U as Persona
  participant A as App
  participant C as Candado
  participant T as Android
  U->>A: Abrir
  A->>C: ¿Bloqueada? (inicio o más de 1 min fuera)
  C->>T: BiometricPrompt
  T-->>U: Pide la huella
  alt Huella o PIN del teléfono correctos
    T-->>C: Autenticada
    C-->>A: Mostrar contenido
  else Cancela o falla
    T-->>C: Error
    C-->>A: Seguir tapada, botón Desbloquear
  end
```

Pasa por aquí también lo que se abre desde el panel rápido. Un gasto detectado se guarda aunque la app esté bloqueada.

## Estados de un aviso

```mermaid
stateDiagram-v2
  direction LR
  state "No entendido" as NE
  [*] --> Pendiente: se entendió
  [*] --> NE: tiene monto, falta el tipo
  Pendiente --> Registrado: Registrar o Editar
  NE --> Registrado: completar a mano
  Pendiente --> Descartado: Ignorar
  NE --> Descartado: Ignorar
  Descartado --> Pendiente: Deshacer
  Descartado --> NE: Deshacer
  Registrado --> [*]
  Descartado --> [*]: a los 90 días se borra el texto
```

La base también admite `movido`, para un aviso que resultó ser un pase. Todavía no se usa en las pantallas (RF-13).

## Actividad: detección

```mermaid
flowchart TD
  I((" ")) --> E{"¿App elegida?"}
  E -- No --> F1((("Fin")))
  E -- Sí --> J{"¿Resumen de un grupo<br>con sus avisos presentes?"}
  J -- Sí --> F1
  J -- No --> M{"¿Tiene monto?"}
  M -- No --> N["Anotar solo cuándo llegó"] --> F1
  M -- Sí --> V{"¿Trae varios juntos?"}
  V -- Sí --> X["Separar los que no se han visto"] --> R
  V -- No --> R{"¿Ya se guardó?"}
  R -- Sí --> F1
  R -- No --> L{"¿Algún lector lo entiende?"}
  L -- No --> S["Guardar como no entendido"]
  L -- Sí --> K["Proponer tarjeta y categoría"]
  K --> W{"¿Hay duda?"}
  W -- Sí --> W1["Agregar advertencia"] --> P
  W -- No --> P["Preguntar con notificación"]
  S --> F2((("Fin")))
  P --> F2
```

## Actividad: cuadrar una cuenta

```mermaid
flowchart TD
  I((" ")) --> C["Escribir cuánto hay de verdad"]
  C --> Q{"¿Coincide?"}
  Q -- Sí --> G["Guardar el corte<br>y borrar lo que estaba por aclarar"] --> F1((("Cuadra")))
  Q -- No --> L["Mostrar la diferencia, lo que podría explicarla<br>y lo que pasó desde el último corte"]
  L --> D{"¿Qué pasó?"}
  D -- "Faltó anotar" --> A["Anotar movimiento o pase"] --> Q
  D -- "Está mal, repetido o en otra tarjeta" --> E["Corregir o eliminar"] --> Q
  D -- "No sé" --> P["Dejar la diferencia por aclarar"] --> F2((("Pendiente")))
```

La app nunca crea un ajuste por su cuenta: solo si la persona dice que no sabe qué fue, y queda señalado.

## Despliegue

```mermaid
flowchart LR
  subgraph T["Teléfono con Android 8 o superior"]
    subgraph AP["App MiVaro, espacio privado"]
      FL["Flutter"]
      KO["Kotlin"]
      DB[("SQLite")]
      SP["SharedPreferences"]
    end
    BA["Apps de bancos"]
  end
  subgraph GO["Cuenta de Google de la persona"]
    AS["Apps Script"] --- SH["Hoja de cálculo"]
  end
  subgraph GH["GitHub"]
    RP["Repositorio"] -- "etiqueta v*, con aprobación" --> CI["Actions: prueba, compila y firma"] --> RL["Releases"]
  end
  CG["CoinGecko"]
  DBU["DataBursatil"]
  BA -- notificaciones --> KO
  FL <--> KO
  KO --> DB
  KO --> SP
  KO <-- "HTTPS, opcional" --> AS
  KO -- HTTPS --> CG
  KO -- "HTTPS, clave propia" --> DBU
  KO -- HTTPS --> RL
```

La llave de firma vive fuera del repo y como secreto de un entorno de GitHub que pide aprobación.

## Navegación

```mermaid
flowchart LR
  CA["Carga"] --> IN["Inicio"]
  subgraph ME["Menú"]
    IN --- MO["Movimientos"] --- MA(["+ Anotar"]) --- MS["Mes"] --- CR["Cartera"]
  end
  IN --> AJ["Ajustes"]
  AJ --> CT["Categorías y grupos"]
  AJ --> HO["Hoja de Google"]
  AJ --> DE["Detección automática"]
  AJ --> BO["Precios de acciones"]
  AJ --> IM["Importar de Excel"]
  AJ --> VE["Actualizaciones"]
  MO --> MA
  MS --> CG["Categoría o grupo"]
  CG --> LI["Límite"]
  CR --> TA["Tarjeta"]
  TA --> PA["Pasar dinero"]
  CR --> IV["Inversión"]
  CR --> BU["Buscar"]
  CR --> MT["Meta"]
  MT --> AP["Apartar o sacar"]
  AJ --> FI["Pagos fijos"]
  IN --> FI
  AJ --> RE["Respaldo en un archivo"]
  CA -- primera vez --> PR["Primeros pasos"] --> IN
  BU --> IV
  IV --> OP["Compra o venta"]
  NO["Notificación, panel rápido<br>o icono"] --> MA
```

## Propuestos

Diseños acordados que todavía no se construyen. Pueden cambiar.

### Clases: monedas y patrimonio

```mermaid
classDiagram
  direction LR
  class Cambio {
    +convertir(Dinero, moneda) Estimado
  }
  class Patrimonio {
    <<cálculo>>
    +total(moneda) Estimado
    +sinConvertir() List~Dinero~
  }
  class Estimado {
    <<value>>
    +Dinero monto
    +LocalDate fecha
  }
  class Cuenta
  class Historia
  Patrimonio ..> Cuenta
  Patrimonio ..> Historia : valor de inversiones
  Patrimonio ..> Cambio
  Cambio ..> Estimado : da
```

`Estimado` es un tipo distinto de `Dinero`: así un valor aproximado no puede usarse por error como saldo.
