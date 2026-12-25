# 5. Diagramas UML

Muestran la versión propuesta. El modelo de datos está en [Base de datos](3-base-de-datos.md) y la vista general en [Arquitectura](4-arquitectura.md).

## Casos de uso

```mermaid
flowchart LR
  U(["Persona"])
  B(["App del banco"])
  F(["Fuente de precios"])
  G(["Hoja de Google"])
  subgraph App["La app"]
    A0(["Desbloquear con huella"])
    A1(["Anotar movimiento"])
    A2(["Mover entre cuentas"])
    A3(["Decidir sobre un aviso"])
    A4(["Deshacer"])
    A5(["Consultar saldo y mes"])
    A6(["Poner límites y pagos fijos"])
    A9(["Administrar catálogos"])
    A10(["Cuadrar una cuenta"])
    A11(["Ahorrar para una meta"])
    A12(["Registrar inversión"])
    A13(["Ver patrimonio"])
    A7(["Detectar movimiento"])
    A14(["Actualizar precios"])
    A8(["Sincronizar"])
  end
  U --- A0
  U --- A1
  U --- A2
  U --- A3
  U --- A4
  U --- A5
  U --- A6
  U --- A9
  U --- A10
  U --- A11
  U --- A12
  U --- A13
  A7 --- B
  A8 --- G
  A14 --- F
  A14 -. "extiende" .-> A13
  A3 -. "extiende" .-> A7
  A4 -. "extiende" .-> A3
  A1 -. "incluye" .-> A8
  A2 -. "incluye" .-> A8
  A3 -. "incluye" .-> A8
```

## Clases: movimientos y avisos

```mermaid
classDiagram
  direction LR
  class Movimiento {
    +String id
    +LocalDate fecha
    +String concepto
    +Boolean ingreso
    +Dinero monto
    +Dinero? original
  }
  class Pase {
    +String id
    +Dinero sale
    +Dinero llega
    +MotivoPase motivo
  }
  class Cuenta {
    +String id
    +String nombre
    +TipoCuenta tipo
    +Moneda moneda
  }
  class Categoria {
    +String id
    +String nombre
    +Boolean ingreso
    +Boolean activa
  }
  class Aviso {
    +Long id
    +Tipo tipo
    +Dinero monto
    +String lugar
    +Estado estado
    +puede(Decision) Boolean
  }
  class Dinero {
    <<value>>
    +Long centavos
    +Moneda moneda
    +mas(Dinero) Dinero
    +repartir(Int) Dinero
  }
  class Lector {
    <<interface>>
    +entiende(paquete) Boolean
    +leer(texto) Lectura?
  }
  class Duda {
    <<interface>>
    +revisar(Lectura) String?
  }
  class Decision {
    <<sealed>>
    +aplicar(Aviso)
    +revertir(Aviso)
  }
  Lector <|.. LectorAhorro
  Lector <|.. LectorGeneral
  Duda <|.. EntreCuentas
  Duda <|.. OtraMoneda
  Duda <|.. Repetido
  Duda <|.. EsRetiro
  Decision <|-- Registrar
  Decision <|-- Mover
  Decision <|-- Descartar
  Registrar ..> Movimiento : crea
  Mover ..> Pase : crea
  Decision --> Aviso
  Aviso --> "0..1" Movimiento
  Aviso --> "0..1" Pase
  Movimiento --> "0..1" Cuenta
  Movimiento --> "1" Categoria
  Pase --> "0..2" Cuenta
  Movimiento *-- Dinero
  Pase *-- Dinero
```

## Clases: ahorro, inversión y monedas

```mermaid
classDiagram
  direction LR
  class Meta {
    +String nombre
    +Dinero? objetivo
    +LocalDate? limite
    +falta(apartado) Dinero
    +porMes(apartado, hoy) Dinero
  }
  class Aporte {
    +LocalDate fecha
    +Dinero monto
  }
  class Cuenta {
    +String nombre
    +TipoCuenta tipo
    +Moneda moneda
  }
  class Activo {
    +TipoActivo tipo
    +String simbolo
    +Moneda moneda
  }
  class Operacion {
    +TipoOperacion tipo
    +Cantidad cantidad
    +Dinero monto
    +Dinero comision
  }
  class CostoPromedio {
    <<cálculo>>
    +cantidad(operaciones) Cantidad
    +costo(operaciones) Dinero
    +ganancia(operaciones, Precio) Dinero
  }
  class Precio {
    +LocalDate fecha
    +Double valor
    +String origen
  }
  class FuentePrecio {
    <<interface>>
    +cubre(Activo) Boolean
    +consultar(simbolos) Precios
  }
  class Cambio {
    +convertir(Dinero, Moneda) Estimado?
  }
  class Patrimonio {
    <<cálculo>>
    +total(Moneda) Estimado
    +sinConvertir() Dinero[]
  }
  class Estimado {
    <<value>>
    +Dinero monto
    +LocalDate fecha
  }
  Meta "1" --> "*" Aporte
  Aporte --> Cuenta : aparta en
  Operacion --> Cuenta : se hace desde
  Operacion --> Activo
  Activo "1" --> "*" Precio
  CostoPromedio ..> Operacion
  FuentePrecio <|.. PrecioManual
  FuentePrecio <|.. CoinGecko
  FuentePrecio <|.. DataBursatil
  FuentePrecio <|.. PrecioFalso : pruebas
  FuentePrecio ..> Precio : trae
  Patrimonio ..> CostoPromedio
  Patrimonio ..> Cambio
  Cambio ..> Estimado : da
```

