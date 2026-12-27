# 2. Casos de uso

## Actores

| Actor | Tipo | Qué hace |
|---|---|---|
| Persona | Principal | Anota, decide y consulta. Una por teléfono |
| App del banco | Externo | Manda notificaciones; no sabe que MiVaro las lee |
| Android | Externo | Entrega las notificaciones, corre las tareas e instala versiones |
| Hoja de Google | Externo, opcional | Guarda una copia y también se edita a mano |
| Fuente de precios | Externo, opcional | CoinGecko y DataBursatil |
| GitHub | Externo | Publica las versiones |

## Diagrama

```mermaid
flowchart LR
  U(["Persona"])
  B(["App del banco"])
  G(["Hoja de Google"])
  F(["Fuente de precios"])
  H(["GitHub"])
  subgraph App["MiVaro"]
    C1(["CU-01 Anotar un movimiento"])
    C2(["CU-02 Decidir sobre un aviso"])
    C3(["CU-03 Reconectar la lectura"])
    C4(["CU-04 Corregir o eliminar"])
    C5(["CU-05 Administrar tarjetas"])
    C6(["CU-06 Pasar dinero"])
    C7(["CU-07 Administrar categorías"])
    C8(["CU-08 Consultar y poner límites"])
    C9(["CU-09 Sincronizar con la hoja"])
    C10(["CU-10 Recuperar en otro teléfono"])
    C11(["CU-11 Importar de Excel"])
    C12(["CU-12 Buscar y seguir una inversión"])
    C13(["CU-13 Registrar compra o venta"])
    C14(["CU-14 Actualizar la app"])
    C16(["CU-16 Cuadrar una tarjeta"])
    C15(["CU-15 Desbloquear con huella"])
    C17(["CU-17 Ahorrar para una meta"])
    C19(["CU-19 Atender pagos fijos"])
    C20(["CU-20 Respaldar y recuperar un archivo"])
    C22(["CU-22 Dar los primeros pasos"])
  end
  U --- C1
  U --- C2
  U --- C3
  U --- C4
  U --- C5
  U --- C6
  U --- C7
  U --- C8
  U --- C10
  U --- C11
  U --- C12
  U --- C13
  U --- C14
  U --- C16
  U --- C15
  U --- C17
  U --- C19
  U --- C20
  U --- C22
  C2 --- B
  C9 --- G
  C12 --- F
  C14 --- H
  C1 -. "incluye, si hay hoja" .-> C9
  C2 -. "incluye, si hay hoja" .-> C9
  C10 -. "incluye" .-> C9
  C4 -. "extiende" .-> C1
  C13 -. "extiende" .-> C12
  C16 -. "extiende" .-> C5
  C22 -. "extiende" .-> C5
```

Guardar una tarjeta, un pase, una meta, un pago fijo, un límite, una categoría o una inversión también pide sincronizar.

## CU-01 Anotar un movimiento

| | |
|---|---|
| Actor | Persona |
| Requerimientos | RF-01, RF-02, RF-04 |
| Antes | Ninguna condición: funciona sin internet y sin permisos |
| Se inicia desde | El botón +, el panel rápido o dejando presionado el icono |

1. Escribe el monto.
2. Elige Egreso o Ingreso, y una categoría. La app sugiere el grupo.
3. Si quiere, elige la tarjeta y cambia la fecha, el concepto o la nota.
4. Guarda. El movimiento queda en el teléfono y cambia lo que queda.

**Variantes**
- **2a. Falta la categoría:** toca Nueva, la crea y queda elegida (CU-07).
- **3a. No elige tarjeta:** el monto cuenta para lo que queda, pero sigue sin asignar.
- **4a. Falta el monto o es cero:** no se guarda.

**Al final:** hay un movimiento nuevo y, con hoja conectada, un envío pendiente.

## CU-02 Decidir sobre un aviso

