# CurrencyWise — Team & AI Agent Implementation Specification

> **Purpose:** Single source of truth for **Members 2–9 and their AI coding agents** so every feature branch integrates cleanly into the Phase 1 foundation without interface mismatches, duplicate logic, or merge conflicts.  
> **Source PRD:** [`PRD_v1.1.md`](../PRD_v1.1.md)  
> **SDK Baseline:** Flutter `3.50.2` • Dart `3.14.2`

---

## 1. Mandatory SDK & Architecture Rules (Read First)

Every AI agent working on CurrencyWise **MUST** obey these rules:

1. **Material Package Import (Flutter 3.50+):**
   - **ALWAYS** import `package:material_ui/material_ui.dart`.
   - **NEVER** import `package:flutter/material.dart` (deprecated in Flutter 3.47+; triggers analyzer warnings).
2. **State Management — Cubit Only:**
   - Use `Cubit` + immutable `Equatable` state classes via `flutter_bloc`.
   - **NEVER** add `Provider` (as state management), `GetX`, `Riverpod`, or `Bloc` event classes.
   - **NEVER** hold `BuildContext` inside a Cubit or call `Navigator` from inside a Cubit. Trigger navigation/snackbars from `BlocListener` or UI callbacks.
3. **Navigation — Standard `Navigator` Only:**
   - Use `AppNavigator` (`lib/app/navigation/app_navigator.dart`) or `Navigator.of(context).push(MaterialPageRoute(...))`.
   - **NEVER** add `go_router`, `auto_route`, or other routing packages.
4. **HTTP Client — `package:http` Only:**
   - Inject `http.Client` into `FrankfurterApiService`. **NEVER** add `dio`.
5. **Money Arithmetic & Storage:**
   - Store amounts as **integer minor units (`int`)** + `fractionDigits`.
   - Store exchange rates as **decimal text (`String`)**.
   - Use `MoneyUtils` (`lib/core/utils/money_utils.dart`) and `package:decimal/decimal.dart` for all arithmetic. **NEVER** use `double` for money conversion or storage.
6. **Strict Analyzer Compliance:**
   - `analysis_options.yaml` enables: `avoid_print`, `prefer_single_quotes`, `prefer_const_constructors`, `prefer_const_declarations`, `prefer_final_locals`, `unawaited_futures`, `use_build_context_synchronously`.
   - Dart `3.14` enforces `prefer_initializing_formals` and `type_init_formals` (use `required this._field` without repeating the type).
   - Every PR must pass `flutter analyze` with **0 issues** and `flutter test` with **all tests passing**.
7. **Verified APIs for Installed Package Versions:**
   - `csv ^8.1.0`: use `csv.encode(rows)` (not `ListToCsvConverter().convert(...)`).
   - `share_plus ^13.3.1`: use `SharePlus.instance.share(ShareParams(files: [XFile(path)], text: ...))` (not `Share.shareXFiles`).
   - `decimal ^3.2.7`: use `.round(scale: digits)` (`halfUp`), `.shift(digits)`, `.toBigInt()`.
   - `material_ui`: use `DropdownButtonFormField(initialValue: ...)` (not `value:`) and `CardThemeData` (not `CardTheme`).

---

## 2. File Ownership Matrix (Zero-Conflict Boundaries)

Do **not** edit files owned by another member on your feature branch. If a shared interface genuinely needs an addition, coordinate with **Member 1 (Team Lead)** first.

