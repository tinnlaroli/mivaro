# 9. Seguridad

Revisión del 26 de diciembre de 2026, siguiendo las áreas de [OWASP MASVS](https://mas.owasp.org/MASVS/) para apps móviles. Es una lectura del código, de la configuración y del instalador, hecha por el propio proyecto: **no es una certificación ni una auditoría externa**.

Para reportar una falla, sigue [SECURITY.md](../../SECURITY.md).

## Qué se protege y de quién

| Qué | De quién |
|---|---|
| Movimientos, saldos y avisos del banco | Alguien que toma el teléfono, otra app instalada, una copia que sale del teléfono |
| Clave de la hoja y de DataBursatil | Lo mismo, y además el repositorio y los mensajes de error |
| La hoja de Google | Quien consiga el código de conexión |
| El instalador | Quien intente publicar o entregar una versión alterada |

Fuera de alcance: un teléfono con root o con programas maliciosos que controlen Android, y la seguridad de Google, GitHub y las fuentes de precios.

## Resultado por área

| Área | Qué se comprobó | Resultado |
|---|---|---|
| Almacenamiento | Base y ajustes en el espacio privado; nada en registros; copias de Android apagadas, también al pasar a otro teléfono | Bien. La base no lleva cifrado propio |
| Criptografía | AES-256-GCM para claves y respaldos; PBKDF2 con 600,000 vueltas; números al azar del sistema | Bien |
| Autenticación | Huella, rostro o PIN; los botones de las notificaciones piden desbloquear | Bien. El candado tapa la pantalla, no cifra la base |
| Red | Solo HTTPS; redirecciones solo a Google y GitHub; respuestas con tope de tamaño | Bien |
| Plataforma | Qué puede abrir otra app; permisos; notificaciones; teclado | Bien. No se bloquean ventanas flotantes de otras apps |
| Código | SQL con parámetros; archivos y textos ajenos con límites; 61 librerías de Android sin fallas conocidas en [OSV](https://osv.dev/) | Bien |
| Resistencia | Instalador firmado, y huella SHA-256 comprobada al descargar | Suficiente. No se detecta root: el código es abierto |
| Privacidad | Sin anuncios, analítica ni servidor propio | Bien |

## Qué se encontró y se corrigió

| Hallazgo | Gravedad | Corrección | Cómo se comprueba |
|---|---|---|---|
| Las claves se guardaban sin cifrado adicional | Media | Cifradas con una llave de Android Keystore. Las que ya estaban se cifran al leerse | `lasClavesSeGuardanCifradas`; con Keystore real, manual |
| Con el teléfono bloqueado se podía registrar o ignorar un aviso | Media | El botón pide desbloquear; antes de Android 12, no hace nada hasta que se desbloquee | Manual |
| Al pasar a otro teléfono, Android 12 o superior podía copiar los datos | Media | `sin_copia.xml` lo excluye todo | Revisión del instalador |
| Un Excel o un respaldo hecho con mala intención podía llenar la memoria | Media | Topes de tamaño, sin `DOCTYPE` y con números acotados | `unExcelTramposoNoTrabaLaApp`, `unRespaldoInfladoNoLlenaLaMemoria` |
| La notificación mostraba el saldo aunque los montos estuvieran ocultos | Baja | Ya no lo muestra si están ocultos o hay candado | Manual |
| Otra app podía pedir una pantalla con una dirección cualquiera | Baja | Solo se aceptan las rutas propias | Revisión del código |
| Categoría, grupo e identificador podían entrar a la hoja como fórmula | Baja | El script los escribe como texto | `apps-script/prueba.js` |
| Una redirección de una fuente de precios podía llevarse la clave | Baja | No se siguen redirecciones | Revisión del código |
| El teclado podía aprender claves y contraseñas | Baja | Se le pide que no lo haga | Revisión del código |

## Lo que queda

- **La base no lleva cifrado propio.** La protegen el espacio privado de la app y el cifrado del teléfono.
- **Quien tenga el código de conexión puede leer y cambiar la hoja.** Se anula con `cambiarClave`.
- **Si Android pierde la llave del Keystore**, hay que volver a poner las claves. Si el Keystore falla al guardar, la clave queda como antes: en el espacio privado, sin cifrar.
- **DataBursatil recibe su clave en la dirección**, porque así funciona su servicio. Viaja por HTTPS.
- **Ventanas flotantes:** otra app con ese permiso podría dibujar encima.
- **GitHub:** las etiquetas de versión no se pueden cambiar ni borrar, y desde la 0.4.1 cada versión queda sellada al publicarse. Unir un cambio a `main` pide que pasen las pruebas, pero quien administra el repo puede saltárselo. Las pruebas de un cambio que manda alguien externo no corren hasta que el dueño lo permite. La llave de firma está en un entorno que solo se abre cuando el dueño aprueba cada publicación; quien entre a su cuenta también podría aprobarla. Todo depende de cuidar esa cuenta y la llave de firma.

## Cuándo repetirla

Al agregar un permiso, una dirección de internet, un tipo de archivo o una clave. Las fallas conocidas de las librerías las avisa Dependabot.