| | |
|---|---|
| Actores | App del banco, Persona |
| Requerimientos | RF-10, RF-11, RF-12, RF-14, RF-16, RF-17 |
| Antes | La persona eligió la app del banco y dio el permiso de leer notificaciones |

1. El banco manda una notificación con un monto.
2. MiVaro saca monto, tipo y comercio, y propone categoría y tarjeta.
3. Pregunta con una notificación propia: Registrar, Editar o Ignorar.
4. La persona toca Registrar. Se crea el movimiento, enlazado con su aviso.

**Variantes**
- **1a. La app no fue elegida:** se descarta sin leer su texto.
- **1b. No trae monto:** no se guarda su texto; solo queda cuándo llegó.
- **1c. Trae varios avisos juntos:** cada renglón con monto se trata por separado y los ya vistos se saltan.
- **2a. No se entiende:** queda en Inicio como aviso no entendido, para anotarlo a mano.
- **2b. Hay una duda** (pase propio, dólares, repetido o retiro): se muestra la advertencia. En dólares no aparece Registrar, porque falta el monto en pesos.
- **4a. Toca Editar:** se abre el formulario lleno. Si corrige el comercio o la categoría, la próxima vez se propone así.
- **4b. Toca Ignorar:** el aviso se descarta. Desde la app se puede deshacer.
- **4c. No dio permiso de notificar:** el aviso espera en Inicio.
- **4d. Toca Registrar dos veces:** solo se crea un movimiento.

**Al final:** el aviso queda registrado o descartado. Su texto se borra 90 días después.

## CU-03 Reconectar la lectura

| | |
|---|---|
| Actores | Android, Persona |
| Requerimientos | RF-58 |
| Antes | El permiso está dado, pero Android dejó de entregar los avisos |

1. La app se abre y, pasados 15 segundos, la lectura sigue sin conectarse.
2. Inicio muestra "Dejé de recibir los avisos de tu banco".
3. La persona lo toca. MiVaro apaga y prende su servicio para que Android lo conecte otra vez.
4. Al conectarse revisa la barra y recupera los avisos que sigan ahí.

**Variantes**
- **3a. No se reconecta:** el aviso sigue visible. Se quita y se vuelve a dar el permiso en Android.
- **4a. El aviso ya se borró de la barra:** no se puede recuperar; se anota a mano.

## CU-04 Corregir o eliminar un movimiento

| | |
|---|---|
| Actor | Persona |
| Requerimientos | RF-03, RF-15 |
| Antes | Existe el movimiento |

1. Toca el movimiento o lo desliza a la izquierda.
2. Cambia lo que necesite y guarda.

**Variantes**
- **1a. Lo desliza a la derecha:** la app pide confirmar, mostrando concepto, monto y fecha. Al eliminarlo ofrece Deshacer.
- **2a. También cambió en la hoja:** gana lo que está por subir desde el teléfono.

**Límite conocido:** un aviso registrado no regresa a pendientes al eliminar su movimiento.

## CU-05 Administrar tarjetas

| | |
|---|---|
| Actor | Persona |
| Requerimientos | RF-06, RF-08, RF-09, RF-59 |
| Antes | Una instalación nueva ya tiene Efectivo |

1. Abre Cartera > Tarjetas y agrega una o abre una existente.
2. Pone nombre, tipo, cuánto hay de verdad y, si quiere, los últimos 4 números, color y diseño.
3. Guarda. La diferencia de saldo se registra como un pase desde o hacia "sin asignar", así que el total no cambia.

**Variantes**
- **2a. El nombre ya existe o hay más de 4 números:** se dice y no se guarda.
- **2b. Es de crédito:** lo que se debe queda en negativo.
- **3a. Queda dinero sin tarjeta:** Cartera dice cuánto falta por repartir.
- **3b. Hay más en las tarjetas que lo anotado:** ofrece registrarlo como ingreso.
- **3c. La elimina:** sus movimientos se conservan y su dinero vuelve a quedar sin asignar.

