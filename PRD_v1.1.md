# CurrencyWise — Product Requirements Document (PRD)

> **Product:** CurrencyWise — Smart Currency & Expense Tracker  
> **Document type:** Product Requirements Document + Technical Implementation Specification  
> **Version:** 1.1  
> **Status:** Ready for implementation  
> **Target platform:** Android first (Flutter; iOS-compatible architecture)  
> **Prepared for:** Mobile Application Development Course  
> **Last updated:** 6 December 2026

---

## 1. Executive Summary

CurrencyWise is a personal finance mobile application built with **Flutter and Dart**. It helps users record and organize their daily expenses, understand where their money goes, set monthly spending budgets, and convert amounts between currencies using a ready-made exchange-rate API.

The application is intentionally designed as a **client-side mobile app with a local database**. The team will not build or maintain a custom backend, server, authentication service, or cloud database. Expense records, categories, budgets, and user preferences are stored on the device. Currency exchange rates are retrieved from the public **Frankfurter Exchange Rate API v2** and cached locally so the app can continue showing previously retrieved information when the device is offline.

The app's central value is the combination of two useful features in one coherent product:

1. **Expense tracking:** record expenses in different currencies, categorize them, view history, and track monthly budgets.
2. **Currency tools:** convert currencies and calculate a consistent base-currency equivalent for each recorded expense.

The recommended default base currency for the Egypt-focused demonstration is **EGP**, while users may choose another supported currency during setup.

## 2. Product Vision and Goals

### 2.1 Vision

Make everyday expense tracking and multi-currency calculations simple, clear, and accessible from one mobile application.

### 2.2 Primary Goals

- Build a complete, polished Flutter mobile application suitable for a university project demonstration.
- Demonstrate all required course concepts: Flutter/Dart, state management, database persistence, API integration, and organized UI/UX.
- Allow users to add, view, edit, delete, search, and filter expenses.
- Support expenses recorded in currencies different from the user's selected base currency.
- Show the exchange rate and conversion date used for each converted expense.
- Let users create monthly budgets and monitor spending progress.
- Provide visual insights into spending by category and month.
- Work offline for local expense management and previously cached exchange rates.
- Keep the implementation achievable by a team of at least eight students without requiring a custom backend.

### 2.3 Success Criteria

The MVP is successful when:

- A user can complete onboarding and select a base currency.
- A user can create, edit, delete, search, and filter expense records.
- Expense records persist after closing and reopening the application.
- A user can retrieve exchange rates from the API and use them in the converter.
- A foreign-currency expense can be converted to the base currency when a rate is available.
- The exact rate and rate date used for a saved expense are retained with that expense.
- A user can create and monitor an overall monthly budget and category budgets.
- Dashboard and analytics values update after transaction changes.
- Loading, empty, error, and offline states are handled gracefully.
- The app can be run from the public GitHub repository using the documented setup instructions.

## 3. Target Users and Main Use Cases

### 3.1 Target Users

- University students who want to track day-to-day spending.
- People who receive, spend, or compare money in more than one currency.
- Travelers who want to record expenses made in a foreign currency.
- Users who want a simple monthly budget and spending overview.

### 3.2 Main Use Cases

1. A student records a 120 EGP food expense and sees it included in the monthly total.
2. A user records a 10 USD online purchase; CurrencyWise retrieves a USD-to-EGP reference rate and saves the calculated EGP equivalent.
3. A user opens the converter to check how much 50 USD is worth in EGP.
4. A user sets a monthly overall budget and a separate food budget, then monitors progress.
5. A user checks a chart to discover which categories account for most monthly expenses.
6. A user opens the application without internet access and can still browse, add, edit, and delete local expenses.

## 4. Scope

### 4.1 MVP — Must Have

- First-launch onboarding and base-currency selection.
- Local settings storage.
- Dashboard with monthly spending summary, budget progress, and recent expenses.
- Expense creation, editing, deletion, details, and local persistence.
- Expense categories, including predefined categories.
- Multi-currency expense entry.
- Frankfurter API v2 integration for latest and historical reference rates.
- Currency converter screen.
- Local exchange-rate caching and offline fallback.
- Monthly overall budgets and per-category budgets.
- Transaction history search and filters.
- Analytics with category and monthly charts.
- Light and dark themes (system theme may be supported).
- Clear loading, empty, validation, API error, and offline states.
- Basic CSV export of expense records.
- Unit, widget, and core integration tests.
- Public GitHub repository and project documentation.

### 4.2 Optional Enhancements — Only After the MVP Is Stable

- Arabic localization and full right-to-left layout.
- Custom expense categories with custom icons and colors.
- Recurring expenses.
- Receipt image attachments.
- PIN or biometric app lock.
- Budget reminder notifications.
- More advanced charts and custom date-range reports.
- Cloud backup or synchronization through Firebase/Supabase.

### 4.3 Explicitly Out of Scope

The following are not required for the course MVP and should not delay it:

- Building a custom backend or REST API.
- User registration, passwords, or remote authentication.
- Multi-device synchronization.
- Bank account linking or automatic bank transactions.
- Real-time stock, cryptocurrency, or trading prices.
- Financial advice, investment recommendations, or tax calculations.
- Payment processing or money transfers.
- Claims that reference exchange rates are identical to a bank's cash, card, or remittance rate.

## 5. Functional Requirements

Priority definitions:

- **P0:** Essential for a working submission and demonstration.
- **P1:** Important for a polished MVP; implement after P0.
- **P2:** Optional enhancement.

### 5.1 Onboarding and Settings

| ID | Requirement | Priority |
|---|---|---|
| ONB-01 | Show a welcome/onboarding screen on first launch. | P0 |
| ONB-02 | Let the user select a base/reporting currency before using the dashboard. | P0 |
| ONB-03 | Use EGP as the suggested default currency, without forcing it. | P0 |
| ONB-04 | Load the supported currency list from the API and keep a small built-in fallback list for offline setup. | P1 |
| ONB-05 | Save onboarding completion and the selected base currency locally. | P0 |
| SET-01 | Let the user switch between light, dark, and system themes. | P1 |
| SET-02 | Show the application version and exchange-rate provider attribution. | P1 |
| SET-03 | Provide a confirmation-protected option to delete all local app data. | P1 |
| SET-04 | Allow CSV export of locally stored expenses. | P1 |
| SET-05 | Explain that changing the base currency after expenses have been recorded is restricted in the MVP. | P0 |

**Base currency rule:** The base currency is selected during onboarding and is treated as the reporting currency for the user's expense history. To avoid mixing old and new reporting currencies, the MVP should not silently change it after transactions exist. The Settings screen may allow a change only when there are no saved transactions. If data already exists, show an explanation and direct the user to export and clear data before starting with another base currency. Recalculating every historical transaction after a base-currency change is a future enhancement.

### 5.2 Dashboard

| ID | Requirement | Priority |
|---|---|---|
| DASH-01 | Display total spending for the current month in the selected base currency. | P0 |
| DASH-02 | Display the current month's overall budget and percentage used, when a budget exists. | P0 |
| DASH-03 | Display a small category spending summary. | P1 |
| DASH-04 | Display the latest five expense records. | P0 |
| DASH-05 | Provide a prominent Add Expense action. | P0 |
| DASH-06 | Provide shortcuts to Currency Converter, Budgets, and Analytics. | P1 |
| DASH-07 | Show a notice when some expenses have not yet been converted to the base currency. | P0 |
| DASH-08 | Show the last successful exchange-rate update time/date where relevant. | P1 |
| DASH-09 | Refresh dashboard values after adding, editing, or deleting an expense. | P0 |

### 5.3 Expense Management

