# Publicar una versión

El instalador lo compila y firma GitHub, en [`publicar.yml`](../.github/workflows/publicar.yml). La app lo encuentra sola.

## Una sola vez: la llave

Android solo instala una actualización si viene firmada con la misma llave que la versión anterior.

En GitHub, en **Settings > Environments**, crea el entorno `publicar`: ponte en **Required reviewers** y, en **Deployment branches and tags**, deja solo las etiquetas `v*`. Después:

```powershell
./tool/crear-llave.ps1
```

Crea la llave en `mivaro-llave`, dentro de tu carpeta de usuario, y la guarda en ese entorno como los secretos `LLAVE_BASE64` y `LLAVE_CLAVE`. Ningún flujo los puede leer hasta que apruebes. **Guarda una copia de esa carpeta en un lugar seguro.** Si se pierde, habría que desinstalar la app para actualizarla, y con eso se borran los datos.

## Cada versión

1. Sube los dos números de `version` en `pubspec.yaml`: `0.4.0+4`. El que va después del `+` siempre debe crecer.
2. Escribe `docs/versiones/0.4.0.md`. Es lo que la gente lee en la app antes de actualizar.
3. Con las pruebas de `main` en verde, sube la etiqueta:

```powershell
git tag v0.4.0
```

```powershell
git push origin v0.4.0
```

4. GitHub te avisa que hay una publicación en espera. Ábrela en **Actions > Publicar > Review deployments**, revisa que la versión sea la tuya y apruébala. **Si no la pediste, recházala** y cambia tu contraseña.

Si la etiqueta no coincide con `pubspec.yaml`, faltan las notas, falla una prueba o la firma no es la propia, no se publica nada.

## Cómo se actualiza la app

- Pregunta a GitHub por la última versión, a lo mucho una vez al día. Se apaga en **Ajustes > Actualizaciones**.
- Solo acepta un instalador de este repo y compara su huella SHA-256 con la que da GitHub.
- Android revisa la firma y siempre pide confirmar. La primera vez también pide permitir que MiVaro instale apps.
- Las versiones marcadas como preliminares no se ofrecen.
