# Logo de MiVaro

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="horizontal-noche.svg">
  <img src="horizontal.svg" alt="MiVaro" width="360">
</picture>

Una moneda entra a tu bolsillo. También se ve una persona, y la silueta forma una M con una V dentro. En el nombre, el punto de la "i" cae en la V.

## En movimiento

<img src="../capturas/carga.gif" alt="La moneda cae en el bolsillo, rebota y aparece el nombre" width="200">

Es la pantalla de carga, en [`lib/carga.dart`](../../lib/carga.dart). Dura 1.75 segundos; si falta cargar, la moneda sigue saltando. Con "Quitar animaciones" activo, el logo aparece quieto.

## Cuál usar

| Archivo | Para qué |
|---|---|
| `horizontal` | Lo normal: README, página, presentaciones |
| `vertical` | Espacios cuadrados o angostos |
| `simbolo` | Cuando el nombre ya está cerca, o a menos de 100 px de ancho |
| `nombre` | Cuando el símbolo ya está cerca |
| `icono` | Icono de la app y tiendas |

Sin terminación: sobre crema o blanco. `-noche`: sobre fondo oscuro. `-negro` y `-blanco`: un solo color, para imprimir o grabar. En `png/` están los más usados.

## Colores

| | Claro | Oscuro |
|---|---|---|
| Bolsillo | `#2D6B4A` | `#93CFAE` |
| Moneda | `#C8A030` | `#E3C467` |
| Letras | `#1E2421` | `#E9EEEA` |

## Reglas

- **Espacio libre:** alrededor deja al menos la mitad del ancho de la moneda.
- **Tamaño mínimo:** símbolo, 16 px. Con nombre, 100 px de ancho.
- **No** lo estires, gires, cambies de color ni le pongas sombra o contorno.
- **No** uses la versión clara sobre verde o sobre una foto: ahí va `-blanco`.

## En la app

Android no lee estos SVG. Si cambia el logo, cambia también `ic_logo.xml`, `ic_aviso.xml` e `ic_inicio.xml` en `android/app/src/main/res/drawable/`.

Las letras parten de Quicksand Bold ([SIL Open Font License](../../assets/fuentes/Quicksand-OFL.txt)) y ya son trazos: no hace falta tener la letra instalada. No se ha revisado si el logo se parece a una marca registrada.