| ID | Requirement | Priority |
|---|---|---|
| EXP-01 | Create an expense with title, amount, currency, category, and transaction date. | P0 |
| EXP-02 | Allow an optional note or description. | P1 |
| EXP-03 | Allow editing a saved expense. | P0 |
| EXP-04 | Allow deleting an expense after a confirmation dialog. | P0 |
| EXP-05 | Display the original amount and currency on every expense record. | P0 |
| EXP-06 | Display the base-currency equivalent when conversion is available. | P0 |
| EXP-07 | Save the exchange rate, rate date, and provider used for the conversion. | P0 |
| EXP-08 | Keep the original transaction amount unchanged when exchange rates are refreshed later. | P0 |
| EXP-09 | Validate required fields and reject zero or negative amounts. | P0 |
| EXP-10 | Display expenses in reverse chronological order by default. | P0 |
| EXP-11 | Allow search by title or note. | P1 |
| EXP-12 | Filter by category, currency, and date range. | P1 |
| EXP-13 | Allow sorting by newest, oldest, highest amount, and lowest amount. | P1 |
| EXP-14 | Save expenses locally so they remain available after an app restart. | P0 |
| EXP-15 | Allow an expense to be saved with a pending conversion status when no exchange rate is available. | P0 |
| EXP-16 | Provide a retry action for pending conversions when internet access returns. | P1 |

#### Expense Form Fields

| Field | Type | Required | Rules |
|---|---|---|---|
| Title | String | Yes | 2–60 characters; trim surrounding whitespace. |
| Amount | Decimal input | Yes | Must be greater than zero; use the selected currency's supported fraction digits. |
| Currency | ISO currency code | Yes | Must exist in the supported or built-in fallback currency list. |
| Category | Category ID | Yes | Must refer to an existing category. |
| Transaction date | Local calendar date | Yes | Default to today; future dates may be allowed but should be visually marked. |
| Note | String | No | Maximum 250 characters. |

**Conversion behavior:**

- If the expense currency equals the base currency, use a rate of `1` and mark the conversion as successful.
- Otherwise, try to obtain a rate for the transaction date.
- Save the rate and its observation date as a snapshot with the expense.
- Calculate and store the base-currency equivalent at the time the expense is saved.
- If no rate is available because of network/API failure and no suitable cached rate exists, save the expense as `pending` with its original amount and currency. Exclude it from base-currency totals until successfully converted, and clearly communicate this in the dashboard and transaction list.
- A retry must update only the conversion fields; it must not change the original amount, title, date, or category.

### 5.4 Currency Converter

| ID | Requirement | Priority |
|---|---|---|
| CONV-01 | Allow users to select a source and target currency. | P0 |
| CONV-02 | Allow users to enter an amount and calculate the converted result. | P0 |
| CONV-03 | Provide a swap-currencies action. | P0 |
| CONV-04 | Show the exchange rate used and its observation date. | P0 |
| CONV-05 | Use the API for online rate retrieval and a cached rate when offline. | P0 |
| CONV-06 | Display a clear empty/loading/error/offline state. | P0 |
| CONV-07 | Support common currencies including EGP, USD, EUR, GBP, SAR, and AED when the provider reports them as available. | P0 |
| CONV-08 | Show that the result is an indicative reference conversion, not a guaranteed bank or cash-exchange quote. | P0 |

### 5.5 Budgets

| ID | Requirement | Priority |
|---|---|---|
| BUD-01 | Allow a user to create an overall budget for a selected month. | P0 |
| BUD-02 | Allow a user to create a budget for a specific category and month. | P1 |
| BUD-03 | Allow budgets to be edited or deleted. | P0 |
| BUD-04 | Show spent amount, budget amount, remaining amount, and percentage used. | P0 |
| BUD-05 | Change progress indicator appearance when spending is near or over the budget limit. | P1 |
| BUD-06 | Calculate budget usage using successfully converted expenses in the selected base currency. | P0 |
| BUD-07 | Clearly show when pending conversions mean the spending total may be incomplete. | P0 |
| BUD-08 | Use the transaction's saved base-currency snapshot for budget calculations. | P0 |

### 5.6 Analytics and Reports

| ID | Requirement | Priority |
|---|---|---|
| ANA-01 | Show total spending by category for a selected month. | P0 |
| ANA-02 | Show spending over time for at least the last six months. | P1 |
| ANA-03 | Show a comparison between the current month and the previous month. | P1 |
| ANA-04 | Show the highest-spending category. | P1 |
| ANA-05 | Allow month selection. | P1 |
| ANA-06 | Use `fl_chart` for at least one chart type. | P1 |
| ANA-07 | Exclude pending conversions from converted totals and show a visible incomplete-data notice. | P0 |
| ANA-08 | Display all report totals in the user's selected base currency. | P0 |

### 5.7 Local Data and Offline Behavior

| ID | Requirement | Priority |
|---|---|---|
| DATA-01 | Store expenses, categories, budgets, and exchange-rate cache in SQLite. | P0 |
| DATA-02 | Store lightweight app preferences locally. | P0 |
| DATA-03 | Make expense CRUD operations available without an internet connection. | P0 |
| DATA-04 | Show cached rates and their dates when the API is unavailable. | P0 |
| DATA-05 | Never present a cached rate as live/current; show its actual observation date. | P0 |
| DATA-06 | Show an actionable message when no online or cached rate exists. | P0 |
| DATA-07 | Do not send expense titles, notes, categories, or amounts to the exchange-rate API. | P0 |

## 6. Information Architecture and Navigation

### 6.1 Main Navigation

Use Flutter's built-in **`Navigator`** for screen-to-screen navigation. Do not add `go_router`, `auto_route`, or another routing package.

Use a four-destination bottom navigation bar:

1. **Home** — dashboard and quick actions.
2. **Transactions** — searchable expense history.
3. **Insights** — budgets and analytics.
4. **Settings** — preferences and data management.

Implementation rules:

- Build the main application shell with `Scaffold`, `NavigationBar` (or `BottomNavigationBar` if the team prefers the older Material widget), and an `IndexedStack` controlled by the selected tab index. This preserves each tab's current UI state while switching tabs.
- Open secondary screens such as Add/Edit Expense, Expense Details, and Currency Converter with `Navigator.push(context, MaterialPageRoute(...))`.
- Return with `Navigator.pop(context, result)` when a screen needs to return a result to the previous screen.
- Use `showDialog` for confirmations and `showModalBottomSheet` for compact selectors or filters.
- Keep navigation decisions in UI callbacks or small navigation helper methods. Cubits should manage feature state and business operations, not hold `BuildContext` or perform navigation directly.
- After a successful operation, use `BlocListener`/`BlocConsumer` to react to state changes (for example, show a SnackBar or pop the form). Do not navigate from inside a Cubit.
- Show onboarding before the main shell when setup is incomplete. After onboarding is saved, replace the onboarding screen with the shell using `Navigator.pushReplacement` or an equivalent root navigation operation.

A prominent floating action button or central Add button should open the Add Expense form from the main application shell. The Currency Converter is accessible from a dashboard shortcut and an Insights shortcut.

### 6.2 Screen Inventory

