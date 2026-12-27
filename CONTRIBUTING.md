# Cómo participar

Se aceptan ideas, correcciones y código, en español o en inglés. Aplica el [código de conducta](CODE_OF_CONDUCT.md). Para cambios grandes, abre primero un issue: así se acuerda el rumbo antes de programar.

## Nunca subas datos reales

Ni nombres, ni números de cuenta, ni capturas de tus movimientos, ni el código que conecta tu hoja. Cambia montos, nombres y referencias por otros inventados.

## Agregar un banco

1. Copia el texto del aviso que te manda la app del banco y **cambia todos los datos**.
2. Agrega una prueba en `LectorTest.kt` con ese texto y el resultado esperado: tipo, monto y lugar.
3. Si no pasa, ajusta `LectorGeneral.kt` o, si el formato es muy distinto, crea un lector propio y agrégalo a `Lectores`. Las demás pruebas deben seguir pasando.
4. Agrega el nombre de la app a `deDinero`, en `Puente.kt`, para que salga marcada.

¿No programas? Abre un issue con la plantilla "Agregar un banco".

## Antes de enviar un cambio

- `./compilar.ps1` termina bien.
- `node apps-script/prueba.js`, `python docs/probar_esquema.py` y `python docs/tecnica/generar.py --revisar` terminan bien.
- Si cambiaste una tabla, una acción del puente o cómo se hace algo, actualiza la [documentación técnica](docs/tecnica/README.md#mantenerla-al-día).
- El código y los textos van en español, con frases cortas.
- Los colores y letras salen de `lib/tema.dart` y siguen [DESIGN.md](DESIGN.md).
- Si cambiaste una pantalla de las capturas, actualízalas con `flutter test --update-goldens tool/capturas.dart`.

Al enviar un cambio aceptas que se publique con la licencia GPL-3.0.
