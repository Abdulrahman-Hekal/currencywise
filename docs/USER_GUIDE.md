# CurrencyWise — User Guide

Welcome to **CurrencyWise**, a personal expense tracker and multi-currency converter built for everyday spending management, monthly budgeting, and offline-first reliability.

---

## 1. First Launch & Base Currency Setup

1. Launch **CurrencyWise**.
2. On the **Onboarding** screen, choose your **Base Reporting Currency** (`EGP` is selected by default; tap the selector to search any supported currency).
3. Tap **Get Started** to enter the main application.

> **Base Currency Rule:** All monthly totals, budgets, and analytics are reported in your selected base currency. Once expenses are recorded, the base currency is locked in **Settings** to avoid mixing currencies across history. To start fresh with another base currency, export your expenses to CSV and use **Delete All Local Data**.

---

## 2. Home / Dashboard

- **Monthly Total Card:** Shows total converted spending for the current month in your base currency.
- **Overall Monthly Budget:** Displays spent, remaining, and percentage used (or a prompt to create a budget).
- **Quick Actions:** One-tap shortcuts to **Add Expense**, **Currency Converter**, **Budgets**, and **Analytics**.
- **Spending by Category:** Visual preview of your top spending categories this month.
- **Recent Expenses:** Shows the latest 5 transactions; tap any item to inspect full details.
- **Pending Conversion Notice:** Alerts you whenever any expense is still awaiting conversion so you know totals are partial until retried.

---

## 3. Recording & Managing Expenses

### Adding an Expense
1. Tap **Add Expense** (floating button or dashboard shortcut).
2. Enter a **Title** (2–60 characters), a positive **Amount**, select a **Currency** (searchable sheet), pick a **Category**, choose the **Date** (defaults to today; future dates are marked), and add an optional **Note** (up to 250 characters).
3. If the expense currency differs from your base currency, CurrencyWise fetches the reference rate for the transaction date and previews the converted estimate.
4. Tap **Save Expense**.

### Offline & Pending Conversions
- If you are offline and no cached rate is available for a foreign-currency expense, CurrencyWise **still saves your original expense** with status `Conversion pending`.
- Pending expenses appear in your history and dashboard notice, and are excluded from converted totals until converted.
- When internet returns, open the expense in **Expense Details** and tap **Retry Conversion**. Only the conversion snapshot fields are updated—your original amount, title, category, and date remain unchanged.

### Searching, Filtering & Editing
- Open the **Transactions** tab to search by title or note, filter by category, currency, or date range, and sort by newest, oldest, highest amount, or lowest amount.
- Tap an expense to view its **Expense Details** (original amount, converted base equivalent, exact FX rate, rate observation date, and provider), edit it, or delete it after confirmation.

---

## 4. Currency Converter

1. Open **Currency Converter** from the **Home** quick actions or the **Insights** top bar.
2. Enter an amount and pick **From** and **To** currencies.
3. Tap the **Swap** button to reverse currencies or tap **Refresh** in the top bar for the latest rate.
4. The result card clearly labels whether the rate is **Live**, **Cached (offline)**, or **Same currency (1:1)**, along with the rate observation date.

> Reference rates from **Frankfurter (`frankfurter.dev`)** are indicative and may differ from bank, card, or cash-exchange rates.

---

## 5. Budgets (`Insights → Budgets`)

1. Open the **Insights** tab and select **Budgets**.
2. Use the month selector to browse any month.
3. Tap **Add budget** to set an **Overall Monthly Budget** or a **Category Budget** in your base currency.
4. Progress cards display amount spent, budget limit, remaining (or over-budget) amount, percentage used, and status warnings (`On track`, `Near limit` at ≥ 80%, `Over budget` at ≥ 100%).
5. If pending conversions exist in that month, a banner reminds you that totals exclude unconverted expenses.

---

## 6. Analytics (`Insights → Analytics`)

1. Open the **Insights** tab and switch to **Analytics**.
2. Choose a month to view:
   - Total converted spending and comparison against the previous month.
   - Highest-spending category highlight.
   - Category distribution **Pie Chart** with a full breakdown legend.
   - **6-Month Spending Trend Bar Chart** in your base currency.

---

## 7. Settings, Privacy & CSV Export

Open the **Settings** tab to:
- Switch theme mode (**System**, **Light**, **Dark**).
- View or change your base currency (editable only when 0 expenses exist).
- **Export Expenses to CSV:** Generates a local CSV file of all expenses and opens your device's share sheet (after a privacy confirmation reminder).
- **Delete All Local Data:** Permanently clears expenses, budgets, cached rates, and preferences after confirmation.
- Review app version and Frankfurter API attribution.