| Screen | Main purpose | Key components |
|---|---|---|
| Splash | Initialize app and load local preferences. | Logo, progress indicator. |
| Onboarding | Introduce the app and choose a base currency. | Welcome text, currency selector, continue button. |
| Home / Dashboard | Show current spending at a glance. | Monthly total card, budget progress, category summary, recent expenses, shortcuts. |
| Transactions | Browse and manage expenses. | Search field, filter chips, date groups, transaction cards, empty state. |
| Add / Edit Expense | Record or update an expense. | Title, amount, currency selector, category selector, date picker, note, converted preview, save button. |
| Expense Details | Inspect one expense. | Original amount, base equivalent, category, date, note, rate metadata, edit/delete actions. |
| Currency Converter | Convert between two currencies. | Amount field, source and target selectors, swap button, result card, rate/date label. |
| Budgets | Manage monthly spending limits. | Month selector, overall budget card, category budget cards, progress bars, add/edit actions. |
| Analytics | Explore spending patterns. | Date/month selector, category chart, monthly trend chart, comparison cards. |
| Settings | Configure app preferences and manage data. | Theme, base currency status, export, clear data, about/provider information. |

## 7. UI/UX Design Specification

### 7.1 Design Principles

- **Clarity first:** financial values must be readable at a glance.
- **Consistent hierarchy:** screen title, key figure, supporting information, then actions.
- **Low-friction entry:** adding an expense should take as few steps as possible.
- **Trustworthy data display:** always distinguish original amounts, converted amounts, and exchange-rate dates.
- **Useful feedback:** every save, delete, refresh, and failed request must produce understandable feedback.
- **Accessible controls:** touch targets should be comfortable, text should have sufficient contrast, and color must not be the only way to communicate status.

### 7.2 Visual Direction

Use a modern, calm personal-finance visual style. Avoid a crowded banking dashboard or excessive gradients.

Suggested design tokens (the team may adjust them consistently):

| Token | Suggested value | Usage |
|---|---|---|
| Primary | `#2563EB` | Main actions, selected navigation, links. |
| Dark text | `#0F172A` | Main headings and values. |
| Secondary text | `#64748B` | Labels and supporting information. |
| App background | `#F8FAFC` | Main light-theme background. |
| Surface | `#FFFFFF` | Cards and sheets. |
| Success | `#16A34A` | Under-budget/success states. |
| Warning | `#D97706` | Near-budget and stale-rate warnings. |
| Danger | `#DC2626` | Over-budget, destructive actions, validation errors. |
| Border | `#E2E8F0` | Dividers and card outlines. |

- Use a consistent spacing scale based on 4 or 8 logical pixels.
- Use rounded cards (approximately 16–20 px radius) and restrained shadows.
- Use a readable typeface such as Inter, or the platform default if external font loading is undesirable.
- Use icons consistently; do not mix unrelated icon styles.
- Build reusable components for currency amounts, transaction rows, budget progress, empty states, and error states.
- Support small Android screens without horizontal overflow.

### 7.3 Dashboard Layout

Recommended vertical order:

1. Header: greeting or `Good morning`, app name/logo, and settings shortcut.
2. Main summary card: `Total spent this month`, amount in base currency, and month label.
3. Budget card: overall budget, remaining amount, and progress bar.
4. Quick actions: `Add Expense`, `Convert`, and `Budgets`.
5. Spending by category: compact horizontal bars or category chips.
6. Recent transactions: latest five records with category icon, title, date, and amount.
7. Small data-quality banner if one or more conversions are pending or stale.

Do not show a fake account balance because the MVP tracks expenses, not bank balances or income.

### 7.4 Transaction List and Cards

Each transaction card should show:

- Category icon and category name.
- Expense title.
- Transaction date.
- Original amount and currency.
- Base equivalent below it when available.
- A small `Conversion pending` or `Rate date: YYYY-MM-DD` label when applicable.

The list should have distinct empty states for no expenses at all and no results for the active filters.

### 7.5 Add Expense Form

- Put the amount field near the top and make it visually prominent.
- Display the selected currency code beside the amount input.
- Use a searchable currency bottom sheet rather than a very long drop-down.
- Use a category grid or compact selector with icon and label.
- Default the date to today.
- Keep the note field optional and visually secondary.
- Show a live base-currency estimate when a rate is available; label it as an estimate until saved.
- Disable the Save button while validation or save operations are in progress.
- On success, close the form and refresh the relevant dashboard, transaction-list, budget, and analytics Cubits (or reload their data from their repositories).

### 7.6 Currency Converter Layout

- Source currency and amount at the top.
- Swap button between source and target currency selectors.
- Result amount in a visually prominent card.
- Rate line such as `1 USD = X EGP`.
- Observation date and provider label.
- Small disclaimer: `Reference rates are indicative and may differ from bank or cash-exchange rates.`
- Refresh action and offline/cached badge.

### 7.7 Budgets and Analytics

- Use progress bars with text labels, not color alone.
- Clearly label the period (for example, `December 2026`).
- Show amount spent, limit, and amount remaining.
- Use a donut/pie chart for category distribution and a bar or line chart for monthly trends.
- Include chart legends and labels; do not rely only on touch interaction to explain the data.
- If pending transactions exist, show `Totals exclude N expenses awaiting conversion` near the chart.

### 7.8 UX States

Every API-backed or database-backed screen must account for:

- Initial loading.
- Successful data display.
- Empty data.
- Network unavailable.
- API timeout or server error.
- Unsupported currency or missing rate.
- Cached data available.
- Form validation failure.
- Save/update/delete in progress.
- Successful save/update/delete.

Messages should explain what happened and what the user can do next. Avoid exposing raw exception text to the user.

## 8. Technical Architecture

### 8.1 Recommended Stack

| Area | Technology | Purpose |
|---|---|---|
| Language | Dart | Application logic and models. |
| UI framework | Flutter | Android-first cross-platform application. |
| State management | **Cubit via `flutter_bloc`** | Feature-level state, asynchronous loading, UI reactions, and testable business-operation coordination. |
| Architecture | Feature-first + layered architecture | Separate screens/widgets, Cubits, repositories, and data sources. |
| Local database | SQLite through `sqflite` | Persistent expenses, categories, budgets, and exchange-rate cache. |
| Lightweight preferences | `shared_preferences` | Theme, onboarding completion, and simple settings. |
| HTTP client | **`http` package** | REST requests to Frankfurter, request timeouts, and testable API access. |
| Navigation | **Flutter built-in `Navigator` + `MaterialPageRoute`** | Push/pop navigation without a third-party routing package. |
| Charts | `fl_chart` | Category and monthly spending charts. |
| Formatting | `intl` | Date, number, and currency formatting. |
| Decimal calculations | `decimal` | Avoid unnecessary floating-point rounding errors in money calculations. |
| IDs | `uuid` | Unique transaction/category/budget identifiers. |
| CSV | `csv` | Generate CSV export content. |
| File access/share | `path_provider`, `share_plus` | Save and share CSV exports. |
| Tests | `flutter_test`, `integration_test`, `bloc_test`, `mocktail` | Unit, Cubit, widget, and integration testing. |
| Version control | Git + GitHub | Public repository and team collaboration. |

**Dependency policy:** Use the latest stable package versions compatible with the installed stable Flutter SDK at project setup. Commit `pubspec.lock` so all team members use the same resolved dependency versions. Do not copy old version numbers from tutorials without checking compatibility. `flutter_bloc` provides the Flutter widgets and Cubit integration. Its `BlocProvider` is the mechanism for exposing Cubits to widgets; it does not mean the team is adopting the separate Provider state-management approach. Do not add a second state-management package such as Provider, GetX, or Riverpod for application state.

**Suggested package installation commands** (run from the Flutter project root; adjust only if a package is incompatible with the installed SDK):

```bash
flutter pub add flutter_bloc http sqflite shared_preferences fl_chart intl decimal uuid csv path_provider share_plus
flutter pub add --dev bloc_test mocktail
```

`flutter_test` is included with the Flutter SDK template. Add or configure `integration_test` using the Flutter SDK instructions for the target device/platform.

### 8.2 Why Cubit Is the Selected State Management Approach

