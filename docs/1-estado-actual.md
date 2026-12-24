# 1. Estado actual

Versión 0.3.2. Ya se usa en un Galaxy A35 y ya sincroniza con una hoja real. **Falta probar la detección con bancos reales.**

## Qué está programado

| Parte | Qué hace | Dónde |
|---|---|---|
| Pantallas (Flutter) | Inicio con gráfica del saldo, movimientos con búsqueda, mes con mosaico y límites, formulario y ajustes; claro u oscuro | `lib/` |
| Tarjetas | Cartera con débito, crédito, ahorro y efectivo; repartir el dinero, pasarlo de una a otra y recordar la de cada banco | `tarjetas.dart`, `Cuentas.kt` |
| Versiones | GitHub compila y firma el instalador; la app avisa, lo baja, comprueba su huella y lo instala | `publicar.yml`, `Actualizar.kt` |
| Detector (Kotlin) | Lee avisos de las apps elegidas y saca monto, tipo y lugar | `Escucha.kt`, `dominio/aviso/lectores/` |
| Aprobación | Notificación con Registrar, Editar e Ignorar | `Avisar.kt` |
| Datos | Base SQLite versión 4 en el teléfono; recuerda correcciones por comercio y migra las versiones anteriores | `datos/`, `sqldelight/` |
| Importar | Lee un .xlsx con el formato de la plantilla, muestra lo que trae y no repite. Al conectar esa misma hoja, reconoce lo importado | `ArchivoExcel.kt`, `Movimientos.kt` |
| Sincronización | Sube cambios y baja la hoja cuando hay internet. También tarjetas, saldos, pases y límites: un teléfono nuevo los recupera al conectar la hoja | `Sincronizar.kt`, `Respaldo.kt`, `apps-script/Codigo.gs` |
| Acceso rápido | Botón en el panel rápido y al dejar presionado el icono | `Mosaico.kt` |

## Qué está probado

| Prueba | Resultado | Qué no cubre |
|---|---|---|
| 24 de Flutter: cálculos, flujos, transiciones, letra al 200%, contraste y tamaño de botones | Pasan | La parte nativa está simulada |
| 12 del detector | Pasan | Los textos imitan **correos** de los bancos, no notificaciones reales |
| 33 de la base, las tarjetas, las versiones, la migración, los archivos de Excel y el contrato con la hoja | Pasan | Corren en la computadora, no con el SQLite de Android |
| Script de la hoja | Pasa | Usa una hoja simulada, no Google |

No hay pruebas automáticas de la conexión con la hoja desde Android ni de los botones de la notificación.

## Qué falta o preocupa

1. **El texto real de las notificaciones es desconocido.** Si un banco no pone el monto, no hay nada que detectar. Es el riesgo principal.
2. **Ignorar no pregunta el motivo.** La base ya puede guardarlo, pero un cambio por efectivo, un pase entre cuentas y un gasto ajeno terminan igual.
3. **Un aviso ya registrado no regresa a pendientes.** Ignorar, editar y borrar sí se deshacen.
4. **No hay manejo de reembolsos**: hay que cambiar el monto a mano.
5. **Los meses nuevos no se suman solos** en el Resumen de una hoja propia. La plantilla ya trae los 12 del año.
6. **Sin hoja conectada no hay respaldo**: perder el teléfono es perder los datos.
7. **Categorías y grupos ya viven en la base,** pero aún no hay pantalla para crearlos, renombrarlos ni ocultarlos.
8. **La tarjeta que se propone para cada banco y lo aprendido de los avisos viven solo en el teléfono.** El orden de la cartera tampoco pasa de un teléfono a otro.
9. **Solo maneja pesos.** Las tablas de metas e inversiones existen, sin pantallas.
10. **Actualizar desde la app no se ha probado en un teléfono;** hace falta que haya dos versiones publicadas.