`Estimado` es un tipo distinto de `Dinero`: así un valor aproximado no puede usarse por error como saldo.

## Clases de aplicación y datos

```mermaid
classDiagram
  direction TB
  class InicioModelo {
    <<ChangeNotifier>>
    +saldo
    +cuentas
    +porAprobar
    +cargar()
  }
  class PuenteDart {
    +pedir(accion, datos)
    +cambios Stream
  }
  class Puente {
    <<fachada>>
    +atender(MethodCall)
  }
  class Decidir {
    +detectar(texto, paquete)
    +decidir(avisoId, Decision)
    +deshacer(avisoId)
  }
  class Avisos {
    <<interface>>
    +pendientes()
    +guardar(Aviso)
  }
  class Movimientos {
    <<interface>>
    +delMes(mes)
    +guardar(Movimiento)
    +borrar(id)
  }
  class Cuentas {
    <<interface>>
    +saldos()
    +mover(Pase)
  }
  class Catalogos {
    <<interface>>
    +categorias(ingreso)
    +unir(de, a)
    +ocultar(id)
  }
  class Inversiones {
    <<interface>>
    +posiciones()
    +guardar(Operacion)
  }
  class Metas {
    <<interface>>
    +avance()
    +apartar(Aporte)
  }
  class ActualizarPrecios {
    <<Worker>>
  }
  class Base {
    <<instancia única>>
    +enTransaccion(bloque)
  }
  class Hoja {
    <<interface>>
    +intercambiar(cambios) Respuesta
  }
  class Escucha {
    <<NotificationListenerService>>
  }
  class Respuesta {
    <<BroadcastReceiver>>
  }
  class Sincronizar {
    <<Worker>>
  }
  InicioModelo --> PuenteDart
  PuenteDart ..> Puente : MethodChannel
  Puente --> Decidir
  Puente --> Movimientos
  Puente --> Cuentas
  Puente --> Catalogos
  Puente --> Metas
  Puente --> Inversiones
  ActualizarPrecios --> Inversiones
  ActualizarPrecios --> FuentePrecio
  Escucha --> Decidir
  Respuesta --> Decidir
  Decidir --> Avisos
  Decidir --> Movimientos
  Decidir --> Cuentas
  Avisos <|.. AvisosSql
  Movimientos <|.. MovimientosSql
  Cuentas <|.. CuentasSql
  Catalogos <|.. CatalogosSql
  Metas <|.. MetasSql
  Inversiones <|.. InversionesSql
  CatalogosSql --> Base
  MetasSql --> Base
  InversionesSql --> Base
  AvisosSql --> Base
  MovimientosSql --> Base
  CuentasSql --> Base
  Sincronizar --> Hoja
  Sincronizar --> Base
  Hoja <|.. HojaRemota
  Hoja <|.. HojaFalsa : pruebas
```

## Secuencia: detectar y aprobar

```mermaid
sequenceDiagram
  actor U as Persona
  participant B as App del banco
  participant E as Escucha
  participant D as Decidir
  participant S as Base
  participant N as Notificador
  B->>E: Notificación de compra
  E->>E: ¿Es una app elegida?
  E->>D: detectar(texto, paquete)
  D->>D: Lector y Dudas
  D->>S: Guardar aviso pendiente
  D->>N: ¿Registrar gasto de $85?
  N-->>U: Registrar / Fue otra cosa
  U->>D: Registrar
  D->>S: Crear movimiento y enlazar aviso (una transacción)
  D->>N: Registrado, quedan $4,235. Deshacer
  opt Toca Deshacer
    U->>D: deshacer(aviso)
    D->>S: Borrar movimiento, aviso a pendiente
  end
```

## Secuencia: sincronizar

