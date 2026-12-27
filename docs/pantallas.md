# Pantallas

## Las que ya existen

Dibujadas por la app con datos inventados: `flutter test --update-goldens tool/capturas.dart`.

| | Claro | Oscuro |
|---|---|---|
| Inicio | <img src="capturas/inicio.png" width="200"> | <img src="capturas/inicio-oscuro.png" width="200"> |
| Movimientos | <img src="capturas/movimientos.png" width="200"> | <img src="capturas/movimientos-oscuro.png" width="200"> |
| Mes | <img src="capturas/mes.png" width="200"> | <img src="capturas/mes-oscuro.png" width="200"> |
| En qué se fue | <img src="capturas/gastos.png" width="200"> | <img src="capturas/gastos-oscuro.png" width="200"> |
| Categoría y límite | <img src="capturas/categoria.png" width="200"> | <img src="capturas/categoria-oscuro.png" width="200"> |
| Categorías y grupos | <img src="capturas/categorias.png" width="200"> | <img src="capturas/categorias-oscuro.png" width="200"> |
| Editar categoría | <img src="capturas/categoria-editar.png" width="200"> | <img src="capturas/categoria-editar-oscuro.png" width="200"> |
| Tarjetas | <img src="capturas/tarjetas.png" width="200"> | <img src="capturas/tarjetas-oscuro.png" width="200"> |
| Cuadrar una tarjeta | <img src="capturas/cuadrar.png" width="200"> | <img src="capturas/cuadrar-oscuro.png" width="200"> |
| Inversiones | <img src="capturas/inversiones.png" width="200"> | <img src="capturas/inversiones-oscuro.png" width="200"> |
| Buscar inversión | <img src="capturas/buscar.png" width="200"> | <img src="capturas/buscar-oscuro.png" width="200"> |
| Precio e historial | <img src="capturas/accion.png" width="200"> | <img src="capturas/accion-oscuro.png" width="200"> |
| Diseño de tarjeta | <img src="capturas/tarjeta-diseno.png" width="200"> | <img src="capturas/tarjeta-diseno-oscuro.png" width="200"> |
| Anotar | <img src="capturas/anotar.png" width="200"> | <img src="capturas/anotar-oscuro.png" width="200"> |
| Primeros pasos | <img src="capturas/bienvenida.png" width="200"> | <img src="capturas/bienvenida-oscuro.png" width="200"> |
| ¿Cuánto tienes hoy? | <img src="capturas/bienvenida-saldo.png" width="200"> | <img src="capturas/bienvenida-saldo-oscuro.png" width="200"> |
| Metas | <img src="capturas/metas.png" width="200"> | <img src="capturas/metas-oscuro.png" width="200"> |
| Una meta | <img src="capturas/meta.png" width="200"> | <img src="capturas/meta-oscuro.png" width="200"> |
| Apartar | <img src="capturas/apartar.png" width="200"> | <img src="capturas/apartar-oscuro.png" width="200"> |
| Pagos fijos | <img src="capturas/fijos.png" width="200"> | <img src="capturas/fijos-oscuro.png" width="200"> |
| ¿Qué se repite? | <img src="capturas/fijo-nuevo.png" width="200"> | <img src="capturas/fijo-nuevo-oscuro.png" width="200"> |
| Nuevo pago fijo | <img src="capturas/fijo-datos.png" width="200"> | <img src="capturas/fijo-datos-oscuro.png" width="200"> |
| Respaldo en un archivo | <img src="capturas/respaldo.png" width="200"> | <img src="capturas/respaldo-oscuro.png" width="200"> |
| Ajustes | <img src="capturas/ajustes.png" width="200"> | <img src="capturas/ajustes-oscuro.png" width="200"> |

### Recorrido

<img src="capturas/recorrido.gif" width="240" alt="Recorrido por la app">

Se graba cuadro por cuadro:

```powershell
flutter test --update-goldens tool/recorrido.dart
```

```powershell
ffmpeg -y -framerate 25 -i build/recorrido/%04d.png -vf "split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=none" docs/capturas/recorrido.gif
```

## La propuesta completa

Fuente editable: [mockups/index.html](mockups/index.html). Los movimientos son inventados. Colores, letra, medidas y movimiento están en [DESIGN.md](../DESIGN.md).

![Pantallas propuestas](mockups/pantallas.png)

| Pantalla | Qué resuelve | Requerimientos |
|---|---|---|
| Desbloquear | Nadie más ve los movimientos | RF-24 |
| Inicio, claro y oscuro | Cuánto queda, en qué cuenta y qué falta aprobar | RF-06, RF-18, RF-25 |
| Notificación | Responder sin abrir la app | RF-11 |
| ¿Qué fue? | Separa lo que cambia el total de lo que no | RF-13 |
| Anotar | Monto, categoría y guardar | RF-01, RF-02 |
| Mover dinero | Retiros, cambios y pases | RF-07 |
| Dividir | Solo mi parte | RF-05 |
| Movimientos | Buscar y filtrar | RF-03, RF-20 |
| Patrimonio | Todo lo que hay, lo invertido y lo que se debe | RF-36, RF-39, RF-46, RF-49 |
| Metas | Para qué es el dinero y cuánto queda libre | RF-40 a RF-42 |
| Inversión | Cantidad, valor aproximado y operaciones | RF-43 a RF-48 |
| Categorías | Crear, renombrar, eliminar, revisar y ordenar | RF-29 a RF-32 |
| Cuadrar | Encontrar dónde está la diferencia | RF-34 |
| Mes | La cuenta completa, límites y pagos fijos | RF-19, RF-21, RF-22 |
| Historial de avisos | Deshacer y completar lo que no se entendió | RF-15, RF-16 |
| Primeros pasos | Explica cada permiso antes de pedirlo | RF-10, RNF-03 |
| Ajustes | Protección, detección y datos | RF-08, RF-23 a RF-26 |
| Repetido y sin internet | Dice qué pasó y qué hacer | RF-14, RF-26, RF-28 |

El [plano de la cartera](mockups/plano-cuentas.html) tiene las medidas de las tarjetas.

## Cómo se usaron las skills de diseño

| Skill | En la app nativa |
|---|---|
| Impeccable | Se usó su guía de Android y Material 3 para estas pantallas y `DESIGN.md` |
| dimensional-drawing | Plano de la cartera, en dp |
| shadcn/ui | Es solo para páginas web con React. Su lugar lo ocupan los componentes Material 3 de Flutter |
| GSAP | Es solo para web. Las animaciones se harán con las de Flutter |

Las inversiones quedaron dentro de **Cartera**, y no en una pestaña Patrimonio como en la propuesta: el menú ya tiene dos secciones a cada lado del botón Anotar. Quien no invierte las apaga y solo ve sus tarjetas.

Faltan por dibujar: cambio de divisas, tarjeta de crédito, funciones activas, detalle de una cuenta, editar un movimiento, conectar la hoja y elegir apps.
