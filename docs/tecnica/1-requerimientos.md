# 1. Requerimientos

## Objetivo

Saber cuánto dinero hay, dónde está, en qué se va y cuánto crece, anotando cada movimiento en el momento.

**Personas usuarias:** cualquiera que lleve sus finanzas o las de un familiar en su propio teléfono Android. Una persona por teléfono.

**Señales de que funciona**
- Al cerrar el mes, el saldo de cada cuenta coincide con el dinero que hay, sin renglones inventados para cuadrar.
- Anotar un gasto en efectivo toma menos de 10 segundos, aunque la app tenga más funciones.
- Ningún movimiento se registra sin aprobación.
- Alguien ajeno al proyecto la instala y anota su primer gasto sin ayuda y sin crear cuentas.

## Alcance

| Dentro | Fuera |
|---|---|
| App nativa para Android | Versión web, iPhone |
| Gastos, ingresos, deudas, ahorro e inversiones | Mover dinero, pagar, comprar o vender |
| Avisos de las apps de banco que la persona elija | Conectarse a bancos, casas de bolsa o carteras, o guardar sus claves |
| Varias monedas, con tipo de cambio de referencia | Consejos de inversión y cálculo de impuestos |
| Hoja de Google como copia opcional | Servidor propio, cuentas de usuario y anuncios |

## Funcionales

