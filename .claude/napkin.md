# Napkin Runbook

## Curation Rules
- Re-prioritize on every read.
- Keep recurring, high-value notes only.
- Max 10 items per category.
- Each item includes date + "Do instead".

## Execution & Validation (Highest Priority)
1. **[2026-12-05] Flutter CLI fails in sandbox when updating cache stamp**
   Do instead: Run `flutter` commands (`flutter create`, `flutter pub get`, `flutter analyze`, `flutter test`) with `BypassSandbox: true` if sandbox blocks `/opt/homebrew/share/flutter/bin/cache/`.
2. **[2026-12-05] Drift code generation requires build_runner**
   Do instead: Run `dart run build_runner build --delete-conflicting-outputs` after modifying Drift tables/DAOs before running `flutter analyze` or `flutter test`.
3. **[2026-12-05] Drift StreamQueryStore leaves a zero-duration timer on widget test teardown**
   Do instead: Pump `SizedBox.shrink()`, `tester.pump(Duration(milliseconds: 100))`, and `await db.close()` before the end of `testWidgets` when using Drift streams with `ProviderScope`.
4. **[2026-12-05] Flutter R8 release build fails without Play Core -dontwarn rules**
   Do instead: Include `-dontwarn com.google.android.play.core.splitcompat.**`, `splitinstall.**`, and `tasks.**` in `android/app/proguard-rules.pro` when `isMinifyEnabled = true`.

## Shell & Command Reliability
1. **[2026-12-05] Keep workspace paths quoted when spaces exist**
   Do instead: Quote paths containing `finance tracker` or rely on current working directory without unquoted path expansion.

## Domain Behavior Guardrails
1. **[2026-12-05] Store INR money in integer paise**
   Do instead: Store all currency values as `int` paise in Drift and format with Indian numbering (`en_IN`, `₹1,23,456`).
2. **[2026-12-05] Never dispose TextEditingController right after await showDialog**
   Do instead: Put dialog TextFields inside a dedicated `StatefulWidget` and dispose the `TextEditingController` inside `State.dispose()` so exit transitions do not read a disposed controller.
3. **[2027-01-01] Confirmed domain semantics (v4 + Savings & Loan EMI deductions)**
   Do instead: Monthly Balance = Income - Spends - Monthly Savings Outflows (`computeSavingsOutflowForMonth`) - Monthly Paid Loan EMIs (`computeLoanOutflowForMonth`); Gold supports `One-time`, `Daily`, `Weekly`, `Monthly`, `Yearly` without `Annual Returns (%)` or `End date`; Backup & Restore exports/imports 7-sheet `.xlsx` files (`Profile`, `Incomes`, `Spends`, `Loans`, `Loan_Installments`, `Savings`, `Savings_TopUps`).
4. **[2026-12-14] file_picker 13.x returns List<PlatformFile> directly**
   Do instead: Call `FilePicker.pickFiles(...)` without `withData` and read bytes via `await file.readAsBytes()`.

## User Directives
1. **[2026-12-05] Design tokens come from DESIGN.MD**
   Do instead: Use white canvas (`#ffffff`), ink (`#181d26`), soft surface (`#f8fafc`), and signature coral (`#aa2d00`), forest (`#0a2e0e`), cream (`#f5e9d4`), mint (`#a8d8c4`) accents with minimal borders and clean cards.
2. **[2026-12-05] Ponytail full mode active**
   Do instead: Write the smallest clean code without unrequested abstractions or features, add focused tests for money/loan/savings math and widgets, and end replies with 1-2 lines on what was skipped/not checked and any risk.