The team has studied Provider, Bloc, GetX, and Cubit. For CurrencyWise, use **Cubit** from the `flutter_bloc` package.

| Option | Strength | Why it is or is not the best fit here |
|---|---|---|
| Provider | Simple dependency/state exposure and a relatively small learning curve. | Suitable for small apps, but the team would need to establish its own conventions for feature states, loading/error handling, and coordinating larger async workflows. |
| Bloc | Explicit event-to-state flow and strong structure for complex event-driven workflows. | A good option for highly complex flows, but defining event classes for routine actions such as loading, adding, editing, and deleting expenses introduces more code than this MVP needs. |
| GetX | Compact APIs and combined utilities for state, navigation, and dependency management. | Convenient, but it introduces a broader framework than the course requires and would overlap with the team's decision to use Flutter's normal Navigator. |
| **Cubit (selected)** | Method-driven state changes with explicit state objects; part of the same bloc ecosystem and works with `flutter_bloc` widgets. | Best balance for a medium-sized coursework app: structured and testable without requiring a separate event class for every button action. |

**Important distinction:** Cubit is not a separate competing package from Bloc. It is a simpler state-management component in the Bloc ecosystem. `flutter_bloc` supplies widgets such as `BlocProvider`, `BlocBuilder`, `BlocListener`, and `BlocConsumer` that work with both Cubit and Bloc. Use Cubit for this project; do not implement full Bloc event classes unless the team and instructor later agree that a particular workflow genuinely needs event-driven handling.

### 8.3 Architecture Pattern

Use a simple feature-first layered architecture:

```text
Presentation Layer
  Screens / Widgets
       |
  Cubits + Immutable Feature States
       |
Domain / Shared Logic (only where useful)
  Models / Validation / Money & Budget Calculations
       |
Data Layer
  Repositories
    |                         |
  Local Data Sources        Remote Data Sources
  SQLite                    Frankfurter API Service
  Shared Preferences        package:http Client
```

Responsibilities:

- **Screens/widgets:** render the current state and forward user actions to the relevant Cubit. Do not put SQL, HTTP, or complex calculations in `build()` methods.
- **Cubits:** expose a feature's current state and methods such as `load()`, `addExpense()`, `updateExpense()`, `deleteExpense()`, `refreshRates()`, and `saveBudget()`. Call repositories, then `emit()` a new state for loading, success, empty, or failure conditions.
- **States:** be immutable and describe what the screen needs to render. Prefer clear states or a state class with explicit status/data/error fields; avoid storing a `BuildContext` or widget references in state.
- **Repositories:** act as the source of truth, coordinate local and remote data, cache rates, and apply fallback rules.
- **Services/data sources:** execute low-level SQLite, preferences, and HTTP operations.
- **Models:** typed application data structures with parsing/serialization where appropriate.

Do not add a large Clean Architecture/use-case layer everywhere. Add a use case only when a business rule is complex or reused by multiple features.

### 8.4 Cubit Implementation Rules

Cubit must be used for real application state, not merely added as a dependency.

Use `flutter_bloc` and organize one Cubit around each feature or closely related screen flow. Suggested Cubits:

| Cubit | Main responsibilities | Example methods |
|---|---|---|
| `AppStartupCubit` | Read local preferences and decide whether to show onboarding or the main shell. | `initialize()` |
| `SettingsCubit` | Theme preference, selected base currency display, and settings updates. | `loadSettings()`, `changeTheme()` |
| `DashboardCubit` | Current-month totals, budget summary, category preview, recent expenses, and pending-conversion notice. | `loadDashboard()`, `refreshDashboard()` |
| `TransactionsCubit` | Expense history, search, sorting, category/currency/date filters, and delete refresh. | `loadTransactions()`, `applyFilters()`, `deleteExpense()` |
| `ExpenseFormCubit` | Form validation, conversion preview, create/update operation, and save status. | `validate()`, `previewConversion()`, `saveExpense()` |
| `CurrencyConverterCubit` | Selected currencies, amount, rate loading, result, and swap action. | `convert()`, `swapCurrencies()`, `refreshRate()` |
| `BudgetsCubit` | Overall/category budget loading, creation/editing, and progress. | `loadBudgets()`, `saveBudget()`, `deleteBudget()` |
| `AnalyticsCubit` | Category and monthly aggregations for the selected period. | `loadAnalytics()`, `changePeriod()` |

Implementation requirements:

- Use `BlocProvider`/`MultiBlocProvider` to create and expose Cubits to the relevant widget subtree.
- Use `BlocBuilder` to rebuild only the widgets that need the latest state.
- Use `BlocListener` for one-time effects such as showing a SnackBar, displaying an error dialog, or returning from a successfully saved form.
- Use `BlocConsumer` only when a screen genuinely needs both rebuilding and one-time reactions; do not use it by default everywhere.
- Cubit methods should be named after user/domain actions, not UI widget names.
- Emit an explicit loading state before asynchronous work and a success/data or failure state afterward. Avoid leaving a screen permanently loading after an exception.
- Keep state immutable. Do not mutate lists or maps already held by a state; create new collections when updating them.
- Catch repository exceptions inside Cubits or translate them through a shared error mapper. Show user-friendly messages rather than raw exception text.
- Inject repositories into Cubit constructors. Do not create a database connection or HTTP client inside a Cubit.
- Close Cubits automatically through `BlocProvider` when their owning widget subtree is disposed. Do not manually close a Cubit still owned by a `BlocProvider`.
- After a successful database mutation, reload or update every affected feature Cubit. For example, after saving an expense, refresh the dashboard, transaction history, budgets, and analytics. Prefer a clearly documented refresh flow over duplicating database data in many Cubits.
- Do not call `Navigator` from a Cubit. Navigation is a presentation concern and should be triggered by a `BlocListener` or the UI after observing a successful state.
- Keep repositories as the source of truth; Cubits should not become a second database.

A typical Cubit interaction should follow this flow:

```text
User taps Save
      |
ExpenseFormCubit.saveExpense()
      |
Emit Saving state
      |
ExpenseRepository.saveExpense(...)
      |
SQLite write + conversion snapshot
      |
Emit SaveSuccess state (or SaveFailure state)
      |
BlocListener shows feedback and closes the form
      |
Dashboard / Transactions / Budgets / Analytics reload from repositories
```

### 8.5 HTTP Client Rules

Use the `http` package, not Dio.

- Create one reusable `http.Client` and inject it into `FrankfurterApiService`.
- Build request URLs with `Uri.https('api.frankfurter.dev', '/v2/...', queryParameters)` rather than concatenating unescaped strings.
- Use `client.get(uri).timeout(const Duration(seconds: 12))` (or an equivalent configured timeout) so the UI does not wait indefinitely.
- Check the HTTP status code before parsing the response body.
- Decode JSON with `dart:convert`; validate required keys and types before creating internal models.
- Convert timeout, network, non-success status, and parsing failures into clear application-level exceptions/results.
- Inject `http.Client` so unit tests can supply `MockClient` from `package:http/testing.dart`.
- Close the client when the app-level service is disposed. Do not create a new client for every converter keystroke.

### 8.6 Standard Navigator Rules

Use Flutter's built-in `Navigator` and `MaterialPageRoute`; no routing dependency is required for this app's straightforward navigation.

Example:

```dart
Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => const CurrencyConverterScreen(),
  ),
);
```

Use `Navigator.pop(context)` to return to the previous screen. For a result-returning screen, use a typed route result where appropriate. Use `pushReplacement` for completing onboarding. The main bottom-navigation shell should switch tabs with local selected-index state and `IndexedStack`, not push a new route every time a tab is tapped.

### 8.7 Suggested Project Structure