Prioridad: **A** indispensable, **B** importante, **C** después. **Hecho**: programado y con pruebas, o comprobado en un teléfono. **Parcial**: falta algo del criterio. **Falta**: sin construir. Qué prueba cubre cada uno está en [Pruebas y trazabilidad](8-pruebas.md#trazabilidad).

### Anotar

| Id | Requerimiento | Prioridad | Estado | Se acepta si |
|---|---|---|---|---|
| RF-01 | Anotar un gasto con monto y categoría | A | Hecho | Se guarda sin llenar nada más; fecha de hoy y grupo sugerido |
| RF-02 | Anotar dinero que entra | A | Hecho | El saldo de la cuenta sube |
| RF-03 | Editar y borrar un movimiento | A | Hecho | El cambio llega a la copia; eliminar pide confirmación y se puede deshacer |
| RF-04 | Abrir el formulario desde el panel rápido | B | Hecho | Un toque lleva al teclado del monto |
| RF-05 | Registrar solo mi parte de un gasto compartido | B | Falta | De un pago de $300 entre 3, el gasto queda en $100 y la nota guarda el total |

### Catálogos

| Id | Requerimiento | Prioridad | Estado | Se acepta si |
|---|---|---|---|---|
| RF-29 | Crear categorías propias de gasto y de ingreso | A | Hecho | Escribo "Ventas" al anotar un ingreso y queda disponible para la próxima vez |
| RF-30 | Renombrar, ordenar y eliminar categorías y grupos | A | Hecho | El nombre nuevo aparece en todo el historial; el orden es el mismo al anotar; al eliminar una usada, sus movimientos pasan a otra |
| RF-31 | Unir dos categorías | B | Hecho | Los movimientos pasan a la que se queda y el total no cambia |
| RF-32 | Revisar nombres desconocidos de la hoja | B | Hecho | "Comda" escrito en la hoja llega marcado por revisar y no detiene la sincronización |

### Cuentas y efectivo

| Id | Requerimiento | Prioridad | Estado | Se acepta si |
|---|---|---|---|---|
| RF-06 | Ver el saldo de cada cuenta y del efectivo | A | Hecho | La suma de cuentas y "Sin asignar" es igual al total de esa moneda |
| RF-07 | Mover dinero entre cuentas | A | Hecho | Retiro, cambio por efectivo o pase propio: el total no cambia |
| RF-08 | Agregar, editar y archivar cuentas | A | Parcial | Solo se archiva una cuenta en cero; su historial se conserva |
| RF-09 | Repartir el dinero sin asignar | A | Hecho | Escribo cuánto hay en cada cuenta y la app hace los pases |
| RF-33 | Llevar tarjetas de crédito y préstamos | B | Parcial: crédito sí, préstamos no | Comprar a crédito es gasto y aumenta la deuda; pagar la tarjeta no es otro gasto |
| RF-34 | Cuadrar una cuenta | A | Hecho | Escribo lo que hay; si no coincide, muestra la diferencia y los movimientos desde la última vez que cuadró |

### Monedas

| Id | Requerimiento | Prioridad | Estado | Se acepta si |
|---|---|---|---|---|
| RF-35 | Tener cuentas en distintas monedas | A | Falta | Los saldos de cada moneda se llevan por separado |
| RF-36 | Elegir la moneda principal | A | Falta | El total estimado usa esa moneda y dice de qué fecha es el tipo de cambio |
| RF-37 | Cambiar divisas entre cuentas | B | Falta | Salen $400 y llegan US$20: se guardan ambos montos exactos |
| RF-38 | Guardar el precio original de una compra en otra moneda | B | Falta | El gasto queda en pesos y el detalle muestra US$9.99 |
| RF-39 | Actualizar o escribir el tipo de cambio | B | Falta | Sin internet se usa el último guardado; si no hay, esa moneda se muestra aparte, sin sumarse |

### Ahorrar

| Id | Requerimiento | Prioridad | Estado | Se acepta si |
|---|---|---|---|---|
| RF-40 | Crear una meta con monto y fecha opcionales | A | Hecho | Muestra cuánto lleva, cuánto falta y cuánto apartar por mes |
| RF-41 | Apartar y sacar dinero de una meta | A | Hecho | El saldo de la cuenta no cambia; baja lo que queda libre |
| RF-42 | Avisar si se gastó dinero apartado | B | Hecho | Si lo apartado supera el saldo de la cuenta, lo dice y permite ajustar |

### Invertir

| Id | Requerimiento | Prioridad | Estado | Se acepta si |
|---|---|---|---|---|
| RF-43 | Agregar acciones, ETF, fondos, bonos, cripto y NFT | B | Parcial | Se puede agregar cualquiera, aunque no tenga precio automático |
| RF-44 | Registrar compra, venta y dividendo | B | Parcial | Cambian el efectivo de la cuenta de inversión y la cantidad; no cuentan como gasto |
| RF-45 | Registrar entradas y salidas sin dinero | C | Parcial | Una división de acciones o un regalo cambia la cantidad y no el efectivo |
| RF-46 | Ver valor estimado y ganancia o pérdida | B | Hecho | Usa costo promedio e indica la fecha del precio |
| RF-47 | Actualizar precios de forma automática | B | Hecho | Cripto sin configurar nada; acciones, fondos e índices con la clave de cada persona. Si una fuente falla, queda el último precio con su fecha |
| RF-54 | Buscar y seguir algo sin comprarlo | B | Hecho | Muestra opciones al escribir, precio y gráfica; no cambia saldos ni totales |
| RF-48 | Escribir un precio a mano | B | Hecho | Funciona para todo lo que no tiene precio automático; es la única vía para NFT |
| RF-49 | Ver el patrimonio | B | Falta | Cuentas más inversiones menos deudas; explica qué falta por convertir |

### Detectar y decidir

| Id | Requerimiento | Prioridad | Estado | Se acepta si |
|---|---|---|---|---|
| RF-10 | Detectar cobros, envíos, depósitos y retiros | A | Parcial: ya detecta compras reales, falta medirlo con cada banco | Acierta monto y tipo en al menos 9 de 10 avisos reales de cada banco |
| RF-11 | Pedir aprobación con una notificación | A | Hecho | Aparece en menos de 5 segundos, aun con la app cerrada |
| RF-12 | Proponer la cuenta según el banco que avisó | A | Hecho | Un cobro de Mercado Pago ya trae esa cuenta |
| RF-13 | Decir qué fue: gasto, ingreso, cambio por efectivo, entre mis cuentas, ajeno o repetido | A | Falta | Solo gasto e ingreso cambian el total; queda guardada la decisión |
| RF-14 | Advertir posibles repetidos | A | Hecho | Dos avisos del mismo monto en una hora se advierten; la persona decide |
| RF-15 | Deshacer una decisión | A | Parcial | El aviso vuelve a pendientes y se retira lo que haya creado |
| RF-16 | Mostrar avisos con monto que no se entendieron | A | Hecho | Nunca se descartan en silencio |
| RF-17 | Recordar correcciones por comercio | B | Hecho | La segunda compra propone la categoría corregida |

### Controlar

| Id | Requerimiento | Prioridad | Estado | Se acepta si |
|---|---|---|---|---|
| RF-18 | Ver cuánto queda | A | Hecho | Coincide con la suma de las cuentas de uso diario |
| RF-19 | Ver gastos del mes por categoría, grupo o cuenta | A | Parcial | Cada forma de verlos suma el mismo total |
| RF-20 | Buscar y filtrar movimientos | B | Hecho | Encuentra por concepto, monto, categoría o cuenta |
| RF-21 | Poner un límite mensual por categoría | B | Parcial | Avisa al llegar a 80% y al pasarse |
| RF-22 | Recordar pagos e ingresos fijos | B | Hecho | Semanal, quincenal, mensual o anual; se registra con un toque o se salta esa vez |
| RF-23 | Exportar una copia | A | Hecho | CSV para abrir en Excel y respaldo completo, cifrado con contraseña |

### Proteger y sincronizar

| Id | Requerimiento | Prioridad | Estado | Se acepta si |
|---|---|---|---|---|
| RF-24 | Pedir huella al abrir | A | Hecho | Se pide al abrir y tras 1 minuto fuera; si falla, sirve el PIN o patrón del teléfono |
| RF-25 | Ocultar montos | B | Hecho | Un toque los tapa y se recuerda |
| RF-26 | Subir y bajar cambios de la hoja | A | Hecho | Es opcional; sin internet nada se pierde y reenviar no duplica |
| RF-27 | Crear el mes nuevo en la hoja | A | Parcial | La pestaña existe **y** Resumen y Grupos ya la suman |
| RF-28 | Decir si algo no se subió y qué hacer | A | Hecho | El movimiento afectado muestra la causa |
| RF-50 | Restaurar un respaldo | A | Hecho: con la hoja o con un archivo | En un teléfono nuevo quedan los mismos saldos |
| RF-51 | Llevar libros separados | C | Falta | "Mi dinero" y "El de la casa" no comparten cuentas, categorías ni hoja |
| RF-52 | Mostrar solo lo que se usa | A | Parcial: inversiones, metas, pagos fijos y detección se apagan; faltan monedas | Metas, inversiones, monedas y detección se activan por separado; apagadas no aparecen |

### Instalar, importar y mantener

| Id | Requerimiento | Prioridad | Estado | Se acepta si |
|---|---|---|---|---|
| RF-55 | Importar movimientos de un archivo de Excel | B | Hecho | Muestra qué traería antes de guardar y no repite lo que ya está |
| RF-56 | Actualizar la app desde la app | B | Hecho | Avisa, comprueba la huella e instala encima sin perder datos |
| RF-57 | Elegir modo claro, oscuro o automático | C | Hecho | El cambio es inmediato y se recuerda |
| RF-58 | Decir si se dejaron de recibir avisos y reconectar | A | Parcial: falta comprobarlo en un corte real | Inicio lo muestra y un toque lo resuelve |
| RF-59 | Elegir color y diseño de cada tarjeta | C | Hecho | Se conserva al cambiar de teléfono |

## No funcionales

| Id | Requerimiento | Medida |
|---|---|---|
| RNF-01 | Sin internet | Todo funciona en modo avión, salvo precios, versiones y sincronizar |
| RNF-02 | Rapidez | Abre en menos de 2 s y guarda en menos de 0.5 s en el Galaxy A35 con 10,000 movimientos |
| RNF-03 | Privacidad | Solo se lee el texto de las apps elegidas; no hay servidores propios ni analítica |
| RNF-04 | Retención | El texto original de un aviso decidido se borra a los 90 días; la decisión permanece |
| RNF-05 | Exactitud | Los saldos usan enteros. Lo convertido o valuado siempre dice "aprox." y su fecha |
| RNF-06 | Batería | No aparece entre las apps de mayor consumo en una semana de uso |
| RNF-07 | Accesibilidad | Botones de 48 dp, contraste AA, letra al 200%, TalkBack y "quitar animaciones"; el color nunca es la única señal |
| RNF-08 | Compatibilidad | Android 8 o superior; se valida en el Galaxy A35 |
| RNF-09 | Consultas de precios | Solo se envía qué se consulta y, en bolsa, la clave propia; nunca cantidades ni saldos |
| RNF-10 | Idiomas | Los textos viven fuera del código; empieza en español de México y admite traducciones |
| RNF-11 | Sin datos personales en el repo | Una revisión automática bloquea claves, correos y números de cuenta |

## Reglas de negocio

1. Total de una moneda = lo que entró − lo que se gastó, más lo que cambió al comprar o vender divisas e inversiones.
2. Un pase entre cuentas de la misma moneda, un gasto ajeno o un repetido **nunca** cambia el total.
3. Pagar la tarjeta de crédito es un pase. El gasto fue la compra.
4. Un retiro pasa dinero de la tarjeta al efectivo. El gasto es lo que se compra con él.
5. Una comisión bancaria se anota como gasto aparte. La de una inversión va dentro de la operación.
6. Comprar una inversión no es un gasto y venderla no es un ingreso: el dinero cambia de forma.
7. Apartar para una meta no mueve dinero; solo dice para qué es.
8. Los saldos de monedas distintas no se suman sin un tipo de cambio con fecha.
9. Ante la duda, la app pregunta. No decide sola.

Una regla propia de quien usa la app, como "lo que sale de cierta cuenta de ahorro cuenta como ingreso", se configura en esa cuenta y no va en el código.
