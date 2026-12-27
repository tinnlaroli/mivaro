# Tu hoja de cálculo

¿Ya llevas tus cuentas en Excel o Google Sheets? Descarga la [plantilla](../../plantilla/README.md), pasa tus movimientos y elige **Ajustes > Traer de Excel o Google Sheets**. La app muestra lo que encontró antes de guardarlo y no repite lo que ya tienes.

## Conectar una hoja de Google

Opcional: lo que anotes en la app se copia a tu hoja, y lo que edites allá llega a la app. También se copian tus tarjetas, saldos, metas, pagos fijos, límites, categorías e inversiones, en una pestaña oculta llamada App: si cambias de teléfono, conecta la hoja y regresan.

1. Sube la [plantilla](../../plantilla/README.md) a Google Drive y ábrela con Google Sheets.
2. Abre **Extensiones > Apps Script** y pega [`apps-script/Codigo.gs`](../../apps-script/Codigo.gs).
3. **Implementar > Nueva implementación > Aplicación web**. En "Ejecutar como" elige tu cuenta y en "Quién tiene acceso", **Cualquier usuario**.
4. Ejecuta la función `mostrarCodigo` y pega el código en **Ajustes > Hoja de Google**.

**El código contiene una clave secreta:** quien lo tenga puede leer y cambiar tus movimientos. No lo compartas. Para anularlo, ejecuta `cambiarClave`. Prueba primero con una copia de tu hoja.

Si las categorías de tu hoja tienen emojis, la app los respeta. Si ya habías pegado el script, reemplázalo por el actual y en **Implementar > Gestionar implementaciones** edita la que tienes y elige **Nueva versión**: así tu código de conexión no cambia. Con el script actual, renombrar una categoría en la app también la cambia en las listas de tu hoja.