```text
currencywise/
├── android/
├── ios/                         # Keep generated platform folder if iOS is enabled
├── assets/
│   ├── icons/
│   └── images/
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart             # MaterialApp and app startup gate
│   │   ├── app_dependencies.dart # Creates repositories and shared services
│   │   └── theme/
│   │       ├── app_colors.dart
│   │       ├── app_theme.dart
│   │       └── app_spacing.dart
│   ├── core/
│   │   ├── constants/
│   │   ├── errors/
│   │   ├── formatting/
│   │   ├── utils/
│   │   └── widgets/
│   ├── data/
│   │   ├── database/
│   │   │   ├── app_database.dart
│   │   │   ├── database_migrations.dart
│   │   │   └── seed_data.dart
│   │   ├── local/
│   │   │   └── preferences_service.dart
│   │   └── remote/
│   │       ├── http_client.dart
│   │       └── frankfurter_api_service.dart
│   ├── features/
│   │   ├── onboarding/
│   │   │   ├── presentation/
│   │   │   │   ├── cubit/
│   │   │   │   └── screens/
│   │   ├── dashboard/
│   │   │   ├── presentation/
│   │   │   │   ├── cubit/
│   │   │   │   └── screens/
│   │   ├── transactions/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   │       ├── cubit/
│   │   │       └── screens/
│   │   ├── currency_converter/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   │       ├── cubit/
│   │   │       └── screens/
│   │   ├── budgets/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   │       ├── cubit/
│   │   │       └── screens/
│   │   ├── analytics/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   │       ├── cubit/
│   │   │       └── screens/
│   │   └── settings/
│   │       └── presentation/
│   │           ├── cubit/
│   │           └── screens/
│   └── shared/
│       ├── models/
│       └── widgets/
├── test/
│   ├── unit/
│   ├── cubit/
│   ├── widget/
│   └── fixtures/
├── integration_test/
├── docs/
│   ├── screenshots/
│   └── USER_GUIDE.md
├── .gitignore
├── analysis_options.yaml
├── pubspec.yaml
├── pubspec.lock
├── README.md
└── PRD.md
```

This structure is a recommendation, not a requirement to create empty folders. Keep the final structure understandable and avoid unnecessary nesting. Each feature's `cubit/` directory should contain its Cubit class and state class (for example, `transactions_cubit.dart` and `transactions_state.dart`). Repository implementations can remain in shared `data/` folders if they are used by multiple features.

## 9. API Integration Specification

### 9.1 Selected Provider

**Provider:** Frankfurter Exchange Rate API  
**API version:** v2  
**Base URL:** `https://api.frankfurter.dev`  
**Authentication:** No API key required for the public API.  
**Currency coverage:** Includes EGP and common international currencies; the app must still handle unavailable pairs gracefully.  
**Official documentation:** https://frankfurter.dev/

The provider returns reference exchange rates from central banks and other official sources. Rates are not guaranteed to match a bank's card rate, cash-exchange rate, remittance rate, or rate at the exact moment of a purchase. The app must describe them as **reference/indicative rates**.

### 9.2 Endpoints Used

| Purpose | HTTP request | Usage |
|---|---|---|
| Latest rates for a base currency | `GET /v2/rates?base=USD&quotes=EGP,EUR,GBP` | Converter and latest rate lookup. |
| One currency pair | `GET /v2/rate/USD/EGP` | Fetch one pair without downloading unnecessary currencies. |
| Historical rates for a date | `GET /v2/rate/USD/EGP?date=2026-12-01` | Convert an expense using its transaction date. |
| Historical rate series | `GET /v2/rates?from=2026-11-01&to=2026-11-30&base=USD&quotes=EGP` | Optional support for historical charts or finding a previous available observation. |
| Supported currencies | `GET /v2/currencies` | Populate searchable currency selectors. |

The exact date and response behavior must be verified against the live API during implementation. If an exact historical observation is unavailable (for example, a non-publication day), request a short preceding date range and choose the most recent observation whose date is not later than the transaction date. Never silently use a future observation for a past expense.

### 9.3 API Response Mapping

The v2 rates endpoint returns rate records containing fields equivalent to:

- `date`: observation date.
- `base`: base currency code.
- `quote`: target currency code.
- `rate`: numeric reference rate.

Map the provider response to an internal model rather than allowing API JSON to flow directly into widgets.

Example internal model:

```dart
class ExchangeRate {
  final String fromCurrency; // Original/source currency sent as API `base`.
  final String toCurrency;   // Target/reporting currency sent as API `quote`.
  final String rate; // Target units per one source unit; decimal text.
  final DateTime observationDate;
  final DateTime fetchedAt;
  final String provider;
}
```

### 9.4 API Service Contract

Suggested methods:

```dart
abstract class ExchangeRateDataSource {
  Future<ExchangeRate> getLatestRate({
    required String base,
    required String quote,
  });

  Future<ExchangeRate> getRateForDate({
    required String base,
    required String quote,
    required DateTime date,
  });

  Future<List<CurrencyInfo>> getSupportedCurrencies();
}
```

The concrete `FrankfurterApiService` should:

- Use an injected `http.Client` and construct requests with `Uri.https`.
- Apply a request timeout (suggested default: 12 seconds) with `Future.timeout` or an equivalent wrapper.
- Validate HTTP status codes and response fields.
- Parse numeric rates safely into decimal strings/Decimal values.
- Convert HTTP/API errors into application-level error types.
- Avoid logging personal expense data.
- Avoid sending expense amounts, titles, notes, or category names to the API.

### 9.5 Repository and Cache Strategy

The `ExchangeRateRepository` must coordinate the API and local SQLite cache.

Recommended lookup order:

1. If source currency and target currency are identical, return rate `1` without an API request.
2. Check SQLite for a suitable cached rate for the pair and requested date.
3. If a suitable cached rate exists and is sufficiently fresh for a latest-rate request, use it.
4. Otherwise, request the rate from Frankfurter.
5. Save the successful response in the exchange-rate cache.
6. If the API fails, use the best suitable cached rate and mark it as cached/stale in the UI.
7. If neither API nor cache can provide a valid rate, return a typed `RateUnavailable` result. For expense creation, save the transaction with a pending conversion status rather than losing the expense.

Suggested cache rules:

- Latest rates: treat a successful observation as fresh for a configurable period (suggested default: 6 hours), but always show the provider's observation date.
- Historical rates: cache the returned observation and reuse it for future lookups. Do not alter a saved expense's rate snapshot when a new API result arrives.
- Do not repeatedly request the same pair/date during one form session.
- Keep requests narrow by asking only for the required quote currency or currencies.

### 9.6 Error Handling

| Situation | App behavior |
|---|---|
| No internet | Try cache; otherwise show offline state and allow saving an expense as pending. |
| API timeout | Retry only when appropriate; use cache if possible. |
| HTTP 400/422 | Treat as invalid request or unsupported parameters; show a safe error message. |
| HTTP 404 / missing pair | Mark pair unavailable; do not invent a rate. |
| Empty/malformed response | Return parsing error and preserve existing local data. |
| Unsupported currency | Ask user to select another supported currency. |
| Cached rate is old | Display the observation date and stale/cached label. |

### 9.7 API Attribution and Disclaimer

Show a small source note in the converter and About/Settings screen:

`Exchange-rate reference data provided by Frankfurter (frankfurter.dev). Rates are indicative and may differ from bank, card, cash-exchange, or remittance rates.`

Do not describe the app as a real-time trading or financial-rate platform.

## 10. Database Design

### 10.1 Database Choice

Use **SQLite via `sqflite`**. It is sufficient for a single-device coursework MVP and satisfies the local database requirement. No Firebase or Supabase project is required.

