<div align="center">

<img src="docs/portada/portada.png" alt="MiVaro: tu banco te avisa, MiVaro lo anota, solo si tú dices que sí" width="100%">

### Finanzas personales para Android que se llenan casi solas.

Gratis y de código abierto. Sin contraseñas del banco, sin registro, sin anuncios.

[![Descargar](https://img.shields.io/badge/Descargar_para_Android-2D6B4A?style=for-the-badge&logo=android&logoColor=white)](https://github.com/tinnlaroli/mivaro/releases/latest)

[![Pruebas](https://github.com/tinnlaroli/mivaro/actions/workflows/pruebas.yml/badge.svg)](https://github.com/tinnlaroli/mivaro/actions/workflows/pruebas.yml)
[![Versión](https://img.shields.io/github/v/release/tinnlaroli/mivaro?label=versi%C3%B3n&color=2D6B4A)](https://github.com/tinnlaroli/mivaro/releases/latest)
[![Licencia: GPL-3.0](https://img.shields.io/badge/licencia-GPL--3.0-2D6B4A)](LICENSE)
![Android 8 o superior](https://img.shields.io/badge/Android-8%2B-2D6B4A)

**Español** · [English](README.en.md)

</div>

## Cómo funciona

| 1. Pagas y tu banco te avisa | 2. MiVaro te pregunta | 3. Ves lo que te queda |
|:---:|:---:|:---:|
| <img src="docs/portada/paso-1.png" alt="Notificación de un banco: compraste con tu tarjeta 85 pesos en Didi" width="100%"> | <img src="docs/portada/paso-2.png" alt="MiVaro propone el gasto con tres botones: Registrar, Editar e Ignorar" width="100%"> | <img src="docs/portada/paso-3.png" alt="Inicio: cuánto te queda y cuánto está libre de verdad" width="100%"> |
| Con la notificación de siempre. No conectas tu cuenta. | Lee el monto y el comercio, y propone la categoría. | Solo cuenta lo que tú aprobaste. |

¿Tu banco no avisa o pagaste en efectivo? Lo anotas a mano en segundos.

> [!IMPORTANT]
> **Versión 0.4, en desarrollo.** **Ya detecta y registra compras reales en un teléfono**, pero falta comprobarla con más bancos y otros modelos. Pruébala, dinos qué falla y no la uses como tu único registro.

## Mírala

<div align="center">
<img src="docs/capturas/recorrido.gif" alt="Recorrido: registrar un aviso, anotar un gasto, eliminar otro deslizándolo y ver en qué se fue el mes" width="24%">
<img src="docs/capturas/tarjetas.png" alt="Cartera: tarjetas de débito, crédito, ahorro y efectivo" width="24%">
<img src="docs/capturas/metas.png" alt="Metas de ahorro: bolsillos que se llenan con lo que apartas" width="24%">
<img src="docs/capturas/mes-oscuro.png" alt="Mes en modo oscuro: ingresos, egresos y un mosaico por categoría" width="24%">

<sub>Pantallas reales con datos inventados.</sub>
</div>

| | |
|---|---|
| **Libres de verdad** | Lo que te queda sin contar lo apartado ni la renta, la luz o las suscripciones que vienen |
| **Tarjetas** | Débito, crédito, ahorro y efectivo, y una ayuda para cuadrarlas con tu banco |
| **Metas de ahorro** | Aparta dinero sin moverlo y mira cuánto falta |
| **En qué se fue** | Gráficas por mes y categoría, con límites si los quieres |
| **Inversiones** | Precio e historial de cripto y acciones. Solo para mirar: no compra ni vende |
| **A tu manera** | Categorías propias, modo oscuro, montos ocultos y letra grande |

<details>
<summary><b>Todo lo que hace</b></summary>

- Avisa si algo no cuadra: posibles repetidos, retiros, pases entre tus cuentas y cobros en dólares.
- Aprende: si corriges un comercio, la próxima vez lo propone bien.
- Te recuerda tus pagos fijos un día antes y el mismo día.
- Busca por concepto, monto o categoría, y deshace lo que elimines o ignores.
- Se maneja con el dedo: desliza para registrar, editar o eliminar.
- Se cierra con tu huella, tu rostro o el PIN del teléfono, si lo activas.
- Guarda un respaldo con contraseña o exporta tus movimientos para Excel.
- Trae tus cuentas de Excel o se conecta con tu hoja de Google, solo si quieres.
- Funciona sin internet y avisa cuando hay una versión nueva.

</details>

## Instálala

1. Descarga el `.apk` de la [última versión](https://github.com/tinnlaroli/mivaro/releases/latest) en un teléfono con **Android 8 o superior**.
2. Ábrelo y permite instalar desde tu navegador.
3. La app te lleva de la mano en los primeros pasos.

Las siguientes versiones se instalan desde la app, sin perder tus datos.

<details>
<summary><b>Play Protect bloqueó la instalación</b></summary>

Le pasa a algunas personas. En ciertos países, [Google bloquea en automático](https://developers.google.com/android/play-protect/warning-dev-guidance?hl=es-419) las apps descargadas del navegador que pueden leer notificaciones, porque los fraudes usan ese mismo permiso. MiVaro lo necesita para detectar tus compras; [aquí explicamos qué lee y qué no](#preguntas-que-te-vas-a-hacer).

- **Si te ofrece analizar la app,** acepta y sigue con la instalación.
- **Si la bloquea,** no te pedimos apagar Play Protect: te cuida de apps peligrosas. Si sabes usar `adb`, puedes instalarla desde una computadora con `adb install`, después de [comprobar la firma](SECURITY.md#comprobar-el-instalador).

Cuéntanos en un [reporte](https://github.com/tinnlaroli/mivaro/issues) qué decía el mensaje, tu modelo y tu país.

</details>

<details>
<summary><b>Android no me deja activar la detección</b></summary>

Android protege ese permiso en las apps que no vienen de Play Store. Abre **Información de la app > ⋮ > Permitir configuración restringida**. En Samsung quizá haya que apagar un momento el Bloqueador automático; vuelve a encenderlo al terminar.

</details>

## Preguntas que te vas a hacer

**¿Por qué pide leer mis notificaciones?**<br>
Porque de ahí saca tus compras. Android da acceso a todas, así que MiVaro revisa primero de qué app viene cada una y **descarta sin leer** las que no elegiste. El texto no sale de tu teléfono. Puedes no dar el permiso y usarla a mano. [Este es el código que lo hace](android/app/src/main/kotlin/io/github/tinnlaroli/mivaro/sistema/Escucha.kt).

**¿Pide la contraseña de mi banco?**<br>
Nunca. Tampoco puede mover tu dinero.

**¿Dónde quedan mis datos?**<br>
En tu teléfono. No hay servidor de MiVaro ni registro. Si conectas una hoja de Google, se copian también a esa hoja, que es tuya.

**¿Cómo sé que el instalador es seguro?**<br>
GitHub lo compila a partir de este código, a la vista de todos, y va firmado. Puedes [comprobar la firma](SECURITY.md#comprobar-el-instalador), leer la [revisión de seguridad](docs/tecnica/9-seguridad.md) o [compilarla tú](#compilarla-tú).

**¿Funciona con mi banco?**<br>
Ya funciona con compras reales y entiende frases comunes de los bancos en México, como "Compraste", "Pagaste" o "Recibiste". Como cada banco avisa distinto, todavía no hay una lista de cuáles están confirmados: [ayúdanos a hacerla](#ayuda-con-tu-banco).

**¿Se hizo con IA?**<br>
Sí. MiVaro se armó con Claude Opus 5.6, de Anthropic. El código está abierto y tiene pruebas automáticas para que cualquiera pueda revisarlo; si ves un error, [cuéntanos](https://github.com/tinnlaroli/mivaro/issues).

**¿Y en iPhone?**<br>
No. iOS no permite que una app lea las notificaciones de otra.

## Tus datos

| Se conecta con | Cuándo | Qué recibe |
|---|---|---|
| Servidor de MiVaro | No existe | Nada |
| GitHub | Una vez al día, para buscar versiones. Se puede apagar | Nada tuyo, salvo tu dirección de internet |
| Tu hoja de Google | Solo si la conectas | Tus movimientos, tarjetas, metas y ajustes. Nunca el texto de los avisos |
| [CoinGecko](https://www.coingecko.com/) | Solo si buscas o sigues una cripto | Cuál, nunca cuánto tienes |
| [DataBursatil](https://databursatil.com/) | Solo si pones tu clave gratuita | Tu clave y qué acción, nunca cuánto tienes |

Todo el detalle está en [privacidad](PRIVACY.md), y los límites conocidos, en [seguridad](SECURITY.md).

## Ayuda con tu banco

Es lo que más sirve y **no necesitas programar**: [cuéntanos cómo avisa tu banco](https://github.com/tinnlaroli/mivaro/issues/new?template=agregar-banco.yml), con datos inventados. Si programas, sigue la [guía](CONTRIBUTING.md#agregar-un-banco).

¿Encontraste una falla de seguridad? Repórtala [en privado](SECURITY.md).

Si te gusta la idea, **una estrella** ayuda a que más gente la encuentre.

## Qué sigue

**Primero**

- [ ] **Confirmar la detección con más bancos.** Ya funciona con compras reales en un teléfono; falta juntar avisos reales, sin datos personales, de cada banco y agregar una prueba por cada formato.
- [ ] **Reconocer el cobro de un pago fijo.** Si llega el cargo de la luz, relacionarlo con el pago guardado por comercio, fecha y monto. Llega con su concepto y solo falta aprobarlo; al hacerlo, el pago queda hecho y no se cuenta dos veces.
- [ ] **Separar lo que puedes gastar de tu ahorro y tus deudas.** Elegir qué tarjetas cuentan en el total, y mostrar aparte el ahorro, lo que tienes y lo que debes.
- [ ] **Hacer cuentas al poner el monto.** Sumar, restar, multiplicar y dividir en el mismo teclado de Anotar, viendo el resultado antes de guardar. Sirve para juntar varios tickets, quitar lo que pagó alguien más o dividir la cuenta.

**Después**

- [ ] **Entender tus gastos.** Calcular en el teléfono en qué días, comercios y categorías gastas más, y avisar si algo subió frente a tus meses anteriores.
- [ ] **Ideas de ahorro.** Encontrar gastos chicos que se repiten y suscripciones que quizá ya no usas, y proponer una meta con esos números.
- [ ] **Tarjetas de crédito: fechas y pago.** Guardar el corte y la fecha límite, recordarla, y separar el mínimo, lo necesario para no generar intereses y la deuda total.
- [ ] **Tarjetas de crédito: compras a meses.** Registrar el plazo de cada compra, cuántas mensualidades faltan y cuánto suman en los próximos meses.
- [ ] **Tarjetas de crédito: desglose.** Agrupar las compras de cada periodo, marcar lo pagado y calcular el crédito disponible.

**Más adelante**

- [ ] **Varias monedas.** Llevar el saldo de cada moneda por separado y guardar el tipo de cambio con su fecha.
- [ ] **Dividendos.** Anotar lo que paga una inversión y sumarlo a su ganancia.

Lo que ya está hecho y el plan completo, en [estado actual](docs/estado-actual.md) y [etapas](docs/etapas.md).

## Guías

<a name="conectar-una-hoja-de-google"></a>

- [Traer tus cuentas de Excel o conectar una hoja de Google](docs/guias/hoja-de-calculo.md)
- [Ver precios de acciones e índices](docs/guias/precios-de-acciones.md)
- [Documentación técnica](docs/tecnica/README.md): requerimientos, arquitectura, base de datos, diagramas y pruebas

## Compilarla tú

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
