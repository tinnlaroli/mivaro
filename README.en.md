<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/logo/horizontal-noche.svg">
  <img src="docs/logo/horizontal.svg" alt="MiVaro" width="340">
</picture>

### Your bank notifies you. MiVaro logs it, if you say so.

Personal finance for Android. No accounts, no server, no ads.

[Español](README.md) · **English**

<img src="docs/capturas/recorrido.gif" alt="Tour: approving a bank notification, logging an expense and seeing where the month went" width="24%">
<img src="docs/capturas/tarjetas.png" alt="Cards: a wallet with debit, credit, savings and cash" width="24%">
<img src="docs/capturas/metas.png" alt="Savings goals: pockets that fill up as you set money aside" width="24%">
<img src="docs/capturas/mes-oscuro.png" alt="Month in dark mode: income, spending and a mosaic by category" width="24%">

</div>

> [!WARNING]
> **Version 0.4, in development.** It passes its tests, but detection with real bank notifications is still being tested. Don't rely on it as your only record.

*Varo* is Mexican slang for money. The app is in Spanish and its rules target Mexican banks; translations and other countries are welcome.

## What it does today

- **Reads your bank's notifications on the device** and suggests the expense. Nothing is saved without your approval.
- **Only reads the apps you pick.** Other notifications are discarded without reading their text.
- **Flags doubts:** possible duplicates, withdrawals, transfers between your own accounts and charges in dollars.
- **Learns** when you correct a merchant.
- **Shows where money goes:** balance chart, spending mosaic, month comparison and category limits.
- **A wallet for your money:** debit, credit, savings and cash as cards you swipe through, each with its own color and pattern.
- **Savings goals:** set money aside without moving it from your card, and see how much to save each month.
- **Recurring payments:** rent, utilities and subscriptions, with a reminder and how much is really free to spend.
- **Reconcile with your bank:** type the balance your bank shows and see the difference and the transactions that may explain it.
- **Follow stocks, indices and crypto, even if you haven't bought any:** search by name and see the price and up to a year of history. Log what you buy to see your gain or loss. Crypto prices come from CoinGecko with no setup; stocks and indices come from [DataBursatil](https://databursatil.com/) with your own free key. You can turn it off.
- **Your own categories:** create, rename or delete categories and groups without losing transactions.
- **Updates from inside the app,** only when you say so.
- **Swipe** a transaction to delete or edit it, or a bank alert to approve it.
- **Search, undo, and light or dark mode.**
- **Fingerprint lock and encrypted backups:** optional, with a password only you know. You can also export to CSV.
- **Works offline.** Import from Excel with the [template](plantilla/), or sync with your own Google Sheet. Both are optional.

It never asks for bank passwords, moves money or gives investment advice.

## Install

Download the `.apk` from the [latest release](https://github.com/tinnlaroli/mivaro/releases/latest) on Android 8 or later. If Android blocks notification access, open **App info > ⋮ > Allow restricted settings**.

## Next

Testing with real banks, sorting categories, multiple currencies, and dividends. See the [roadmap](docs/etapas.md) (in Spanish).

If this is useful to you, **a star** helps others find it.

## Contribute

Adding your bank is the best way to help, no coding required: [share what its notification looks like](https://github.com/tinnlaroli/mivaro/issues/new?template=agregar-banco.yml), using made-up data. Issues and pull requests in English are fine. See [CONTRIBUTING](CONTRIBUTING.md), [SECURITY](SECURITY.md) and the [technical docs](docs/tecnica/README.md) (in Spanish).

## Build

You need Flutter, Java 17+ and the Android SDK, with `ANDROID_HOME` set. On Windows, run `./compilar.ps1`. The APK ends up in `build/app/outputs/flutter-apk/`.

## License

[GPL-3.0](LICENSE)

---

Made by **tinnlaroli**. See my other projects at [tinnlaroli.dev](https://tinnlaroli.dev).
