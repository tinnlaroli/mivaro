# 6. Pantallas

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
| Categorías | Crear, ordenar, ocultar y revisar | RF-29 a RF-32 |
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

**Patrimonio** ocupa la cuarta pestaña solo si están activas las metas, las inversiones o más de una moneda. Quien solo anota gastos ve tres.

Faltan por dibujar: cambio de divisas, registrar una compra de inversión, tarjeta de crédito, funciones activas, restaurar respaldo, detalle de una cuenta, editar un movimiento, conectar la hoja y elegir apps.