## CU-06 Pasar dinero

| | |
|---|---|
| Actor | Persona |
| Requerimientos | RF-07 |
| Antes | Hay al menos dos tarjetas |

1. Con una tarjeta al frente, toca Pasar dinero.
2. Elige a cuál y cuánto.
3. Confirma. Una baja, la otra sube y el total queda igual. Se puede deshacer.

## CU-07 Administrar categorías y grupos

| | |
|---|---|
| Actor | Persona |
| Requerimientos | RF-29, RF-30, RF-31, RF-32 |

1. Abre Ajustes > Categorías y grupos.
2. Crea o edita: nombre, icono y, en las categorías de egreso, su grupo.
3. El cambio aparece en todo el historial.

**Variantes**
- **2a. Elimina una con movimientos:** antes elige a cuál pasan. No se puede deshacer.
- **2b. Es la única de su tipo:** no se puede eliminar.
- **3a. Llegó de la hoja con un nombre desconocido:** aparece marcada por revisar.

## CU-08 Consultar y poner límites

| | |
|---|---|
| Actor | Persona |
| Requerimientos | RF-18, RF-19, RF-20, RF-21, RF-25 |

1. Inicio muestra cuánto queda y la gráfica del saldo.
2. Movimientos permite buscar por concepto, monto o categoría.
3. Mes muestra ingresos, egresos y en qué se fue el dinero.
4. Al abrir una categoría puede ponerle un límite mensual.

**Variante 1a. Oculta los montos:** se tapan en toda la app y se recuerda.

## CU-09 Sincronizar con la hoja

| | |
|---|---|
| Actores | Android, Hoja de Google |
| Requerimientos | RF-26, RF-27, RF-28 |
| Antes | La persona implementó el script y pegó su código de conexión |

1. Un cambio pide un envío. Android lo corre cuando hay internet.
2. Se suben los movimientos en tandas de 15 y después el resto.
3. La hoja responde qué guardó y devuelve todo su contenido.
4. El teléfono marca lo subido y aplica lo que cambió allá, sin tocar lo que sigue pendiente.

**Variantes**
- **1a. Ya hay un envío:** no se corta; al terminar da otra vuelta.
- **3a. Sin internet o falla del servidor:** se reintenta, cada vez más espaciado.
- **3b. La hoja rechaza un movimiento:** los demás siguen y ese muestra la causa.
- **3c. La clave no sirve o la respuesta no se entiende:** se detiene y se dice en Ajustes.
- **4a. Falta la pestaña App:** el teléfono la vuelve a llenar.

## CU-10 Recuperar en otro teléfono

| | |
|---|---|
| Actor | Persona |
| Requerimientos | RF-50 |
| Antes | La hoja ya se había sincronizado con el teléfono anterior |

1. Instala MiVaro y conecta la misma hoja.
2. Regresan movimientos, tarjetas, saldos, pases, metas, pagos fijos, límites, categorías, grupos, inversiones y lo que se sigue.

**No regresan:** las apps de banco elegidas, lo aprendido de los avisos, los avisos pendientes, el último orden de las tarjetas ni la clave de DataBursatil.

**Variante 2a. El teléfono ya tenía datos:** se conservan ambos. Dos tarjetas con el mismo nombre quedan como "Nu" y "Nu (2)"; la tarjeta Efectivo de inicio desaparece si nadie la había usado y la hoja ya trae tarjetas.

## CU-11 Importar de Excel

| | |
|---|---|
| Actor | Persona |
| Requerimientos | RF-55 |
| Antes | Tiene un `.xlsx` con el formato de la [plantilla](../../plantilla/README.md) |

1. Elige el archivo en Ajustes o lo comparte con MiVaro.
2. La app muestra cuántos movimientos nuevos trae, de qué fechas y sus totales. No ha guardado nada.
3. Confirma y se guardan solo los que no estaban.

