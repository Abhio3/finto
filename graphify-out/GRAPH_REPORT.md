# Graph Report - finance tracker  (2026-12-14)

## Corpus Check
- 97 files · ~59,060 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 46 file(s) not represented in the graph (top: .xcconfig 8, .xml 7, .plist 7)
- WARNING: 46 of 174 files seen (26%) have no supported extractor and are missing from this graph entirely. It may look complete while representing only part of the codebase.

## Summary
- 924 nodes · 1238 edges · 71 communities (39 shown, 32 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 1 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `dad3dbc0`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Database Queries & Mutations
- Generated Drift Columns
- Excel Backup & Import
- Editorial Theme & Tokens
- Riverpod Providers & Shell
- Apple Platform Runners
- Savings & Gold Math
- Savings Screen & Form
- Pubspec Dependencies
- INR Currency & Date Utils
- Income & Profile Sheet
- Spends Screen & Pages
- Loans Screen & EMIs
- Dashboard Card Props
- Backup & Restore Sheet
- Spending & Progress Charts
- Provider Database Actions
- Spend Add/Edit Modal
- Drift Model & Companion Types
- Onboarding Screen
- Screen & Sheet State Classes
- Module 21
- Dashboard Screen Widgets
- Month Picker & Privacy Dialog
- App Entrypoint
- Drift Table Definitions
- Dart Analyzer Rules
- Spend Category Enum
- Module 28
- DESIGN.md
- DashboardScreen
- README.md
- Buyer panel: ArthaBook (offline-first Indian personal finance Android app on Google Play Store)
- Napkin Runbook
- Pricing Strategy: ArthaBook (Google Play Store Only)
- Board Summary: Finto — Finance Locally (Open-Source + Upcoming AI & Reminders)
- Board Brief: Finto — Finance Locally (Open-Source Pivot + AI & Reminders Roadmap)
- Monopoly lens
- Offers lens
- Product lens
- monthSavingsOutflowProvider
- package:flutter_riverpod/flutter_riverpod.dart
- idea.md
- P001.md
- P002.md
- P003.md
- P004.md
- P005.md
- P006.md
- P007.md
- P008.md
- P009.md
- P010.md
- P011.md
- P012.md
- P013.md
- P014.md
- P015.md
- P016.md
- P017.md
- P018.md
- P019.md
- P020.md
- pitch.md
- pricing-curve.md
- LaunchImage.imageset/README.md

## God Nodes (most connected - your core abstractions)
1. `databaseProvider` - 29 edges
2. `dependencies` - 12 edges
3. `DataClass` - 10 edges
4. `DashboardScreen` - 10 edges
5. `build` - 9 edges
6. `Spend` - 8 edges
7. `Components` - 7 edges
8. `Buyer panel: ArthaBook (offline-first Indian personal finance Android app on Google Play Store)` - 7 edges
9. `userProfileProvider` - 7 edges
10. `Income` - 6 edges

## Surprising Connections (you probably didn't know these)
- `_exportData` --references--> `databaseProvider`  [EXTRACTED]
  lib/ui/widgets/backup_sheet.dart → lib/state/providers.dart
- `_SavingsPlanSheetState` --references--> `databaseProvider`  [EXTRACTED]
  lib/ui/screens/savings_screen.dart → lib/state/providers.dart
- `build` --references--> `databaseProvider`  [EXTRACTED]
  lib/ui/screens/savings_screen.dart → lib/state/providers.dart
- `_showTopUpDialog` --references--> `databaseProvider`  [EXTRACTED]
  lib/ui/screens/savings_screen.dart → lib/state/providers.dart
- `_confirmDelete` --references--> `databaseProvider`  [EXTRACTED]
  lib/ui/screens/savings_screen.dart → lib/state/providers.dart

## Import Cycles
- None detected.

## Communities (71 total, 32 thin omitted)

### Community 0 - "Database Queries & Mutations"
Cohesion: 0.02
Nodes (67): addIncome, addSavingsTopUp, addSpend, clearAllDataForRestore, completeOnboarding, createLoanWithInstallments, createSavingsPlan, amountPaise (+59 more)

### Community 1 - "Generated Drift Columns"
Cohesion: 0.03
Nodes (70): amountPaise, annualReturnPercent, category, createdAt, depositedAt, dueDate, dueDay, endDate (+62 more)

### Community 2 - "Excel Backup & Import"
Cohesion: 0.04
Nodes (47): buildSampleTemplateExcelBytes, bytes, _cellBool, _cellDateTime, _cellPaise, _cellStr, _clampLen, _col (+39 more)

### Community 3 - "Editorial Theme & Tokens"
Cohesion: 0.04
Nodes (44): amountRow, AppColors, AppRadii, AppSpacing, AppTypography, base, body, bodyMd (+36 more)

### Community 4 - "Riverpod Providers & Shell"
Cohesion: 0.09
Nodes (17): AppDatabase, build, computeSavingsOutflowForMonth, db, month, NavIndexNotifier, overallProgress, plans (+9 more)

### Community 5 - "Apple Platform Runners"
Cohesion: 0.06
Nodes (15): Cocoa, file_picker_darwin, Flutter, FlutterMacOS, Foundation, AppDelegate, SceneDelegate, RunnerTests (+7 more)

### Community 6 - "Savings & Gold Math"
Cohesion: 0.05
Nodes (43): accrualCap, _advancePeriod, balanceNow, _compoundFactor, computeSavingsMetrics, computeSavingsOutflowForMonth, currentBalancePaise, currentCashflows (+35 more)

### Community 7 - "Savings Screen & Form"
Cohesion: 0.06
Nodes (32): SavingsPlanWithTopUps, _amountController, _calculateEndDate, _controller, createState, _dateError, dispose, _durationController (+24 more)

### Community 8 - "Pubspec Dependencies"
Cohesion: 0.07
Nodes (27): dependencies, cupertino_icons, drift, drift_flutter, excel, file_picker, flutter, flutter_riverpod (+19 more)

### Community 9 - "INR Currency & Date Utils"
Cohesion: 0.08
Nodes (23): absPaise, clampDayInMonth, cleaned, current, end, formatInr, formatted, frac (+15 more)

### Community 10 - "Income & Profile Sheet"
Cohesion: 0.07
Nodes (28): allIncomesProvider, _TopUpDialog, _TopUpDialogState, _amountController, build, _cancelEdit, _controller, createState (+20 more)

### Community 11 - "Spends Screen & Pages"
Cohesion: 0.09
Nodes (19): _amountController, _category, createState, _currentMonth, dispose, _formKey, _goToPage, initState (+11 more)

### Community 12 - "Loans Screen & EMIs"
Cohesion: 0.10
Nodes (18): LoanWithInstallments, _amountController, createState, dispose, _dueDay, existing, _formKey, _fromMonth (+10 more)

### Community 13 - "Dashboard Card Props"
Cohesion: 0.09
Nodes (17): amountPaise, barColor, icon, incomesAsync, label, loansAsync, message, month (+9 more)

### Community 14 - "Backup & Restore Sheet"
Cohesion: 0.10
Nodes (12): _BackupSheet, _BackupSheetState, build, _busy, createState, _downloadTemplate, _exportData, _ImportMode (+4 more)

### Community 15 - "Spending & Progress Charts"
Cohesion: 0.11
Nodes (13): _BarChartPainter, barColor, build, fillColor, height, maxVal, month, paint (+5 more)

### Community 16 - "Provider Database Actions"
Cohesion: 0.13
Nodes (18): _RootGate, databaseProvider, _SpendListTile, _submitQuickSpend, _confirmDelete, _InstallmentRow, _LoanCard, _submit (+10 more)

### Community 17 - "Spend Add/Edit Modal"
Cohesion: 0.11
Nodes (14): _amountController, build, _category, createState, dispose, existing, _formKey, initState (+6 more)

### Community 18 - "Drift Model & Companion Types"
Cohesion: 0.19
Nodes (17): Loan, DataClass, Income, IncomesCompanion, LoanInstallment, LoanInstallmentsCompanion, LoansCompanion, SavingsInstallment (+9 more)

### Community 19 - "Onboarding Screen"
Cohesion: 0.12
Nodes (11): build, createState, dispose, _formKey, _incomeAmountController, _incomeTitleController, _isRecurring, _nameController (+3 more)

### Community 20 - "Screen & Sheet State Classes"
Cohesion: 0.27
Nodes (8): DailySpendsScreen, _DailySpendsScreenState, _LoanSheet, _LoanSheetState, OnboardingScreen, _OnboardingScreenState, _SpendSheetContent, _SpendSheetContentState

### Community 22 - "Dashboard Screen Widgets"
Cohesion: 0.15
Nodes (12): _CategoryBarRow, _CategoryBreakdownCard, _EmptyCard, _HeaderCircleButton, _LoanOverviewCard, _MonthlyBalanceHeroCard, _RecentSpendRow, _SavingsOverviewCard (+4 more)

### Community 23 - "Month Picker & Privacy Dialog"
Cohesion: 0.20
Nodes (5): selectedMonth, selectedYear, showMonthYearPicker, privacyPolicyTitle, showPrivacyPolicyDialog

### Community 24 - "App Entrypoint"
Cohesion: 0.18
Nodes (3): FinanceTrackerApp, main, _screens

### Community 25 - "Drift Table Definitions"
Cohesion: 0.22
Nodes (8): Incomes, LoanInstallments, Loans, SavingsInstallments, SavingsPlans, SavingsTopUps, Spends, UserProfiles

### Community 26 - "Dart Analyzer Rules"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 27 - "Spend Category Enum"
Cohesion: 0.40
Nodes (4): fromStorage, label, SpendCategory, storageValue

### Community 33 - "DESIGN.md"
Cohesion: 0.05
Nodes (38): Border Radius Scale, Brand & Accent, Breakpoints, Buttons, Cards & Containers, Collapsing Strategy, Colors, Components (+30 more)

### Community 34 - "DashboardScreen"
Cohesion: 0.20
Nodes (15): build, MainShell, currentMonthIncomesProvider, currentMonthSpendsProvider, loansProvider, navIndexProvider, recentSpendsProvider, savingsTotalsProvider (+7 more)

### Community 35 - "README.md"
Cohesion: 0.15
Nodes (12): Contributing, Data & Privacy, Features, Install Android APK, License, Overview, Prerequisites, Project Layout (+4 more)

### Community 36 - "Buyer panel: ArthaBook (offline-first Indian personal finance Android app on Google Play Store)"
Cohesion: 0.25
Nodes (7): Buyer panel: ArthaBook (offline-first Indian personal finance Android app on Google Play Store), By buying behaviour, By income, By segment, What would flip a no, Why they buy, Why they pass

### Community 37 - "Napkin Runbook"
Cohesion: 0.29
Nodes (6): Curation Rules, Domain Behavior Guardrails, Execution & Validation (Highest Priority), Napkin Runbook, Shell & Command Reliability, User Directives

### Community 38 - "Pricing Strategy: ArthaBook (Google Play Store Only)"
Cohesion: 0.29
Nodes (6): 1. Recommended Play Store Price, 2. Price Ladder (Good / Better / Best), 3. Opening Offer, 4. What to Test with Real Buyers, 5. Top Verbatim Objections from the Panel, Pricing Strategy: ArthaBook (Google Play Store Only)

### Community 39 - "Board Summary: Finto — Finance Locally (Open-Source + Upcoming AI & Reminders)"
Cohesion: 0.33
Nodes (5): Board Summary: Finto — Finance Locally (Open-Source + Upcoming AI & Reminders), Disagreements Across the Board, Merged Conditions Checklist, Shared Risks (Raised by Multiple Members), Strongest Version of This Business

### Community 40 - "Board Brief: Finto — Finance Locally (Open-Source Pivot + AI & Reminders Roadmap)"
Cohesion: 0.33
Nodes (5): Board Brief: Finto — Finance Locally (Open-Source Pivot + AI & Reminders Roadmap), Current Shipped Features, Product & Strategic Shift, Question for the Board, Upcoming Roadmap Under Review

### Community 41 - "Monopoly lens"
Cohesion: 0.33
Nodes (5): If FUND IF: the conditions, Monopoly lens, The questions I would ask the founder, What is strong, What would kill it (the top 3, most dangerous first)

### Community 42 - "Offers lens"
Cohesion: 0.33
Nodes (5): If FUND IF: the conditions, Offers lens, The questions I would ask the founder, What is strong, What would kill it (the top 3, most dangerous first)

### Community 43 - "Product lens"
Cohesion: 0.33
Nodes (5): If FUND IF: the conditions, Product lens, The questions I would ask the founder, What is strong, What would kill it (the top 3, most dangerous first)

### Community 44 - "monthSavingsOutflowProvider"
Cohesion: 0.60
Nodes (5): monthIncomesProvider, monthSavingsOutflowProvider, monthSpendsProvider, build, _MonthSpendsPage

## Knowledge Gaps
- **399 isolated node(s):** `id`, `name`, `createdAt`, `title`, `amountPaise` (+394 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 628 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **32 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Spend` connect `Drift Model & Companion Types` to `Database Queries & Mutations`, `Generated Drift Columns`, `Spends Screen & Pages`, `Dashboard Card Props`, `Spend Add/Edit Modal`?**
  _High betweenness centrality (0.023) - this node is a cross-community bridge._
- **What connects `id`, `name`, `createdAt` to the rest of the system?**
  _399 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Database Queries & Mutations` be split into smaller, more focused modules?**
  _Cohesion score 0.023255813953488372 - nodes in this community are weakly interconnected._
- **Why does `AppDatabase` connect `Riverpod Providers & Shell` to `Database Queries & Mutations`?**
  _High betweenness centrality (0.011) - this node is a cross-community bridge._
- **Should `Generated Drift Columns` be split into smaller, more focused modules?**
  _Cohesion score 0.028169014084507043 - nodes in this community are weakly interconnected._
- **Why does `Income` connect `Drift Model & Companion Types` to `Database Queries & Mutations`, `Generated Drift Columns`, `Income & Profile Sheet`?**
  _High betweenness centrality (0.008) - this node is a cross-community bridge._
- **Should `Excel Backup & Import` be split into smaller, more focused modules?**
  _Cohesion score 0.03773584905660377 - nodes in this community are weakly interconnected._