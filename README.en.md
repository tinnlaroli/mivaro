<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/logo/horizontal-noche.svg">
  <img src="docs/logo/horizontal.svg" alt="MiVaro" width="340">
</picture>

### Your bank notifies you. MiVaro logs it, if you say so.

Personal finance for Android. No accounts, no server, no ads.

[Español](README.md) · **English**

<img src="docs/capturas/inicio.png" alt="Home: what's left, a balance chart and an expense to approve" width="24%">
<img src="docs/capturas/mes.png" alt="Month: income, spending and a mosaic by category" width="24%">
<img src="docs/capturas/anotar.png" alt="Logging a $45 food expense" width="24%">
<img src="docs/capturas/gastos-oscuro.png" alt="Spending by category in dark mode, with limits" width="24%">

</div>

> [!WARNING]
> **Version 0.2, in development.** It builds and passes its tests, but detection hasn't been tried with real bank notifications yet and there is no installer to download. Don't rely on it as your only record.

*Varo* is Mexican slang for money. The app is in Spanish and its rules target Mexican banks; translations and other countries are welcome.

## What it does today

- **Reads your bank's notifications on the device** and suggests the expense. Nothing is saved without your approval.
- **Only reads the apps you pick.** Other notifications are discarded without reading their text.
- **Flags doubts:** possible duplicates, withdrawals, transfers between your own accounts and charges in dollars.
- **Learns** when you correct a merchant.
- **Shows where money goes:** balance chart, spending mosaic, month comparison and category limits.
- **Search, undo, and light or dark mode.**
- **Works offline.** Import from Excel with the [template](plantilla/), or sync with your own Google Sheet. Both are optional.

It never asks for bank passwords, moves money or gives investment advice.

## Next

Testing with real banks, custom categories, accounts and cash, fingerprint lock, backups, a first installer, savings goals, multiple currencies, and stock and crypto tracking. See the [roadmap](docs/7-etapas.md) (in Spanish).

If this is useful to you, **a star** helps others find it.

## Contribute

Adding your bank is the best way to help, no coding required: [share what its notification looks like](https://github.com/tinnlaroli/mivaro/issues/new?template=agregar-banco.yml), using made-up data. Issues and pull requests in English are fine. See [CONTRIBUTING](CONTRIBUTING.md) and [SECURITY](SECURITY.md).

## Build

You need Flutter, Java 17+ and the Android SDK, with `ANDROID_HOME` set. On Windows, run `./compilar.ps1`. The APK ends up in `build/app/outputs/flutter-apk/`.

## License

[GPL-3.0](LICENSE)