**Variante 2a. El archivo no sirve:** dice por qué y no cambia nada.

## CU-12 Buscar y seguir una inversión

| | |
|---|---|
| Actores | Persona, Fuente de precios |
| Requerimientos | RF-47, RF-54 |
| Antes | Para acciones, fondos e índices hace falta la clave propia de DataBursatil. Las cripto no la piden |

1. Toca la lupa en Cartera > Inversiones y escribe.
2. Elige una opción y ve su precio, cuánto cambió y su gráfica de hasta un año.
3. Toca Seguir y queda en su lista. No cambia el saldo.

**Variantes**
- **1a. Sin clave de bolsa:** ofrece conectarla; las cripto siguen disponibles.
- **2a. La fuente no responde:** se conserva el último precio, con su fecha.
- **2b. Es un índice:** se muestra en puntos, no se puede comprar y su gráfica se arma con los días que se sigue.

## CU-13 Registrar una compra o una venta

| | |
|---|---|
| Actor | Persona |
| Requerimientos | RF-43, RF-44, RF-45, RF-46, RF-48 |
| Antes | La operación ya se hizo en otra app. MiVaro no compra ni vende |

1. Elige la inversión y toca Anotar compra o venta.
2. Escribe cantidad, total pagado o recibido, y fecha.
3. Elige la tarjeta, si salió o llegó a una. Se actualizan la cantidad, el costo promedio y la ganancia.

**Variantes**
- **3a. No elige tarjeta:** se guarda como algo que ya tenía; el saldo no cambia.
- **3b. Vende más de lo que tiene:** no se guarda.
- **3c. No hay precio automático:** lo escribe a mano.

## CU-14 Actualizar la app

| | |
|---|---|
| Actores | Persona, GitHub, Android |
| Requerimientos | RF-56 |

1. Una vez al día la app pregunta a GitHub por la última versión, o cuando la persona lo pide.
2. Si hay una nueva, lo avisa con sus novedades.
3. La persona toca Actualizar. Se descarga y se compara su huella SHA-256.
4. Android comprueba que tenga la misma firma y pide confirmar.

**Variantes**
- **3a. Falta el permiso de instalar:** se abre el ajuste de Android.
- **3b. La huella no coincide:** se borra el archivo y se dice.

## CU-16 Cuadrar una tarjeta con el banco

| | |
|---|---|
| Actor | Persona |
| Requerimientos | RF-34 |
| Antes | Hay al menos una tarjeta |

1. Con la tarjeta al frente, toca Cuadrar.
2. Escribe cuánto dice su banco, cuánto debe o cuánto efectivo cuenta.
3. Si coincide, se guarda el día. La próxima vez solo se revisa desde ahí.

**Variantes**
- **3a. No coincide:** se muestra la diferencia, los movimientos que podrían explicarla y lo que pasó desde la última vez que cuadró.
- **3b. Faltó anotar algo o pasar dinero:** se abre el formulario con el monto puesto. Si con eso coincide, se guarda solo.
- **3c. Está mal, repetido o en otra tarjeta:** se corrige o se elimina ahí mismo.
- **3d. No sabe qué fue:** la tarjeta queda con lo que dice el banco y la diferencia, señalada en Cartera. El total de Inicio no cambia hasta aclararla.

## CU-15 Desbloquear con huella

| | |
|---|---|
| Actores | Persona, Android |
| Requerimientos | RF-24 |
| Antes | Activó Pedir huella al abrir y su teléfono tiene PIN, patrón o contraseña |

1. Abre la app, o vuelve después de más de un minuto. La pantalla está tapada.
2. Android pide huella, rostro o PIN.
3. La app aparece como estaba.

**Variantes**
- **2a. Cancela o falla:** sigue tapada, con el botón Desbloquear.
- **2b. Ya no tiene PIN en el teléfono:** abre sin pedir nada, para no dejar a nadie fuera de sus datos.

