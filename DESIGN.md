---
name: MiVaro
description: Control de gastos, ahorro e inversiones en Android, claro como un recibo.
colors:
  primario: "#2D6B4A"
  en-primario: "#FFFFFF"
  secundario: "#587C68"
  ahorro: "#C8A030"
  ahorro-texto: "#75590C"
  ahorro-suave: "#F5EACB"
  egreso: "#C98268"
  egreso-texto: "#98492D"
  egreso-suave: "#F6E4DC"
  mueve-texto: "#456453"
  mueve-suave: "#E2EBE5"
  primario-suave: "#DBE8DF"
  fondo: "#FAF8F4"
  superficie: "#FFFFFF"
  tinta: "#1E2421"
  gris: "#525E58"
  linea: "#E3DDD2"
  borde: "#7C887F"
  noche-primario: "#93CFAE"
  noche-en-primario: "#0E2418"
  noche-secundario: "#A9C8B6"
  noche-ahorro: "#E3C467"
  noche-egreso: "#EBB19B"
  noche-fondo: "#141A17"
  noche-superficie: "#1D2521"
  noche-tinta: "#E9EEEA"
  noche-gris: "#AEBBB3"
  noche-linea: "#313C36"
  noche-borde: "#7D8B83"
typography:
  monto: { fontFamily: Manrope, fontSize: 46sp, fontWeight: 700, lineHeight: 1.1, fontFeature: "tnum, lnum" }
  headline: { fontFamily: Quicksand, fontSize: 26sp, fontWeight: 700, lineHeight: 1.2, letterSpacing: "-0.015em" }
  title: { fontFamily: Quicksand, fontSize: 21sp, fontWeight: 700, letterSpacing: "-0.015em" }
  title-small: { fontFamily: Quicksand, fontSize: 17sp, fontWeight: 700, letterSpacing: "-0.015em" }
  body: { fontFamily: Manrope, fontSize: 15sp, fontWeight: 400, lineHeight: 1.4 }
  label: { fontFamily: Manrope, fontSize: 13.5sp, fontWeight: 400 }
rounded:
  vale: 0dp
  billete: 6dp
  control: 12dp
  tarjeta: 16dp
  hoja: 28dp
spacing:
  xs: 4dp
  sm: 8dp
  md: 12dp
  margen: 18dp
  seccion: 22dp
components:
  boton: { backgroundColor: "{colors.primario}", textColor: "{colors.en-primario}", rounded: "{rounded.control}", height: 52dp }
  ficha: { backgroundColor: "{colors.fondo}", textColor: "{colors.tinta}", rounded: "{rounded.control}", height: 48dp }
  ficha-elegida: { backgroundColor: "{colors.primario}", textColor: "{colors.en-primario}", rounded: "{rounded.control}", height: 48dp }
  vale: { backgroundColor: "{colors.superficie}", textColor: "{colors.tinta}", rounded: "{rounded.vale}" }
  cuenta: { backgroundColor: "#274F7A", textColor: "#FFFFFF", rounded: 18dp }
---

# Design System: MiVaro

## Overview

**Creative North Star: "El sobre del dinero"**

La app se siente como el sobre donde alguien guarda billetes, tarjetas y recibos: cada cosa tiene forma propia y se reconoce sin leer. Lo que espera respuesta es un vale; el dinero son tarjetas apiladas y un billete; lo ya anotado es una lista tranquila.

Se usa en la calle, con una mano y con prisa. Por eso Material 3 manda en navegación, controles y gestos, y la identidad vive en color, letra y dos piezas propias.

**Key Characteristics:**
- El monto es lo más grande de cada pantalla.
- Tres colores con significado fijo: gasto, entra, se mueve.
- Una acción principal por pantalla, abajo, al alcance del pulgar.

## Logo

Una moneda que entra a un bolsillo; también es una persona, y su silueta es una M con una V dentro. Archivos, tamaños y reglas en [docs/logo](docs/logo/README.md). La moneda es el único lugar donde la mostaza forma parte de una palabra: es el punto de la "i" y, si no se distingue, el nombre se sigue leyendo.

## Colors

Paleta "Botánica y confiable": verdes de planta, tierra y papel crema. Cálida, sin parecer banco.

