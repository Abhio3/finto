import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finance_tracker/core/money.dart';
import 'package:finance_tracker/data/database.dart';
import 'package:finance_tracker/domain/savings_calculator.dart';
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
  });
}
