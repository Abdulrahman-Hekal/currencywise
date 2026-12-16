# CurrencyWise — Smart Currency & Expense Tracker

CurrencyWise is a client-side personal finance mobile application built with **Flutter and Dart**. It lets users track daily expenses across multiple currencies, convert amounts using the **Frankfurter Exchange Rate API v2**, monitor monthly overall and category budgets, and explore spending analytics offline-first with **SQLite**.

## Tech Stack

- **Framework:** Flutter (`3.50.2`) & Dart (`3.14.2`) using `package:material_ui/material_ui.dart`
- **State Management:** Cubit via `flutter_bloc` + `equatable`
- **Navigation:** Built-in Flutter `Navigator` (`MaterialPageRoute`, `IndexedStack` shell)
- **Local Persistence:** `sqflite` (`currencywise.db`) & `shared_preferences`
- **Exchange Rates:** `http` client + [Frankfurter API v2](https://frankfurter.dev/)
- **Money & Charts:** `decimal`, `intl`, `fl_chart`, `uuid`, `csv`, `path_provider`, `share_plus`

## Getting Started

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Project Documentation

- [`PRD_v1.1.md`](PRD_v1.1.md) — Product Requirements Document & Technical Specification
- [`docs/TEAM_AI_AGENT_GUIDE.md`](docs/TEAM_AI_AGENT_GUIDE.md) — Phase 2–9 consistency contracts, file ownership matrix, and AI-agent implementation guide
