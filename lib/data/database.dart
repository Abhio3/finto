import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../core/money.dart';
import '../domain/spend_category.dart';

part 'database.g.dart';

class UserProfiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Incomes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 120)();
  IntColumn get amountPaise => integer()();
  BoolColumn get isRecurring => boolean().withDefault(const Constant(true))();
  DateTimeColumn get month => dateTime()(); // Normalized to 1st of month
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Spends extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 120)();
  IntColumn get amountPaise => integer()();
  TextColumn get category => text().withDefault(const Constant('misc'))();
  BoolColumn get isRecurring => boolean().withDefault(const Constant(false))();
  DateTimeColumn get spentAt => dateTime()();
}

class Loans extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 120)();
  IntColumn get amountPaise => integer()();
  IntColumn get dueDay => integer()();
  DateTimeColumn get fromMonth => dateTime()();
  DateTimeColumn get toMonth => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class LoanInstallments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get loanId => integer().references(Loans, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get dueDate => dateTime()();
  IntColumn get amountPaise => integer()();
  BoolColumn get isPaid => boolean().withDefault(const Constant(false))();
  DateTimeColumn get paidAt => dateTime().nullable()();
}

class SavingsPlans extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get planType => text()(); // personal_bank | rd | fd | gold
  IntColumn get amountPaise => integer()();
  RealColumn get annualReturnPercent => real()();
  TextColumn get frequency => text()(); // daily | weekly | monthly | yearly
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class SavingsTopUps extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get planId => integer().references(SavingsPlans, #id, onDelete: KeyAction.cascade)();
  IntColumn get amountPaise => integer()();
  DateTimeColumn get depositedAt => dateTime()();
}

class SavingsInstallments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get planId => integer().references(SavingsPlans, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get dueDate => dateTime()();
  IntColumn get amountPaise => integer()();
  BoolColumn get isPaid => boolean().withDefault(const Constant(false))();
  DateTimeColumn get paidAt => dateTime().nullable()();
}

class LoanWithInstallments {
  LoanWithInstallments({required this.loan, required this.installments});

  final Loan loan;
  final List<LoanInstallment> installments;

  int get paidCount => installments.where((i) => i.isPaid).length;
  int get pendingCount => installments.length - paidCount;
  int get paidPaise => installments.where((i) => i.isPaid).fold(0, (s, i) => s + i.amountPaise);
  int get pendingPaise =>
      installments.where((i) => !i.isPaid).fold(0, (s, i) => s + i.amountPaise);
  int get totalPaise => installments.fold(0, (s, i) => s + i.amountPaise);
  bool get isFullyPaid => installments.isNotEmpty && pendingCount == 0;
}

class SavingsPlanWithTopUps {
  SavingsPlanWithTopUps({
    required this.plan,
    required this.topUps,
    this.installments = const [],
  });

  final SavingsPlan plan;
  final List<SavingsTopUp> topUps;
  final List<SavingsInstallment> installments;

  int get paidCount => installments.where((i) => i.isPaid).length;
  int get pendingCount => installments.length - paidCount;
  bool get isCompleted => installments.isNotEmpty && pendingCount == 0;
}

