# CurrencyWise — Smart Currency & Expense Tracker

**Course Project Documentation**  
**Repository:** https://github.com/Abdulrahman-Hekal/currencywise  
**PRD Reference:** [`PRD_v1.1.md`](../PRD_v1.1.md)

---

## Team Information

| # | Student Name | Section | Student Code | GitHub Username | Phase / Role | Grade |
|---|---|---|---|---|---|---|
| 1 | Abdulrahman Ahmed Mohamed Mohamed Salem | 4 | `23100362` | `Abdulrahman-Hekal` | Phase 1 — Team Leader / Flutter Architect | |
| 2 | Abdulrahman Taher Mohammed Abdullatif Abdeen | 4 | `23100372` | `abdulrahmantaher81-alt` | Phase 2 — UI/UX & Onboarding Developer | |
| 3 | Abdulrahman Ahmed Mohamed Roshdy | 4 | `23100359` | `Abdelrahman-Ahmed-Roshdy` | Phase 3 — Database & Local Data Developer | |
| 4 | Ammar Yasser Abdullah Aboalinin | 4 | `23100409` | `aboalinin` | Phase 4 — API & Exchange Rate Developer | |
| 5 | Omar Nabiil Abdulmonem Farag | 4 | `23100420` | `OmarNabil05` | Phase 5 — Expense Management Developer | |
| 6 | Vivian Boshra Soliman Gerges | 4 | `23100440` | `VivianBoshra` | Phase 6 — Dashboard Developer | |
| 7 | Menna Mohamed Ali Abdulsttar | 6 | `23100611` | `MennaMohamed123116` | Phase 7 — Currency Converter Developer | |
| 8 | Amira Mamdouh Abozed El-Toukhy | 1 | `23100193` | `amiraabozied6-netizen` | Phase 8 — Budget Management Developer | |
| 9 | Farah Mohamed Ahmed Abdullah | 4 | `23100437` | `FarahMohamed410` | Phase 9 — Analytics, Testing & Docs Developer | |

---

## 1. Idea and Objective

**CurrencyWise** is a client-side personal finance mobile application built with **Flutter and Dart**. Its objective is to combine everyday multi-currency expense tracking, monthly budgeting, and currency conversion in a single offline-first mobile app without requiring a custom backend server or user accounts.

Every foreign-currency expense preserves an immutable conversion snapshot (base-currency equivalent, exchange rate, observation date, and provider) at save time so historical monthly totals and budgets remain stable even when live exchange rates fluctuate later.

---

## 2. Main Features

- **Onboarding & Base Currency Selection:** First-launch setup with `EGP` as the suggested default and searchable currency selection backed by a built-in offline fallback list.
- **Dashboard (`Home`):** Displays current-month converted total, overall monthly budget progress, category spending summary, latest 5 expenses, quick-action shortcuts, last exchange-rate fetch time, and pending conversion alerts.
- **Expense Management (`Transactions`):** Add, edit, inspect, and delete expenses with strict validation, live conversion preview, search by title/note, category/currency/date-range filters, sorting, and `pending` conversion + retry support when offline.
- **Currency Converter:** Converts between supported currencies using latest reference rates, supports swapping and manual refresh, distinguishes live vs. cached rates with observation dates, and displays the indicative-rate disclaimer.
- **Budgets (`Insights → Budgets`):** Create, edit, and delete monthly overall and per-category budgets with progress bars, remaining/over-budget calculations, near-limit/exceeded warnings, and pending-expense notices.
- **Analytics (`Insights → Analytics`):** Interactive `fl_chart` category donut/pie chart with legend, 6-month spending trend bar chart, month-over-month comparison, highest-spending category highlight, and incomplete-total warnings.
- **Settings & Data Management:** Light/dark/system theme switching, base-currency lock protection, RFC-4180 CSV export via OS share sheet, confirmation-protected local data reset, and Frankfurter attribution.

---

## 3. Technologies and Tools Used

| Area | Technology |
|---|---|
| UI Framework | Flutter `3.50.2` / Dart `3.14.2` (`package:material_ui/material_ui.dart`) |
| State Management | Cubit via `flutter_bloc` + `equatable` + `DataRefreshBus` |
| Navigation | Built-in Flutter `Navigator` (`MaterialPageRoute`, `IndexedStack`) |
| Local Database | SQLite via `sqflite` (`currencywise.db`) |
| Preferences | `shared_preferences` |
| HTTP & Exchange Rates | `http` package + Frankfurter Exchange Rate API v2 (`https://api.frankfurter.dev`) |
| Money & Date Precision | `decimal` (`halfUp` rounding on integer minor units) & `intl` |
| Charts | `fl_chart` |
| Export & Sharing | `csv`, `path_provider`, `share_plus` |
| Testing | `flutter_test`, `integration_test`, `bloc_test`, `mocktail`, `sqflite_common_ffi` |
| Version Control | Git + GitHub (`https://github.com/Abdulrahman-Hekal/currencywise`) |