| Owner | Branch | Owned Files / Directories | Read-Only Dependencies |
|---|---|---|---|
| **Member 1** (Team Lead — Done) | `master` / `main` | `pubspec.yaml`, `analysis_options.yaml`, `.gitignore`, `android/app/src/main/AndroidManifest.xml`, `lib/main.dart`, `lib/app/**`, `lib/core/**`, `lib/shared/models/**`, `lib/shared/repositories/**`, `lib/features/insights/**` | — |
| **Member 2** (UI/UX & Onboarding) | `feature/ui-onboarding` | `lib/app/theme/**` (refinement), `lib/shared/widgets/**`, `lib/features/onboarding/**`, `lib/features/settings/presentation/screens/**`, `test/widget/onboarding_settings_test.dart` | `SettingsCubit`, `AppStartupCubit`, `AppConstants`, `CurrencyMetadataRegistry` |
| **Member 3** (Database & Local Data) | `feature/database` | `lib/data/database/**`, `lib/data/local/**`, `lib/data/repositories/category_repository_impl.dart`, `lib/data/repositories/transaction_repository_impl.dart`, `lib/data/repositories/budget_repository_impl.dart`, `lib/data/repositories/preferences_repository_impl.dart`, `test/unit/database_*_test.dart` | `lib/shared/models/**`, `lib/shared/repositories/**`, `lib/core/constants/**` |
| **Member 4** (API & Rate Cache Repo) | `feature/api-rates` | `lib/data/remote/**`, `lib/data/repositories/exchange_rate_repository_impl.dart`, `test/unit/frankfurter_api_test.dart`, `test/unit/exchange_rate_repository_test.dart`, `test/fixtures/**` | `ExchangeRateDataSource`, `ExchangeRateCacheDataSource`, `ExchangeRateRepository`, `AppFailure`, `AppConstants` |
| **Member 5** (Expense Management) | `feature/expenses` | `lib/features/transactions/**`, `test/cubit/transactions_cubit_test.dart`, `test/cubit/expense_form_cubit_test.dart`, `test/widget/transactions_*_test.dart` | `TransactionRepository`, `CategoryRepository`, `ExchangeRateRepository`, `PreferencesRepository`, `DataRefreshBus`, `MoneyUtils`, `AppDateUtils`, `AppNavigator` |
| **Member 6** (Dashboard) | `feature/dashboard` | `lib/features/dashboard/**`, `test/cubit/dashboard_cubit_test.dart`, `test/widget/dashboard_screen_test.dart` | `TransactionRepository`, `CategoryRepository`, `BudgetRepository`, `ExchangeRateRepository`, `PreferencesRepository`, `DataRefreshBus`, `MoneyUtils`, `AppNavigator` |
| **Member 7** (Currency Converter) | `feature/converter` | `lib/features/currency_converter/**`, `test/cubit/currency_converter_cubit_test.dart`, `test/widget/currency_converter_screen_test.dart` | `ExchangeRateRepository`, `PreferencesRepository`, `MoneyUtils`, `AppConstants`, `CurrencyMetadataRegistry` |
| **Member 8** (Budget Management) | `feature/budgets` | `lib/features/budgets/**`, `test/cubit/budgets_cubit_test.dart`, `test/unit/budget_calculations_test.dart`, `test/widget/budgets_screen_test.dart` | `BudgetRepository`, `TransactionRepository`, `CategoryRepository`, `PreferencesRepository`, `DataRefreshBus`, `MoneyUtils`, `AppDateUtils` |
| **Member 9** (Analytics, CSV & QA) | `feature/analytics-qa` | `lib/features/analytics/**`, `lib/data/services/csv_export_service_impl.dart`, `integration_test/**`, `test/cubit/analytics_cubit_test.dart`, `test/unit/csv_export_test.dart`, `docs/USER_GUIDE.md`, `docs/screenshots/**`, `README.md` | `TransactionRepository`, `CategoryRepository`, `PreferencesRepository`, `CsvExportService`, `DataRefreshBus`, `MoneyUtils`, `AppDateUtils` |

> **Integration Note:** When Phases 3, 4, and 9 are merged, **Member 1** updates `lib/app/app_dependencies.dart` to pass the concrete `PreferencesRepositoryImpl`, `CategoryRepositoryImpl`, `TransactionRepositoryImpl`, `BudgetRepositoryImpl`, `ExchangeRateRepositoryImpl`, and `CsvExportServiceImpl` into `AppDependencies.create(...)` and removes reliance on `lib/app/placeholders/in_memory_repositories.dart`.

---

## 3. Shared Dependency, Sync & Cubit Architecture

### 3.1 Accessing Dependencies in Feature Screens

`CurrencyWiseApp` wraps the widget tree with `RepositoryProvider<AppDependencies>.value(...)` and `MultiBlocProvider` for `AppStartupCubit` and `SettingsCubit`.

Because `MainShellScreen` uses `IndexedStack` for the 4 tabs (`Home`, `Transactions`, `Insights`, `Settings`), **each feature owns and provides its own Cubit inside its root screen** by reading `context.read<AppDependencies>()`!  
This ensures:
- Zero merge conflicts in `lib/main.dart` or `lib/app/app.dart`.
- Tab Cubits stay alive across bottom-nav switches (`IndexedStack`).
- Pushed-screen Cubits (`ExpenseFormCubit`, `CurrencyConverterCubit`) dispose automatically on `Navigator.pop`.

Pattern to use in feature screens (`DashboardScreen`, `TransactionsScreen`, `BudgetsScreen`, `AnalyticsScreen`, `AddEditExpenseScreen`, `CurrencyConverterScreen`):

```dart
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    this.onOpenTransactionsTab,
    this.onOpenBudgets,
    this.onOpenAnalytics,
    this.onOpenSettingsTab,
  });
  ...

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>();
    return BlocProvider(
      create: (_) => DashboardCubit(
        transactionRepository: deps.transactionRepository,
        categoryRepository: deps.categoryRepository,
        budgetRepository: deps.budgetRepository,
        exchangeRateRepository: deps.exchangeRateRepository,
        preferencesRepository: deps.preferencesRepository,
        refreshBus: deps.refreshBus,
      )..loadDashboard(),
      child: _DashboardView(...),
    );
  }
}
```

