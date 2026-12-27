# Tu hoja de cálculo

- [Traer tus cuentas una vez](#traer-tus-cuentas-una-vez), desde Excel o Google Sheets
- [Conectar una hoja de Google](#conectar-una-hoja-de-google), para que se mantenga al día
- [Actualizar el script](#actualizar-el-script), si ya la habías conectado

Las pantallas de Google son dibujos: pueden verse un poco distintas.

## Traer tus cuentas una vez

![Una tabla de Excel con ingresos y egresos, y MiVaro mostrando que encontró 46 movimientos antes de agregarlos](traer.png)

1. Descarga la [plantilla](../../plantilla/README.md) y pasa ahí tus movimientos.
2. En MiVaro, abre **Ajustes > Traer de Excel o Google Sheets** y elige el archivo.
3. Revisa lo que encontró y toca **Agregar**. No repite lo que ya tienes.

## Conectar una hoja de Google

Es opcional. Lo que anotes en la app se copia a tu hoja, y lo que edites allá llega a la app. También se copian tus tarjetas, saldos, metas, pagos fijos, límites, categorías e inversiones, en una pestaña oculta llamada App: si cambias de teléfono, conecta la hoja y regresan.

Necesitas una computadora y unos 10 minutos. **Prueba primero con una copia de tu hoja.**

### 1. Abre Apps Script

![Menú Extensiones de Google Sheets con la opción Apps Script señalada](hoja-1.png)

Sube la [plantilla](../../plantilla/README.md) a Google Drive y ábrela con Google Sheets. Después entra a **Extensiones > Apps Script**.

### 2. Pega el script

![Editor de Apps Script con el script de MiVaro pegado y el botón Guardar señalado](hoja-2.png)

Borra lo que aparezca en el editor, pega completo [`Codigo.gs`](../../apps-script/Codigo.gs) y guarda.

### 3. Impleméntalo

![Implementar, Nueva implementación, tipo Aplicación web, ejecutar como Yo y acceso para Cualquier usuario](hoja-3.png)

Toca **Implementar > Nueva implementación** y elige **Aplicación web**. En "Ejecutar como" deja tu cuenta, y en "Quién tiene acceso", **Cualquier usuario**.

Google te pedirá autorizarlo y quizá diga que no verificó la app: es el script que acabas de pegar en tu propia cuenta. "Cualquier usuario" deja que la app llegue al script, pero sin la clave del siguiente paso nadie puede leer tus datos.

### 4. Copia tu código

![Función mostrarCodigo elegida, botón Ejecutar y el código de conexión en el registro](hoja-4.png)

Elige la función `mostrarCodigo`, toca **Ejecutar** y copia toda la línea que aparece abajo, con el `#` y lo que sigue.

> [!WARNING]
> **Ese código contiene una clave secreta.** Quien lo tenga puede leer y cambiar tus movimientos. No lo compartas ni lo publiques en una captura. Para anularlo, ejecuta `cambiarClave` y vuelve a conectar la app.

### 5. Pégalo en MiVaro

![Pantalla Hoja de Google con el código pegado, y la misma pantalla ya conectada](hoja-5.png)

Abre **Ajustes > Hoja de Google**, pega el código y toca **Conectar**. Cuando diga **Conectada**, ya quedó.

## Actualizar el script

![Implementar, Gestionar implementaciones, Editar, Nueva versión e Implementar](hoja-nueva-version.png)

1. En Apps Script, reemplaza todo por el [script actual](../../apps-script/Codigo.gs) y guarda.
2. Entra a **Implementar > Gestionar implementaciones** y edita la que ya tienes.
3. En "Versión" elige **Nueva versión** y toca **Implementar**.

Así tu código de conexión no cambia. Si en su lugar creas una implementación nueva, tendrás que conectar la app otra vez.

Con el script actual, renombrar una categoría en la app también la cambia en las listas de tu hoja. Si tus categorías tienen emojis, la app los respeta.
