# CurrencyWise — Demo Day Playbook (5–7 Minute Presentation)

This guide gives the team the exact commands to pre-populate realistic data in the database and a step-by-step script for the live course demonstration (aligned with PRD Section 18).

---

## 1. Pre-Demo Database Seeding Commands

### Option A — Start at Onboarding (Recommended for Full Demo)
Seeds 12 transactions (last 6 months, EGP + USD + EUR + **1 pending USD expense**), 4 monthly budgets (Overall + Food & Drinks + Shopping over-limit + Transportation near-limit), and 4 cached exchange rates, while still showing the **Onboarding** screen first:

```bash
flutter run --dart-define=DEMO_SEED=true --dart-define=DEMO_SHOW_ONBOARDING=true
```

### Option B — Jump Straight to the Populated Dashboard
Seeds the same dataset and skips directly into the **Home Dashboard**:

```bash
flutter run --dart-define=DEMO_SEED=true
```

### Resetting Between Practice Runs
If you already ran the app once on the emulator and want a fresh re-seed:
1. Open **Settings → Delete All Local Data** (or uninstall/clear app storage on the emulator).
2. Re-run the `flutter run --dart-define=DEMO_SEED=true ...` command above.

> **Offline Safety:** Because `DEMO_SEED=true` also seeds cached exchange rates (`USD`, `EUR`, `GBP`, `SAR` → `EGP`) into SQLite, the Currency Converter and offline fallback work even if campus Wi-Fi is unavailable during the presentation.

---

## 2. Step-by-Step Live Demo Script (5–7 Minutes)

### Step 1 — Onboarding & Base Currency (`0:00 – 0:45`)
- **Show:** Launch the app with Option A.
- **Say:** *"CurrencyWise is an offline-first multi-currency expense tracker built with Flutter, Cubit, SQLite, and the Frankfurter API v2. On first launch, the user selects a reporting base currency—EGP by default."*
- **Action:** Tap **Get Started** to enter the main 4-tab `IndexedStack` shell.

### Step 2 — Home Dashboard (`0:45 – 1:45`)
- **Show:** Monthly total card, Overall Monthly Budget progress bar, Top Categories, Recent 5 Expenses, and the yellow **Pending Conversion** notice.
- **Say:** *"Notice there is no fake bank balance—only verified converted spending for this month. One expense (`Airport Shuttle`) was recorded offline as `pending`, so it is excluded from totals until converted."*

### Step 3 — Add a Local & Foreign-Currency Expense (`1:45 – 3:00`)
- **Action 1:** Tap **Add Expense**, enter `120` EGP, Title `Campus Lunch`, Category `Food & Drinks`, and tap **Save Expense**. Point out how the Dashboard total and Food budget update immediately via `DataRefreshBus`.
- **Action 2:** Tap **Add Expense**, change currency to `USD`, enter `10`, Title `Study App`, Category `Education`. Show the **live EGP conversion preview** and tap **Save Expense**.

### Step 4 — Expense Details, Snapshot Integrity & Pending Retry (`3:00 – 4:00`)
- **Action 1:** Open `Transactions` tab, search `"Airport"`, and tap **Airport Shuttle (Offline)**.
- **Say:** *"Every converted expense stores an immutable FX snapshot (rate, observation date, provider, and base equivalent). For pending expenses, tapping **Retry Conversion** fetches the rate and updates only the conversion fields without altering the original amount."*
- **Action 2:** Tap **Retry Conversion** (if online) or show the saved rate metadata on `Cloud Hosting Subscription` (`18.50 USD` → `929.63 EGP` at `50.25`).
- **Briefly show:** Category/Currency/Sort filters in **Transactions**.

### Step 5 — Currency Converter (`4:00 – 4:45`)
- **Action:** Open **Currency Converter** from Home quick actions (or Insights top bar). Convert `50 USD` to `EGP`, tap **Swap**, and point out:
  - The **Live / Cached** badge and rate observation date (`DATA-05`).
  - The indicative reference-rate disclaimer (`CONV-08`).

### Step 6 — Budgets (`4:45 – 5:30`)
- **Action:** Open **Insights → Budgets**.
- **Show:**
  - `Overall Monthly Budget` (`On track`).
  - `Transportation` (`Near limit` warning at ≥ 80%).
  - `Shopping` (`Over budget` warning in red + text label).
- **Say:** *"Status never relies on color alone—each card shows exact spent, limit, remaining/over-budget amounts, and percentage used."*

### Step 7 — Analytics & Charts (`5:30 – 6:15`)
- **Action:** Switch to **Insights → Analytics**.
- **Show:**
  - Total spending & month-over-month percentage comparison.
  - Highest-spending category card.
  - `fl_chart` **PieChart** with legend and **6-Month Spending Trend BarChart**.

### Step 8 — Settings, Privacy & CSV Export (`6:15 – 7:00`)
- **Action:** Open **Settings**.
- **Show:**
  - Theme switcher (**System / Light / Dark**).
  - Locked base currency explanation (`SET-05`: prevents mixing reporting currencies once transactions exist).
  - Tap **Export Expenses to CSV** to show the privacy confirmation dialog (`PRD 12`), and point out Frankfurter attribution (`SET-02`).

---

## 3. Quick Instructor Q&A Talking Points

- **Why Cubit instead of Bloc/Provider/GetX?** Method-driven state transitions with immutable `Equatable` states—clean and testable without boilerplate event classes per button, while using standard `Navigator` + `MaterialPageRoute`.
- **How do you avoid floating-point rounding bugs?** Amounts are stored as integer minor units (`amount_minor`) + `fraction_digits`, rates as decimal strings, and conversions use `package:decimal` with `halfUp` rounding.
- **What happens if Frankfurter API is down?** Latest rates use a 6-hour SQLite cache and fall back to stale cached rates (clearly labeled with observation date). Historical lookups search a 7-day preceding range (`on or before` the expense date, never future dates), and if unavailable, the expense saves safely as `pending`.
- **Privacy:** Only currency codes and dates are sent to `api.frankfurter.dev`; titles, notes, categories, and amounts never leave the device.
