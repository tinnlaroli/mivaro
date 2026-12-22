# 1. Estado actual

Hay una versión 0.1.0 que compila y genera instalador. **Nunca se ha usado en un celular real ni con la hoja real**, así que lo de abajo está programado, no validado.

## Qué está programado

| Parte | Qué hace | Dónde |
|---|---|---|
| Pantallas (Flutter) | Saldo, pendientes, movimientos por mes, formulario y ajustes | `lib/` |
| Detector (Kotlin) | Lee avisos de las apps elegidas y saca monto, tipo y lugar | `Escucha.kt`, `dominio/aviso/lectores/` |
| Aprobación | Notificación con Registrar, Editar e Ignorar | `Avisar.kt` |
| Datos | Base SQLite versión 3 en el teléfono; recuerda correcciones por comercio y migra las versiones 1 y 2 | `datos/`, `sqldelight/` |
| Sincronización | Sube cambios y baja la hoja cuando hay internet | `Sincronizar.kt`, `apps-script/Codigo.gs` |
| Acceso rápido | Botón en el panel rápido y al dejar presionado el icono | `Mosaico.kt` |

## Qué está probado

| Prueba | Resultado | Qué no cubre |
|---|---|---|
| 3 de Flutter | Pasan | La parte nativa está simulada |
| 12 del detector | Pasan | Los textos imitan **correos** de los bancos, no notificaciones reales |
| 18 de la base, la migración y el contrato con la hoja | Pasan | Corren en la computadora, no con el SQLite de Android |
| Script de la hoja | Pasa | Usa una hoja simulada, no Google |

No hay pruebas automáticas de la conexión con la hoja desde Android ni de los botones de la notificación.

## Qué falta o preocupa

1. **El texto real de las notificaciones es desconocido.** Si un banco no pone el monto, no hay nada que detectar. Es el riesgo principal.
2. **Ignorar no pregunta el motivo.** La base ya puede guardarlo, pero un cambio por efectivo, un pase entre cuentas y un gasto ajeno terminan igual.
3. **No se puede deshacer** un aviso ignorado por error.
4. **No hay manejo de reembolsos**: hay que cambiar el monto a mano.
5. **Los meses nuevos no se suman solos** en Resumen y Grupos. La pestaña sí se crea.
6. **Sin hoja conectada no hay respaldo**: perder el teléfono es perder los datos.
7. **Categorías y grupos ya viven en la base,** pero aún no hay pantalla para crearlos, renombrarlos ni ocultarlos.
8. **Falta una plantilla de la hoja de Google** para quien empieza de cero.
9. **Solo maneja pesos.** Las tablas de cuentas, ahorro e inversiones existen, sin pantallas.
