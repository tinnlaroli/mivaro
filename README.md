# MiVaro

**Finanzas personales de código abierto.** App nativa para Android que anota gastos en segundos y detecta los movimientos que avisa tu banco. Funciona sin internet, sin crear cuentas y sin servidor propio.

> **Versión 0.1, en desarrollo.** Compila y pasa sus pruebas, pero todavía no se ha probado en un teléfono real. No la uses como tu único registro.

![Diseño propuesto para la versión 0.2](docs/mockups/pantallas.png)

*Diseño de la siguiente versión, con datos inventados. La 0.1 ya usa estos colores y letras, con menos pantallas.*

## Qué hace hoy

- **Anotar rápido:** monto, categoría y listo. Se abre desde la app, el panel rápido o dejando presionado el icono.
- **Detectar:** lee los avisos de las apps de dinero que elijas y pregunta antes de registrar. Nada se anota sin tu aprobación.
- **Avisar de dudas:** posibles repetidos, retiros, pases entre cuentas y cobros en dólares.
- **Aprender:** si corriges el concepto o la categoría de un comercio, la próxima vez los propone.
- **Copiar a tu hoja de Google**, si quieres. Todo queda primero en el teléfono.

## Qué sigue

Categorías propias, cuentas y tarjetas, varias monedas, metas de ahorro, y seguimiento de bolsa, cripto y NFT. Está diseñado en [docs](docs/README.md) y ordenado por [etapas](docs/7-etapas.md).

MiVaro no mueve dinero, no pide contraseñas del banco y no da consejos de inversión.

## Compilar

Necesitas Flutter, Java 17 o superior y el SDK de Android, con `ANDROID_HOME` apuntando a él.

```powershell
./compilar.ps1
```

El instalador queda en `build/app/outputs/flutter-apk/app-release.apk`. Se firma con la llave de depuración de tu computadora: para actualizar sin desinstalar, compila siempre en la misma.

Al instalarla fuera de Play Store, Android puede bloquear el permiso de leer notificaciones: abre **Información de la app > ⋮ > Permitir configuración restringida**. En Samsung quizá haya que apagar un momento el Bloqueador automático.

## Conectar una hoja de Google (opcional)

Todavía no hay una plantilla. La hoja debe tener una pestaña por mes ("Enero 2027"), con movimientos desde la fila 7:

| A | B | C | D | E | F | G | H |
|---|---|---|---|---|---|---|---|
| Fecha | Concepto | Categoría | Entró | Salió | Queda | Notas | Grupo |

En `B4` va el saldo con el que empieza el mes y en `F4` con el que termina.

1. En la hoja abre **Extensiones > Apps Script** y pega [`apps-script/Codigo.gs`](apps-script/Codigo.gs).
2. **Implementar > Nueva implementación > Aplicación web**. En "Ejecutar como" elige tu cuenta y en "Quién tiene acceso", **Cualquier usuario**.
3. Ejecuta la función `mostrarCodigo` y pega el código en **Ajustes > Hoja de Google**.

**El código contiene una clave secreta:** quien lo tenga puede leer y cambiar tus movimientos. No lo compartas. Para anularlo, ejecuta `cambiarClave`. Prueba primero con una copia de tu hoja.

## Pruebas

`compilar.ps1` corre las de pantallas y las del detector. Aparte:

```powershell
node apps-script/prueba.js
```

```powershell
python docs/probar_esquema.py
```

## Estructura

- `lib/`: pantallas en Flutter. Colores y letras en `tema.dart`.
- `android/app/src/main/kotlin/`: detección, base local, notificaciones y sincronización. Es nativo para funcionar con la app cerrada.
- `apps-script/`: script de la hoja y su prueba.
- `docs/`: requerimientos, base de datos, arquitectura, UML y pantallas.

## Participar

Lo que más ayuda es [agregar tu banco](CONTRIBUTING.md#agregar-un-banco). Lee también [privacidad](PRIVACY.md) y [seguridad](SECURITY.md).

## Licencia

[GPL-3.0](LICENSE). Las letras Quicksand y Manrope usan la [SIL Open Font License](assets/fuentes/).
