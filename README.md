<h1 align="center">Finto — Finance Locally</h1>

<p align="center">
  <strong>An open-source, offline-first personal finance tracker in INR (₹)</strong><br />
  for tracking monthly income, categorized spends, recurring bills, loan EMIs, and savings (Bank, RD, FD &amp; Gold).
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-Material%203-02569B?logo=flutter&logoColor=white" />
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.13%2B-0175C2?logo=dart&logoColor=white" />
  <img alt="SQLite" src="https://img.shields.io/badge/SQLite-Drift-003B57?logo=sqlite&logoColor=white" />
  <img alt="Riverpod" src="https://img.shields.io/badge/State-Riverpod%203-0E9E94" />
  <img alt="License" src="https://img.shields.io/badge/License-MIT-181D26" />
  <img alt="Offline First" src="https://img.shields.io/badge/Backend-None%20(100%25%20Local)-0A2E0E" />
</p>

<p align="center">
  <a href="#overview">Overview</a> ·
  <a href="#features">Features</a> ·
  <a href="#upcoming-features">Upcoming</a> ·
  <a href="#install-android-apk">Install APK</a> ·
  <a href="#tech-stack">Tech Stack</a> ·
  <a href="#quick-start">Quick Start</a> ·
  <a href="#contributing">Contributing</a>
</p>

---

## Overview

**Finto** is a private, zero-backend personal finance app built with Flutter and SQLite (Drift). Your financial ledger stays completely on your phone—no accounts, no cloud sync, no ads, and zero SMS or bank permissions.

| Area | What it covers |
|------|----------------|
| **Dashboard** | Time-aware greeting, monthly spending hero card with `Income` & `Balance`, daily bar chart, savings/loan summaries, recent spends with quick `+` add, and category breakdown (`Fuel`, `Food`, `Snacks`, `Bills`, `Misc` + `Loans` & `Savings`) |
| **Income** | Add, edit/upgrade, or delete multiple incomes—either **Standard (Monthly)** recurring or **One-time (Specific Month)** |
| **Spends** | Inline & modal spend entry with built-in (`Fuel`, `Food`, `Snacks`, `Bills`, `Misc`) and **custom user-created categories**, optional **Recurring every month** toggle, swipeable past/upcoming months, and edit/delete with undo |
| **Loans** | Monthly EMI schedules (`From month` to `To month`, due day-of-month), tap-to-toggle **Paid / Pending** history, non-destructive loan editing (preserves paid months), and Active vs. Past loans |
| **Savings** | Track **Personal Bank**, **RD**, **FD** (returns & progress projections), and **Gold** with recurring installment schedules (`Paid` / `Pending`), top-ups, and frequency-aware duration auto-calculation |
| **Calculator** | In-built quick calculator (`Calc` tab) that pops up as a bottom sheet over any active screen with `+`, `−`, `×`, `÷`, `%`, and one-tap result copy |
| **Backup & Migration** | 1-tap full **Excel (`.xlsx`)** export, import, and sample template to migrate spends, incomes, loans, and savings cleanly to a new phone |

---

## Features

- **100% Offline & Private** — no login, no server, no telemetry, and no SMS/bank-account permissions
- **Indian Rupee (`₹`) Native** — exact integer paise storage with `en_IN` formatting (`₹1,23,456`)
- **Income vs. Spending Balance** — monthly spends subtract cleanly from standard and month-specific incomes
- **Categorized & Recurring Spends** — use built-in tags (`Fuel`, `Food`, `Snacks`, `Bills`, `Misc`) or create your own custom categories, and mark monthly recurring bills to carry forward automatically
- **In-Built Calculator** — pop up a clean calculator from the bottom navigation bar on any screen without losing your place
- **Excel (`.xlsx`) Backup & Phone Migration** — export all records, download a sample template, or import from `.xlsx` when switching devices
- **Safe Local Upgrades** — non-destructive Drift SQLite schema migrations (`v1` → `v4`) keep existing records intact across app updates
- **Editorial Minimal UI** — clean cards, hairline borders, tabular numerals, and subtle charts

---

## Upcoming Features

Planned open-source roadmap (contributions welcome):

