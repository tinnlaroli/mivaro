# Plantilla de la hoja

| Archivo | Para qué |
|---|---|
| [MiVaro-plantilla.xlsx](MiVaro-plantilla.xlsx) | Vacía, lista para usarse en 2027 |
| [MiVaro-ejemplo.xlsx](MiVaro-ejemplo.xlsx) | La misma con seis meses inventados, para ver cómo queda o probar la app |

Ábrela en Excel, o súbela a Google Drive y elige **Abrir con > Hojas de cálculo de Google**.

- **Cada mes tiene su pestaña.** Anota desde la fila 7: fecha, concepto, categoría y el monto en Entró o en Salió.
- **Resumen se calcula solo:** cuánto quedó cada mes, una gráfica y el gasto por categoría.
- **En Categorías** agregas las tuyas. Aparecen en las listas de todos los meses.
- **Lo que ya tenías** anótalo como primer movimiento, en Entró. Así el total coincide con el de la app.

## Llevarla a la app

- **Una vez:** Ajustes > Traer de Excel o Google Sheets. También puedes compartir el archivo .xlsx con MiVaro. Antes de guardar te muestra qué encontró, y no repite lo que ya tienes.
- **Siempre al día:** [conecta la hoja de Google](../docs/guias/hoja-de-calculo.md#conectar-una-hoja-de-google).

No cambies el nombre de las pestañas de cada mes ni el orden de las columnas: así las reconocen la app y el script.

Para otro año, cambia `ANIO` en [crear.py](crear.py) y ejecútalo.