Database file suggestion: `currencywise.db`  
Initial schema version: `1`

### 10.2 Tables

#### `categories`

| Column | Type | Rules |
|---|---|---|
| `id` | TEXT | Primary key. |
| `name` | TEXT | Not null. |
| `icon_key` | TEXT | Not null; maps to an app icon. |
| `color_hex` | TEXT | Not null; validated hex color. |
| `is_default` | INTEGER | 1 for seeded categories, 0 for custom categories. |
| `created_at` | TEXT | ISO-8601 timestamp. |

Seed categories:

- Food & Drinks
- Transportation
- Shopping
- Bills & Utilities
- Health
- Education
- Entertainment
- Travel
- Other

The team may start with predefined categories only. Custom-category CRUD is optional and should not block the core requirements.

#### `transactions`

| Column | Type | Rules |
|---|---|---|
| `id` | TEXT | Primary key; UUID. |
| `title` | TEXT | Not null. |
| `amount_minor` | INTEGER | Original amount in minor currency units; greater than zero. |
| `currency_code` | TEXT | Original ISO 4217 currency code. |
| `fraction_digits` | INTEGER | Number of minor-unit decimal places used for the original currency. |
| `category_id` | TEXT | Foreign key to `categories.id`. |
| `note` | TEXT | Nullable. |
| `occurred_on` | TEXT | Local calendar date in `YYYY-MM-DD` format. |
| `base_currency_code` | TEXT | Reporting currency used when this expense was saved. |
| `base_amount_minor` | INTEGER | Nullable; converted base amount in minor units. |
| `base_fraction_digits` | INTEGER | Reporting currency fraction digits. |
| `fx_rate` | TEXT | Nullable decimal text representing base-to-quote conversion factor as defined by the implementation. |
| `fx_rate_date` | TEXT | Nullable observation date `YYYY-MM-DD`. |
| `fx_provider` | TEXT | Nullable; e.g. `Frankfurter`. |
| `conversion_status` | TEXT | `converted` or `pending`. |
| `created_at` | TEXT | ISO-8601 UTC timestamp. |
| `updated_at` | TEXT | ISO-8601 UTC timestamp. |

**Rate direction rule:** For every expense, store `fx_rate` as the number of reporting/base-currency units per one original transaction-currency unit. Therefore, for a USD expense reported in EGP, request `/v2/rate/USD/EGP` and store the returned EGP-per-USD rate. In the API response, `base` is the original transaction currency and `quote` is the app's reporting currency. This direction must be used consistently in parsing, caching, calculations, and tests.

#### `budgets`

| Column | Type | Rules |
|---|---|---|
| `id` | TEXT | Primary key; UUID. |
| `month_key` | TEXT | Month in `YYYY-MM` format. |
| `scope_key` | TEXT | `overall` or a category ID; supports unique monthly scope. |
| `category_id` | TEXT | Nullable; null means overall budget. |
| `amount_minor` | INTEGER | Budget amount in base-currency minor units; greater than zero. |
| `currency_code` | TEXT | Base currency code at budget creation. |
| `created_at` | TEXT | ISO-8601 UTC timestamp. |
| `updated_at` | TEXT | ISO-8601 UTC timestamp. |

Create a unique index on `(month_key, scope_key)` to prevent duplicate overall/category budgets for the same month.

#### `exchange_rates`

| Column | Type | Rules |
|---|---|---|
| `id` | INTEGER | Primary key; auto-increment. |
| `base_code` | TEXT | Base currency code. |
| `quote_code` | TEXT | Quote currency code. |
| `rate` | TEXT | Decimal text. |
| `observation_date` | TEXT | Provider date `YYYY-MM-DD`. |
| `fetched_at` | TEXT | ISO-8601 UTC timestamp. |
| `provider` | TEXT | Provider name. |

Create a unique index on `(base_code, quote_code, observation_date)`.

### 10.3 Preferences

Store simple preferences in `shared_preferences`:

- `onboarding_completed`
- `base_currency_code`
- `theme_mode` (`system`, `light`, `dark`)
- `locale_code` (future localization support)

If the team prefers a single-source database design, preferences may instead be placed in a SQLite `app_settings` table. Do not store large or relational data in shared preferences.

### 10.4 Money and Rounding Rules

- Never store a formatted value such as `EGP 1,200.50` as the source of truth.
- Store original amounts in integer minor units plus the currency's fraction digits.
- Store exchange rates as decimal text.
- Use the `decimal` package for multiplication and rounding.
- Round the converted result to the target/base currency's supported fraction digits using a documented rounding mode.
- Keep the original amount and currency unchanged.
- Keep a conversion snapshot with each expense so historical totals remain stable.
- Use one shared currency-formatting utility for all screens.

For a currency with two decimal places, `amount_minor = 12345` represents `123.45`. A currency with zero or three fraction digits must be formatted using its actual supported precision. Keep a small tested currency-precision map for the MVP, defaulting cautiously only when metadata does not provide precision.

### 10.5 Relationships and Indexes

- One category can be referenced by many transactions.
- One month can contain one overall budget and multiple category budgets.
- Exchange-rate cache rows are independent records queried by currency pair and observation date.
- Add indexes on `transactions(occurred_on)`, `transactions(category_id)`, `transactions(currency_code)`, and `exchange_rates(base_code, quote_code, observation_date)`.
- Use foreign-key constraints where supported and enable them when opening the SQLite database.

### 10.6 Example SQL Schema (Reference)

The implementation may adapt naming and migration style, but it should preserve the relationships and constraints described above.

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

CREATE UNIQUE INDEX idx_budget_month_scope
ON budgets(month_key, scope_key);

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

## 11. Core Business Logic

### 11.1 Creating an Expense

1. Validate title, amount, currency, category, and date.
2. Convert the amount from user decimal input to integer minor units using the selected currency precision.
3. Read the selected base currency.
4. If the transaction currency equals the base currency, save the transaction with rate `1`, base amount equal to original amount (after matching precision), and status `converted`.
5. Otherwise, request a historical rate for the transaction date through `ExchangeRateRepository`.
6. If the exact date has no observation, use the latest available observation on or before the transaction date (within the agreed fallback search window). Never use a rate from after the expense date.
7. If a rate is found, calculate the base amount using decimal arithmetic and store the amount, rate, rate date, provider, and status `converted` in one database transaction.
8. If no rate can be obtained, save the original expense with null base amount/rate fields and status `pending`.
9. Refresh the dashboard, transaction list, budget, and analytics Cubits from their repositories.

### 11.2 Editing an Expense

- Editing title, note, category, or date must not alter the original amount unless the user changes it.
- If amount, currency, transaction date, or base-relevant data changes, recalculate the conversion snapshot.
- If recalculation fails, preserve the edited original expense and set conversion status to pending rather than discarding the edit.
- Ask for confirmation before discarding unsaved form changes.

### 11.3 Deleting an Expense

- Ask for confirmation.
- Delete the row from SQLite.
- Refresh all derived totals and charts.
- Do not delete shared category or rate cache records as a side effect.

### 11.4 Budget Calculation

For a selected month:

- Include only expenses whose `occurred_on` falls within that month.
- Include only records with `conversion_status = 'converted'` and a non-null `base_amount_minor`.
- Sum the base-currency minor amounts.
- For a category budget, additionally filter by `category_id`.
- `remaining = budget - spent`; show zero remaining and over-budget amount separately when spent exceeds the limit.
- If pending expenses exist in the period, mark the total as incomplete.

### 11.5 Analytics Calculation

- Group converted expenses by category or month using the base-currency amount snapshot.
- Do not convert all historical expenses again whenever the API refreshes.
- Show pending conversion counts and avoid implying that incomplete totals are complete.
- Make sure deleted/edited transactions are reflected immediately after repository refresh.