### 3.2 Cross-Feature Synchronization (`DataRefreshBus`)

Located at `lib/app/sync/data_refresh_bus.dart`. Never cache another feature's mutable data inside your Cubit as a second database, and never call methods on another feature's Cubit directly.

| Event (`DataChangeType`) | Who Emits It | Who Listens & Reloads |
|---|---|---|
| `DataChangeType.transactionChanged` | Member 5 (`ExpenseFormCubit` after create/edit/retry, `TransactionsCubit` after delete/retry) | `DashboardCubit` (M6), `TransactionsCubit` (M5), `BudgetsCubit` (M8), `AnalyticsCubit` (M9), `SettingsCubit` (M1/M2) |
| `DataChangeType.budgetChanged` | Member 8 (`BudgetsCubit` after create/edit/delete) | `DashboardCubit` (M6), `BudgetsCubit` (M8) |
| `DataChangeType.settingsChanged` | `AppStartupCubit` (M1), `SettingsCubit` (M1/M2) | `DashboardCubit` (M6), `TransactionsCubit` (M5), `BudgetsCubit` (M8), `AnalyticsCubit` (M9) |
| `DataChangeType.exchangeRatesUpdated` | Member 4/5/7 after successful rate fetch/retry | `DashboardCubit` (M6) (updates last fetch timestamp) |
| `DataChangeType.allDataCleared` | `SettingsCubit.clearAllData()` / `AppDependencies.clearAllLocalData()` | `AppStartupCubit` (M1), `DashboardCubit` (M6), `TransactionsCubit` (M5), `BudgetsCubit` (M8), `AnalyticsCubit` (M9) |

**Mandatory rule:** Every Cubit that subscribes to `refreshBus.stream` **MUST** store `StreamSubscription<DataChangeType>?` and cancel it in `@override Future<void> close()`.

---

## 4. Exact Shared Contracts (Models, Repositories & Utilities)

### 4.1 Core Constants & Utilities (`lib/core/`)

- **`AppConstants`** (`lib/core/constants/app_constants.dart`):
  - `defaultBaseCurrencyCode = 'EGP'`, `databaseName = 'currencywise.db'`, `databaseVersion = 1`
  - `frankfurterHost = 'api.frankfurter.dev'`, `frankfurterApiVersionPrefix = '/v2'`, `frankfurterProviderName = 'Frankfurter'`
  - `apiTimeout = Duration(seconds: 12)`, `latestRateCacheTtl = Duration(hours: 6)`, `historicalFallbackLookbackDays = 7`
  - `minExpenseTitleLength = 2`, `maxExpenseTitleLength = 60`, `maxExpenseNoteLength = 250`
  - `exchangeRateDisclaimer`, `exchangeRateAttribution`
  - Preference keys: `prefOnboardingCompleted`, `prefBaseCurrencyCode`, `prefThemeMode`, `prefLocaleCode`
- **`CategoryConstants`** (`lib/core/constants/category_constants.dart`):
  - Exact 9 seeded categories (`id` / `name` / `iconKey` / `colorHex`):
    1. `'food_drinks'` / `'Food & Drinks'` / `'restaurant'` / `'#EA580C'`
    2. `'transportation'` / `'Transportation'` / `'directions_car'` / `'#2563EB'`
    3. `'shopping'` / `'Shopping'` / `'shopping_bag'` / `'#9333EA'`
    4. `'bills_utilities'` / `'Bills & Utilities'` / `'receipt_long'` / `'#0D9488'`
    5. `'health'` / `'Health'` / `'favorite'` / `'#DC2626'`
    6. `'education'` / `'Education'` / `'school'` / `'#4F46E5'`
    7. `'entertainment'` / `'Entertainment'` / `'movie'` / `'#DB2777'`
    8. `'travel'` / `'Travel'` / `'flight'` / `'#0284C7'`
    9. `'other'` / `'Other'` / `'category'` / `'#64748B'`
- **`CurrencyMetadataRegistry`** (`lib/core/constants/currency_metadata.dart`):
  - `fallbackCurrencies` (16 currencies including EGP, USD, EUR, GBP, SAR, AED, KWD, JPY, etc.)
  - `fractionDigitsFor(String code)` (handles 0, 2, and 3 decimal currencies)
  - `symbolFor(String code)`
- **`AppFailure` & `AppException` & `ErrorMapper`** (`lib/core/errors/app_failure.dart`):
  - Subtypes: `NetworkFailure`, `TimeoutFailure`, `ApiFailure`, `RateUnavailableFailure`, `DatabaseFailure`, `ValidationFailure`, `UnexpectedFailure`.
  - Always throw `AppException(failure)` at repository/data-source boundaries and convert in Cubits via `ErrorMapper.toFailure(error)`. Display `failure.userMessage`, never raw exception text.