- **AI Analysis & Suggestions** — on-device spending pattern insights, anomaly highlights, and monthly budget/savings suggestions without sending financial data to third-party servers
- **Custom Reminders** — local notifications for upcoming loan EMI due dates, recurring bills, and savings deposit schedules
- **Encrypted Local Backup & Export** — 1-tap encrypted database/JSON backup & restore for seamless phone switches, plus CSV/PDF monthly exports
- **Home-Screen Quick-Add Widget** — sub-3-second spend logging directly from the Android launcher

---

## Install Android APK

Download the latest Android APK directly from **[GitHub Releases](https://github.com/Abhio3/finto/releases/latest)**.

1. On your Android phone, open **[Latest Release](https://github.com/Abhio3/finto/releases/latest)** and download the `.apk` asset under **Assets**.
2. Open the downloaded `.apk` file and allow **Install unknown apps** for your browser or file manager when prompted.
3. Tap **Install** (or **Update** if Finto is already installed).

> **Important:** To preserve your existing local SQLite data when updating, always install over the existing app—**do not uninstall first**. Uninstalling or clearing app storage deletes the local database.

---

## Tech Stack

| Layer | Choice |
|-------|--------|
| **Framework** | Flutter (Material 3) & Dart (`^3.13.5`) |
| **Database** | SQLite via [Drift](https://drift.simonbinder.eu/) (`^2.35.4`) + `drift_flutter` |
| **State Management** | [Riverpod](https://riverpod.dev/) (`flutter_riverpod ^3.5.0`) |
| **Formatting** | `intl` (`en_IN` currency & date formatting) |
| **Platforms** | Android (primary), iOS & macOS scaffolds included |

---

## Project Layout

```text
lib/
├── core/
│   ├── money.dart                  # Integer paise INR parsing/formatting & date helpers
│   └── theme.dart                  # Editorial color palette, typography, and component theme
├── data/
│   ├── database.dart               # Drift SQLite schema (v3), migrations, and reactive queries
│   └── database.g.dart             # Generated Drift code
├── domain/
│   ├── savings_calculator.dart     # Bank, RD, FD compounding & Gold holding math
│   └── spend_category.dart         # Spend categories (Fuel, Food, Snacks, Bills, Misc)
├── state/
│   └── providers.dart              # Riverpod 3 providers & derived totals
├── ui/
│   ├── screens/                    # Onboarding, Dashboard, Spends, Loans, Savings
│   └── widgets/                    # Spend/Income sheets, charts, month-year picker, privacy dialog
└── main.dart                       # App entry point, onboarding gate, and 4-tab shell
test/
├── finance_logic_test.dart         # Unit, Drift CRUD, calculator, and v1/v2->v3 migration tests
└── widget_test.dart                # End-to-end widget flow tests
```

---

## Quick Start

### Prerequisites

- Flutter SDK (with Dart `>=3.13.5`)
- Android SDK (for Android builds/emulators)

### Run & Verify Locally

```bash
git clone https://github.com/Abhio3/finto.git
cd finto
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter build apk --release
```

> **Note for Play Store / Custom Releases:** Release builds currently use debug signing in `android/app/build.gradle.kts` with R8 minification enabled (`isMinifyEnabled = true`, `isShrinkResources = true`). Before publishing to Google Play, update `applicationId` from `com.example.finance_tracker` and configure your own release upload keystore (`android/key.properties`, ignored by `.gitignore`). Never commit keystores or signing credentials.

---

## Data & Privacy

- All data is stored strictly on-device in SQLite (`finance_tracker`).
- No internet requests, no analytics SDKs, no ads, and no SMS/contacts permissions.
- `android:allowBackup="false"` prevents unencrypted `adb backup` extraction of financial records while keeping in-place app updates intact.

---

## Contributing

Contributions, bug reports, and feature PRs (especially toward **AI Analysis & Suggestions**, **Custom Reminders**, and **Encrypted Local Backup**) are welcome:

1. Fork the repository and create a feature branch (`git checkout -b feat/custom-reminders`).
2. Keep changes focused and ensure `flutter analyze` and `flutter test` pass.
3. Include a migration in `lib/data/database.dart` (plus a migration test) for any schema change so existing user data is never lost.
4. Open a pull request describing the change and verification steps.

---

## License

Released under the [MIT License](LICENSE).
