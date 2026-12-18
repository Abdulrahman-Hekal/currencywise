# CurrencyWise — Smart Currency & Expense Tracker

CurrencyWise is an offline-first personal finance mobile application built with **Flutter and Dart**. It enables users to record daily expenses across multiple currencies, convert amounts using the **Frankfurter Exchange Rate API v2**, monitor monthly overall and category budgets, and explore visual spending analytics—with all user data stored locally on-device using **SQLite**.

## Core Features

- **Onboarding & Base Currency Selection:** First-launch setup defaulting to `EGP` with searchable currency selection and built-in offline fallback.
- **Dashboard (`Home`):** Current-month spending total in base currency, overall budget progress, category summary, recent 5 expenses, quick actions, last rate sync timestamp, and pending-conversion banner.
- **Expense Management (`Transactions`):** Add, edit, inspect, and delete expenses; live FX preview; search by title/note; filter by category, currency, and date range; sort by date or amount; offline `pending` save + conversion retry.
- **Currency Converter:** Real-time and cached currency conversion, currency swap, manual refresh, live/cached/stale rate badges with observation dates, and indicative-rate disclaimer.
- **Budgets (`Insights → Budgets`):** Monthly overall and per-category budgets with progress bars, remaining/over-budget tracking, near-limit/exceeded alerts, and incomplete-total notices.
- **Analytics (`Insights → Analytics`):** Category pie chart (`fl_chart`), 6-month trend bar chart, previous-month comparison, highest-spending category highlight, and pending-expense notices.
- **Settings & Export:** System/Light/Dark theme switching, base-currency lock rule, RFC-4180 CSV export + OS share sheet, local data reset, and Frankfurter attribution.

## Tech Stack

- **Framework:** Flutter `3.50.2` & Dart `3.14.2` (`package:material_ui/material_ui.dart`)
- **State Management:** Cubit via `flutter_bloc` + `equatable`
- **Navigation:** Flutter built-in `Navigator` (`MaterialPageRoute`, `IndexedStack`)
- **Local Storage:** `sqflite` (`currencywise.db`) & `shared_preferences`
- **API & Money Math:** `http` (Frankfurter API v2), `decimal`, `intl`, `uuid`
- **Charts & Export:** `fl_chart`, `csv`, `path_provider`, `share_plus`
- **Testing:** `flutter_test`, `integration_test`, `bloc_test`, `mocktail`, `sqflite_common_ffi`

## Project Structure

```text
lib/
├── main.dart
├── app/            # App entry, DI container, Navigator helpers, DataRefreshBus, theme
├── core/           # Constants, currency metadata, AppFailure, MoneyUtils, AppDateUtils
├── data/           # FrankfurterApiService, ExchangeRateRepositoryImpl, CsvExportServiceImpl
├── shared/         # Shared models, SQLite data sources/repos, repository contracts, widgets
└── features/       # onboarding, dashboard, transactions, currency_converter, insights, budgets, analytics, settings
```

## Getting Started

```bash
git clone https://github.com/Abdulrahman-Hekal/currencywise.git
cd currencywise
flutter pub get
flutter analyze
flutter test
flutter run
```

To run the integration test suite on a connected emulator/device:

```bash
flutter test integration_test/app_test.dart
```

## Team (9 Members)

1. **Abdulrahman Ahmed Mohamed Mohamed Salem** (`@Abdulrahman-Hekal`, Sec 4) — Phase 1: Project Setup, Architecture & Integration
2. **Abdulrahman Taher Mohammed Abdullatif Abdeen** (`@abdulrahmantaher81-alt`, Sec 4) — Phase 2: UI/UX, Theme, Shared Widgets & Onboarding
3. **Abdulrahman Ahmed Mohamed Roshdy** (`@Abdelrahman-Ahmed-Roshdy`, Sec 4) — Phase 3: SQLite Database & Local Data Layer
4. **Ammar Yasser Abdullah Aboalinin** (`@aboalinin`, Sec 4) — Phase 4: Frankfurter API v2 & Rate Cache Repository
5. **Omar Nabiil Abdulmonem Farag** (`@OmarNabil05`, Sec 4) — Phase 5: Expense Management & Transactions
6. **Vivian Boshra Soliman Gerges** (`@VivianBoshra`, Sec 4) — Phase 6: Dashboard
7. **Menna Mohamed Ali Abdulsttar** (`@MennaMohamed123116`, Sec 6) — Phase 7: Currency Converter
8. **Amira Mamdouh Abozed El-Toukhy** (`@amiraabozied6-netizen`, Sec 1) — Phase 8: Budget Management
9. **Farah Mohamed Ahmed Abdullah** (`@FarahMohamed410`, Sec 4) — Phase 9: Analytics, CSV Export, Testing & Documentation

## Documentation

- [`PRD_v1.1.md`](PRD_v1.1.md) — Product Requirements Document & Technical Specification
- [`docs/TEAM_AI_AGENT_GUIDE.md`](docs/TEAM_AI_AGENT_GUIDE.md) — Architecture & Team Consistency Guide
- [`docs/USER_GUIDE.md`](docs/USER_GUIDE.md) — End-User Guide
- [`docs/COURSE_DOCUMENTATION.md`](docs/COURSE_DOCUMENTATION.md) — Course Submission Report
- [`docs/demo_day.md`](docs/demo_day.md) — Demo Day Seeding & Presentation Playbook

## Exchange-Rate Attribution

Exchange-rate reference data provided by [Frankfurter](https://frankfurter.dev/) (`api.frankfurter.dev`). Rates are indicative and may differ from bank, card, cash-exchange, or remittance rates.