- **`MoneyUtils`** (`lib/core/utils/money_utils.dart`):
  - `parsePositiveAmountToMinorUnits(rawInput, fractionDigits: ...)`
  - `minorUnitsToDecimal(minorUnits, fractionDigits: ...)`
  - `decimalToMinorUnits(amount, fractionDigits: ...)`
  - `convertMinorUnits(amountMinor: ..., fromFractionDigits: ..., fxRate: ..., toFractionDigits: ...)`
  - `convertDecimal(amount: ..., fxRate: ..., targetFractionDigits: ...)`
  - `formatMinorUnits(minorUnits, currencyCode: ..., fractionDigits: ..., includeCurrencyCode: true)`
  - `formatDecimal(value, currencyCode: ..., fractionDigits: ..., includeCurrencyCode: true)`
  - `calculateUsagePercentage(spentMinor: ..., budgetMinor: ...)`
- **`AppDateUtils`** (`lib/core/utils/date_utils.dart`):
  - `toIsoDateString(DateTime)` (`YYYY-MM-DD`), `parseIsoDate(String)`
  - `toMonthKey(DateTime)` (`YYYY-MM`), `parseMonthKey(String)`, `formatMonthLabel(String)` (`December 2026`), `formatShortMonth(String)`
  - `formatDisplayDate(DateTime)` (`16 Dec 2026`), `previousMonthKey(String)`, `nextMonthKey(String)`, `lastNMonthKeys(DateTime, int)`, `isFutureDate(DateTime)`

### 4.2 Shared Models (`lib/shared/models/`)

- `CategoryModel` (`category_model.dart`) — includes `fromMap` / `toMap`
- `TransactionModel` & `ConversionStatus { converted, pending }` (`transaction_model.dart`) — includes `fromMap` / `toMap`, `isConverted`, `isPending`, `isSameCurrency`
- `BudgetModel`, `BudgetProgressModel`, `BudgetAlertLevel { normal, nearLimit, exceeded }` (`budget_model.dart`) — includes `BudgetModel.overallScopeKey = 'overall'`, `fromMap` / `toMap`
- `ExchangeRateModel`, `CurrencyInfoModel`, `RateSource { identity, liveApi, cacheFresh, cacheStale }`, `RateLookupResult` (`RateLookupSuccess` | `RateLookupUnavailable`) (`exchange_rate_model.dart`)
- `AppSettingsModel` & `AppThemePreference { system, light, dark }` (`app_settings_model.dart`)
- `TransactionFilter` & `TransactionSortOrder { newest, oldest, highestAmount, lowestAmount }` (`transaction_filter.dart`)
- `CategorySpendingSummary`, `MonthlySpendingPoint`, `AnalyticsSummary` (`analytics_models.dart`)

### 4.3 Shared Repository Contracts (`lib/shared/repositories/`)

- `PreferencesRepository` (`preferences_repository.dart`)
- `CategoryRepository` (`category_repository.dart`)
- `TransactionRepository` (`transaction_repository.dart`)
- `BudgetRepository` (`budget_repository.dart`)
- `ExchangeRateDataSource` (`exchange_rate_data_source.dart`) — implemented by Member 4
- `ExchangeRateCacheDataSource` (`exchange_rate_cache_data_source.dart`) — implemented by Member 3
- `ExchangeRateRepository` (`exchange_rate_repository.dart`) — implemented by Member 4
- `CsvExportService` (`csv_export_service.dart`) — implemented by Member 9

---

## 5. SQLite Schema Contract (Member 3 Reference)

Database file: `AppConstants.databaseName` (`currencywise.db`), version `1`. Enable foreign keys in `onConfigure`:

```sql
PRAGMA foreign_keys = ON;
```

Tables (must match `toMap()` / `fromMap()` in `lib/shared/models/`):

```sql
CREATE TABLE categories (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  icon_key TEXT NOT NULL,
  color_hex TEXT NOT NULL,
  is_default INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL
);

CREATE TABLE transactions (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
  currency_code TEXT NOT NULL,
  fraction_digits INTEGER NOT NULL DEFAULT 2,
  category_id TEXT NOT NULL,
  note TEXT,
  occurred_on TEXT NOT NULL,
  base_currency_code TEXT NOT NULL,
  base_amount_minor INTEGER,
  base_fraction_digits INTEGER NOT NULL DEFAULT 2,
  fx_rate TEXT,
  fx_rate_date TEXT,
  fx_provider TEXT,
  conversion_status TEXT NOT NULL CHECK (conversion_status IN ('converted', 'pending')),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (category_id) REFERENCES categories(id)
);

CREATE TABLE budgets (
  id TEXT PRIMARY KEY,
  month_key TEXT NOT NULL,
  scope_key TEXT NOT NULL,
  category_id TEXT,
  amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
  currency_code TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (category_id) REFERENCES categories(id)
);

CREATE UNIQUE INDEX idx_budget_month_scope ON budgets(month_key, scope_key);

CREATE TABLE exchange_rates (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  base_code TEXT NOT NULL,
  quote_code TEXT NOT NULL,
  rate TEXT NOT NULL,
  observation_date TEXT NOT NULL,
  fetched_at TEXT NOT NULL,
  provider TEXT NOT NULL,
  UNIQUE(base_code, quote_code, observation_date)
);

CREATE INDEX idx_transactions_date ON transactions(occurred_on);
CREATE INDEX idx_transactions_category ON transactions(category_id);
CREATE INDEX idx_transactions_currency ON transactions(currency_code);
CREATE INDEX idx_exchange_rate_pair_date
ON exchange_rates(base_code, quote_code, observation_date);
```

