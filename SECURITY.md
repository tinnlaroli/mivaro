# Seguridad

Si encuentras una falla que exponga datos o permita cambiarlos, **no abras un issue público**. Usa **Security > Report a vulnerability** en este repositorio.

Incluye qué pasa, cómo repetirlo y en qué versión. No mandes datos reales.

## Límites conocidos

- La clave de la hoja de Google y la de DataBursatil se guardan en el espacio privado de la app, sin cifrado adicional.
- Pedir huella al abrir evita miradas; no cifra la base. De eso se encarga el teléfono. Si quitas el PIN del teléfono, la app abre sin pedir nada.
- Los botones de las notificaciones funcionan sin pasar por la huella de la app.
- Un respaldo resiste lo que resista su contraseña: usa una larga. El archivo para Excel no va cifrado.
- Quien tenga el código de conexión puede leer y cambiar la hoja. Se anula con `cambiarClave`.
