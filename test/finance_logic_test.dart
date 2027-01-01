import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finance_tracker/core/money.dart';
import 'package:finance_tracker/data/database.dart';
import 'package:finance_tracker/data/excel_backup.dart';
import 'package:finance_tracker/domain/savings_calculator.dart';
import 'package:finance_tracker/domain/spend_category.dart';
import 'package:finance_tracker/ui/widgets/calculator_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  group('Money & Date Helpers', () {
    test('formats INR with Indian grouping and optional paise', () {
      expect(formatInr(0), '₹0');
      expect(formatInr(12345600), '₹1,23,456');
      expect(formatInr(12345650), '₹1,23,456.50');
    });

    test('parses INR text to exact integer paise', () {
      expect(parseInrToPaise('1,250'), 125000);
      expect(parseInrToPaise('₹99.95'), 9995);
      expect(parseInrToPaise('0'), isNull);
      expect(parseInrToPaise('-10'), isNull);
      expect(parseInrToPaise('abc'), isNull);
      expect(parseInrToPaise('99999999999999999'), isNull);
    });

    test('clamps due day across short months', () {
      expect(clampDayInMonth(2026, 2, 31), DateTime(2026, 2, 28));
      expect(clampDayInMonth(2024, 2, 31), DateTime(2024, 2, 29));
      expect(monthsBetween(DateTime(2026, 1, 15), DateTime(2026, 3, 2)), [
        DateTime(2026, 1, 1),
        DateTime(2026, 2, 1),
        DateTime(2026, 3, 1),
      ]);
    });
  });

  group('AppDatabase (Drift in-memory)', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() => db.close());

    test('spends CRUD and monthly filtering', () async {
      await db.addSpend(
        title: 'Coffee',
        amountPaise: 15000,
        category: 'snacks',
        spentAt: DateTime(2026, 12, 5, 9, 30),
      );
      await db.addSpend(
        title: 'WiFi Bill',
        amountPaise: 99900,
        category: 'bills',
        isRecurring: true,
        spentAt: DateTime(2026, 12, 2, 10, 0),
      );
      await db.addSpend(
        title: 'Old Rent',
        amountPaise: 1500000,
        category: 'bills',
        spentAt: DateTime(2026, 11, 1, 10, 0),
      );

      final dec = await db.watchSpendsForMonth(DateTime(2026, 12, 1)).first;
      expect(dec.length, 2);
      expect(dec.first.category, 'snacks');

      // Recurring spend appears in next month (Jan 2027), one-time spends do not
      final jan = await db.watchSpendsForMonth(DateTime(2027, 1, 1)).first;
      expect(jan.length, 1);
      expect(jan.first.title, 'WiFi Bill');
      expect(jan.first.isRecurring, isTrue);

      final recent = await db.watchRecentSpends(limit: 3).first;
      expect(recent.map((e) => e.title), ['Coffee', 'WiFi Bill', 'Old Rent']);

      await db.deleteSpend(dec.first.id);
      final decAfter = await db.watchSpendsForMonth(DateTime(2026, 12, 1)).first;
      expect(decAfter.length, 1);
    });

    test('loan creates monthly installments and toggles paid status', () async {
      final loanId = await db.createLoanWithInstallments(
        title: 'Bike EMI',
        amountPaise: 500000,
        dueDay: 31,
        fromMonth: DateTime(2026, 1, 1),
        toMonth: DateTime(2026, 3, 1),
      );

      var loans = await db.watchLoansWithInstallments().first;
      expect(loans.length, 1);
      expect(loans.first.installments.length, 3);
      expect(loans.first.installments[1].dueDate, DateTime(2026, 2, 28));
      expect(loans.first.pendingCount, 3);

      await db.toggleInstallmentPaid(loans.first.installments.first);
      loans = await db.watchLoansWithInstallments().first;
      expect(loans.first.paidCount, 1);
      expect(loans.first.pendingPaise, 1000000);

      // Update dueDay and extend to April while preserving Jan paid status
      await db.updateLoanWithInstallments(
        existingLoan: loans.first.loan,
        existingInstallments: loans.first.installments,
        title: 'Bike EMI Updated',
        amountPaise: 550000,
        dueDay: 10,
        fromMonth: DateTime(2026, 1, 1),
        toMonth: DateTime(2026, 4, 1),
      );
      loans = await db.watchLoansWithInstallments().first;
      expect(loans.first.loan.title, 'Bike EMI Updated');
      expect(loans.first.installments.length, 4);
      expect(loans.first.installments.first.isPaid, isTrue);
      expect(loans.first.installments.first.dueDate, DateTime(2026, 1, 10));
      expect(loans.first.installments[1].isPaid, isFalse);

      await db.deleteLoan(loanId);
      loans = await db.watchLoansWithInstallments().first;
      expect(loans, isEmpty);
    });

    test('onboarding saves profile and filters standard vs one-time incomes', () async {
      await db.completeOnboarding(
        name: 'Abhishek',
        incomeTitle: 'Salary',
        incomeAmountPaise: 5000000, // ₹50,000
        isRecurring: true,
        incomeMonth: DateTime(2026, 12, 1),
      );
      await db.addIncome(
        title: 'Bonus',
        amountPaise: 1000000, // ₹10,000
        isRecurring: false,
        month: DateTime(2026, 12, 1),
      );

      final profile = await db.watchUserProfile().first;
      expect(profile?.name, 'Abhishek');

      // Dec 2026 includes both Salary and Bonus
      final decIncomes = await db.watchIncomesForMonth(DateTime(2026, 12, 1)).first;
      expect(decIncomes.fold<int>(0, (s, i) => s + i.amountPaise), 6000000);

      // Jan 2027 includes standard recurring Salary only
      final janIncomes = await db.watchIncomesForMonth(DateTime(2027, 1, 1)).first;
      expect(janIncomes.fold<int>(0, (s, i) => s + i.amountPaise), 5000000);

      // Nov 2026 (before start) has neither
      final novIncomes = await db.watchIncomesForMonth(DateTime(2026, 11, 1)).first;
      expect(novIncomes, isEmpty);
    });

    test('v1 to v2 upgrade preserves existing spends, loans, and savings data', () async {
      final upgradedDb = AppDatabase(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('''
              CREATE TABLE spends (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                amount_paise INTEGER NOT NULL,
                spent_at INTEGER NOT NULL
              );
              CREATE TABLE loans (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                amount_paise INTEGER NOT NULL,
                due_day INTEGER NOT NULL,
                from_month INTEGER NOT NULL,
                to_month INTEGER NOT NULL,
                created_at INTEGER NOT NULL
              );
              CREATE TABLE loan_installments (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                loan_id INTEGER NOT NULL REFERENCES loans (id) ON DELETE CASCADE,
                due_date INTEGER NOT NULL,
                amount_paise INTEGER NOT NULL,
                is_paid INTEGER NOT NULL DEFAULT 0,
                paid_at INTEGER NULL
              );
              CREATE TABLE savings_plans (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                plan_type TEXT NOT NULL,
                amount_paise INTEGER NOT NULL,
                annual_return_percent REAL NOT NULL,
                frequency TEXT NOT NULL,
                start_date INTEGER NOT NULL,
                end_date INTEGER NULL,
                created_at INTEGER NOT NULL
              );
              CREATE TABLE savings_top_ups (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                plan_id INTEGER NOT NULL REFERENCES savings_plans (id) ON DELETE CASCADE,
                amount_paise INTEGER NOT NULL,
                deposited_at INTEGER NOT NULL
              );
              INSERT INTO spends (title, amount_paise, spent_at)
                VALUES ('Existing Chai', 2500, 1796457600);
              INSERT INTO loans (title, amount_paise, due_day, from_month, to_month, created_at)
                VALUES ('Old Bike EMI', 300000, 5, 1796083200, 1796083200, 1796083200);
              INSERT INTO loan_installments (loan_id, due_date, amount_paise, is_paid)
                VALUES (1, 1796428800, 300000, 1);
              INSERT INTO savings_plans (name, plan_type, amount_paise, annual_return_percent, frequency, start_date, created_at)
                VALUES ('Emergency FD', 'fd', 5000000, 7.0, 'yearly', 1796083200, 1796083200);
              PRAGMA user_version = 1;
            ''');
          },
        ),
      );
      addTearDown(upgradedDb.close);

      // Existing data remains intact after v1 -> v2 upgrade
      final existingSpends = await upgradedDb.watchRecentSpends(limit: 5).first;
      expect(existingSpends.length, 1);
      expect(existingSpends.first.title, 'Existing Chai');
      expect(existingSpends.first.amountPaise, 2500);

      final existingLoans = await upgradedDb.watchLoansWithInstallments().first;
      expect(existingLoans.length, 1);
      expect(existingLoans.first.loan.title, 'Old Bike EMI');
      expect(existingLoans.first.paidCount, 1);

      final existingSavings = await upgradedDb.watchSavingsPlans().first;
      expect(existingSavings.length, 1);
      expect(existingSavings.first.plan.name, 'Emergency FD');

      // Completing onboarding on upgraded DB adds profile/income without touching old data
      await upgradedDb.completeOnboarding(
        name: 'Abhishek',
        incomeTitle: 'Salary',
        incomeAmountPaise: 5000000,
      );
      final spendsAfter = await upgradedDb.watchRecentSpends(limit: 5).first;
      expect(spendsAfter.length, 1);
      expect(spendsAfter.first.title, 'Existing Chai');
      expect(spendsAfter.first.category, 'misc');
      expect(spendsAfter.first.isRecurring, isFalse);
    });

    test('v2 to v3 upgrade preserves spends and profiles with misc default', () async {
      final upgradedDb = AppDatabase(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('''
              CREATE TABLE user_profiles (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                created_at INTEGER NOT NULL
              );
              CREATE TABLE incomes (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                amount_paise INTEGER NOT NULL,
                is_recurring INTEGER NOT NULL DEFAULT 1,
                month INTEGER NOT NULL,
                created_at INTEGER NOT NULL
              );
              CREATE TABLE spends (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                amount_paise INTEGER NOT NULL,
                spent_at INTEGER NOT NULL
              );
              CREATE TABLE loans (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                amount_paise INTEGER NOT NULL,
                due_day INTEGER NOT NULL,
                from_month INTEGER NOT NULL,
                to_month INTEGER NOT NULL,
                created_at INTEGER NOT NULL
              );
              CREATE TABLE loan_installments (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                loan_id INTEGER NOT NULL REFERENCES loans (id) ON DELETE CASCADE,
                due_date INTEGER NOT NULL,
                amount_paise INTEGER NOT NULL,
                is_paid INTEGER NOT NULL DEFAULT 0,
                paid_at INTEGER NULL
              );
              CREATE TABLE savings_plans (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                plan_type TEXT NOT NULL,
                amount_paise INTEGER NOT NULL,
                annual_return_percent REAL NOT NULL,
                frequency TEXT NOT NULL,
                start_date INTEGER NOT NULL,
                end_date INTEGER NULL,
                created_at INTEGER NOT NULL
              );
              CREATE TABLE savings_top_ups (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                plan_id INTEGER NOT NULL REFERENCES savings_plans (id) ON DELETE CASCADE,
                amount_paise INTEGER NOT NULL,
                deposited_at INTEGER NOT NULL
              );
              INSERT INTO user_profiles (name, created_at) VALUES ('Abhishek', 1796457600);
              INSERT INTO incomes (title, amount_paise, is_recurring, month, created_at)
                VALUES ('Salary', 5000000, 1, 1796083200, 1796457600);
              INSERT INTO spends (title, amount_paise, spent_at)
                VALUES ('Petrol', 50000, 1796457600);
              PRAGMA user_version = 2;
            ''');
          },
        ),
      );
      addTearDown(upgradedDb.close);

      final profile = await upgradedDb.watchUserProfile().first;
      expect(profile?.name, 'Abhishek');

      final spends = await upgradedDb.watchRecentSpends(limit: 5).first;
      expect(spends.length, 1);
      expect(spends.first.title, 'Petrol');
      expect(spends.first.category, 'misc');
      expect(spends.first.isRecurring, isFalse);
    });
  });

  group('Savings Calculator', () {
    test('computes Gold balance without percentage returns', () {
      final plan = SavingsPlan(
        id: 3,
        name: '24K Gold Coin',
        planType: 'gold',
        amountPaise: 2500000,
        annualReturnPercent: 0,
        frequency: 'yearly',
        startDate: DateTime(2026, 12, 1),
        endDate: null,
        createdAt: DateTime(2026, 12, 1),
      );

      final metrics = computeSavingsMetrics(
        SavingsPlanWithTopUps(
          plan: plan,
          topUps: [
            SavingsTopUp(
              id: 1,
              planId: 3,
              amountPaise: 500000,
              depositedAt: DateTime(2026, 12, 5),
            ),
          ],
        ),
        asOf: DateTime(2026, 12, 5),
      );

      expect(metrics.currentBalancePaise, 3000000);
      expect(metrics.expectedReturnsPaise, 0);
      expect(metrics.progress, 1.0);
    });
    test('computes FD balance, expected returns, and top-ups', () {
      final plan = SavingsPlan(
        id: 1,
        name: 'HDFC FD',
        planType: 'fd',
        amountPaise: 10000000, // ₹1,00,000
        annualReturnPercent: 8.0,
        frequency: 'yearly',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2027, 1, 1),
        createdAt: DateTime(2026, 1, 1),
      );

      final metrics = computeSavingsMetrics(
        SavingsPlanWithTopUps(plan: plan, topUps: const []),
        asOf: DateTime(2027, 1, 1),
      );

      expect(metrics.investedPrincipalPaise, 10000000);
      expect(metrics.currentBalancePaise, 10800000);
      expect(metrics.expectedReturnsPaise, 800000);
      expect(metrics.progress, closeTo(1.0, 0.001));
    });

    test('computes monthly RD accrual and partial progress', () {
      final plan = SavingsPlan(
        id: 2,
        name: 'Post Office RD',
        planType: 'rd',
        amountPaise: 100000, // ₹1,000/month
        annualReturnPercent: 6.0,
        frequency: 'monthly',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 6, 1),
        createdAt: DateTime(2026, 1, 1),
      );

      final metrics = computeSavingsMetrics(
        SavingsPlanWithTopUps(plan: plan, topUps: const []),
        asOf: DateTime(2026, 3, 15),
      );

      // Jan 1, Feb 1, Mar 1 = 3 installments of ₹1,000 = ₹3,000
      expect(metrics.investedPrincipalPaise, 300000);
      expect(metrics.currentBalancePaise, greaterThan(300000));
      expect(metrics.expectedReturnsPaise, greaterThan(0));
      expect(metrics.progress, greaterThan(0.4));
      expect(metrics.progress, lessThan(0.7));
    });

    test('computes monthly recurring Gold balance and monthly savings outflow', () {
      final plan = SavingsPlan(
        id: 4,
        name: 'Monthly Gold',
        planType: 'gold',
        amountPaise: 800000, // ₹8,000/month
        annualReturnPercent: 0,
        frequency: 'monthly',
        startDate: DateTime(2026, 12, 1),
        endDate: null,
        createdAt: DateTime(2026, 12, 1),
      );
      final wrapped = [SavingsPlanWithTopUps(plan: plan, topUps: const [])];

      // 2 months elapsed (Dec 2026 + Jan 2027) = ₹16,000
      final janMetrics = computeSavingsMetrics(
        wrapped.first,
        asOf: DateTime(2027, 1, 15),
      );
      expect(janMetrics.currentBalancePaise, 1600000);
      expect(janMetrics.expectedReturnsPaise, 0);

      expect(computeSavingsOutflowForMonth(wrapped, DateTime(2026, 11, 1)), 0);
      expect(computeSavingsOutflowForMonth(wrapped, DateTime(2026, 12, 1)), 800000);
      expect(computeSavingsOutflowForMonth(wrapped, DateTime(2027, 1, 1)), 800000);
    });
  });

  group('Excel Backup & Sample Template', () {
    test('exports full DB to Excel and imports round-trip cleanly', () async {
      final sourceDb = AppDatabase(NativeDatabase.memory());
      addTearDown(sourceDb.close);

      await sourceDb.completeOnboarding(
        name: 'Abhishek',
        incomeTitle: 'Salary',
        incomeAmountPaise: 1400000,
        isRecurring: true,
        incomeMonth: DateTime(2026, 12, 1),
      );
      await sourceDb.addSpend(
        title: 'Coffee',
        amountPaise: 5000,
        category: 'snacks',
        isRecurring: false,
        spentAt: DateTime(2026, 12, 14, 7, 30),
      );
      await sourceDb.addSpend(
        title: 'Metro',
        amountPaise: 10000,
        category: 'Travel',
        isRecurring: false,
        spentAt: DateTime(2026, 12, 14, 8, 30),
      );
      await sourceDb.createLoanWithInstallments(
        title: 'Phone EMI',
        amountPaise: 200000,
        dueDay: 5,
        fromMonth: DateTime(2026, 12, 1),
        toMonth: DateTime(2027, 1, 1),
      );
      final srcLoans = await sourceDb.getAllLoansWithInstallments();
      await sourceDb.toggleInstallmentPaid(srcLoans.first.installments.first);

      await sourceDb.createSavingsPlan(
        name: 'Gold Monthly',
        planType: 'gold',
        amountPaise: 800000,
        annualReturnPercent: 0,
        frequency: 'monthly',
        startDate: DateTime(2026, 12, 1),
      );

      final bytes = await exportDatabaseToExcelBytes(sourceDb);

      final targetDb = AppDatabase(NativeDatabase.memory());
      addTearDown(targetDb.close);

      final result = await importExcelBytesIntoDatabase(
        targetDb,
        bytes,
        replaceExisting: true,
      );
      expect(result.incomesCount, 1);
      expect(result.spendsCount, 2);
      expect(result.loansCount, 1);
      expect(result.installmentsCount, 2);
      expect(result.savingsCount, 1);

      final profile = await targetDb.getSingleUserProfile();
      expect(profile?.name, 'Abhishek');

      final restoredLoans = await targetDb.getAllLoansWithInstallments();
      expect(restoredLoans.first.paidCount, 1);
      expect(restoredLoans.first.pendingCount, 1);

      final restoredSavings = await targetDb.getAllSavingsPlansWithTopUps();
      expect(restoredSavings.first.installments.length, 12);
      expect(restoredSavings.first.paidCount, 0);

      final restoredSpends = await targetDb.getAllSpendsList();
      expect(restoredSpends.map((s) => s.category), contains('Travel'));
    });

    test('savings plan generates installments, toggles paid, and preserves paid on edit', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await db.createSavingsPlan(
        name: 'Ashok Gold Plan',
        planType: 'gold',
        amountPaise: 200000, // ₹2,000/month
        annualReturnPercent: 0,
        frequency: 'monthly',
        startDate: DateTime(2026, 12, 14),
      );

      var plans = await db.watchSavingsPlans().first;
      expect(plans.first.installments.length, 12);
      expect(plans.first.paidCount, 0);
      expect(computeSavingsMetrics(plans.first).currentBalancePaise, 0);

      await db.toggleSavingsInstallmentPaid(plans.first.installments.first);
      plans = await db.watchSavingsPlans().first;
      expect(plans.first.paidCount, 1);
      expect(computeSavingsMetrics(plans.first).currentBalancePaise, 200000);

      await db.updateSavingsPlanWithInstallments(
        existingPlan: plans.first.plan,
        existingInstallments: plans.first.installments,
        name: 'Ashok Gold Updated',
        planType: 'gold',
        amountPaise: 250000,
        annualReturnPercent: 0,
        frequency: 'monthly',
        startDate: DateTime(2026, 12, 15),
      );
      plans = await db.watchSavingsPlans().first;
      expect(plans.first.plan.name, 'Ashok Gold Updated');
      expect(plans.first.paidCount, 1);
      expect(computeSavingsMetrics(plans.first).currentBalancePaise, 250000);
    });

    test('v3 to v4 upgrade creates savings_installments and preserves existing balance', () async {
      final upgradedDb = AppDatabase(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('''
              CREATE TABLE user_profiles (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                created_at INTEGER NOT NULL
              );
              CREATE TABLE incomes (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                amount_paise INTEGER NOT NULL,
                is_recurring INTEGER NOT NULL DEFAULT 1,
                month INTEGER NOT NULL,
                created_at INTEGER NOT NULL
              );
              CREATE TABLE spends (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                amount_paise INTEGER NOT NULL,
                category TEXT NOT NULL DEFAULT 'misc',
                is_recurring INTEGER NOT NULL DEFAULT 0,
                spent_at INTEGER NOT NULL
              );
              CREATE TABLE loans (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                amount_paise INTEGER NOT NULL,
                due_day INTEGER NOT NULL,
                from_month INTEGER NOT NULL,
                to_month INTEGER NOT NULL,
                created_at INTEGER NOT NULL
              );
              CREATE TABLE loan_installments (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                loan_id INTEGER NOT NULL REFERENCES loans (id) ON DELETE CASCADE,
                due_date INTEGER NOT NULL,
                amount_paise INTEGER NOT NULL,
                is_paid INTEGER NOT NULL DEFAULT 0,
                paid_at INTEGER NULL
              );
              CREATE TABLE savings_plans (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                plan_type TEXT NOT NULL,
                amount_paise INTEGER NOT NULL,
                annual_return_percent REAL NOT NULL,
                frequency TEXT NOT NULL,
                start_date INTEGER NOT NULL,
                end_date INTEGER NULL,
                created_at INTEGER NOT NULL
              );
              CREATE TABLE savings_top_ups (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                plan_id INTEGER NOT NULL REFERENCES savings_plans (id) ON DELETE CASCADE,
                amount_paise INTEGER NOT NULL,
                deposited_at INTEGER NOT NULL
              );
              INSERT INTO savings_plans (name, plan_type, amount_paise, annual_return_percent, frequency, start_date, created_at)
                VALUES ('Ashok Gold Plan', 'gold', 200000, 0.0, 'monthly', ${DateTime(2025, 1, 1).millisecondsSinceEpoch ~/ 1000}, ${DateTime(2025, 1, 1).millisecondsSinceEpoch ~/ 1000});
              PRAGMA user_version = 3;
            ''');
          },
        ),
      );
      addTearDown(upgradedDb.close);

      final plans = await upgradedDb.watchSavingsPlans().first;
      expect(plans.length, 1);
      expect(plans.first.installments.length, 12);
      expect(plans.first.paidCount, 12);
      expect(computeSavingsMetrics(plans.first).currentBalancePaise, 2400000);
    });

    test('sample template imports cleanly into a new database', () async {
      final sampleBytes = buildSampleTemplateExcelBytes();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final result = await importExcelBytesIntoDatabase(
        db,
        sampleBytes,
        replaceExisting: true,
      );
      expect(result.incomesCount, 1);
      expect(result.spendsCount, 2);
      expect(result.loansCount, 1);
      expect(result.installmentsCount, 2);
      expect(result.savingsCount, 1);
    });
  });

  group('CalculatorEngine', () {
    test('handles +, -, ×, ÷, decimals, chaining, and divide-by-zero', () {
      final calc = CalculatorEngine();
      calc
        ..inputDigit('1')
        ..inputDigit('2')
        ..inputOperator('+')
        ..inputDigit('8')
        ..evaluate();
      expect(calc.display, '20');

      calc
        ..inputOperator('−')
        ..inputDigit('5')
        ..inputOperator('×')
        ..inputDigit('3')
        ..evaluate();
      expect(calc.display, '45');

      calc
        ..inputOperator('÷')
        ..inputDigit('2')
        ..evaluate();
      expect(calc.display, '22.5');

      calc
        ..inputOperator('÷')
        ..inputDigit('0')
        ..evaluate();
      expect(calc.display, 'Error');

      calc.clear();
      expect(calc.display, '0');
    });
  });

  group('SpendCategory custom categories', () {
    test('normalizes built-ins, preserves custom names, and merges cleanly', () {
      expect(SpendCategory.normalizeStorage('Food'), 'food');
      expect(SpendCategory.normalizeStorage('  Travel  '), 'Travel');
      expect(SpendCategory.labelFor('food'), 'Food');
      expect(SpendCategory.labelFor('Travel'), 'Travel');

      final merged = SpendCategory.mergeCategories(['food', 'Travel', 'travel', 'Gym']);
      expect(merged, ['fuel', 'food', 'snacks', 'bills', 'misc', 'Travel', 'Gym']);
    });
  });

  group('Loan outflow calculation', () {
    test('counts only paid loan EMIs for the target month', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final now = DateTime.now();
      final thisMonth = DateTime(now.year, now.month, 1);
      final nextMonth = DateTime(now.year, now.month + 1, 1);

      await db.createLoanWithInstallments(
        title: 'Bike EMI',
        amountPaise: 300000,
        dueDay: 5,
        fromMonth: thisMonth,
        toMonth: nextMonth,
      );

      var loans = await db.watchLoansWithInstallments().first;
      expect(computeLoanOutflowForMonth(loans, thisMonth), 0);

      // Mark current month's installment as paid
      await db.toggleInstallmentPaid(loans.first.installments.first);
      loans = await db.watchLoansWithInstallments().first;
      expect(computeLoanOutflowForMonth(loans, thisMonth), 300000);
      expect(computeLoanOutflowForMonth(loans, nextMonth), 0);
    });
  });

  group('Savings duration end date calculation', () {
    test('computes inclusive end dates for daily, weekly, monthly, and yearly', () {
      final start = DateTime(2024, 2, 29);
      expect(
        calculateSavingsEndDate(start, SavingsFrequency.daily, 10),
        DateTime(2024, 3, 9),
      );
      expect(
        calculateSavingsEndDate(start, SavingsFrequency.weekly, 4),
        DateTime(2024, 3, 21),
      );
      expect(
        calculateSavingsEndDate(DateTime(2026, 12, 14), SavingsFrequency.monthly, 12),
        DateTime(2027, 11, 14),
      );
      expect(
        calculateSavingsEndDate(start, SavingsFrequency.yearly, 2),
        DateTime(2025, 2, 28),
      );
    });
  });
}
