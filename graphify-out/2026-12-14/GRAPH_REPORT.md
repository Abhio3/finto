# Graph Report - finance tracker  (2026-12-14)

## Corpus Check
- 127 files · ~54,961 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 46 file(s) not represented in the graph (top: .xcconfig 8, .xml 7, .plist 7)
- WARNING: 46 of 173 files seen (27%) have no supported extractor and are missing from this graph entirely. It may look complete while representing only part of the codebase.

## Summary
- 750 nodes · 1081 edges · 33 communities (27 shown, 6 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 1 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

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

## God Nodes (most connected - your core abstractions)
1. `databaseProvider` - 27 edges
2. `dependencies` - 12 edges
3. `DashboardScreen` - 10 edges
4. `build` - 9 edges
5. `Spend` - 8 edges
6. `userProfileProvider` - 7 edges
7. `Income` - 6 edges
8. `LoanInstallment` - 6 edges
9. `_IncomeManagerSheetState` - 6 edges
10. `AppDelegate` - 5 edges

## Surprising Connections (you probably didn't know these)
- `_RootGate` --references--> `userProfileProvider`  [EXTRACTED]
  lib/main.dart → lib/state/providers.dart
- `build` --references--> `databaseProvider`  [EXTRACTED]
  lib/ui/screens/daily_spends_screen.dart → lib/state/providers.dart
- `_DailySpendsScreenState` --references--> `databaseProvider`  [EXTRACTED]
  lib/ui/screens/daily_spends_screen.dart → lib/state/providers.dart
- `_submitQuickSpend` --references--> `databaseProvider`  [EXTRACTED]
  lib/ui/screens/daily_spends_screen.dart → lib/state/providers.dart
- `build` --references--> `databaseProvider`  [EXTRACTED]
  lib/ui/screens/loans_screen.dart → lib/state/providers.dart

## Import Cycles
- None detected.

## Communities (33 total, 6 thin omitted)

### Community 0 - "Database Queries & Mutations"
Cohesion: 0.02
Nodes (63): addIncome, addSavingsTopUp, addSpend, clearAllDataForRestore, completeOnboarding, createLoanWithInstallments, createSavingsPlan, amountPaise (+55 more)

### Community 1 - "Generated Drift Columns"
Cohesion: 0.03
Nodes (68): amountPaise, annualReturnPercent, category, createdAt, depositedAt, dueDate, dueDay, endDate (+60 more)

### Community 2 - "Excel Backup & Import"
Cohesion: 0.04
Nodes (47): buildSampleTemplateExcelBytes, bytes, _cellBool, _cellDateTime, _cellPaise, _cellStr, _clampLen, _col (+39 more)

### Community 3 - "Editorial Theme & Tokens"
Cohesion: 0.04
Nodes (44): amountRow, AppColors, AppRadii, AppSpacing, AppTypography, base, body, bodyMd (+36 more)

### Community 4 - "Riverpod Providers & Shell"
Cohesion: 0.07
Nodes (36): AppDatabase, build, MainShell, allIncomesProvider, build, computeSavingsOutflowForMonth, currentMonthIncomesProvider, currentMonthSpendsProvider (+28 more)

### Community 5 - "Apple Platform Runners"
Cohesion: 0.06
Nodes (15): Cocoa, file_picker_darwin, Flutter, FlutterMacOS, Foundation, AppDelegate, SceneDelegate, RunnerTests (+7 more)

### Community 6 - "Savings & Gold Math"
Cohesion: 0.05
Nodes (39): accrualCap, _advancePeriod, balanceNow, _compoundFactor, computeSavingsMetrics, computeSavingsOutflowForMonth, currentBalancePaise, currentCashflows (+31 more)

### Community 7 - "Savings Screen & Form"
Cohesion: 0.07
Nodes (26): SavingsPlanWithTopUps, SavingsFrequency, SavingsMetrics, SavingsType, _amountController, _controller, createState, _dateError (+18 more)

### Community 8 - "Pubspec Dependencies"
Cohesion: 0.07
Nodes (27): dependencies, cupertino_icons, drift, drift_flutter, excel, file_picker, flutter, flutter_riverpod (+19 more)

### Community 9 - "INR Currency & Date Utils"
Cohesion: 0.08
Nodes (23): absPaise, clampDayInMonth, cleaned, current, end, formatInr, formatted, frac (+15 more)

### Community 10 - "Income & Profile Sheet"
Cohesion: 0.08
Nodes (22): _amountController, _cancelEdit, _controller, createState, defaultMonth, dispose, _editingIncome, _EditNameDialog (+14 more)

### Community 11 - "Spends Screen & Pages"
Cohesion: 0.08
Nodes (19): _amountController, _category, createState, _currentMonth, dispose, _formKey, _goToPage, initState (+11 more)

### Community 12 - "Loans Screen & EMIs"
Cohesion: 0.09
Nodes (21): LoanWithInstallments, loansProvider, _amountController, build, createState, dispose, _dueDay, existing (+13 more)

### Community 13 - "Dashboard Card Props"
Cohesion: 0.10
Nodes (17): amountPaise, barColor, icon, incomesAsync, label, loansAsync, message, month (+9 more)

### Community 14 - "Backup & Restore Sheet"
Cohesion: 0.11
Nodes (11): _BackupSheet, _BackupSheetState, build, _busy, createState, _downloadTemplate, _ImportMode, _isError (+3 more)

### Community 15 - "Spending & Progress Charts"
Cohesion: 0.11
Nodes (13): _BarChartPainter, barColor, build, fillColor, height, maxVal, month, paint (+5 more)

### Community 16 - "Provider Database Actions"
Cohesion: 0.12
Nodes (18): _RootGate, databaseProvider, _SpendListTile, _submitQuickSpend, _confirmDelete, _InstallmentRow, _LoanCard, _submit (+10 more)

### Community 17 - "Spend Add/Edit Modal"
Cohesion: 0.11
Nodes (14): _amountController, build, _category, createState, dispose, existing, _formKey, initState (+6 more)

### Community 18 - "Drift Model & Companion Types"
Cohesion: 0.21
Nodes (14): Loan, Income, IncomesCompanion, LoanInstallment, LoanInstallmentsCompanion, LoansCompanion, SavingsPlan, SavingsPlansCompanion (+6 more)

### Community 19 - "Onboarding Screen"
Cohesion: 0.12
Nodes (11): build, createState, dispose, _formKey, _incomeAmountController, _incomeTitleController, _isRecurring, _nameController (+3 more)

### Community 20 - "Screen & Sheet State Classes"
Cohesion: 0.20
Nodes (12): DailySpendsScreen, _DailySpendsScreenState, _LoanSheet, _LoanSheetState, OnboardingScreen, _OnboardingScreenState, _AddSavingsPlanSheet, _AddSavingsPlanSheetState (+4 more)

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
Cohesion: 0.25
Nodes (7): Incomes, LoanInstallments, Loans, SavingsPlans, SavingsTopUps, Spends, UserProfiles

### Community 26 - "Dart Analyzer Rules"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 27 - "Spend Category Enum"
Cohesion: 0.40
Nodes (4): fromStorage, label, SpendCategory, storageValue

## Knowledge Gaps
- **385 isolated node(s):** `_inrWhole`, `_inrDecimal`, `isNegative`, `absPaise`, `rupees` (+380 more)
  These have ≤1 connection - possible missing edges. (Counts symbols only; 480 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **6 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Spend` connect `Drift Model & Companion Types` to `Database Queries & Mutations`, `Generated Drift Columns`, `Spends Screen & Pages`, `Dashboard Card Props`, `Spend Add/Edit Modal`?**
  _High betweenness centrality (0.035) - this node is a cross-community bridge._
- **What connects `_inrWhole`, `_inrDecimal`, `isNegative` to the rest of the system?**
  _385 weakly-connected nodes found - possible missing edges._
- **Should `Database Queries & Mutations` be split into smaller, more focused modules?**
  _Cohesion score 0.024390243902439025 - nodes in this community are weakly interconnected._
- **Why does `AppDatabase` connect `Riverpod Providers & Shell` to `Database Queries & Mutations`?**
  _High betweenness centrality (0.016) - this node is a cross-community bridge._
- **Should `Generated Drift Columns` be split into smaller, more focused modules?**
  _Cohesion score 0.028985507246376812 - nodes in this community are weakly interconnected._
- **Why does `Income` connect `Drift Model & Companion Types` to `Database Queries & Mutations`, `Generated Drift Columns`, `Income & Profile Sheet`?**
  _High betweenness centrality (0.013) - this node is a cross-community bridge._
- **Should `Excel Backup & Import` be split into smaller, more focused modules?**
  _Cohesion score 0.03773584905660377 - nodes in this community are weakly interconnected._