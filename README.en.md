<div align="center">

<img src="docs/portada/portada-en.png" alt="MiVaro: your bank alerts you, MiVaro logs it, only if you say yes" width="100%">

### Personal finance for Android that nearly fills itself in.

Free and open source. No bank passwords, no sign-up, no ads.

[![Download](https://img.shields.io/badge/Download_for_Android-2D6B4A?style=for-the-badge&logo=android&logoColor=white)](https://github.com/tinnlaroli/mivaro/releases/latest)

[![Tests](https://github.com/tinnlaroli/mivaro/actions/workflows/pruebas.yml/badge.svg)](https://github.com/tinnlaroli/mivaro/actions/workflows/pruebas.yml)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-2D6B4A)](LICENSE)
![Android 8 or later](https://img.shields.io/badge/Android-8%2B-2D6B4A)

[Español](README.md) · **English**

</div>

*Varo* is Mexican slang for money. **The app is in Spanish, only handles pesos, and its rules target banks in Mexico.** Translations and other countries are welcome.

## How it works

| 1. You pay and your bank alerts you | 2. MiVaro asks you | 3. You see what's left |
|:---:|:---:|:---:|
| <img src="docs/portada/paso-1.png" alt="A bank notification for an 85 peso purchase" width="100%"> | <img src="docs/portada/paso-2.png" alt="MiVaro suggests the expense, with buttons to log, edit or ignore it" width="100%"> | <img src="docs/portada/paso-3.png" alt="Home screen: money left and money that is truly free" width="100%"> |
| The usual notification. You don't link your account. | It reads the amount and the store, and suggests a category. | Only what you approved counts. |

No bank alert, or paid in cash? Log it by hand in seconds.

> [!IMPORTANT]
> **Version 0.4, in development.** **It already detects and logs real purchases on one phone**, but it still needs testing with more banks and other models. Try it, tell us what breaks, and don't rely on it as your only record.

## Take a look

<div align="center">
<img src="docs/capturas/recorrido.gif" alt="Tour: approving a bank alert, logging an expense, swiping to delete and seeing where the month went" width="24%">
<img src="docs/capturas/tarjetas.png" alt="Wallet with debit, credit, savings and cash cards" width="24%">
<img src="docs/capturas/metas.png" alt="Savings goals: pockets that fill up as you set money aside" width="24%">
<img src="docs/capturas/mes-oscuro.png" alt="Month in dark mode: income, spending and a mosaic by category" width="24%">

<sub>Real screens with made-up data.</sub>
</div>

| | |
|---|---|
| **Truly free money** | What's left after savings and upcoming rent, utilities and subscriptions |
| **Cards** | Debit, credit, savings and cash, with help to reconcile them with your bank |
| **Savings goals** | Set money aside without moving it, and see how much is missing |
| **Where it went** | Charts by month and category, with optional limits |
| **Investments** | Crypto and stock prices with history. View only: it never buys or sells |
| **Your way** | Your own categories, dark mode, hidden amounts and large text |

It also has search, undo, fingerprint lock, password-protected backups, CSV export, Excel import and optional sync with your own Google Sheet. It works offline.

## Install

Download the `.apk` from the [latest release](https://github.com/tinnlaroli/mivaro/releases/latest) on **Android 8 or later**. Later versions install from inside the app.

**If Play Protect blocks it:** in some countries [Google automatically blocks](https://developers.google.com/android/play-protect/warning-dev-guidance) apps downloaded from a browser that can read notifications, because scams abuse the same permission. MiVaro needs it to detect purchases. If you are offered a scan, accept it. If it is blocked, we don't ask you to turn Play Protect off; if you know `adb`, you can [check the signature](SECURITY.md#comprobar-el-instalador) and use `adb install` from a computer. Please [tell us](https://github.com/tinnlaroli/mivaro/issues) what the message said, your model and country.

If Android blocks notification access, open **App info > ⋮ > Allow restricted settings**.

## Questions you'll probably have

**Why does it need to read my notifications?**<br>
That's where your purchases come from. Android grants access to all of them, so MiVaro first checks which app each one came from and **discards the rest unread**. The text never leaves your phone. You can skip the permission and log by hand. [Here is the code that does it](android/app/src/main/kotlin/io/github/tinnlaroli/mivaro/sistema/Escucha.kt).

**Where is my data?**<br>
On your phone. There is no MiVaro server and no sign-up. If you connect a Google Sheet, it is also copied to that sheet, which is yours. It contacts GitHub to look for updates, and price services only if you use them. See [privacy](PRIVACY.md) (in Spanish).

**How do I know the installer is safe?**<br>
GitHub builds it from this code, in public, and it is signed. You can [check the signature](SECURITY.md#comprobar-el-instalador), read the [security review](docs/tecnica/9-seguridad.md) (both in Spanish) or build it yourself.

**Was it made with AI?**<br>
Yes. MiVaro was built with Claude Opus 5.6, by Anthropic. The code is open and has automated tests so anyone can check it; if you find a mistake, [tell us](https://github.com/tinnlaroli/mivaro/issues).

**iPhone?**<br>
No. iOS doesn't let an app read another app's notifications.

## Contribute

Adding your bank is the best way to help, no coding required: [share what its alert looks like](https://github.com/tinnlaroli/mivaro/issues/new?template=agregar-banco.yml), using made-up data. Issues and pull requests in English are fine. See [CONTRIBUTING](CONTRIBUTING.md) and the [technical docs](docs/tecnica/README.md) (in Spanish). Report security problems [privately](SECURITY.md).

If you like the idea, **a star** helps others find it.

## What's next

**First**

- [ ] **Confirm detection with more banks.** It already works with real purchases on one phone; still to do: collect real notifications from each bank, without personal data, and add a test for each format.
- [ ] **Recognize the charge of a recurring payment.** When the electricity charge arrives, match it to the saved payment by store, date and amount. It comes with its description and only needs your approval; the payment is then marked as done and is not counted twice.
- [ ] **Keep what you can spend apart from savings and debts.** Choose which cards count toward the total, and show savings, what you own and what you owe separately.
- [ ] **Do the math while entering an amount.** Add, subtract, multiply and divide on the same entry keypad, with the result shown before saving. Useful to add up receipts, take out what someone else paid or split the bill.

**Then**

- [ ] **Understand your spending.** Work out on the phone which days, stores and categories you spend the most on, and say when something went up compared with previous months.
- [ ] **Savings ideas.** Find small repeated expenses and subscriptions you may no longer use, and suggest a goal based on those numbers.
- [ ] **Credit cards: dates and payment.** Store the closing and due dates, send a reminder, and separate the minimum, the amount that avoids interest and the whole debt.
- [ ] **Credit cards: installments.** Record the term of each purchase, how many payments are left and what they add up to in the coming months.
- [ ] **Credit cards: breakdown.** Group the purchases of each statement, mark what is paid and work out the available credit.

**Later**

- [ ] **Multiple currencies.** Keep a separate balance for each currency and store the exchange rate with its date.
- [ ] **Dividends.** Record what an investment pays and add it to its gains.

## Build

You need Flutter, Java 17+ and the Android SDK, with `ANDROID_HOME` set. On Windows, run `./compilar.ps1`. The APK ends up in `build/app/outputs/flutter-apk/`.

## License

[GPL-3.0](LICENSE)