## 12. Security, Privacy, and Data Handling

- The MVP does not require user accounts or a custom backend.
- Store app data locally in the device's application sandbox.
- Do not store passwords, bank credentials, card numbers, or payment information.
- Do not send transaction descriptions, amounts, categories, or personal notes to Frankfurter.
- API calls should contain only currency codes and date/range parameters needed to retrieve reference rates.
- Do not add unnecessary analytics or tracking SDKs.
- Keep local database files and generated exports out of public Git commits.
- Use a confirmation dialog for destructive actions such as clearing all app data.
- If CSV export is implemented, tell the user that the file may contain personal financial information and will be shared through the operating system's share sheet.

## 13. Non-Functional Requirements

| Area | Requirement |
|---|---|
| Performance | Local transaction lists and dashboard summaries should feel responsive for at least 1,000 locally stored expenses on a typical student Android device. |
| Reliability | A failed API request must not crash the app or delete locally saved expenses. |
| Offline support | Core expense CRUD, browsing, budgets, and cached-rate display must work offline. |
| Data integrity | Expense creation/editing and related conversion snapshot should be saved consistently. |
| Maintainability | Use feature-based organization, clear naming, and separation of UI/data concerns. |
| Testability | Business calculations and repositories should be testable without rendering the full app. |
| Accessibility | Provide readable contrast, scalable text, semantic labels, and adequate touch targets. |
| Compatibility | Prioritize Android; keep Flutter code platform-neutral where practical. |
| Responsiveness | Support common Android phone sizes and avoid overflow in portrait mode. |
| Privacy | No personal expense information should be sent to the exchange-rate provider. |

## 14. Testing Strategy

### 14.1 Unit Tests

Test pure business logic and repositories, including:

- Decimal parsing and amount-to-minor-unit conversion.
- Currency formatting and fraction digits.
- Exchange-rate conversion and rounding.
- Base-currency-equals-source-currency behavior.
- Transaction validation.
- Budget spent/remaining/percentage calculations.
- Monthly and category analytics calculations.
- API response parsing and malformed-response handling.
- Cache selection and historical date fallback logic.
- Pending conversion retry logic.

### 14.2 Cubit Tests

Use `bloc_test` to verify state transitions and repository interactions. Add tests for at least:

- `AppStartupCubit`: emits loading and then onboarding-required or ready state based on saved preferences.
- `DashboardCubit`: emits loading followed by dashboard data; emits a recoverable error state when repository loading fails.
- `ExpenseFormCubit`: validates invalid amounts, emits saving then success after a successful repository write, and emits failure without losing the form data when saving fails.
- `CurrencyConverterCubit`: emits a converted result for a successful rate response and a clear error/cached result when the API is unavailable.
- `BudgetsCubit`: reloads budget progress after a budget or expense change.
- `TransactionsCubit`: applies search/filter changes without mutating the repository's source data.

Mock repository interfaces with `mocktail`. Test Cubits without rendering widgets and ensure each asynchronous operation reaches a terminal state.

### 14.3 Widget Tests

Test at least:

- Onboarding currency selector.
- Add Expense form validation.
- Transaction card rendering for converted and pending records.
- Currency converter amount/result states.
- Budget progress display.
- Dashboard empty state and populated state.
- Theme switching if implemented.

### 14.4 Integration Tests

Automate the most important user journeys:

1. First launch → select EGP → open dashboard.
2. Add a local EGP expense → verify it appears in history and dashboard.
3. Add a USD expense with a mocked or controlled rate response → verify EGP equivalent and rate snapshot.
4. Close/relaunch app → verify expenses persist.
5. Create a monthly budget → verify progress updates after adding an expense.
6. Edit and delete an expense → verify totals and list update.
7. Simulate API failure → verify cached/pending behavior and no crash.

Do not make automated tests depend on a live public API. Mock API responses in unit/widget/integration tests; keep one manual live API check for the final demonstration.

### 14.5 Manual Acceptance Checklist

- App launches without errors on the target emulator/device.
- All required screens are reachable.
- A user can add an expense in EGP and in another supported currency.
- A converted expense shows its original amount, base amount, rate, and rate date.
- A pending expense is clearly identified and excluded from converted totals.
- Expense data remains after app restart.
- Search and filters work together correctly.
- Budgets reflect the selected month and category.
- Analytics reflect current local data.
- Converter swap action works.
- API failure does not block local expense tracking.
- Empty states and validation messages are understandable.
- No secrets, local database files, or personal exports are committed to GitHub.

## 15. GitHub and Collaboration Workflow

### 15.1 Repository Requirements

- Create a **public GitHub repository** named `currencywise` or `currencywise-flutter`.
- Upload the complete source code.
- Include `README.md`, `PRD.md`, and the simple course documentation.
- Include setup/run instructions and screenshots.
- Commit `pubspec.lock`.
- Add a `.gitignore` suitable for Flutter/Dart and exclude local exports, local databases, IDE files, build outputs, and secrets.
- Do not commit generated APKs unless the instructor specifically requests them.

### 15.2 Branching and Pull Requests

Recommended simple workflow:

- `main`: stable, runnable application.
- `develop`: integration branch (optional if the team wants a simpler workflow).
- Feature branches: `feature/dashboard`, `feature/transactions`, `feature/api`, etc.
- Each member opens a pull request for their work.
- At least one teammate reviews each pull request.
- Do not allow unrelated members to overwrite another member's files without coordination.
- Merge small, working changes frequently to reduce last-minute integration problems.

### 15.3 Commit Convention

Use clear commit messages, for example:

- `feat: add expense creation form`
- `feat: integrate Frankfurter exchange rates`
- `fix: handle unavailable historical rates`
- `test: add budget calculation tests`
- `docs: add setup and project guide`

## 16. Work Distribution for an 8-Member Team

The project should be split into clear deliverables, while every member remains responsible for understanding the complete application before the discussion.

| Member | Suggested ownership | Main deliverables |
|---|---|---|
| 1 — Team Leader / Integrator | Project setup, architecture, navigation, integration, release coordination. | Flutter skeleton, `flutter_bloc`/Cubit setup, standard Navigator flow, pull-request review, final runnable build. |
| 2 — UI/UX and Design System | Theme, reusable widgets, onboarding, shared visual components. | Theme tokens, reusable cards/fields/buttons, onboarding UI, UI consistency review. |
| 3 — Dashboard | Home screen and dashboard calculations/presentation. | Monthly total, recent expenses, category preview, shortcuts, dashboard states. |
| 4 — Transactions | Expense form, history, details, edit/delete, validation. | Transaction screens, repository integration, search and filters. |
| 5 — API and Currency Converter | `http` client, Frankfurter service, rate models/cache integration, converter Cubit and UI. | API integration, parsing, timeout/error handling, converter screen, API tests. |
| 6 — Database and Data Layer | SQLite schema, migrations, seed categories, preferences, repository support. | Database initialization, CRUD methods, indexes, persistence tests. |
| 7 — Budgets and Analytics | Budget features, aggregation logic, charts. | Overall/category budgets, progress indicators, `fl_chart` reports, calculation tests. |
| 8 — QA, Documentation, and Release Support | Test plan, integration tests, user guide, screenshots, final QA. | Test cases, `USER_GUIDE.md`, project documentation, README support, release checklist. |

**Important:** These are ownership areas, not knowledge boundaries. All members must be able to explain the API flow, state management, database schema, main screens, and core business rules during the individual discussion.

## 17. Implementation Phases and Suggested Milestones

The team should adjust calendar dates to the course deadline. The order below is more important than the exact duration.

### Phase 1 — Foundation

