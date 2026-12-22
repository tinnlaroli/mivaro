# Seguridad

Si encuentras una falla que exponga datos o permita cambiarlos, **no abras un issue público**. Usa **Security > Report a vulnerability** en este repositorio.

Incluye qué pasa, cómo repetirlo y en qué versión. No mandes datos reales.

## Límites conocidos de la versión 0.1

- La clave de la hoja de Google se guarda en el espacio privado de la app, sin cifrado adicional.
- No hay bloqueo con huella.
- Quien tenga el código de conexión puede leer y cambiar la hoja. Se anula con `cambiarClave`.