Activarlo y quitarlo también pide la huella. Los botones de las notificaciones siguen funcionando.

## CU-17 Ahorrar para una meta

| | |
|---|---|
| Actor | Persona |
| Requerimientos | RF-40, RF-41, RF-42 |
| Antes | Para apartar, hay una tarjeta con dinero libre |

1. En Cartera > Metas crea una con nombre, icono y color. El monto y la fecha son opcionales.
2. Ve cuánto lleva, cuánto falta y cuánto apartar al mes para llegar a tiempo.
3. Toca Apartar, elige tarjeta y monto. El saldo no cambia; baja lo que queda libre.
4. Al completarla, la termina y su dinero queda libre para usarlo.

**Variantes**
- **3a. La tarjeta no tiene tanto libre:** se dice y no se guarda.
- **3b. Saca dinero:** solo hasta lo que la meta tiene en esa tarjeta.
- **3c. Gastó lo apartado:** la meta lo avisa y ofrece ajustarlo.
- **4a. La elimina antes:** el dinero sigue en su tarjeta.
- **4b. Elimina la tarjeta:** lo que estaba apartado ahí se suelta.

## CU-19 Atender pagos fijos

| | |
|---|---|
| Actores | Persona, Android |
| Requerimientos | RF-22 |

1. Toca qué se repite, por ejemplo la luz o su sueldo. La app propone el nombre, la categoría y cada cuánto.
2. Escribe el monto, corrige lo que haga falta, elige tarjeta y día, y guarda.
3. Inicio muestra lo que viene y cuánto queda libre de verdad.
4. Por la mañana, Android avisa de lo que toca hoy o mañana.
5. Lo registra con un toque y pasa a la siguiente fecha. Se puede deshacer.

**Variantes**
- **5a. Cambió el monto:** lo corrige antes de guardar; el pago fijo queda igual.
- **5b. Esta vez no toca:** lo salta y no se anota nada.
- **5c. Lo toca dos veces:** solo se crea un movimiento.

## CU-20 Respaldar y recuperar un archivo

| | |
|---|---|
| Actor | Persona |
| Requerimientos | RF-23, RF-50 |

1. En Ajustes > Respaldo en un archivo, elige una contraseña y dónde guardarlo.
2. En el otro teléfono elige el archivo y escribe la contraseña.
3. La app dice de qué día es y qué trae. Todavía no cambia nada.
4. Confirma y todo queda como en el respaldo.

**Variantes**
- **1a. Exporta los movimientos:** es un CSV para Excel, sin contraseña.
- **2a. La contraseña no es, o el archivo está dañado:** se dice y no cambia nada.
- **3a. Es de una versión más nueva:** pide actualizar antes.

**No se guardan:** la conexión con la hoja, la clave de DataBursatil ni el candado.

## CU-22 Dar los primeros pasos

| | |
|---|---|
| Actor | Persona |
| Requerimientos | RF-08, RF-10, RF-50 |
| Antes | La app está recién instalada y vacía |

1. Lee de qué se trata y toca Empezar.
2. Escribe cuánto tiene en efectivo y en su banco. Se anota con fecha del mes pasado, para no contar como ingreso de este mes.
3. Decide si activa la detección.
4. Elige si crea una meta, agrega pagos fijos o trae su hoja de Excel.

**Variantes**
- **1a. Ya tiene un respaldo:** lo recupera (CU-20) y termina.
- **1b. Salta:** entra a Inicio y no vuelve a salir.

## Casos propuestos

Todavía no se construyen.

| Id | Caso | Requerimientos |
|---|---|---|
| CU-18 | Usar varias monedas y ver el patrimonio | RF-35, RF-36, RF-37, RF-39, RF-49 |
| CU-21 | Decir qué fue un aviso: ajeno, repetido o pase | RF-13 |