---

## 6. Frankfurter API v2 Contract (Member 4 Reference)

- **Host:** `https://api.frankfurter.dev` (build with `Uri.https(AppConstants.frankfurterHost, ...)`).
- **Rate direction rule (PRD 10.2):**
  - `base` (`fromCurrency`) = source/original transaction currency (e.g. `USD`).
  - `quote` (`toCurrency`) = target/reporting currency (e.g. `EGP`).
  - `rate` = target units per 1 source unit (`baseAmount = originalAmount * rate`).
- **Endpoints:**
  - Latest pair: `GET /v2/rate/{base}/{quote}`
  - Historical pair: `GET /v2/rate/{base}/{quote}?date=YYYY-MM-DD`
  - Date range fallback (if exact historical date returns 404 / non-publication day):  
    `GET /v2/rates?from=YYYY-MM-DD&to=YYYY-MM-DD&base={base}&quotes={quote}`  
    Pick the latest observation with `observationDate <= targetDate`. **NEVER** use a rate from after `targetDate`.
  - Supported currencies: `GET /v2/currencies`
- **Verify exact JSON field format** against live `https://api.frankfurter.dev/v2/...` before finalizing parser tests, then snapshot JSON responses into `test/fixtures/` so automated tests **never** hit the live network.
- **Privacy (DATA-07):** Only send currency codes and dates/ranges. Never send titles, notes, categories, or amounts.

---

## 7. Detailed Agent Specifications by Member (Phases 2–9)

### Phase 2 — Member 2: UI/UX & Onboarding
- **Branch:** `feature/ui-onboarding`
- **PRD IDs:** `ONB-01..ONB-05`, `SET-01..SET-05`
- **Design Tokens:** Keep existing names in `lib/app/theme/app_colors.dart`, `app_spacing.dart`, `app_theme.dart`. Use Inter or clean platform typography; 16–20px card radius; accessible contrast and non-color indicators alongside status colors.
- **Create Shared Widgets in `lib/shared/widgets/`:**
  - `currency_amount_text.dart` (consistent original + base equivalent display using `MoneyUtils`)
  - `category_icon_badge.dart` (maps `CategoryModel.iconKey` & `colorHex` consistently — map all 9 `CategoryConstants.seedCategories` `iconKey` values!)
  - `transaction_card.dart` (reusable by Member 5 & Member 6: category icon/name, title, date, original amount, base equivalent or `Conversion pending` badge, `Rate date: YYYY-MM-DD`)
  - `budget_progress_card.dart` (reusable by Member 6 & Member 8: progress bar + text labels for spent, limit, remaining/over-budget, warning states)
  - `empty_state_view.dart`, `error_state_view.dart`, `loading_view.dart`, `confirmation_dialog.dart`
  - `searchable_currency_sheet.dart` (`showModalBottomSheet` currency picker used by Onboarding, Add Expense, and Converter!)
- **Polish Screens:**
  - `lib/features/onboarding/presentation/screens/splash_screen.dart`
  - `lib/features/onboarding/presentation/screens/onboarding_screen.dart` (keep `AppStartupCubit.completeOnboarding(baseCurrencyCode: ...)` call!)
  - `lib/features/settings/presentation/screens/settings_screen.dart` (wire `SettingsCubit`: theme selector `system/light/dark`, base currency display & locked-when-transactions-exist explanation (`SET-05`), CSV export button (`SET-04`) with privacy notice (`PRD 12`), confirmation-protected Delete All Local Data (`SET-03`), version & Frankfurter attribution (`SET-02`)).

---

