<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/logo/horizontal-noche.svg">
  <img src="docs/logo/horizontal.svg" alt="MiVaro" width="340">
</picture>

### Tu banco te avisa. MiVaro lo anota, si tú dices que sí.

Finanzas personales para Android. Sin cuentas, sin servidor y sin anuncios.

[![Pruebas](https://github.com/tinnlaroli/mivaro/actions/workflows/pruebas.yml/badge.svg)](https://github.com/tinnlaroli/mivaro/actions/workflows/pruebas.yml)
[![Licencia: GPL-3.0](https://img.shields.io/badge/licencia-GPL--3.0-2D6B4A)](LICENSE)
![Android 8 o superior](https://img.shields.io/badge/Android-8%2B-2D6B4A)
[![Se aceptan aportes](https://img.shields.io/badge/aportes-bienvenidos-C8A030)](CONTRIBUTING.md)

**Español** · [English](README.en.md)

<img src="docs/capturas/inicio.png" alt="Inicio: quedan $4,320 y hay un gasto de $85 por aprobar" width="30%">
<img src="docs/capturas/anotar.png" alt="Anotar un gasto de $45 en comida" width="30%">
<img src="docs/capturas/inicio-oscuro.png" alt="Inicio en modo oscuro" width="30%">

<sub>Pantallas de la versión en desarrollo, con datos inventados.</sub>

</div>

> [!WARNING]
> **Versión 0.1, en desarrollo.** Compila y pasa sus pruebas, pero ya abre en un teléfono real, pero falta probar la detección con avisos de bancos y no hay instalador para descargar. No la uses como tu único registro.

## Por qué

Anotar cada gasto a mano cansa, y muchas apps que lo hacen solas piden la contraseña del banco o suben tus datos a su servidor. MiVaro usa algo que tu teléfono ya recibe: **la notificación del banco**. La lee ahí mismo, te propone el gasto y tú decides.

## Qué hace hoy

- **Anota rápido.** Monto, categoría y listo. También desde el panel rápido o dejando presionado el icono.
- **Detecta sin adueñarse.** Lee solo los avisos de las apps que elijas. Nada se registra sin tu aprobación.
- **Avisa si algo no cuadra.** Posibles repetidos, retiros, pases entre tus cuentas y cobros en dólares.
- **Aprende de ti.** Si corriges un comercio, la próxima vez lo propone bien.
- **Funciona sin internet.** Todo queda primero en tu teléfono.
- **Se copia a tu hoja de Google,** solo si quieres.

## Tus datos

| | |
|---|---|
| Servidor propio, cuentas, anuncios o analítica | No hay |
| Contraseñas del banco | Nunca las pide |
| Notificaciones de otras apps | Las descarta sin leer su texto |
| Texto de los avisos | No sale del teléfono y se borra 90 días después de que decides |
| Mover dinero o recomendar inversiones | No lo hace |

Los detalles y los límites conocidos están en [privacidad](PRIVACY.md) y [seguridad](SECURITY.md).

## Qué sigue

- [x] Base de datos con cuentas, metas, monedas e inversiones
- [x] Instalarla en un teléfono real
- [ ] Probar la detección con avisos reales de bancos
- [ ] Categorías propias, cuentas y efectivo, y deshacer
- [ ] Huella, búsqueda y respaldo
- [ ] Primer instalador para descargar
- [ ] Metas de ahorro, varias monedas y límites
- [ ] Seguimiento de bolsa y cripto

El plan completo está en [etapas](docs/7-etapas.md). Si te interesa, **deja una estrella** para seguir el proyecto y ayudar a que más gente lo encuentre.

## Ayuda con tu banco

Es lo que más sirve, y **no necesitas programar**: [comparte cómo avisa tu banco](https://github.com/tinnlaroli/mivaro/issues/new?template=agregar-banco.yml), con datos inventados. Si programas, sigue la [guía](CONTRIBUTING.md#agregar-un-banco).

## Compilar

Necesitas Flutter, Java 17 o superior y el SDK de Android, con `ANDROID_HOME` apuntando a él. En Windows:

```powershell
./compilar.ps1
```

Corre las pruebas y deja el instalador en `build/app/outputs/flutter-apk/app-release.apk`. Se firma con la llave de depuración de tu computadora: para actualizar sin desinstalar, compila siempre en la misma.

<details>
<summary><b>Instalarla y dar permisos</b></summary>

Al instalarla fuera de Play Store, Android puede bloquear el permiso de leer notificaciones: abre **Información de la app > ⋮ > Permitir configuración restringida**. En Samsung quizá haya que apagar un momento el Bloqueador automático; vuelve a encenderlo al terminar.

</details>

<details>
<summary><b>Conectar una hoja de Google (opcional)</b></summary>

Todavía no hay una plantilla. La hoja debe tener una pestaña por mes ("Enero 2027"), con movimientos desde la fila 7:

| A | B | C | D | E | F | G | H |
|---|---|---|---|---|---|---|---|
| Fecha | Concepto | Categoría | Entró | Salió | Queda | Notas | Grupo |

En `B4` va el saldo con el que empieza el mes y en `F4` con el que termina.

1. En la hoja abre **Extensiones > Apps Script** y pega [`apps-script/Codigo.gs`](apps-script/Codigo.gs).
2. **Implementar > Nueva implementación > Aplicación web**. En "Ejecutar como" elige tu cuenta y en "Quién tiene acceso", **Cualquier usuario**.
3. Ejecuta la función `mostrarCodigo` y pega el código en **Ajustes > Hoja de Google**.

**El código contiene una clave secreta:** quien lo tenga puede leer y cambiar tus movimientos. No lo compartas. Para anularlo, ejecuta `cambiarClave`. Prueba primero con una copia de tu hoja.

La app no usa emojis, pero si las categorías de tu hoja los tienen, los respeta. Si ya habías pegado el script, reemplázalo por el actual y vuelve a implementarlo.

</details>

<details>
<summary><b>Pruebas y estructura del código</b></summary>

`compilar.ps1` corre las de pantallas, las del detector y las de la base de datos. Aparte:

```powershell
node apps-script/prueba.js
```

```powershell
python docs/probar_esquema.py
```

- `lib/`: pantallas en Flutter. Colores y letras en `tema.dart`.
- `android/app/src/main/kotlin/`: reglas (`dominio/`), base local y hoja (`datos/`), y detección, notificaciones y sincronización (`sistema/`). Es nativo para funcionar con la app cerrada.
- `android/app/src/main/sqldelight/`: esquema de la base y sus consultas en SQL.
- `apps-script/`: script de la hoja y su prueba.
- `docs/`: [requerimientos, base de datos, arquitectura, UML y pantallas](docs/README.md).

</details>

## Licencia

[GPL-3.0](LICENSE): puedes usarla, cambiarla y compartirla; si distribuyes una versión cambiada, publica su código. Las letras Quicksand y Manrope usan la SIL Open Font License, y los iconos de [Phosphor](https://phosphoricons.com), la MIT. Sus textos están en [`assets/fuentes`](assets/fuentes/).