- Create public GitHub repository.
- Create Flutter project and configure linting.
- Add core dependencies.
- Implement theme, app startup gate, Cubit setup, standard Navigator flow, and database initialization.
- Add seeded categories and onboarding.

**Exit condition:** App launches, onboarding saves base currency, and SQLite is ready.

### Phase 2 — Expense Tracking

- Implement transaction model and SQLite CRUD.
- Build Add/Edit Expense form.
- Build transaction list, details, search, and filters.
- Add local dashboard totals.

**Exit condition:** Expense CRUD and persistence work without the API.

### Phase 3 — API and Currency Conversion

- Implement the `http` client and Frankfurter API service.
- Implement API response models and repository/cache.
- Build currency converter.
- Integrate historical conversion into expense creation.
- Add pending conversion and retry states.

**Exit condition:** The app can convert supported currency pairs online and display cached/offline states correctly.

### Phase 4 — Budgets and Analytics

- Implement overall and category budget storage.
- Build budget screens and calculations.
- Implement category/month aggregations.
- Add charts and incomplete-data notices.

**Exit condition:** Budget and analytics values match the stored expense data.

### Phase 5 — Polish, Testing, and Submission

- Complete UI states and accessibility pass.
- Add unit, widget, and integration tests.
- Add CSV export if time allows after core functionality.
- Write README, user guide, and course documentation.
- Test on a clean emulator/device using the README instructions.
- Rehearse the live demonstration and individual discussion questions.

**Exit condition:** A clean clone of the public repository can be built and run, and the core acceptance checklist passes.

## 18. Live Demonstration Plan

Recommended 5–7 minute demonstration flow:

1. Launch CurrencyWise and show onboarding/base currency selection (EGP).
2. Open the dashboard and explain the monthly total and navigation.
3. Add a simple EGP expense (for example, Food & Drinks).
4. Add a foreign-currency expense (for example, USD) and show the returned EGP estimate.
5. Open the expense details and point out the original amount, base amount, exchange rate, and observation date.
6. Open the Currency Converter, convert an amount, and use the swap action.
7. Create a monthly budget and show its progress changing after an expense is added.
8. Open Insights and explain category/month charts.
9. Briefly explain that expenses are stored in SQLite and remain available offline; optionally demonstrate the cached/pending state using a controlled test scenario.

Use mock data or a pretested device state if network availability on the presentation day is uncertain. Do not rely on a live API request as the only way to show core app functionality.

## 19. Risks and Mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Public API is unavailable during the demo. | Currency conversion may fail live. | Cache rates, show last observation date, and prepare a controlled test fixture. |
| Public API rate differs from bank/cash rate. | User may misunderstand converted expense value. | Clearly label rates as indicative reference rates; show provider and observation date. |
| Historical rate not published on the exact date. | Expense cannot be converted exactly for that date. | Use the most recent available observation on or before the transaction date; otherwise mark pending. |
| Floating-point rounding errors. | Totals may differ by small amounts. | Use integer minor units and Decimal arithmetic. |
| Multiple members edit the same files. | Merge conflicts and integration delays. | Assign ownership, use feature branches, and review small pull requests. |
| Feature scope becomes too large. | MVP may not be completed. | Finish P0 requirements first; postpone optional enhancements. |
| App state is duplicated in multiple places. | Dashboard and charts may show stale totals. | Use repositories as the source of truth and explicitly reload or update dependent Cubits after writes. |
| Local data is lost when app is reinstalled. | User loses expense history. | Explain local-only storage in the app; CSV export is a useful backup option. |

## 20. Definition of Done

A feature is considered complete only when:

- It meets the relevant functional requirements in this PRD.
- It follows the shared design system and works on common phone sizes.
- It uses Cubit/controller logic rather than placing business logic in UI widgets.
- It reads/writes data through the repository/data layer.
- It has loading, success, empty, and error handling as applicable.
- It has relevant tests for its core logic or UI behavior.
- It does not introduce analyzer errors or unresolved build issues.
- It has been reviewed and merged into the integration branch/main branch.
- The responsible member can explain the feature and its interaction with the rest of the app.

## 21. Course Documentation Deliverable

In addition to this PRD, the team must prepare a short, organized course documentation file/PDF. It should include:

1. Project title: **CurrencyWise — Smart Currency & Expense Tracker**.
2. A brief explanation of the idea and its objective.
3. Main features and application functions.
4. Technologies and tools used.
5. Database and API overview.
6. Screenshots of the main application screens.
7. Role and contribution of each team member.
8. GitHub public repository link.

The first page must contain the project title and a student information table in the instructor's requested format. Keep the Grade column empty.

| Student Name | Section | Student Code | Grade |
|---|---|---|---|
| [Member 1] | [Section] | [Student Code] | |
| [Member 2] | [Section] | [Student Code] | |
| [Member 3] | [Section] | [Student Code] | |
| [Member 4] | [Section] | [Student Code] | |
| [Member 5] | [Section] | [Student Code] | |
| [Member 6] | [Section] | [Student Code] | |
| [Member 7] | [Section] | [Student Code] | |
| [Member 8] | [Section] | [Student Code] | |

## 22. Final Technical Decisions

To prevent implementation confusion, use the following decisions unless the team lead documents an agreed change:

- **Framework:** Flutter + Dart.
- **State management:** Cubit through `flutter_bloc`; do not mix Provider, GetX, Riverpod, or full Bloc event classes into the MVP.
- **Navigation:** Flutter's built-in `Navigator` with `MaterialPageRoute`, `push`, `pop`, and `pushReplacement`; no third-party router.
- **HTTP:** `http` package with an injected reusable `http.Client`; no Dio.
- **Database:** SQLite via `sqflite`.
- **Preferences:** `shared_preferences` for lightweight local settings only.
- **External API:** Frankfurter API v2.
- **Charts:** `fl_chart`.
- **Expense storage:** local-only in the MVP; no login or custom backend is required.
- **Default currency:** EGP is suggested for the demonstration.
- **Conversion integrity:** every converted expense stores a conversion snapshot (rate, observation date, provider, and converted amount).
- **Pending conversions:** remain visible and are excluded from converted totals until retried successfully.
- **Delivery priority:** complete P0 requirements before optional enhancements.

## 23. References

The following official documentation should be used during implementation. Always re-check the live documentation when selecting package versions or integrating the API.

1. **Frankfurter API — Official Documentation:** https://frankfurter.dev/  
   Covers latest rates, historical rates, time series, currency metadata, API errors, caching, and reference-rate limitations.
2. **Frankfurter Supported Currencies:** https://frankfurter.dev/currencies/  
   Lists tracked currencies and their historical coverage; EGP is included.
3. **Flutter — Guide to App Architecture:** https://docs.flutter.dev/app-architecture/guide  
   Covers views, view models, repositories, services, separation of concerns, and testability.
4. **Flutter — Testing Overview:** https://docs.flutter.dev/testing/overview  
   Covers unit tests, widget tests, and integration tests.
5. **Bloc / Cubit Documentation:** https://bloclibrary.dev/  
6. **flutter_bloc Package:** https://pub.dev/packages/flutter_bloc  
7. **http Package:** https://pub.dev/packages/http  
8. **Flutter Navigation and Navigator:** https://docs.flutter.dev/ui/navigation  
9. **sqflite Package:** https://pub.dev/packages/sqflite  
10. **fl_chart Package:** https://pub.dev/packages/fl_chart  
11. **intl Package:** https://pub.dev/packages/intl  
12. **decimal Package:** https://pub.dev/packages/decimal  
13. **shared_preferences Package:** https://pub.dev/packages/shared_preferences

---

**End of PRD — CurrencyWise v1.1**