### Phase 3 — Member 3: Database & Local Data Layer
- **Branch:** `feature/database`
- **PRD IDs:** `DATA-01..DATA-03`
- **Deliverables:**
  1. `lib/data/database/app_database.dart` & `database_migrations.dart` & `seed_data.dart`:
     - Opens `currencywise.db` with `version: AppConstants.databaseVersion`.
     - Enables `PRAGMA foreign_keys = ON` in `onConfigure`.
     - Creates all 4 tables + indexes from Section 5 above.
     - Seeds all 9 categories from `CategoryConstants.seedCategories` idempotently (`ConflictAlgorithm.ignore`).
     - Supports injectable database path/factory (`databaseFactory`) so unit tests can use `sqflite_common_ffi` (`inMemoryDatabasePath`)!
  2. `lib/data/local/preferences_service.dart` + `lib/data/repositories/preferences_repository_impl.dart` implementing `PreferencesRepository` using `shared_preferences` and `AppConstants.pref*` keys.
  3. `lib/data/repositories/category_repository_impl.dart` implementing `CategoryRepository`.
  4. `lib/data/repositories/transaction_repository_impl.dart` implementing `TransactionRepository`:
     - Implement SQL `WHERE` / `LIKE` / `ORDER BY` for `TransactionFilter` (search `title` OR `note`, filter `categoryId`, `currencyCode`, `conversionStatus`, `startDate..endDate`, sort `newest`/`oldest`/`highestAmount`/`lowestAmount` using `COALESCE(base_amount_minor, amount_minor)`).
     - `getTransactionsForMonth(monthKey)` filters `occurred_on LIKE '$monthKey-%'`.
  5. `lib/data/repositories/budget_repository_impl.dart` implementing `BudgetRepository`:
     - Upsert respecting `UNIQUE(month_key, scope_key)`.
  6. `lib/data/local/exchange_rate_cache_data_source_impl.dart` implementing `ExchangeRateCacheDataSource`:
     - `getLatestCachedRate` orders by `observation_date DESC, fetched_at DESC LIMIT 1`.
     - `getCachedRateOnOrBefore` filters `observation_date <= targetDate` AND `observation_date >= targetDate - maxLookbackDays`, ordered by `observation_date DESC LIMIT 1`.
     - `upsertRate` uses `ConflictAlgorithm.replace` on `(base_code, quote_code, observation_date)`.
- **Tests:** Use `sqflite_common_ffi` (`sqfliteFfiInit()`) to verify schema, FK constraints, category seeding, transaction filters, budget uniqueness, and exchange-rate cache lookup order.

---

### Phase 4 — Member 4: API Integration & Exchange Rate Service
- **Branch:** `feature/api-rates`
- **PRD IDs:** `CONV-05..08`, `DATA-04..07`
- **Deliverables:**
  1. `lib/data/remote/frankfurter_api_service.dart` implementing `ExchangeRateDataSource`:
     - Takes `http.Client` in constructor.
     - Uses `Uri.https(AppConstants.frankfurterHost, ...)` and `.timeout(AppConstants.apiTimeout)`.
     - Parses responses safely into `ExchangeRateModel` and `CurrencyInfoModel` (combining API currency names with `CurrencyMetadataRegistry` for symbols & `fractionDigits`).
     - Maps `SocketException` -> `NetworkFailure`, `TimeoutException` -> `TimeoutFailure`, HTTP 404 -> `RateUnavailableFailure`, HTTP 400/422/5xx -> `ApiFailure`, malformed JSON -> `ApiFailure`.
  2. `lib/data/repositories/exchange_rate_repository_impl.dart` implementing `ExchangeRateRepository`:
     - Injects `ExchangeRateDataSource` + `ExchangeRateCacheDataSource` + optional `DateTime Function() nowProvider` for deterministic tests!
     - **Lookup order (PRD 9.5):**
       1. If `fromCurrency == toCurrency`: return `RateLookupSuccess(rate: '1', source: RateSource.identity)`.
       2. Check cache. For `getLatestRate`: if cached & `now - fetchedAt <= latestRateCacheTtl`, return `RateSource.cacheFresh`.
       3. For `getRateForDate`: if exact `observationDate == targetDate` exists in cache, return `RateSource.cacheFresh`.
       4. Otherwise call API (`getLatestRate` or `getRateForDate`; if historical exact date returns `RateUnavailableFailure`, call `getMostRecentRateInRange` for `[date - 7 days, date]`).
       5. On API success, upsert into cache and return `RateSource.liveApi`.
       6. On API failure, fall back to cached rate (`getLatestCachedRate` or `getCachedRateOnOrBefore`) and return `RateSource.cacheStale`.
       7. If neither API nor cache has a rate, return `RateLookupUnavailable(failure: ...)`.
     - `getSupportedCurrencies()`: call API; on failure return `CurrencyMetadataRegistry.fallbackCurrencies`.
- **Tests:** Inject `MockClient` from `package:http/testing.dart` + mock `ExchangeRateCacheDataSource` via `mocktail`. Test 200, 404, 500, timeout, malformed JSON, weekend historical lookback, fresh vs stale cache fallback, and verify zero personal fields leave the device.

---

### Phase 5 — Member 5: Expense Management & Transactions
- **Branch:** `feature/expenses`
- **PRD IDs:** `EXP-01..EXP-16`, `DATA-03`
- **Keep Existing Screen Signatures:**
  - `TransactionsScreen()`
  - `AddEditExpenseScreen({TransactionModel? initialTransaction})`
  - `ExpenseDetailsScreen({required TransactionModel transaction})`
