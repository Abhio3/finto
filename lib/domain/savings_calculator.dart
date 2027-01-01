import 'dart:math' as math;

import '../core/money.dart';
import '../data/database.dart';

enum SavingsType {
  personalBank('personal_bank', 'Personal Bank'),
  rd('rd', 'RD'),
  fd('fd', 'FD'),
  gold('gold', 'Gold');

  const SavingsType(this.storageValue, this.label);
  final String storageValue;
  final String label;

  static SavingsType fromStorage(String value) =>
      values.firstWhere((e) => e.storageValue == value, orElse: () => personalBank);
}

enum SavingsFrequency {
  oneTime('one_time', 'One-time', 1),
  daily('daily', 'Daily', 365),
  weekly('weekly', 'Weekly', 52),
  monthly('monthly', 'Monthly', 12),
  yearly('yearly', 'Yearly', 1);

  const SavingsFrequency(this.storageValue, this.label, this.periodsPerYear);
  final String storageValue;
  final String label;
  final int periodsPerYear;

  static SavingsFrequency fromStorage(String value) =>
      values.firstWhere((e) => e.storageValue == value, orElse: () => monthly);
}

class SavingsMetrics {
  const SavingsMetrics({
    required this.currentBalancePaise,
    required this.investedPrincipalPaise,
    required this.expectedReturnsPaise,
    required this.projectedMaturityPaise,
    required this.progress,
    required this.horizonDate,
    required this.hasExplicitEndDate,
  });

