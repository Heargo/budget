# Budget

A personal budget app for Android. Track your spending, income and transfers by category, across several accounts. See where the month is heading, and keep the app in step with your bank.

> [!WARNING]
> **Personal use only.** Budget is a personal project, written by its author to follow his own accounts. It is not a service offered to anyone. If you build or run it, you do so on your own, for your own accounts, and at your own risk.
>
> The app is provided **as is, without any warranty**. Balances, forecasts and statistics are indicative only: your bank statements are the only reference. The author accepts **no responsibility** for:
> - any misuse of the app or of its source code;
> - any financial decision made from what it shows;
> - lost or wrong data;
> - any outage of your bank or of Enable Banking.
>
> This app is not financial advice. It is not affiliated with Enable Banking or with any bank.
>
> See the [terms of use](https://heargo.github.io/budget/terms/) and the [privacy policy](https://heargo.github.io/budget/privacy/).

## What it does

- **Spending, income and transfers**: each with a category, an account, a date and an optional label. Label suggestions are based on the category, amount and date.
- **Several accounts**: current, joint and savings accounts, each with its balance and an optional monthly budget.
- **Joint account on two phones**: pair two phones with a QR code, and the joint account stays up to date on both. They talk to each other over the same Wi-Fi, without a server, when the app is open on both. Your other accounts never leave your phone.
- **Home screen**: what is left on your accounts, this month's spending by category against your budget, and what is coming up.
- **Scheduled payments**: rent, salary, subscriptions and transfers, repeated on any rhythm. You can pause one, or move its next due date (just that one, or the whole series).
- **Forecasts**:
  - this month's spending, from your habits and your scheduled payments;
  - your account balance over the next 30 days.

  Forecasts take seasonality and yearly expenses into account.
- **Statistics**: evolution over the month, categories, seasons, trends and savings.
- **Bank sync**: at launch, through [Enable Banking](https://enablebanking.com). The app reads your accounts, balances and transactions, then links them to what you entered. It flags what is pending, missing or out of step with the bank.
- **Backup and import**: a readable JSON backup (manual or automatic, to a folder on the phone) and a spreadsheet import from another app.

The interface is in French, with an English translation.

## Your data

Your data is stored on your phone. There is no server, no account, no analytics and no ads.

Network traffic happens in two cases only:

- if you connect a bank, to the Enable Banking API. That access is **read-only**: the app cannot make any payment;
- if you share a joint account, to the other phone, directly over your local network and encrypted. Only that account is sent.

The key that signs these calls is protected by the phone's Android Keystore. It needs your fingerprint or your device code. Details are in the [privacy policy](https://heargo.github.io/budget/privacy/).

## Connecting your bank

The bank connection is optional: the app works with manual entry alone.

To connect a bank, you register your own Enable Banking application. It is free for your own accounts. Then you link your accounts to it. The app walks you through this: **Settings › Bank connection › "Comment connecter ma banque ?"**. It takes about ten minutes, once.

The consent you give your bank lasts up to 180 days, depending on the bank. The app reminds you to renew it.

## Requirements

- Android 11 (API 30) or later.
- A fingerprint or device lock code, if you connect a bank.

There is no store release. Test builds signed with the debug key are published as [GitHub pre-releases](https://github.com/Heargo/budget/releases). Otherwise, build the APK yourself (see below) and install it on your own phone.

## Running the project

The project is a Flutter app. Tasks run through [`just`](https://github.com/casey/just).

### Prerequisites

- Flutter (Dart SDK 3.14 or later), in your `PATH` or in `~/.local/share/flutter/bin`.
- `just`.
- On Linux, `libsecret-1-dev` (needed by `flutter_secure_storage`).
- For the Android build: the Android SDK, for example through Android Studio. Then accept the licenses with `flutter doctor --android-licenses`.

### Common tasks

```bash
just setup    # flutter pub get, then generate Drift and l10n code
just run      # run the app on Linux desktop with demo data
just test     # unit and widget tests
just e2e      # end-to-end tests (Linux desktop, headless under Xvfb)
just lint     # dart format check and flutter analyze
just apk      # release APK: build/app/outputs/flutter-apk/budget-release-<YYYYMMDD>.apk
just aab      # signed app bundle: build/app/outputs/bundle/release/budget-release-<version>-<build>.aab
```

The build number (`versionCode`) of `just apk` and `just aab` is the number of git commits (`scripts/build-number.sh`). A shallow clone is refused: fetch the full history first.

The release app is `fr.heargo.budget`. A debug build is `fr.heargo.budget.debug` ("Budget debug") and installs next to it. A debug build does not receive the return from the bank.

### Signing

`just aab` needs a release key and fails without one. `just apk` uses the same key, and falls back to the debug key with a warning when none is configured.

Create the upload key once, **outside the repository**. `keytool` ships with the JDK (for example `/opt/android-studio/jbr/bin/keytool`) and asks for the password itself: never pass it on the command line.

```bash
mkdir -p ~/keys
keytool -genkeypair -v -keystore ~/keys/budget-upload.jks \
  -alias upload -keyalg RSA -keysize 4096 -validity 10000
```

Then write `android/key.properties` in an editor. It is ignored by git. `storeFile` is an absolute path (`~` is not expanded), and both passwords are the same with the default keystore format:

```properties
storeFile=/home/<you>/keys/budget-upload.jks
storePassword=<password>
keyAlias=upload
keyPassword=<password>
```

Without this file (CI), the key is read from the environment variables `BUDGET_KEYSTORE` (path), `BUDGET_KEYSTORE_PASSWORD`, `BUDGET_KEY_ALIAS` and `BUDGET_KEY_PASSWORD`.

Keep a copy of the keystore and its password somewhere safe. Never commit `key.properties`, a keystore or any other secret.

### Learn more

- [`docs/dev/rules.md`](docs/dev/rules.md): structure, layers, tests and commands.
- [`docs/adr/`](docs/adr/): architecture decisions (secrets, sync, forecasts, backup).
- [`GLOSSARY.md`](GLOSSARY.md): domain vocabulary.
- [`docs/product/maquette/index.html`](docs/product/maquette/index.html): the interactive mockup.

Questions and bug reports: [GitHub issues](https://github.com/Heargo/budget/issues).