- **Cubits:**
  - `TransactionsCubit` (`lib/features/transactions/presentation/cubit/transactions_cubit.dart`):
    - Subscribes to `DataRefreshBus` (`transactionChanged`, `settingsChanged`, `allDataCleared`).
    - Methods: `loadTransactions()`, `updateSearchQuery(String)`, `applyFilter(TransactionFilter)`, `clearFilters()`, `deleteExpense(String id)`, `retryPendingConversion(String id)`.
    - Emits `refreshBus.notify(DataChangeType.transactionChanged)` on delete or retry success.
  - `ExpenseFormCubit` (`lib/features/transactions/presentation/cubit/expense_form_cubit.dart`):
    - Validates title (`2..60` trimmed), amount (`MoneyUtils.parsePositiveAmountToMinorUnits`), currency, category, date, note (`<= 250`).
    - `previewConversion(...)` debounces/avoids duplicate requests for identical `(currency, date)` during one form session (`PRD 9.5`).
    - `saveExpense(...)`:
      - Uses `Uuid().v4()` for new IDs.
      - Reads `baseCurrencyCode` from `PreferencesRepository`.
      - If `currencyCode == baseCurrencyCode`, saves `fxRate = '1'`, `baseAmountMinor = amountMinor`, `conversionStatus = ConversionStatus.converted`.
      - Else queries `ExchangeRateRepository.getRateForDate(...)`. If found, computes `baseAmountMinor` via `MoneyUtils.convertMinorUnits` and saves `converted`. If `RateLookupUnavailable`, saves `baseAmountMinor = null`, `fxRate = null`, `conversionStatus = ConversionStatus.pending`.
      - Editing: if only title/note/category changed (and amount/currency/date unchanged), preserve existing `fxRate`/`baseAmountMinor` snapshot; if amount, currency, or date changed, recalculate snapshot (never discard user edit if rate fails — save as `pending` per `PRD 11.2`).
      - On save success, calls `refreshBus.notify(DataChangeType.transactionChanged)`.
- **UI Details:**
  - Distinct empty states for "no expenses yet" vs "no matches for active filters" (`PRD 7.4`).
  - Visibly mark future-dated expenses (`AppDateUtils.isFutureDate`).
  - Confirm before deleting (`EXP-04`) and confirm before discarding unsaved form edits (`PRD 11.2`).
  - Use `Navigator.pop(context, true)` on save success via `BlocListener`.

---

### Phase 6 — Member 6: Dashboard
- **Branch:** `feature/dashboard`
- **PRD IDs:** `DASH-01..DASH-09`
- **Keep Existing Constructor Signature:**
  - `DashboardScreen({VoidCallback? onOpenTransactionsTab, VoidCallback? onOpenBudgets, VoidCallback? onOpenAnalytics, VoidCallback? onOpenSettingsTab})`
- **Cubit (`DashboardCubit`):**
  - Subscribes to `DataRefreshBus` (`transactionChanged`, `budgetChanged`, `settingsChanged`, `exchangeRatesUpdated`, `allDataCleared`).
  - Loads current month's transactions (`AppDateUtils.toMonthKey(DateTime.now())`), overall budget for current month, categories, recent 5 transactions (`getRecentTransactions(limit: 5)`), base currency, and `getLastSuccessfulFetchTime()`.
  - Computes:
    - `currentMonthSpentBaseMinor` (ONLY `isConverted` transactions!).
    - `pendingCount` (count of `isPending` transactions for banner `DASH-07`).
    - `overallBudgetProgress` (`BudgetProgressModel?` if overall budget exists).
    - Top category previews (`List<CategorySpendingSummary>`).
- **UI Layout Order (`PRD 7.3`):**
  1. Header + Settings shortcut (`onOpenSettingsTab`)
  2. Monthly total card (`Total spent this month` — **do NOT show a fake bank balance**)
  3. Overall budget progress card (or CTA to set a budget via `onOpenBudgets`)
  4. Quick actions (`Add Expense`, `Convert`, `Budgets`, `Analytics`)
  5. Category spending preview
  6. Latest 5 expenses (tapping opens `AppNavigator.toExpenseDetails(context, tx)`, "See all" triggers `onOpenTransactionsTab`)
  7. Pending conversions banner + last rate update timestamp (`DASH-08`).

---

