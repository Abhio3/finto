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

  if (type == SavingsType.gold) {
    var invested = !start.isAfter(today) ? plan.amountPaise : 0;
    for (final topUp in item.topUps) {
      if (!_dateOnly(topUp.depositedAt).isAfter(today)) {
        invested += topUp.amountPaise;
      }
    }
    return SavingsMetrics(
      currentBalancePaise: invested,
      investedPrincipalPaise: invested,
      expectedReturnsPaise: 0,
      projectedMaturityPaise: invested,
      progress: invested > 0 ? 1.0 : 0.0,
      horizonDate: today,
      hasExplicitEndDate: false,
    );
  }

  // If no end date is provided, project 1 year from start (or 1 year ahead if past start+1y).
  final oneYearFromStart = clampDayInMonth(start.year + 1, start.month, start.day);
  final horizon = validEnd ??
      (today.isAfter(oneYearFromStart)
          ? clampDayInMonth(today.year + 1, today.month, today.day)
          : oneYearFromStart);

  final accrualCap = validEnd != null && today.isAfter(validEnd) ? validEnd : today;

  // Collect cashflows: (date, amountPaise)
  final currentCashflows = <(DateTime, int)>[];
  final projectedCashflows = <(DateTime, int)>[];

  if (type == SavingsType.fd) {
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
    if (!d.isAfter(horizon)) {
      projectedCashflows.add((d, topUp.amountPaise));
    } else {
      // Manual top-ups after horizon still contribute to current balance
      projectedCashflows.add((d, topUp.amountPaise));
    }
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
