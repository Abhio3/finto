import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../domain/spend_category.dart';
import '../../state/providers.dart';
import '../widgets/backup_sheet.dart';
import '../widgets/charts.dart';
import '../widgets/income_sheet.dart';
import '../widgets/spend_sheet.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final currentMonth = normalizeMonth(now);
    final profile = ref.watch(userProfileProvider).value;
    final monthSpendsAsync = ref.watch(currentMonthSpendsProvider);
    final monthIncomesAsync = ref.watch(currentMonthIncomesProvider);
    final monthSavedPaise = ref.watch(monthSavingsOutflowProvider(currentMonth));
    final recentSpendsAsync = ref.watch(recentSpendsProvider);
    final loansAsync = ref.watch(loansProvider);
    final savingsAsync = ref.watch(savingsTotalsProvider);

    final baseGreeting = greetingForHour(now.hour);
    final greeting = (profile == null || profile.name.trim().isEmpty)
        ? baseGreeting
        : '${baseGreeting.substring(0, baseGreeting.length - 1)}, ${profile.name}!';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      style: AppTypography.titleLg,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('EEEE, d MMMM').format(now),
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              _HeaderCircleButton(
                tooltip: 'Income & Profile',
                icon: Icons.account_balance_wallet_outlined,
                onTap: () => showIncomeManagerSheet(context),
              ),
              const SizedBox(width: AppSpacing.xs),
              _HeaderCircleButton(
                tooltip: 'Backup & Restore',
                icon: Icons.backup_outlined,
                onTap: () => showBackupSheet(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Monthly Balance Hero Card (Income - Spends - Savings)
          _MonthlyBalanceHeroCard(
            month: currentMonth,
            spendsAsync: monthSpendsAsync,
            incomesAsync: monthIncomesAsync,
            savedPaise: monthSavedPaise,
            onTap: () => ref.read(navIndexProvider.notifier).setIndex(1),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Savings + Loans Overview Cards
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _SavingsOverviewCard(
                  savingsAsync: savingsAsync,
                  onTap: () => ref.read(navIndexProvider.notifier).setIndex(3),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _LoanOverviewCard(
                  loansAsync: loansAsync,
                  onTap: () => ref.read(navIndexProvider.notifier).setIndex(2),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Recent 3 Spends + Plus Button next to it
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Spends', style: AppTypography.titleSm),
              TextButton(
                onPressed: () => ref.read(navIndexProvider.notifier).setIndex(1),
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: recentSpendsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) =>
                      _EmptyCard(message: 'Could not load spends: $e'),
                  data: (spends) {
                    if (spends.isEmpty) {
                      return const _EmptyCard(
                        message: 'No spends recorded yet. Tap + to log one.',
                      );
                    }
                    return Card(
                      child: Column(
                        children: [
                          for (var i = 0; i < spends.length; i++) ...[
                            if (i > 0) const Divider(height: 1),
                            _RecentSpendRow(spend: spends[i]),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Tooltip(
                  message: 'Add spend',
                  child: Material(
                    color: AppColors.primary,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: () => showSpendSheet(context),
                      customBorder: const CircleBorder(),
                      child: const SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.add,
                          color: AppColors.onPrimary,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Category Breakdown Section (Spend Categories + Loans & Savings)
          const Text('Categories', style: AppTypography.titleSm),
          const SizedBox(height: AppSpacing.xs),
          _CategoryBreakdownCard(
            month: currentMonth,
            spendsAsync: monthSpendsAsync,
            loansAsync: loansAsync,
            savingsAsync: savingsAsync,
            onTapLoans: () => ref.read(navIndexProvider.notifier).setIndex(2),
            onTapSavings: () => ref.read(navIndexProvider.notifier).setIndex(3),
          ),
        ],
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.canvas,
        shape: const CircleBorder(
          side: BorderSide(color: AppColors.hairline),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 20, color: AppColors.ink),
          ),
        ),
      ),
    );
  }
}

class _MonthlyBalanceHeroCard extends StatelessWidget {
  const _MonthlyBalanceHeroCard({
    required this.month,
    required this.spendsAsync,
    required this.incomesAsync,
    required this.savedPaise,
    required this.onTap,
  });

  final DateTime month;
  final AsyncValue<List<Spend>> spendsAsync;
  final AsyncValue<List<Income>> incomesAsync;
  final int savedPaise;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceDark,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: spendsAsync.when(
            loading: () => const SizedBox(
              height: 118,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.onPrimary),
              ),
            ),
            error: (e, _) => Text(
              'Unable to load monthly summary',
              style: AppTypography.bodyMd.copyWith(color: AppColors.onPrimary),
            ),
            data: (spends) {
              final spentPaise =
                  spends.fold<int>(0, (sum, s) => sum + s.amountPaise);
              final incomes = incomesAsync.value ?? const <Income>[];
              final incomePaise =
                  incomes.fold<int>(0, (sum, inc) => sum + inc.amountPaise);
              final remainingPaise = incomePaise - spentPaise - savedPaise;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${DateFormat('MMMM yyyy').format(month)} Balance',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.onPrimary.withValues(alpha: 0.78),
                        ),
                      ),
                      Text(
                        '${spends.length} ${spends.length == 1 ? 'spend' : 'spends'}',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.onPrimary.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    formatInr(remainingPaise),
                    style: AppTypography.displayHero.copyWith(
                      color: remainingPaise < 0
                          ? AppColors.signaturePeach
                          : AppColors.onPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Spent ${formatInr(spentPaise)}  •  Saved ${formatInr(savedPaise)}  •  Income ${formatInr(incomePaise)}',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      color: AppColors.onPrimary.withValues(alpha: 0.78),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  MonthlySpendBarChart(
                    month: month,
                    spends: spends,
                    barColor: AppColors.signatureMint,
                    trackColor: AppColors.onPrimary.withValues(alpha: 0.16),
                    height: 44,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SavingsOverviewCard extends StatelessWidget {
  const _SavingsOverviewCard({
    required this.savingsAsync,
    required this.onTap,
  });

  final AsyncValue<SavingsDashboardTotals> savingsAsync;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.signatureForest,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: savingsAsync.when(
            loading: () => const SizedBox(height: 92),
            error: (_, _) => Text(
              'Savings',
              style: AppTypography.labelMd.copyWith(color: AppColors.onPrimary),
            ),
            data: (totals) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Savings',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.onPrimary.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  formatInr(totals.totalBalancePaise),
                  style: AppTypography.titleSm.copyWith(
                    color: AppColors.onPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${totals.items.length} ${totals.items.length == 1 ? 'plan' : 'plans'}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.signatureMint,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                SubtleProgressBar(
                  progress: totals.overallProgress,
                  fillColor: AppColors.signatureMint,
                  trackColor: AppColors.onPrimary.withValues(alpha: 0.2),
                  height: 6,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoanOverviewCard extends StatelessWidget {
  const _LoanOverviewCard({
    required this.loansAsync,
    required this.onTap,
  });

  final AsyncValue<List<LoanWithInstallments>> loansAsync;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.signatureCream,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: loansAsync.when(
            loading: () => const SizedBox(height: 92),
            error: (_, _) => const Text('Loans', style: AppTypography.labelMd),
            data: (loans) {
              final pendingPaise =
                  loans.fold<int>(0, (s, l) => s + l.pendingPaise);
              final pendingCount =
                  loans.fold<int>(0, (s, l) => s + l.pendingCount);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Loans Pending', style: AppTypography.caption),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    formatInr(pendingPaise),
                    style: AppTypography.titleSm.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    pendingCount == 0
                        ? 'All settled'
                        : '$pendingCount ${pendingCount == 1 ? 'EMI' : 'EMIs'} due',
                    style: AppTypography.caption.copyWith(
                      color: pendingCount > 0
                          ? AppColors.signatureCoral
                          : AppColors.success,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SubtleProgressBar(
                    progress: loans.isEmpty
                        ? 0
                        : () {
                            final total = loans.fold<int>(
                              0,
                              (s, l) => s + l.totalPaise,
                            );
                            final paid = loans.fold<int>(
                              0,
                              (s, l) => s + l.paidPaise,
                            );
                            return total == 0 ? 0.0 : paid / total;
                          }(),
                    fillColor: AppColors.ink,
                    trackColor: AppColors.ink.withValues(alpha: 0.14),
                    height: 6,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _RecentSpendRow extends StatelessWidget {
  const _RecentSpendRow({required this.spend});

  final Spend spend;

  @override
  Widget build(BuildContext context) {
    final categoryLabel = SpendCategory.labelFor(spend.category);
    final dateText = DateFormat('d MMM yyyy • h:mm a').format(spend.spentAt);
    final subtitle = spend.isRecurring
        ? '$categoryLabel • Recurring • $dateText'
        : '$categoryLabel • $dateText';

    return InkWell(
      onTap: () => showSpendSheet(context, existing: spend),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    spend.title,
                    style: AppTypography.labelMd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              formatInr(spend.amountPaise),
              style: AppTypography.amountRow,
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  const _CategoryBreakdownCard({
    required this.month,
    required this.spendsAsync,
    required this.loansAsync,
    required this.savingsAsync,
    required this.onTapLoans,
    required this.onTapSavings,
  });

  final DateTime month;
  final AsyncValue<List<Spend>> spendsAsync;
  final AsyncValue<List<LoanWithInstallments>> loansAsync;
  final AsyncValue<SavingsDashboardTotals> savingsAsync;
  final VoidCallback onTapLoans;
  final VoidCallback onTapSavings;

  @override
  Widget build(BuildContext context) {
    final spends = spendsAsync.value ?? const <Spend>[];
    final orderedCats = SpendCategory.mergeCategories(
      spends.map((s) => s.category),
    );
    final totalsByCat = <String, int>{for (final c in orderedCats) c: 0};
    var totalSpendsPaise = 0;
    for (final s in spends) {
      final cat = SpendCategory.normalizeStorage(s.category);
      final key = orderedCats.firstWhere(
        (c) => c.toLowerCase() == cat.toLowerCase(),
        orElse: () => cat,
      );
      totalsByCat[key] = (totalsByCat[key] ?? 0) + s.amountPaise;
      totalSpendsPaise += s.amountPaise;
    }

    final loans = loansAsync.value ?? const <LoanWithInstallments>[];
    var monthLoanPaise = 0;
    for (final loan in loans) {
      for (final inst in loan.installments) {
        if (inst.dueDate.year == month.year && inst.dueDate.month == month.month) {
          monthLoanPaise += inst.amountPaise;
        }
      }
    }

    final savingsBalancePaise = savingsAsync.value?.totalBalancePaise ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < orderedCats.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.sm),
              _CategoryBarRow(
                label: SpendCategory.labelFor(orderedCats[i]),
                amountPaise: totalsByCat[orderedCats[i]] ?? 0,
                ratio: totalSpendsPaise == 0
                    ? 0.0
                    : (totalsByCat[orderedCats[i]] ?? 0) / totalSpendsPaise,
                barColor: AppColors.ink,
              ),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Divider(height: 1),
            ),
            const Text('Other', style: AppTypography.caption),
            const SizedBox(height: AppSpacing.xs),
            InkWell(
              onTap: onTapLoans,
              borderRadius: BorderRadius.circular(AppRadii.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Loans (This Month)', style: AppTypography.bodyMd),
                    Text(
                      formatInr(monthLoanPaise),
                      style: AppTypography.amountRow,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            InkWell(
              onTap: onTapSavings,
              borderRadius: BorderRadius.circular(AppRadii.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Savings (Total)', style: AppTypography.bodyMd),
                    Text(
                      formatInr(savingsBalancePaise),
                      style: AppTypography.amountRow.copyWith(
                        color: AppColors.signatureForest,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBarRow extends StatelessWidget {
  const _CategoryBarRow({
    required this.label,
    required this.amountPaise,
    required this.ratio,
    required this.barColor,
  });

  final String label;
  final int amountPaise;
  final double ratio;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTypography.bodyMd),
            Text(formatInr(amountPaise), style: AppTypography.amountRow),
          ],
        ),
        const SizedBox(height: 4),
        SubtleProgressBar(
          progress: ratio,
          fillColor: barColor,
          height: 6,
        ),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surfaceSoft,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(message, style: AppTypography.bodyMd),
      ),
    );
  }
}