### Phase 7 — Member 7: Currency Converter
- **Branch:** `feature/converter`
- **PRD IDs:** `CONV-01..CONV-08`, `DATA-04..DATA-06`
- **Keep Existing Screen Signature:** `CurrencyConverterScreen()`
- **Cubit (`CurrencyConverterCubit`):**
  - Loads supported currencies (default `from = 'USD'`, `to = baseCurrencyCode` from `PreferencesRepository` or `'EGP'` if base is `'USD'`).
  - Methods: `initialize()`, `updateAmount(String)`, `selectSourceCurrency(String)`, `selectTargetCurrency(String)`, `swapCurrencies()`, `refreshRate()`.
  - Uses `ExchangeRateRepository.getLatestRate(...)` and `MoneyUtils.convertDecimal(...)`.
  - Exposes `RateSource` so UI clearly badges `Cached` + observation date (`DATA-05`), `Live`, or `Offline / Unavailable` (`CONV-06`).
  - Shows exact disclaimer `AppConstants.exchangeRateDisclaimer` (`CONV-08`).

---

### Phase 8 — Member 8: Budget Management
- **Branch:** `feature/budgets`
- **PRD IDs:** `BUD-01..BUD-08`
- **Keep Existing Screen Signature:** `BudgetsScreen({bool embedded = true})`
  - When `embedded == true`, render without outer `Scaffold`/`AppBar` (hosted inside `InsightsScreen`). When `embedded == false`, wrap in `Scaffold` with `AppBar(title: Text('Budgets'))`.
- **Cubit (`BudgetsCubit`):**
  - Subscribes to `DataRefreshBus` (`transactionChanged`, `budgetChanged`, `settingsChanged`, `allDataCleared`).
  - Supports month selector (`selectedMonthKey`, default current month `YYYY-MM`).
  - Computes `BudgetProgressModel` for overall budget and each category budget (`PRD 11.4`):
    - Filter month transactions where `isConverted == true`.
    - Sum `baseAmountMinor!`.
    - `remainingMinor = max(0, budget.amountMinor - spentMinor)`.
    - `overBudgetMinor = max(0, spentMinor - budget.amountMinor)`.
    - `percentageUsed = MoneyUtils.calculateUsagePercentage(...)`.
    - Track `pendingExpenseCount` in the month/category so incomplete totals show a clear warning (`BUD-07`).
  - Methods: `loadBudgets([String? monthKey])`, `changeMonth(String monthKey)`, `saveBudget(...)` (notifies `DataChangeType.budgetChanged`), `deleteBudget(String id)` (notifies `DataChangeType.budgetChanged`).

---

### Phase 9 — Member 9: Analytics, CSV Export, Testing & Documentation
- **Branch:** `feature/analytics-qa`
- **PRD IDs:** `ANA-01..ANA-08`, `SET-04`, Section 14, Section 21
- **Keep Existing Screen Signature:** `AnalyticsScreen({bool embedded = true})`
- **Analytics (`AnalyticsCubit` & `AnalyticsScreen`):**
  - Subscribes to `DataRefreshBus` (`transactionChanged`, `settingsChanged`, `allDataCleared`).
  - Computes `AnalyticsSummary` for selected month (`ANA-05`):
    - Only `isConverted` transactions included in totals (`ANA-07`), all in `baseCurrencyCode` (`ANA-08`).
    - Category breakdown + highest-spending category (`ANA-04`).
    - 6-month trend (`AppDateUtils.lastNMonthKeys(selectedMonthDate, 6)`) (`ANA-02`).
    - Current vs previous month comparison (`ANA-03`).
    - Visible banner `"Totals exclude N expenses awaiting conversion"` whenever `pendingCount > 0` (`PRD 7.7`).
  - Charts using `fl_chart`: `PieChart` (category distribution with visible legend) + `BarChart` or `LineChart` (6-month trend).
- **CSV Export (`lib/data/services/csv_export_service_impl.dart`):**
  - Implements `CsvExportService`.
  - Uses `csv.encode(rows)` (`csv ^8.1.0`), `getTemporaryDirectory()` (`path_provider`), and `SharePlus.instance.share(ShareParams(files: [XFile(path)], subject: 'CurrencyWise Expenses Export'))` (`share_plus ^13.3.1`).
  - Columns: `id, title, occurred_on, category, amount, currency_code, base_amount, base_currency_code, fx_rate, fx_rate_date, fx_provider, conversion_status, note`.
- **QA & Docs:**
  - Add `integration_test/app_test.dart` covering the 7 journeys in PRD Section 14.4 using mocked/in-memory repositories (no live network dependency!).
  - Complete `README.md`, `docs/USER_GUIDE.md`, `docs/screenshots/`, and the course documentation PDF (PRD Section 21).

---

## 8. Git Workflow Checklist for Every Agent

1. Pull latest `master` (`main`) before creating your branch.
2. Create your feature branch (`git checkout -b feature/<your-module>`).
3. Implement ONLY files in your ownership column.
4. Run before opening a PR:
   ```bash
   flutter analyze
   flutter test
   ```
5. Use conventional commit messages (`feat: ...`, `fix: ...`, `test: ...`, `docs: ...`).
6. Open a PR to `master` for Member 1 review.
