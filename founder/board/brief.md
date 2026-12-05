# Board Brief: Offline-First INR Finance Tracker (Play Store Only)

## Product Overview
- **Platform:** Android only — distributed exclusively on Google Play Store.
- **Architecture:** Flutter + Drift (SQLite) + Riverpod. 100% offline-first, zero backend, zero login, zero cloud sync, zero ads, zero SMS/bank-account permissions.
- **Currency & Market:** INR (`₹`, Indian numbering format `₹1,23,456`), tailored for Indian personal finance habits.

## Implemented Features
1. **Onboarding & Multi-Income:** Asks for user's name (for personalized greeting) and starting income. Users can add/edit/delete multiple incomes, marked either Standard (monthly recurring from a start month) or One-time (specific month). Monthly spending is subtracted from applicable monthly income.
2. **Dashboard:** Time-aware greeting with user's name, monthly spending hero card with daily bar chart + small Income & Balance line, Savings overview card, Loans pending overview card, Recent 3 spends, and a quick `+` spend button.
3. **Daily Spends:** Inline Name + Amount (`₹`) form, swipeable monthly history (`PageView`), monthly total + remaining balance, edit (including date/time) & delete with undo.
4. **Loans:** Add/edit loan EMIs (`What are you paying for?`, `Amount (₹)`, `Due date` day-of-month, `From month`, `To month`). Generates monthly installment rows, preserves paid status on edits, tracks Paid/Pending status, and separates Active vs Past (completed) loans.
5. **Savings:** Tracks `Personal Bank`, `RD`, `FD`, and `Gold` (Gold omits interest percentage/frequency/end-date fields and tracks holdings + top-ups; Bank/RD/FD compute balances, compounding/accrual, expected returns, and progress).

## Brand, Naming & Pricing Context
The founder is asking for:
- A strong **name** and **brand positioning** for Google Play Store (visual design already uses a calm, editorial white canvas `#FFFFFF`, deep ink `#181D26`, forest green `#0A2E0E`, warm cream `#F5E9D4`, and coral `#AA2D00` — no neon fintech gradients).
- A **Play Store-only pricing** recommendation (no backend means ₹0 ongoing server cost; options include paid upfront app, freemium with one-time Pro unlock, or free with optional tip/export pack).
- No marketing budget or competitor list has been provided yet.
