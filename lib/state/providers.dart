import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/money.dart';
import '../data/database.dart';
import '../domain/savings_calculator.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

class NavIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setIndex(int index) => state = index;
}

final navIndexProvider = NotifierProvider<NavIndexNotifier, int>(
  NavIndexNotifier.new,
);

final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  return ref.watch(databaseProvider).watchUserProfile();
});

final allIncomesProvider = StreamProvider<List<Income>>((ref) {
  return ref.watch(databaseProvider).watchAllIncomes();
});

final currentMonthIncomesProvider = StreamProvider<List<Income>>((ref) {
  final month = normalizeMonth(DateTime.now());
  return ref.watch(databaseProvider).watchIncomesForMonth(month);
});

final monthIncomesProvider =
    StreamProvider.family<List<Income>, DateTime>((ref, month) {
  return ref.watch(databaseProvider).watchIncomesForMonth(normalizeMonth(month));
});

final recentSpendsProvider = StreamProvider<List<Spend>>((ref) {
  return ref.watch(databaseProvider).watchRecentSpends(limit: 3);
});

final currentMonthSpendsProvider = StreamProvider<List<Spend>>((ref) {
  final month = normalizeMonth(DateTime.now());
  return ref.watch(databaseProvider).watchSpendsForMonth(month);
});

final monthSpendsProvider =
    StreamProvider.family<List<Spend>, DateTime>((ref, month) {
  return ref.watch(databaseProvider).watchSpendsForMonth(normalizeMonth(month));
});

final spendCategoriesProvider = StreamProvider<List<String>>((ref) {
  return ref.watch(databaseProvider).watchSpendCategories();
});

final loansProvider = StreamProvider<List<LoanWithInstallments>>((ref) {
  return ref.watch(databaseProvider).watchLoansWithInstallments();
});

final savingsPlansProvider = StreamProvider<List<SavingsPlanWithTopUps>>((ref) {
  return ref.watch(databaseProvider).watchSavingsPlans();
});

class SavingsDashboardTotals {
  const SavingsDashboardTotals({
    required this.totalBalancePaise,
    required this.totalInvestedPaise,
    required this.totalExpectedReturnsPaise,
    required this.overallProgress,
    required this.items,
  });

  final int totalBalancePaise;
  final int totalInvestedPaise;
  final int totalExpectedReturnsPaise;
  final double overallProgress;
  final List<(SavingsPlanWithTopUps, SavingsMetrics)> items;
}

final savingsTotalsProvider = Provider<AsyncValue<SavingsDashboardTotals>>((ref) {
  final plansAsync = ref.watch(savingsPlansProvider);
  return plansAsync.whenData((plans) {
    final evaluated = plans
        .map((p) => (p, computeSavingsMetrics(p)))
        .toList(growable: false);
    var totalBalance = 0;
    var totalInvested = 0;
    var totalReturns = 0;
    var totalMaturity = 0;
    for (final (_, metrics) in evaluated) {
      totalBalance += metrics.currentBalancePaise;
      totalInvested += metrics.investedPrincipalPaise;
      totalReturns += metrics.expectedReturnsPaise;
      totalMaturity += metrics.projectedMaturityPaise;
    }
    final progress = totalMaturity <= 0
        ? 0.0
        : (totalBalance / totalMaturity).clamp(0.0, 1.0);
    return SavingsDashboardTotals(
      totalBalancePaise: totalBalance,
      totalInvestedPaise: totalInvested,
      totalExpectedReturnsPaise: totalReturns,
      overallProgress: progress,
      items: evaluated,
    );
  });
});

final monthSavingsOutflowProvider = Provider.family<int, DateTime>((ref, month) {
  final plans = ref.watch(savingsPlansProvider).value ?? const <SavingsPlanWithTopUps>[];
  return computeSavingsOutflowForMonth(plans, normalizeMonth(month));
});

final monthLoanOutflowProvider = Provider.family<int, DateTime>((ref, month) {
  final loans = ref.watch(loansProvider).value ?? const <LoanWithInstallments>[];
  return computeLoanOutflowForMonth(loans, normalizeMonth(month));
});
