# Cómo participar

Se aceptan ideas, correcciones y código. Para cambios grandes, abre primero un issue: así se acuerda el rumbo antes de programar.

## Nunca subas datos reales

Ni nombres, ni números de cuenta, ni capturas de tus movimientos, ni el código que conecta tu hoja. Cambia montos, nombres y referencias por otros inventados.

## Agregar un banco

1. Copia el texto del aviso que te manda la app del banco y **cambia todos los datos**.
2. Agrega una prueba en `LectorTest.kt` con ese texto y el resultado esperado: tipo, monto y lugar.
3. Si no pasa, ajusta `Lector.kt`. Las demás pruebas deben seguir pasando.
4. Agrega el nombre de la app a `deDinero`, en `MainActivity.kt`, para que salga marcada.

¿No programas? Abre un issue con la plantilla "Agregar un banco".

## Antes de enviar un cambio

- `./compilar.ps1` termina bien.
- `node apps-script/prueba.js` y `python docs/probar_esquema.py` terminan bien.
- El código y los textos van en español, con frases cortas.
- Los colores y letras salen de `lib/tema.dart` y siguen [DESIGN.md](DESIGN.md).

Al enviar un cambio aceptas que se publique con la licencia GPL-3.0.
