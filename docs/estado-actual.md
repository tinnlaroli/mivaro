# Estado actual

Versión 0.4.2. Ya se usa en un Galaxy A35 y ya sincroniza con una hoja real. **Ya detecta y registra compras reales en ese teléfono; falta comprobarla con más bancos.**

## Qué está programado

| Parte | Qué hace | Dónde |
|---|---|---|
| Pantallas (Flutter) | Inicio con gráfica del saldo, movimientos con búsqueda, mes con mosaico y límites, formulario y ajustes; deslizar para eliminar, editar o registrar; claro u oscuro | `lib/` |
| Tarjetas | Cartera con débito, crédito, ahorro y efectivo; una instalación nueva empieza con Efectivo; repartir el dinero, pasarlo de una a otra y recordar la de cada banco; siete colores y ocho diseños. Cuadrar cada una con lo que dice el banco, buscar la diferencia o dejarla por aclarar | `tarjetas.dart`, `cuadrar.dart`, `disenos.dart`, `Cuentas.kt` |
| Metas de ahorro | Dentro de Cartera: apartar y sacar sin mover el dinero, cuánto falta, cuánto al mes y si se gastó lo apartado | `metas.dart`, `Metas.kt`, `dominio/plan/` |
| Pagos fijos | Se toca qué se repite y se proponen nombre, categoría y cada cuánto: semana, quincena, mes o año. Inicio dice cuánto queda libre; se registran o se saltan con un toque y avisan un día antes | `fijos.dart`, `Fijos.kt`, `Recordar.kt` |
| Candado y respaldo | Huella, rostro o PIN al abrir. Todo en un archivo cifrado con contraseña, y movimientos en CSV | `candado.dart`, `respaldo.dart`, `Candado.kt`, `Copia.kt`, `Cifrado.kt` |
| Primeros pasos | A una instalación vacía le pregunta cuánto tiene y si quiere detectar. Se pueden saltar | `bienvenida.dart` |
| Inversiones | Dentro de Cartera: buscar mientras se escribe, seguir sin comprar, precio e historial de hasta un año, compras y ventas, costo promedio y valor aproximado. Cripto con CoinGecko; acciones, fondos e índices con DataBursatil y la clave de cada persona; lo demás, a mano | `inversiones.dart`, `bolsa.dart`, `Inversiones.kt`, `dominio/inversion/`, `datos/precios/` |
| Categorías y grupos | Crear, renombrar, elegir entre 99 iconos, ordenar arrastrando y eliminar. Lo que se elimina con movimientos los pasa a otra | `catalogos.dart`, `Catalogos.kt` |
| Versiones | GitHub compila y firma el instalador; la app avisa, lo baja, comprueba su huella y lo instala. Ya se probó en un teléfono | `publicar.yml`, `Actualizar.kt` |
| Detector (Kotlin) | Lee avisos de las apps elegidas y saca monto, tipo y lugar | `Escucha.kt`, `dominio/aviso/lectores/` |
| Aprobación | Notificación con Registrar, Editar e Ignorar | `Avisar.kt` |
| Datos | Base SQLite versión 8 en el teléfono; recuerda correcciones por comercio y migra las versiones anteriores | `datos/`, `sqldelight/` |
| Importar | Lee un .xlsx con el formato de la plantilla, muestra lo que trae y no repite. Al conectar esa misma hoja, reconoce lo importado | `ArchivoExcel.kt`, `Movimientos.kt` |
| Sincronización | Sube cambios y baja la hoja cuando hay internet. También tarjetas, saldos, pases, cuadres, metas, pagos fijos, límites, categorías, grupos e inversiones: un teléfono nuevo los recupera al conectar la hoja | `Sincronizar.kt`, `Respaldo.kt`, `apps-script/Codigo.gs` |
| Acceso rápido | Botón en el panel rápido y al dejar presionado el icono | `Mosaico.kt` |

## Qué está probado

| Prueba | Resultado | Qué no cubre |
|---|---|---|
| 83 de Flutter: cálculos, flujos, candado, respaldo, primeros pasos, gestos, avisos, transiciones, letra al 200%, contraste y tamaño de botones | Pasan | La parte nativa está simulada |
| 12 del detector | Pasan | Los textos imitan **correos** de los bancos, no notificaciones reales |
| 105 de la base, las tarjetas, las metas, los pagos fijos, el respaldo cifrado, las inversiones, el turno de envío, las categorías, las versiones, la migración, los archivos de Excel, las claves cifradas y el contrato con la hoja | Pasan | Corren en la computadora, no con el SQLite de Android |
| Script de la hoja | Pasa | Usa una hoja simulada, no Google |

No hay pruebas automáticas de la conexión con la hoja desde Android ni de los botones de la notificación. La huella ya se probó en un teléfono; el recordatorio de pagos y guardar el archivo, todavía no.

## Qué falta o preocupa

1. **La detección ya funciona con compras reales en un teléfono, pero falta comprobarla con cada banco.** Antes de la 0.3.7 se detectó la primera compra y las siguientes no, porque Android había desconectado la lectura aunque el permiso seguía dado. Ahora la app lo dice al abrirse, permite reconectarla (ese botón falta probarlo en un corte real), repasa la barra y separa los avisos que llegan juntos. Falta anotar qué bancos funcionan y convertir sus textos en pruebas. Si un banco no pone el monto, no hay nada que detectar. Es el riesgo principal.
2. **Ignorar no pregunta el motivo.** La base ya puede guardarlo, pero un cambio por efectivo, un pase entre cuentas y un gasto ajeno terminan igual.
3. **Un aviso ya registrado no regresa a pendientes.** Ignorar, editar y eliminar sí se deshacen.
4. **No hay manejo de reembolsos**: hay que cambiar el monto a mano.
5. **Los meses nuevos no se suman solos** en el Resumen de una hoja propia. La plantilla ya trae los 12 del año.
6. **El respaldo en archivo no es automático**: sin hoja conectada, hay que acordarse de guardarlo.
7. **Una categoría creada en la app no se agrega sola a las listas de una hoja propia:** sus movimientos llegan, pero hay que ponerla en el Resumen para que se sume. Renombrarla sí cambia las listas.
8. **La tarjeta que se propone para cada banco y lo aprendido de los avisos viven solo en el teléfono.** El orden de la cartera tampoco pasa de un teléfono a otro.
9. **Solo maneja pesos.**
10. **DataBursatil ya funciona con una clave real en un teléfono;** falta medir cuántos créditos gasta. No da historial de índices, así que su gráfica se arma con los días que se siguen. Faltan dividendos y divisiones. El precio de CoinGecko se comprobó desde la computadora, no desde un teléfono.
11. **Play Protect bloqueó la instalación en un teléfono**, porque la app lee notificaciones y no viene de una tienda. Tuvieron que apagarlo para instalarla. Falta pedir la revisión a Google y decidir otra forma de repartirla.