  final int currentBalancePaise;
  final int investedPrincipalPaise;
  final int expectedReturnsPaise;
  final int projectedMaturityPaise;
  final double progress;
  final DateTime horizonDate;
  final bool hasExplicitEndDate;
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _advancePeriod(DateTime origin, SavingsFrequency freq, int step) {
  return switch (freq) {
    SavingsFrequency.oneTime => origin,
    SavingsFrequency.daily => origin.add(Duration(days: step)),
    SavingsFrequency.weekly => origin.add(Duration(days: step * 7)),
    SavingsFrequency.monthly =>
      clampDayInMonth(origin.year, origin.month + step, origin.day),
    SavingsFrequency.yearly =>
      clampDayInMonth(origin.year + step, origin.month, origin.day),
  };
}

double _compoundFactor({
  required DateTime from,
  required DateTime to,
  required double annualRatePercent,
  required SavingsFrequency compoundingFrequency,
}) {
  if (!to.isAfter(from) || annualRatePercent <= 0) return 1.0;
  final years = to.difference(from).inDays / 365.0;
  final r = annualRatePercent / 100.0;
  final n = compoundingFrequency.periodsPerYear.toDouble();
  return math.pow(1.0 + r / n, n * years).toDouble();
}

SavingsMetrics computeSavingsMetrics(
  SavingsPlanWithTopUps item, {
  DateTime? asOf,
}) {
  final plan = item.plan;
  final today = _dateOnly(asOf ?? DateTime.now());
  final start = _dateOnly(plan.startDate);
  final explicitEnd = plan.endDate == null ? null : _dateOnly(plan.endDate!);
  final validEnd = (explicitEnd != null && explicitEnd.isBefore(start))
      ? start
      : explicitEnd;

  final type = SavingsType.fromStorage(plan.planType);
  final freq = SavingsFrequency.fromStorage(plan.frequency);
  final hasSchedule = item.installments.isNotEmpty;

  if (type == SavingsType.gold) {
    var invested = 0;
    var projectedTotal = 0;

    if (hasSchedule) {
      for (final inst in item.installments) {
        projectedTotal += inst.amountPaise;
        if (inst.isPaid) invested += inst.amountPaise;
      }
    } else if (freq == SavingsFrequency.oneTime) {
      if (!start.isAfter(today)) invested += plan.amountPaise;
      projectedTotal += plan.amountPaise;
    } else {
      var step = 0;
      while (step <= 20000) {
        final occ = _advancePeriod(start, freq, step);
        if (occ.isAfter(today) || (validEnd != null && occ.isAfter(validEnd))) {
          break;
        }
        invested += plan.amountPaise;
        projectedTotal += plan.amountPaise;
        step++;
      }
    }

    for (final topUp in item.topUps) {
      if (!_dateOnly(topUp.depositedAt).isAfter(today)) {
        invested += topUp.amountPaise;
      }
      projectedTotal += topUp.amountPaise;
    }

    final target = math.max(invested, projectedTotal);
    return SavingsMetrics(
      currentBalancePaise: invested,
      investedPrincipalPaise: invested,
      expectedReturnsPaise: 0,
      projectedMaturityPaise: target,
      progress: target <= 0 ? 0.0 : (invested / target).clamp(0.0, 1.0),
      horizonDate: today,
      hasExplicitEndDate: validEnd != null,
    );
  }

  final oneYearFromStart = clampDayInMonth(start.year + 1, start.month, start.day);
  var horizon = validEnd ??
      (today.isAfter(oneYearFromStart)
          ? clampDayInMonth(today.year + 1, today.month, today.day)
          : oneYearFromStart);
  if (hasSchedule) {
    for (final inst in item.installments) {
      final d = _dateOnly(inst.dueDate);
      if (d.isAfter(horizon)) horizon = d;
    }
  }

  final accrualCap = validEnd != null && today.isAfter(validEnd) ? validEnd : today;

  final currentCashflows = <(DateTime, int)>[];
  final projectedCashflows = <(DateTime, int)>[];

  if (hasSchedule) {
    for (final inst in item.installments) {
      final d = _dateOnly(inst.dueDate);
      projectedCashflows.add((d, inst.amountPaise));
      if (inst.isPaid) {
        currentCashflows.add((d, inst.amountPaise));
      }
    }
  } else if (type == SavingsType.fd || freq == SavingsFrequency.oneTime) {
    if (!start.isAfter(accrualCap)) {
      currentCashflows.add((start, plan.amountPaise));
    }
    if (!start.isAfter(horizon)) {
      projectedCashflows.add((start, plan.amountPaise));
    }
  } else {
    var step = 0;
    while (true) {
      final occ = _advancePeriod(start, freq, step);
      if (occ.isAfter(horizon) || step > 20000) break;
      projectedCashflows.add((occ, plan.amountPaise));
      if (!occ.isAfter(accrualCap)) {
        currentCashflows.add((occ, plan.amountPaise));
      }
      step++;
    }
  }

  for (final topUp in item.topUps) {
    final d = _dateOnly(topUp.depositedAt);
    if (!d.isAfter(today)) {
      currentCashflows.add((d, topUp.amountPaise));
    }
    projectedCashflows.add((d, topUp.amountPaise));
  }

  var investedNow = 0;
  var balanceNow = 0.0;
  for (final (date, amount) in currentCashflows) {
    investedNow += amount;
    balanceNow += amount *
        _compoundFactor(
          from: date,
          to: accrualCap,
          annualRatePercent: plan.annualReturnPercent,
          compoundingFrequency: freq,
        );
  }

  var projectedInvested = 0;
  var projectedMaturity = 0.0;
  for (final (date, amount) in projectedCashflows) {
    projectedInvested += amount;
    final target = date.isAfter(horizon) ? date : horizon;
    projectedMaturity += amount *
        _compoundFactor(
          from: date,
          to: target,
          annualRatePercent: plan.annualReturnPercent,
          compoundingFrequency: freq,
        );
  }

  final currentBalancePaise = balanceNow.round();
  final projectedMaturityPaise = math.max(currentBalancePaise, projectedMaturity.round());
  final expectedReturnsPaise = math.max(0, projectedMaturityPaise - projectedInvested);
  final progress = projectedMaturityPaise <= 0
      ? 0.0
      : (currentBalancePaise / projectedMaturityPaise).clamp(0.0, 1.0);

  return SavingsMetrics(
    currentBalancePaise: currentBalancePaise,
    investedPrincipalPaise: investedNow,
    expectedReturnsPaise: expectedReturnsPaise,
    projectedMaturityPaise: projectedMaturityPaise,
    progress: progress,
    horizonDate: horizon,
    hasExplicitEndDate: validEnd != null,
  );
}

/// Computes total savings paid/deposited during [month].
/// Counts Paid installments in [month] (or scheduled fallback if unscheduled) + top-ups.
int computeSavingsOutflowForMonth(
  List<SavingsPlanWithTopUps> plans,
  DateTime month,
) {
  final monthStart = DateTime(month.year, month.month, 1);
  final monthEnd = DateTime(month.year, month.month + 1, 1);
  var total = 0;

  for (final item in plans) {
    if (item.installments.isNotEmpty) {
      for (final inst in item.installments) {
        if (!inst.isPaid) continue;
        final d = _dateOnly(inst.dueDate);
        if (!d.isBefore(monthStart) && d.isBefore(monthEnd)) {
          total += inst.amountPaise;
        }
      }
    } else {
      final plan = item.plan;
      final start = _dateOnly(plan.startDate);
      final explicitEnd = plan.endDate == null ? null : _dateOnly(plan.endDate!);
      final validEnd = (explicitEnd != null && explicitEnd.isBefore(start))
          ? start
          : explicitEnd;
      final type = SavingsType.fromStorage(plan.planType);
      final freq = SavingsFrequency.fromStorage(plan.frequency);

      if (type == SavingsType.fd || freq == SavingsFrequency.oneTime) {
        if (!start.isBefore(monthStart) && start.isBefore(monthEnd)) {
          total += plan.amountPaise;
        }
      } else {
        var step = 0;
        while (step <= 20000) {
          final occ = _advancePeriod(start, freq, step);
          if (!occ.isBefore(monthEnd)) break;
          if (validEnd != null && occ.isAfter(validEnd)) break;
          if (!occ.isBefore(monthStart)) {
            total += plan.amountPaise;
          }
          step++;
        }
      }
    }

    for (final topUp in item.topUps) {
      final d = _dateOnly(topUp.depositedAt);
      if (!d.isBefore(monthStart) && d.isBefore(monthEnd)) {
        total += topUp.amountPaise;
      }
    }
  }

  return total;
}

/// Computes total loan EMIs marked Paid for [month].
int computeLoanOutflowForMonth(
  List<LoanWithInstallments> loans,
  DateTime month,
) {
  final monthStart = DateTime(month.year, month.month, 1);
  final monthEnd = DateTime(month.year, month.month + 1, 1);
  var total = 0;

  for (final loan in loans) {
    for (final inst in loan.installments) {
      if (!inst.isPaid) continue;
      final d = _dateOnly(inst.dueDate);
      if (!d.isBefore(monthStart) && d.isBefore(monthEnd)) {
        total += inst.amountPaise;
      }
    }
  }

  return total;
}

/// Calculates the inclusive end date for [count] periods starting on [start].
DateTime calculateSavingsEndDate(
  DateTime start,
  SavingsFrequency freq,
  int count,
) {
  final steps = count - 1;
  return switch (freq) {
    SavingsFrequency.oneTime => start,
    SavingsFrequency.daily => start.add(Duration(days: steps)),
    SavingsFrequency.weekly => start.add(Duration(days: steps * 7)),
    SavingsFrequency.monthly =>
      clampDayInMonth(start.year, start.month + steps, start.day),
    SavingsFrequency.yearly =>
      clampDayInMonth(start.year + steps, start.month, start.day),
  };
}