- **Primario** (#2D6B4A): acciones, selección, marca y dinero que entra.
- **Secundario** (#587C68): tarjetas y dinero que cambia de lugar.
- **Ahorro** (#C8A030): metas y dudas que piden atención.
- **Egreso** (#C98268): gasto y límite pasado.
- **Fondo** (#FAF8F4), **Superficie** (#FFFFFF), **Tinta** (#1E2421), **Gris** (#525E58).

**Panel.** El encabezado de Inicio es la única superficie grande de color: verde primario de día y un verde profundo (#1E3D2D) de noche. Ahí vive el saldo.

**Tema.** Sigue al teléfono, o se fija en claro u oscuro desde Ajustes.

En la app viven en `lib/tema.dart`: `ColorScheme` más la extensión `Tonos`. No se usa el color del fondo de pantalla del teléfono, porque cambiaría el significado.

### Contraste

Medido sobre el fondo crema. AA pide 4.5 para texto y 3 para iconos y bordes.

| Color | Contraste | Uso |
|---|---|---|
| Primario | 5.97 | Texto, iconos y botones |
| Secundario | 4.40 | Relleno con texto blanco. Como texto, `mueve-texto` (6.19) |
| Ahorro | 2.32 | Solo relleno, junto a un texto. Como texto, `ahorro-texto` (6.21) |
| Egreso | 2.88 | Solo relleno, junto a un texto. Como texto, `egreso-texto` (5.95) |

### Named Rules
**La regla del relleno.** Mostaza y terracota llenan barras, talones e iconos; nunca escriben. Para escribir está su tono oscuro.

**La regla del significado.** Gasto, entra y se mueve siempre llevan signo, texto o icono además del color.

**La regla de lo aproximado.** Un valor convertido o de mercado lleva "aprox." y su fecha. Ganar o perder en una inversión se dice con palabras y en tinta: todavía no entró ni salió dinero. Ese valor nunca se suma a lo que queda.

## Typography

**Quicksand** para marca, barra superior y encabezados. **Manrope** para todo lo demás, montos incluidos. Las dos van dentro de la app para que funcione sin internet.

- Los montos usan cifras tabulares de Manrope (`tnum`), para alinear decimales. Quicksand no las tiene, así que **nunca** escribe un monto.
- Son letras variables: en Flutter el grosor se pide con el eje `wght` (`grosor()` en `lib/tema.dart`).
- Tamaños en `sp`. Un solo monto grande por pantalla; con letra grande se reduce para caber y los botones en pareja pasan a una columna.

## Layout

Una columna con margen de 18dp. 22dp antes de cada sección y 8dp después. Filas de 60dp o más. Contenido de borde a borde, respetando barras del sistema y teclado. En pantallas de 600dp o más, la barra inferior pasa a lateral.

Navegación: Inicio, Movimientos, Cartera y Mes. Cartera tiene dos lados, Tarjetas e Inversiones; si las inversiones se apagan, solo quedan las tarjetas. Ajustes va en la barra superior.

## Elevation & Depth

Plano por defecto; la profundidad se da con tonos. Solo tres sombras: el menú, el botón Anotar y el borde superior de cada tarjeta apilada.

## Shapes

Controles de 12dp, tarjetas de 16dp, billete de 6dp. El vale no tiene esquinas redondas: talón de color a la izquierda, línea punteada y borde perforado a la derecha.

## Components

### Gráficas
Están en `lib/graficas.dart` y se dibujan con los colores de la app.
- **Línea del saldo:** la moneda del logo marca hoy y sigue al dedo. Si el saldo cruza cero, aparece una raya punteada.
- **Columnas:** verde lo que entró y terracota lo gastado, siempre con leyenda. Tocar una cambia el mes o muestra el día.
- **Mosaico:** más gasto es más grande y más intenso. Un solo tono, cinco cuadros como máximo y "Lo demás".
- **Barra:** sin límite compara con el gasto mayor; con límite muestra cuánto se ha usado y lo dice con texto.
- Cada gráfica se describe para TalkBack y sus cifras aparecen también en una lista.

### Teclado
Propio, para que el monto, las categorías y Guardar queden a la vista al mismo tiempo. Se esconde al escribir texto.

### Vale
Un movimiento que espera respuesta. Es la única pieza con esa forma. Talón de 46dp con el icono de la categoría; monto, lugar, origen, duda si la hay, y dos acciones.

### Cartera
Tarjetas apiladas, en `lib/tarjetas.dart`. La del frente se ve completa y es la elegida; las de atrás asoman 54dp, suficiente para nombre y saldo. Hasta 4 asoman; las demás esperan detrás.

Cada una tiene uno de siete colores y uno de ocho diseños, en `lib/disenos.dart`: monedas, olas, cerros, sol, greca, petate, confeti y liso. Se dibujan en blanco de 4 a 15% para que el texto se lea sobre todos los colores.
- **Deslizar** la del frente la manda atrás. **Tocar** otra la saca y la pone al frente. Tocar la del frente la abre. El orden se recuerda y la del frente es la que se propone al anotar.
- Cada una lleva uno de 7 colores, elegido por la persona solo para reconocerla: ahí el color no significa ingreso ni egreso. Sobre todos, el texto blanco pasa AA.
- Lo que falta por repartir se dice con texto. Nunca se inventa un movimiento para cuadrar.
- En chico (124dp) sirve para elegir de cuál sale o a cuál llega.

### Menú
Barra flotante de 66dp con dos secciones a cada lado y Anotar al centro (`lib/menu.dart`). Anotar es un círculo verde liso de 56dp, sin borde ni degradado, que descansa en un hueco de la barra como la moneda en el bolsillo del logo. En pantallas anchas es un riel.
- La marca se estira hacia la sección elegida y luego se encoge, 420 ms.
- Tocar la sección en la que ya estás sube su lista al principio.
- Al llegar, cada icono hace su gesto una vez: la casa brinca, el recibo sale, la cartera se mece y las barras crecen.
- Al tocarlo, salta girando, el hueco se cierra y se expande hasta ser el formulario, 540 ms. Al volver hace lo mismo al revés, cae y rebota en su hueco (`abrirDesdeMoneda`).

### Logo en Inicio
El logo horizontal hace de título (`LogoTitulo`). Sus dos monedas saltan al abrir, al tocarlo y cuando cambia el saldo.

### Opción
Icono en un círculo de 50dp con su nombre debajo, sin caja (`Opcion`). Sirve para categorías, tipos de tarjeta y acciones de una tarjeta. La elegida se llena, crece un poco y su nombre engrosa.

### Categorías y grupos
Una lista por tipo: egresos en terracota, ingresos en verde y grupos en mostaza oscura. Al editar, el icono y el nombre quedan fijos arriba y los iconos van por tema abajo. Eliminar algo con movimientos pide primero a dónde pasan.

### Botones y fichas
Botón de 52dp cuyo texto dice qué hará y con cuánto: "Guardar egreso de $45". Fichas de 48dp. Apagado: 38% de opacidad y la razón cerca.

### Aviso con Deshacer
Cae desde arriba como una moneda girando y se abre en una píldora (`avisar`). El color de la moneda dice qué pasó: verde, listo, con palomita que se traza; terracota, eliminado; mostaza, una nota; rojo, falló. Dura 4 segundos, o 6 si se puede deshacer; se quita hacia arriba. Hay uno a la vez y con TalkBack se queda hasta cerrarlo.

### Confirmación
Solo para eliminar (`confirmar`): moneda terracota, qué se elimina con su monto y fecha, y Conservar o Eliminar. Después sigue habiendo Deshacer.

### Renglón que se desliza
`Deslizable`. A la derecha elimina y a la izquierda edita; en un aviso por aprobar, a la derecha registra. Detrás crece un círculo desde el icono: cuando llena el fondo, ya se puede soltar. TalkBack ofrece las mismas acciones en su menú, y ninguna existe solo como gesto.

### Motion
Un solo momento con carácter: **al registrar, el talón se corta** y el vale entra a la lista mientras el saldo cuenta hasta su nuevo valor (320 ms, `Curves.easeOutCubic`). Al llegar, una vibración corta.
- **Categorías, grupos y tarjetas se abren en círculo** desde su icono, como Anotar desde su moneda, y se cierran ahí: 500 ms al abrir, 420 al cerrar.
- **Un movimiento crece desde su renglón** y vuelve a él: 460 ms al abrir, 320 al cerrar. El gesto de volver encoge cualquiera con el dedo.
- **Secciones:** la nueva entra del lado de su pestaña, 300 ms.
- **Listas:** lo nuevo abre su espacio y lo borrado lo cierra. Si cambian más de 4 renglones, se cambia sin animar.
- **Cifras:** cuentan hasta su nuevo valor, 520 ms.
- **Gráficas:** nacen la primera vez que se ven. Después se transforman: la línea cambia de forma y los cuadros del mosaico viajan a su nuevo tamaño.
- **Esqueletos** donde sí se espera: al abrir si los datos tardan, al listar apps y al leer un archivo. Copian el tamaño de lo que viene. Nunca se retrasa algo para enseñarlos.
- Las piezas están en `lib/animar.dart`; no se escriben duraciones ni curvas nuevas en las pantallas.
- **Cartera:** la tarjeta sigue al dedo; al soltarla sale y vuelve por atrás mientras las demás avanzan, 460 ms. Un jalón corto la regresa.
- Con "Quitar animaciones" activo, todo cambia al instante.

## Do's and Don'ts

### Do:
- **Do** usar solo Phosphor Fill para iconos, desde `lib/iconos.dart`. El de cada categoría se guarda aparte de su nombre.
- **Do** dar 48dp o más a todo lo que se toca.
- **Do** describir cada monto para TalkBack: "egreso de 45 pesos".
- **Do** preguntar solo antes de eliminar, y dejar Deshacer en todo lo que se pueda.

### Don't:
- **Don't** usar emojis: ni en pantallas, ni en notificaciones, ni en capturas. La hoja puede tener los suyos.
- **Don't** usar la forma del vale para algo que no espera respuesta.
- **Don't** usar el primario como adorno.
- **Don't** mostrar un estado solo con color.
- **Don't** animar algo que no explique un cambio, ni hacer esperar a que termine una animación para tocar.
