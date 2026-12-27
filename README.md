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

<img src="docs/capturas/recorrido.gif" alt="Recorrido: registrar un aviso, anotar un gasto, eliminar otro deslizándolo y ver en qué se fue el mes" width="24%">
<img src="docs/capturas/tarjetas.png" alt="Cartera: tus tarjetas con débito, crédito, ahorro y efectivo" width="24%">
<img src="docs/capturas/metas.png" alt="Metas de ahorro: bolsillos que se llenan con lo que apartas" width="24%">
<img src="docs/capturas/mes-oscuro.png" alt="Mes en modo oscuro: ingresos, egresos y un mosaico por categoría" width="24%">

<sub>Pantallas de la versión en desarrollo, con datos inventados.</sub>

</div>

> [!WARNING]
> **Versión 0.4, en desarrollo.** Pasa sus pruebas y ya se usa en un teléfono real con una hoja de Google, pero la detección con avisos de bancos sigue a prueba. No la uses como tu único registro.

## Instalar

1. Descarga el `.apk` de la [última versión](https://github.com/tinnlaroli/mivaro/releases/latest) en un teléfono con Android 8 o superior.
2. Ábrelo y permite instalar desde tu navegador.
3. Android puede bloquear el permiso de leer notificaciones: abre **Información de la app > ⋮ > Permitir configuración restringida**. En Samsung quizá haya que apagar un momento el Bloqueador automático; vuelve a encenderlo al terminar.

Las siguientes versiones llegan a la app y se instalan desde ahí, sin perder tus datos.

## Por qué

Anotar cada gasto a mano cansa, y muchas apps que lo hacen solas piden la contraseña del banco o suben tus datos a su servidor. MiVaro usa algo que tu teléfono ya recibe: **la notificación del banco**. La lee ahí mismo, te propone el gasto y tú decides.

## Qué hace hoy

- **Te dice a dónde se va.** Gráfica de tu saldo, mosaico de gastos, comparación por mes y límites por categoría.
- **Tu cartera en la app.** Débito, crédito, ahorro y efectivo como tarjetas que deslizas, con lo que hay en cada una. Elige su color y su diseño.
- **Ahorra para algo.** Crea una meta, aparta dinero sin moverlo de tu tarjeta y mira cómo se llena. Te dice cuánto apartar al mes para llegar a tiempo.
- **Sabe lo que viene.** Guarda la renta, la luz o tus suscripciones: te avisa un día antes y te dice cuánto te queda libre de verdad.
- **Cuadra con tu banco.** Escribe lo que dice tu banco y MiVaro te muestra la diferencia y los movimientos donde puede estar.
- **Sigue acciones, índices y cripto, aunque no hayas comprado.** Búscalos por nombre y mira su precio y su gráfica de hasta un año. Si compraste, anota cuánto y ve lo que ganas o pierdes. Si no inviertes, se apaga.
- **Categorías a tu manera.** Crea, renombra o elimina categorías y grupos, con 99 iconos para elegir. Tus movimientos no se pierden.
- **Anota rápido.** Monto, categoría y listo. También desde el panel rápido o dejando presionado el icono.
- **Detecta sin adueñarse.** Lee solo los avisos de las apps que elijas. Nada se registra sin tu aprobación. Si Android corta la lectura, te avisa.
- **Avisa si algo no cuadra.** Posibles repetidos, retiros, pases entre tus cuentas y cobros en dólares.
- **Aprende de ti.** Si corriges un comercio, la próxima vez lo propone bien.
- **Se maneja con el dedo.** Desliza un movimiento para eliminarlo o editarlo, y un aviso del banco para registrarlo.
- **Encuentra todo.** Busca por concepto, monto o categoría, y deshaz lo que elimines o ignores.
- **Se cierra con tu huella.** También con tu rostro o el PIN del teléfono, si lo activas.
- **Respaldo sin nube.** Guarda todo en un archivo con contraseña, o exporta tus movimientos para Excel.
- **Se adapta a ti.** Modo claro u oscuro, montos ocultos y letra grande.
- **Funciona sin internet.** Todo queda primero en tu teléfono.
- **Se actualiza desde la app.** Avisa cuando hay una versión nueva; tú decides cuándo instalarla.
- **Se lleva con tu hoja de cálculo.** Trae tus movimientos de Excel o conecta una hoja de Google, solo si quieres.

## Tus datos

| | |
|---|---|
| Servidor propio, cuentas, anuncios o analítica | No hay |
| Contraseñas del banco | Nunca las pide |
| Notificaciones de otras apps | Las descarta sin leer su texto |
| Texto de los avisos | No sale del teléfono y se borra 90 días después de que decides |
| Mover dinero, comprar, vender o recomendar inversiones | No lo hace |
| Precio de cripto | Viene de [CoinGecko](https://www.coingecko.com/), sin cuenta. Recibe lo que escribes en el buscador y qué cripto sigues, nunca cuánto tienes |
| Precio de acciones e índices | Opcional. Viene de [DataBursatil](https://databursatil.com/) con tu propia clave gratuita, que se queda en tu teléfono |

Los detalles y los límites conocidos están en [privacidad](PRIVACY.md) y [seguridad](SECURITY.md).

## Qué sigue

- [x] Base de datos con cuentas, metas, monedas e inversiones
- [x] Instalarla en un teléfono real
- [ ] Probar la detección con avisos reales de bancos
- [x] Gráficas, búsqueda, límites, deshacer y modo oscuro
- [x] Plantilla e importación desde Excel
- [x] Tarjetas, ahorro y efectivo
- [x] Instalador firmado y actualizaciones desde la app
- [x] Categorías y grupos propios
- [x] Respaldo de tarjetas, límites y categorías en tu hoja
- [x] Cuadrar el saldo de una tarjeta con el del banco
- [ ] Ordenar las categorías a tu gusto
- [x] Metas de ahorro
- [x] Pagos fijos con recordatorio
- [x] Huella y respaldo cifrado en un archivo
- [x] Primeros pasos para quien la instala
- [ ] Varias monedas
- [x] Seguimiento de cripto, acciones y fondos
- [x] Buscador, lista de seguimiento e historial de precios
- [x] Probar los precios de acciones con una clave real
- [ ] Dividendos

El plan completo está en [etapas](docs/etapas.md). Si te interesa, **deja una estrella** para seguir el proyecto y ayudar a que más gente lo encuentre.

## Ayuda con tu banco

Es lo que más sirve, y **no necesitas programar**: [comparte cómo avisa tu banco](https://github.com/tinnlaroli/mivaro/issues/new?template=agregar-banco.yml), con datos inventados. Si programas, sigue la [guía](CONTRIBUTING.md#agregar-un-banco).

## Precios de acciones

Las cripto funcionan sin configurar nada. Para acciones mexicanas y de otros países, fondos e índices:

1. Crea una cuenta gratuita en [databursatil.com](https://databursatil.com/). Pide ser mayor de edad y es una por persona.
2. Inicia sesión y copia tu token, de 30 letras y números, desde el Dashboard.
3. En MiVaro abre **Ajustes > Precios de acciones**, pégalo y toca **Conectar**.

No compartas tu token. DataBursatil da 200,000 créditos gratis al mes; MiVaro pide solo lo que falta, no pregunta con la bolsa cerrada y en esa pantalla ves cuántos te quedan. Es un proyecto ajeno a MiVaro y puede cambiar; si deja de responder, se conserva el último precio. Los precios son informativos y pueden llegar con retraso.

## Tu hoja de cálculo

¿Ya llevas tus cuentas en Excel o Google Sheets? Descarga la [plantilla](plantilla/), pasa tus movimientos y elige **Ajustes > Traer de Excel o Google Sheets**. La app muestra lo que encontró antes de guardarlo y no repite lo que ya tienes.

### Conectar una hoja de Google

Opcional: lo que anotes en la app se copia a tu hoja, y lo que edites allá llega a la app. También se copian tus tarjetas, saldos, metas, pagos fijos, límites, categorías e inversiones, en una pestaña oculta llamada App: si cambias de teléfono, conecta la hoja y regresan.

1. Sube la [plantilla](plantilla/) a Google Drive y ábrela con Google Sheets.
2. Abre **Extensiones > Apps Script** y pega [`apps-script/Codigo.gs`](apps-script/Codigo.gs).
3. **Implementar > Nueva implementación > Aplicación web**. En "Ejecutar como" elige tu cuenta y en "Quién tiene acceso", **Cualquier usuario**.
4. Ejecuta la función `mostrarCodigo` y pega el código en **Ajustes > Hoja de Google**.

**El código contiene una clave secreta:** quien lo tenga puede leer y cambiar tus movimientos. No lo compartas. Para anularlo, ejecuta `cambiarClave`. Prueba primero con una copia de tu hoja.

Si las categorías de tu hoja tienen emojis, la app los respeta. Si ya habías pegado el script, reemplázalo por el actual y en **Implementar > Gestionar implementaciones** edita la que tienes y elige **Nueva versión**: así tu código de conexión no cambia. Con el script actual, renombrar una categoría en la app también la cambia en las listas de tu hoja.

## Compilar

Necesitas Flutter, Java 17 o superior y el SDK de Android, con `ANDROID_HOME` apuntando a él. En Windows:

```powershell
./compilar.ps1
```

Corre las pruebas y deja el instalador en `build/app/outputs/flutter-apk/app-release.apk`. Se firma con la llave de depuración de tu computadora, así que no se instala encima de la versión descargada. Para publicar una versión, sigue [esta guía](docs/publicar.md).

<details>
<summary><b>Pruebas y estructura del código</b></summary>

`compilar.ps1` corre las de pantallas, las del detector y las de la base de datos. Aparte:

```powershell
node apps-script/prueba.js
```

```powershell
python docs/probar_esquema.py
```

```powershell
python docs/tecnica/generar.py --revisar
```

- `lib/`: pantallas en Flutter. Colores y letras en `tema.dart`.
- `android/app/src/main/kotlin/`: reglas (`dominio/`), base local y hoja (`datos/`), y detección, notificaciones y sincronización (`sistema/`). Es nativo para funcionar con la app cerrada.
- `android/app/src/main/sqldelight/`: esquema de la base y sus consultas en SQL.
- `apps-script/`: script de la hoja y su prueba.
- `plantilla/`: hoja vacía, ejemplo y el programa que las crea.
- `docs/tecnica/`: [documentación técnica](docs/tecnica/README.md): requerimientos, casos de uso, arquitectura, base de datos, diagramas, interfaces y pruebas.
- `docs/`: [estado actual, etapas, pantallas y decisiones](docs/README.md).

</details>

## Licencia

[GPL-3.0](LICENSE): puedes usarla, cambiarla y compartirla; si distribuyes una versión cambiada, publica su código. Las letras Quicksand y Manrope usan la SIL Open Font License, y los iconos de [Phosphor](https://phosphoricons.com), la MIT. Sus textos están en [`assets/fuentes`](assets/fuentes/).

---

Hecha por **tinnlaroli**. Conoce mis otros proyectos en [tinnlaroli.dev](https://tinnlaroli.dev).