---

## 4. Database & API Overview

### SQLite Schema (`currencywise.db`, version 1)
Foreign keys are enabled (`PRAGMA foreign_keys = ON`) across four normalized tables:
1. **`categories`:** Pre-seeded with 9 default categories (`Food & Drinks`, `Transportation`, `Shopping`, `Bills & Utilities`, `Health`, `Education`, `Entertainment`, `Travel`, `Other`).
2. **`transactions`:** Stores original `amount_minor`, `currency_code`, `fraction_digits`, `occurred_on`, plus base-currency snapshot fields (`base_amount_minor`, `fx_rate`, `fx_rate_date`, `fx_provider`, `conversion_status` ∈ `{'converted', 'pending'}`). Indexed on `occurred_on`, `category_id`, and `currency_code`.
3. **`budgets`:** Stores monthly overall and category budgets with a unique index on `(month_key, scope_key)`.
4. **`exchange_rates`:** Caches `(base_code, quote_code, observation_date)` pairs with `fetched_at` and `provider`.

### Frankfurter API v2 Integration
- **Endpoints:** `GET /v2/rate/{base}/{quote}`, `GET /v2/rate/{base}/{quote}?date=YYYY-MM-DD`, `GET /v2/rates?from=...&to=...&base=...&quotes=...` (7-day lookback for weekends/holidays), and `GET /v2/currencies`.
- **Cache & Offline Rules:** Identical currencies short-circuit at `1`; latest rates stay fresh for 6 hours; offline lookups fall back to cached SQLite observations labeled with their real observation date; personal expense titles, notes, amounts, and categories are never transmitted to the API.

---

## 5. Team Roles & Contributions

1. **Abdulrahman Ahmed Mohamed Mohamed Salem (`Abdulrahman-Hekal`):** Created the Flutter repository, architecture, dependency injection (`AppDependencies`), `DataRefreshBus`, shared models/repositories, `AppStartupCubit`, `SettingsCubit`, navigation shell, and reviewed/integrated all feature PRs.
2. **Abdulrahman Taher Mohammed Abdullatif Abdeen (`abdulrahmantaher81-alt`):** Designed light/dark themes, color/spacing tokens, reusable shared widgets (`TransactionCard`, `BudgetProgressCard`, `SearchableCurrencySheet`, `CategoryIconBadge`, etc.), Splash, Onboarding, and Settings UI.
3. **Abdulrahman Ahmed Mohamed Roshdy (`Abdelrahman-Ahmed-Roshdy`):** Implemented SQLite schema, category seeding, local data sources, repository implementations, `SharedPreferences` persistence, and database unit tests.
4. **Ammar Yasser Abdullah Aboalinin (`aboalinin`):** Implemented `FrankfurterApiService` (`http`), error mapping, JSON fixtures, `ExchangeRateRepositoryImpl` (6h cache TTL, 7-day historical lookback, offline fallback), and unit tests.
5. **Omar Nabiil Abdulmonem Farag (`OmarNabil05`):** Built `ExpenseFormCubit`, `TransactionsCubit`, `ExpenseDetailsCubit`, Add/Edit Expense form with validation & preview, transaction search/filter/sort, and pending conversion retry.
6. **Vivian Boshra Soliman Gerges (`VivianBoshra`):** Built `DashboardRepositoryImpl`, `DashboardSummaryModel`, `DashboardCubit`, and modular Home Dashboard UI with live refresh and pending alerts.
7. **Menna Mohamed Ali Abdulsttar (`MennaMohamed123116`):** Built `CurrencyConverterCubit` and `CurrencyConverterScreen` with currency selection, swap, refresh, source/date badges, and indicative-rate disclaimer.
8. **Amira Mamdouh Abozed El-Toukhy (`amiraabozied6-netizen`):** Built `BudgetCalculator`, `BudgetsCubit`, and `BudgetsScreen` for monthly overall/category budgets, warning states, and pending-conversion handling.
9. **Farah Mohamed Ahmed Abdullah (`FarahMohamed410`):** Built `AnalyticsCalculator`, `AnalyticsCubit`, `AnalyticsScreen` (`fl_chart` pie & bar charts), `CsvExportServiceImpl`, integration tests, `USER_GUIDE.md`, and course documentation.

---

## 6. Screenshots

Capture emulator/device screenshots and place them in `docs/screenshots/`:
- `docs/screenshots/01_onboarding.png`
- `docs/screenshots/02_dashboard.png`
- `docs/screenshots/03_transactions.png`
- `docs/screenshots/04_add_expense.png`
- `docs/screenshots/05_converter.png`
- `docs/screenshots/06_budgets.png`
- `docs/screenshots/07_analytics.png`
- `docs/screenshots/08_settings.png`