```mermaid
sequenceDiagram
  participant S as Base
  participant W as Sincronizar
  participant H as Apps Script
  S->>W: Hay filas por subir
  Note over W: WorkManager espera a tener internet
  W->>S: Leer filas con su rev
  W->>H: cambios, extras y clave
  alt Todo bien
    H-->>W: hechos, errores, movimientos y extras
    W->>S: Marcar como subidas si rev no cambió
    W->>S: Aplicar la hoja sin tocar lo pendiente
  else Falla de red
    W->>W: Reintentar, cada vez más espaciado
  else La hoja rechaza una fila
    H-->>W: id y causa
    W->>S: Guardar la causa en esa fila
  end
```

## Secuencia: actualizar precios

```mermaid
sequenceDiagram
  actor U as Persona
  participant P as Patrimonio
  participant A as ActualizarPrecios
  participant F as Fuente de precios
  participant S as Base
  U->>P: Abrir
  P->>S: Posiciones y último precio
  P-->>U: Valor aproximado con su fecha
  opt Fuente activa y precio de otro día
    P->>A: Actualizar
    A->>F: Solo símbolos, sin cantidades
    alt Responde
      F-->>A: Precios
      A->>S: Guardar precio, fecha y origen
      S-->>P: Hubo cambios
      P-->>U: Valor nuevo
    else Sin internet, sin cupo o clave inválida
      A-->>P: Causa
      P-->>U: Sigue el precio anterior y se dice por qué
    end
  end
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

Anotar desde el panel rápido también pide huella. Un gasto detectado se guarda aunque la app esté bloqueada.

## Estados de un aviso

```mermaid
stateDiagram-v2
  direction LR
  state "No entendido" as NE
  state que <<choice>>
  [*] --> Pendiente: se entendió
  [*] --> NE: falta el tipo
  Pendiente --> que
  NE --> que: completar a mano
  que --> Registrado: gasto o ingreso
  que --> Movido: cambio, retiro o entre cuentas
  que --> Descartado: ajeno o repetido
```

**Deshacer** regresa cualquiera de los tres estados finales a Pendiente. Si no se había entendido, conserva el monto y el tipo que se escribieron a mano.

## Actividad: detección

```mermaid
flowchart TD
  I((" ")) --> E{"¿App elegida?"}
  E -- No --> F1((("Fin")))
  E -- Sí --> M{"¿Tiene monto?"}
  M -- No --> F1
  M -- Sí --> R{"¿Ya se guardó?"}
  R -- Sí --> F1
  R -- No --> L{"¿Algún lector lo entiende?"}
  L -- No --> S["Guardar como no entendido"]
  L -- Sí --> K["Proponer cuenta y categoría"]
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
  C --> G["Guardar corte: contado y esperado"]
  G --> Q{"¿Coincide?"}
  Q -- Sí --> F1((("Cuadra")))
  Q -- No --> L["Mostrar la diferencia y los movimientos<br>desde el último corte que cuadró"]
  L --> D{"¿Qué pasó?"}
  D -- "Faltó anotar" --> A["Anotar movimiento"] --> Q
  D -- "Está mal o repetido" --> E["Corregir"] --> Q
  D -- "No sé" --> P["Dejar la diferencia a la vista"] --> F2((("Pendiente")))
```

La app nunca crea un ajuste por su cuenta.

## Despliegue

```mermaid
flowchart LR
  subgraph T["Teléfono Android 8+"]
    APK["app-release.apk<br>Flutter y Kotlin"]
    DB[("mivaro.db")]
    KS["Android Keystore"]
    APK --- DB
    APK --- KS
  end
  subgraph G["Google"]
    AS["Codigo.gs<br>aplicación web"]
    SH[("Hoja de cálculo")]
    AS --- SH
  end
  GH["GitHub<br>código y versiones firmadas"] -- "instalador" --> APK
  APK -. "HTTPS, opcional" .-> AS
  FP["Fuentes de precios"] -. "HTTPS, opcional" .-> APK
```

## Navegación

```mermaid
flowchart LR
  NO["Notificación"] --> DE["¿Qué fue?"]
  PR["Panel rápido"] --> AN["Anotar"]
  BI["Primeros pasos"] --> IN["Inicio"]
  IN --> AN
  IN --> DE
  IN --> CU["Cuenta"]
  IN --> MV["Movimientos"]
  IN --> ME["Mes"]
  IN --> AJ["Ajustes"]
  IN --> PA["Patrimonio"]
  PA --> MT["Metas"]
  PA --> IV["Inversión"]
  IV --> OP["Compra, venta o dividendo"]
  CU --> CD["Cuadrar"]
  AJ --> CT["Categorías y grupos"]
  AJ --> FU["Funciones y monedas"]
  AN --> MO["Mover"]
  AN --> DI["Dividir"]
  MV --> ED["Editar"]
  ME --> LI["Límites"]
  AJ --> AV["Historial de avisos"]
  AJ --> HO["Conectar hoja"]
  AJ --> AP["Elegir apps"]
  AV --> DE
```
