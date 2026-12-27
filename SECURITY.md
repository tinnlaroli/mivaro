# Seguridad

Si encuentras una falla que exponga datos o permita cambiarlos, **no abras un issue público**. Usa **Security > Report a vulnerability** en este repositorio.

Incluye qué pasa, cómo repetirlo y en qué versión. No mandes datos reales.

Qué se ha revisado y corregido: [revisión de seguridad](docs/tecnica/9-seguridad.md).

## Comprobar el instalador

GitHub compila cada instalador con [este flujo](.github/workflows/publicar.yml). Todos llevan la misma firma:

```text
SHA-256 821d040ee39c2ef2ec7ffe32f5dea11e01597b965a271e3622643d82f8e6b49b
```

Para verla en el que descargaste, usa `apksigner`, que viene con las herramientas de Android:

```powershell
apksigner verify --print-certs mivaro-0.4.1.apk
```

Si no coincide, no lo instales y avísanos. Android tampoco deja actualizar la app con un instalador que tenga otra firma.

## Límites conocidos

- La clave de la hoja de Google y la de DataBursatil se cifran con una llave de Android Keystore. La base de datos no lleva cifrado propio: la protegen el espacio privado de la app y el teléfono.
- Pedir huella al abrir evita miradas; no cifra la base. De eso se encarga el teléfono. Si quitas el PIN del teléfono, la app abre sin pedir nada.
- Los botones de las notificaciones piden desbloquear el teléfono, no la huella de la app.
- Un respaldo resiste lo que resista su contraseña: usa una larga. El archivo para Excel no va cifrado.
- Quien tenga el código de conexión puede leer y cambiar la hoja. Se anula con `cambiarClave`.