@DriftDatabase(
  tables: [
    UserProfiles,
    Incomes,
    Spends,
    Loans,
    LoanInstallments,
    SavingsPlans,
    SavingsTopUps,
    SavingsInstallments,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'finance_tracker'));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(userProfiles);
            await m.createTable(incomes);
          }
          if (from < 3) {
            await m.addColumn(spends, spends.category);
            await m.addColumn(spends, spends.isRecurring);
          }
          if (from < 4) {
            await m.createTable(savingsInstallments);
            final existingPlans = await select(savingsPlans).get();
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);
            for (final plan in existingPlans) {
              final dates = _generateSavingsDueDates(
                planType: plan.planType,
                frequency: plan.frequency,
                startDate: plan.startDate,
                endDate: plan.endDate,
              );
              await batch((b) {
                b.insertAll(
                  savingsInstallments,
                  dates.map((d) {
                    final alreadyPaid = !d.isAfter(today);
                    return SavingsInstallmentsCompanion.insert(
                      planId: plan.id,
                      dueDate: d,
                      amountPaise: plan.amountPaise,
                      isPaid: Value(alreadyPaid),
                      paidAt: Value(alreadyPaid ? d : null),
                    );
                  }).toList(),
                );
              });
            }
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  // ---- Profile ----

  Stream<UserProfile?> watchUserProfile() {
    return (select(userProfiles)..limit(1)).watchSingleOrNull();
  }

  Future<void> saveUserProfile(String name) async {
    final trimmed = name.trim();
    final existing = await (select(userProfiles)..limit(1)).getSingleOrNull();
    if (existing == null) {
      await into(userProfiles).insert(
        UserProfilesCompanion.insert(name: trimmed),
      );
    } else {
      await update(userProfiles).replace(existing.copyWith(name: trimmed));
    }
  }

  Future<void> completeOnboarding({
    required String name,
    String? incomeTitle,
    int? incomeAmountPaise,
    bool isRecurring = true,
    DateTime? incomeMonth,
  }) {
    return transaction(() async {
      await saveUserProfile(name);
      if (incomeAmountPaise != null && incomeAmountPaise > 0) {
        final title = (incomeTitle == null || incomeTitle.trim().isEmpty)
            ? 'Monthly Income'
            : incomeTitle.trim();
        await addIncome(
          title: title,
          amountPaise: incomeAmountPaise,
          isRecurring: isRecurring,
          month: incomeMonth ?? DateTime.now(),
        );
      }
    });
  }

  // ---- Incomes ----

  Stream<List<Income>> watchAllIncomes() {
    return (select(incomes)
          ..orderBy([
            (t) => OrderingTerm.desc(t.isRecurring),
            (t) => OrderingTerm.desc(t.month),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .watch();
  }

  /// Streams incomes applicable to [month]:
  /// - standard recurring incomes whose start month <= [month]
  /// - one-time incomes whose month == [month]
  Stream<List<Income>> watchIncomesForMonth(DateTime month) {
    final target = normalizeMonth(month);
    return watchAllIncomes().map(
      (all) => all.where((inc) {
        final incMonth = normalizeMonth(inc.month);
        return inc.isRecurring
            ? !incMonth.isAfter(target)
            : incMonth == target;
      }).toList(),
    );
  }

  Future<int> addIncome({
    required String title,
    required int amountPaise,
    required bool isRecurring,
    required DateTime month,
  }) {
    return into(incomes).insert(
      IncomesCompanion.insert(
        title: title.trim(),
        amountPaise: amountPaise,
        isRecurring: Value(isRecurring),
        month: normalizeMonth(month),
      ),
    );
  }

  Future<bool> updateIncome(Income income) {
    return update(incomes).replace(
      income.copyWith(
        title: income.title.trim(),
        month: normalizeMonth(income.month),
      ),
    );
  }

  Future<int> deleteIncome(int id) =>
      (delete(incomes)..where((t) => t.id.equals(id))).go();

  // ---- Daily Spends ----

  Stream<List<Spend>> watchRecentSpends({int limit = 3}) {
    return (select(spends)
          ..orderBy([(t) => OrderingTerm.desc(t.spentAt), (t) => OrderingTerm.desc(t.id)])
          ..limit(limit))
        .watch();
  }

  Stream<List<Spend>> watchSpendsForMonth(DateTime month) {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 1);
    return (select(spends)
          ..where((t) =>
              (t.spentAt.isBiggerOrEqualValue(start) &
                  t.spentAt.isSmallerThanValue(end)) |
              (t.isRecurring.equals(true) & t.spentAt.isSmallerThanValue(end)))
          ..orderBy([(t) => OrderingTerm.desc(t.spentAt), (t) => OrderingTerm.desc(t.id)]))
        .watch();
  }

  Stream<List<String>> watchSpendCategories() {
    return select(spends)
        .watch()
        .map((rows) => SpendCategory.mergeCategories(rows.map((r) => r.category)));
  }

  Future<int> addSpend({
    required String title,
    required int amountPaise,
    String category = 'misc',
    bool isRecurring = false,
    DateTime? spentAt,
  }) {
    return into(spends).insert(
      SpendsCompanion.insert(
        title: title.trim(),
        amountPaise: amountPaise,
        category: Value(category),
        isRecurring: Value(isRecurring),
        spentAt: spentAt ?? DateTime.now(),
      ),
    );
  }

  Future<bool> updateSpend(Spend spend) => update(spends).replace(spend);

  Future<int> deleteSpend(int id) =>
      (delete(spends)..where((t) => t.id.equals(id))).go();

  // ---- Loans ----

  Stream<List<LoanWithInstallments>> watchLoansWithInstallments() {
    final query = select(loans).join([
      leftOuterJoin(
        loanInstallments,
        loanInstallments.loanId.equalsExp(loans.id),
      ),
    ])
      ..orderBy([
        OrderingTerm.desc(loans.createdAt),
        OrderingTerm.asc(loanInstallments.dueDate),
      ]);

    return query.watch().map((rows) {
      final grouped = <int, LoanWithInstallments>{};
      for (final row in rows) {
        final loan = row.readTable(loans);
        final installment = row.readTableOrNull(loanInstallments);
        final bucket = grouped.putIfAbsent(
          loan.id,
          () => LoanWithInstallments(loan: loan, installments: []),
        );
        if (installment != null) {
          bucket.installments.add(installment);
        }
      }
      return grouped.values.toList();
    });
  }

  Future<int> createLoanWithInstallments({
    required String title,
    required int amountPaise,
    required int dueDay,
    required DateTime fromMonth,
    required DateTime toMonth,
  }) {
    final normalizedFrom = normalizeMonth(fromMonth);
    final normalizedTo = normalizeMonth(toMonth);
    final months = monthsBetween(normalizedFrom, normalizedTo);
    if (months.isEmpty || months.length > 600) {
      throw ArgumentError('Loan duration must be between 1 and 600 months.');
    }

    return transaction(() async {
      final loanId = await into(loans).insert(
        LoansCompanion.insert(
          title: title.trim(),
          amountPaise: amountPaise,
          dueDay: dueDay.clamp(1, 31),
          fromMonth: normalizedFrom,
          toMonth: normalizedTo,
        ),
      );
      await batch((b) {
        b.insertAll(
          loanInstallments,
          months
              .map(
                (m) => LoanInstallmentsCompanion.insert(
                  loanId: loanId,
                  dueDate: clampDayInMonth(m.year, m.month, dueDay),
                  amountPaise: amountPaise,
                ),
              )
              .toList(),
        );
      });
      return loanId;
    });
  }

  Future<void> updateLoanWithInstallments({
    required Loan existingLoan,
    required List<LoanInstallment> existingInstallments,
    required String title,
    required int amountPaise,
    required int dueDay,
    required DateTime fromMonth,
    required DateTime toMonth,
  }) {
    final normalizedFrom = normalizeMonth(fromMonth);
    final normalizedTo = normalizeMonth(toMonth);
    final months = monthsBetween(normalizedFrom, normalizedTo);
    if (months.isEmpty || months.length > 600) {
      throw ArgumentError('Loan duration must be between 1 and 600 months.');
    }

    // Preserve Paid status per (year, month) when months/dueDay/amount are edited.
    final paidByMonth = <(int, int), LoanInstallment>{
      for (final inst in existingInstallments)
        if (inst.isPaid) (inst.dueDate.year, inst.dueDate.month): inst,
    };

    return transaction(() async {
      await update(loans).replace(
        existingLoan.copyWith(
          title: title.trim(),
          amountPaise: amountPaise,
          dueDay: dueDay.clamp(1, 31),
          fromMonth: normalizedFrom,
          toMonth: normalizedTo,
        ),
      );
      await (delete(loanInstallments)
            ..where((t) => t.loanId.equals(existingLoan.id)))
          .go();
      await batch((b) {
        b.insertAll(
          loanInstallments,
          months.map((m) {
            final prev = paidByMonth[(m.year, m.month)];
            return LoanInstallmentsCompanion.insert(
              loanId: existingLoan.id,
              dueDate: clampDayInMonth(m.year, m.month, dueDay),
              amountPaise: amountPaise,
              isPaid: Value(prev != null),
              paidAt: Value(prev?.paidAt),
            );
          }).toList(),
        );
      });
    });
  }

  Future<void> toggleInstallmentPaid(LoanInstallment installment) {
    final nextPaid = !installment.isPaid;
    return (update(loanInstallments)..where((t) => t.id.equals(installment.id)))
        .write(
      LoanInstallmentsCompanion(
        isPaid: Value(nextPaid),
        paidAt: Value(nextPaid ? DateTime.now() : null),
      ),
    );
  }

  Future<int> deleteLoan(int loanId) =>
      (delete(loans)..where((t) => t.id.equals(loanId))).go();

  // ---- Savings ----

  static List<DateTime> _generateSavingsDueDates({
    required String planType,
    required String frequency,
    required DateTime startDate,
    DateTime? endDate,
  }) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    if (planType == 'fd' || frequency == 'one_time') {
      return [start];
    }
    final horizon = endDate != null
        ? DateTime(endDate.year, endDate.month, endDate.day)
        : clampDayInMonth(start.year + 1, start.month, start.day);
    final effectiveEnd = horizon.isBefore(start) ? start : horizon;

    final dates = <DateTime>[];
    var step = 0;
    while (step < 600) {
      final occ = switch (frequency) {
        'daily' => start.add(Duration(days: step)),
        'weekly' => start.add(Duration(days: step * 7)),
        'yearly' => clampDayInMonth(start.year + step, start.month, start.day),
        _ => clampDayInMonth(start.year, start.month + step, start.day),
      };
      if (occ.isAfter(effectiveEnd)) break;
      dates.add(occ);
      step++;
      // Cap open-ended daily/weekly plans at 1 year horizon cleanly
      if (endDate == null &&
          ((frequency == 'daily' && step >= 30) ||
              (frequency == 'weekly' && step >= 52) ||
              (frequency == 'monthly' && step >= 12) ||
              (frequency == 'yearly' && step >= 5))) {
        break;
      }
    }
    return dates.isEmpty ? [start] : dates;
  }

  Stream<List<SavingsPlanWithTopUps>> watchSavingsPlans() {
    final query = select(savingsPlans).join([
      leftOuterJoin(
        savingsTopUps,
        savingsTopUps.planId.equalsExp(savingsPlans.id),
      ),
      leftOuterJoin(
        savingsInstallments,
        savingsInstallments.planId.equalsExp(savingsPlans.id),
      ),
    ])
      ..orderBy([
        OrderingTerm.desc(savingsPlans.createdAt),
        OrderingTerm.asc(savingsInstallments.dueDate),
        OrderingTerm.desc(savingsTopUps.depositedAt),
      ]);

    return query.watch().map((rows) {
      final plansMap = <int, SavingsPlan>{};
      final topUpsMap = <int, Map<int, SavingsTopUp>>{};
      final instMap = <int, Map<int, SavingsInstallment>>{};

      for (final row in rows) {
        final plan = row.readTable(savingsPlans);
        plansMap.putIfAbsent(plan.id, () => plan);

        final topUp = row.readTableOrNull(savingsTopUps);
        if (topUp != null) {
          topUpsMap.putIfAbsent(plan.id, () => {})[topUp.id] = topUp;
        }
        final inst = row.readTableOrNull(savingsInstallments);
        if (inst != null) {
          instMap.putIfAbsent(plan.id, () => {})[inst.id] = inst;
        }
      }
      return [
        for (final entry in plansMap.entries)
          SavingsPlanWithTopUps(
            plan: entry.value,
            topUps: topUpsMap[entry.key]?.values.toList() ?? const [],
            installments: instMap[entry.key]?.values.toList() ?? const [],
          ),
      ];
    });
  }

  Future<int> createSavingsPlan({
    required String name,
    required String planType,
    required int amountPaise,
    required double annualReturnPercent,
    required String frequency,
    required DateTime startDate,
    DateTime? endDate,
    bool generateInstallments = true,
  }) {
    final normalizedStart = DateTime(startDate.year, startDate.month, startDate.day);
    final normalizedEnd = endDate == null
        ? null
        : DateTime(endDate.year, endDate.month, endDate.day);

    return transaction(() async {
      final planId = await into(savingsPlans).insert(
        SavingsPlansCompanion.insert(
          name: name.trim(),
          planType: planType,
          amountPaise: amountPaise,
          annualReturnPercent: annualReturnPercent,
          frequency: frequency,
          startDate: normalizedStart,
          endDate: Value(normalizedEnd),
        ),
      );
      if (generateInstallments) {
        final dates = _generateSavingsDueDates(
          planType: planType,
          frequency: frequency,
          startDate: normalizedStart,
          endDate: normalizedEnd,
        );
        final isOneOff = planType == 'fd' || frequency == 'one_time';
        await batch((b) {
          b.insertAll(
            savingsInstallments,
            dates
                .map(
                  (d) => SavingsInstallmentsCompanion.insert(
                    planId: planId,
                    dueDate: d,
                    amountPaise: amountPaise,
                    isPaid: Value(isOneOff),
                    paidAt: Value(isOneOff ? d : null),
                  ),
                )
                .toList(),
          );
        });
      }
      return planId;
    });
  }

  Future<void> updateSavingsPlanWithInstallments({
    required SavingsPlan existingPlan,
    required List<SavingsInstallment> existingInstallments,
    required String name,
    required String planType,
    required int amountPaise,
    required double annualReturnPercent,
    required String frequency,
    required DateTime startDate,
    DateTime? endDate,
  }) {
    final normalizedStart = DateTime(startDate.year, startDate.month, startDate.day);
    final normalizedEnd = endDate == null
        ? null
        : DateTime(endDate.year, endDate.month, endDate.day);
    final dates = _generateSavingsDueDates(
      planType: planType,
      frequency: frequency,
      startDate: normalizedStart,
      endDate: normalizedEnd,
    );

    final paidByDateKey = <String, SavingsInstallment>{
      for (final inst in existingInstallments)
        if (inst.isPaid)
          '${inst.dueDate.year}-${inst.dueDate.month}-${inst.dueDate.day}': inst,
    };
    final paidByMonthKey = <(int, int), SavingsInstallment>{
      for (final inst in existingInstallments)
        if (inst.isPaid) (inst.dueDate.year, inst.dueDate.month): inst,
    };
    final isOneOff = planType == 'fd' || frequency == 'one_time';

    return transaction(() async {
      await update(savingsPlans).replace(
        existingPlan.copyWith(
          name: name.trim(),
          planType: planType,
          amountPaise: amountPaise,
          annualReturnPercent: annualReturnPercent,
          frequency: frequency,
          startDate: normalizedStart,
          endDate: Value(normalizedEnd),
        ),
      );
      await (delete(savingsInstallments)
            ..where((t) => t.planId.equals(existingPlan.id)))
          .go();
      await batch((b) {
        b.insertAll(
          savingsInstallments,
          dates.map((d) {
            final prev = paidByDateKey['${d.year}-${d.month}-${d.day}'] ??
                (frequency == 'monthly' || frequency == 'yearly'
                    ? paidByMonthKey[(d.year, d.month)]
                    : null);
            final paid = prev != null || isOneOff;
            return SavingsInstallmentsCompanion.insert(
              planId: existingPlan.id,
              dueDate: d,
              amountPaise: amountPaise,
              isPaid: Value(paid),
              paidAt: Value(prev?.paidAt ?? (isOneOff ? d : null)),
            );
          }).toList(),
        );
      });
    });
  }

  Future<void> toggleSavingsInstallmentPaid(SavingsInstallment installment) {
    final nextPaid = !installment.isPaid;
    return (update(savingsInstallments)
          ..where((t) => t.id.equals(installment.id)))
        .write(
      SavingsInstallmentsCompanion(
        isPaid: Value(nextPaid),
        paidAt: Value(nextPaid ? DateTime.now() : null),
      ),
    );
  }

  Future<int> addSavingsTopUp({
    required int planId,
    required int amountPaise,
    DateTime? depositedAt,
  }) {
    return into(savingsTopUps).insert(
      SavingsTopUpsCompanion.insert(
        planId: planId,
        amountPaise: amountPaise,
        depositedAt: depositedAt ?? DateTime.now(),
      ),
    );
  }

  Future<int> deleteSavingsPlan(int planId) =>
      (delete(savingsPlans)..where((t) => t.id.equals(planId))).go();

  // ---- Backup Snapshot Helpers ----

  Future<UserProfile?> getSingleUserProfile() =>
      (select(userProfiles)..limit(1)).getSingleOrNull();

  Future<List<Income>> getAllIncomesList() =>
      (select(incomes)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();

  Future<List<Spend>> getAllSpendsList() =>
      (select(spends)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();

  Future<List<LoanWithInstallments>> getAllLoansWithInstallments() async {
    final allLoans =
        await (select(loans)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    final allInstallments = await (select(loanInstallments)
          ..orderBy([(t) => OrderingTerm.asc(t.dueDate)]))
        .get();
    final byLoan = <int, List<LoanInstallment>>{};
    for (final inst in allInstallments) {
      byLoan.putIfAbsent(inst.loanId, () => []).add(inst);
    }
    return [
      for (final l in allLoans)
        LoanWithInstallments(loan: l, installments: byLoan[l.id] ?? []),
    ];
  }

  Future<List<SavingsPlanWithTopUps>> getAllSavingsPlansWithTopUps() async {
    final allPlans =
        await (select(savingsPlans)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    final allTopUps = await (select(savingsTopUps)
          ..orderBy([(t) => OrderingTerm.asc(t.depositedAt)]))
        .get();
    final allInstallments = await (select(savingsInstallments)
          ..orderBy([(t) => OrderingTerm.asc(t.dueDate)]))
        .get();
    final topUpsByPlan = <int, List<SavingsTopUp>>{};
    for (final topUp in allTopUps) {
      topUpsByPlan.putIfAbsent(topUp.planId, () => []).add(topUp);
    }
    final instByPlan = <int, List<SavingsInstallment>>{};
    for (final inst in allInstallments) {
      instByPlan.putIfAbsent(inst.planId, () => []).add(inst);
    }
    return [
      for (final p in allPlans)
        SavingsPlanWithTopUps(
          plan: p,
          topUps: topUpsByPlan[p.id] ?? [],
          installments: instByPlan[p.id] ?? [],
        ),
    ];
  }

  Future<void> clearAllDataForRestore() async {
    await delete(loanInstallments).go();
    await delete(loans).go();
    await delete(savingsInstallments).go();
    await delete(savingsTopUps).go();
    await delete(savingsPlans).go();
    await delete(spends).go();
    await delete(incomes).go();
    await delete(userProfiles).go();
  }
}
