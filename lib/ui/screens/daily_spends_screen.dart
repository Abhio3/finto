import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../domain/spend_category.dart';
import '../../state/providers.dart';
import '../widgets/charts.dart';
import '../widgets/spend_sheet.dart';

class DailySpendsScreen extends ConsumerStatefulWidget {
  const DailySpendsScreen({super.key});

  @override
  ConsumerState<DailySpendsScreen> createState() => _DailySpendsScreenState();
}

class _DailySpendsScreenState extends ConsumerState<DailySpendsScreen> {
  static const int _maxMonthsBack = 120;
  static const int _maxMonthsAhead = 12;
  static const int _totalPages = _maxMonthsBack + _maxMonthsAhead + 1;

  late final PageController _pageController;
  int _pageIndex = _maxMonthsBack;

  DateTime get _currentMonth => normalizeMonth(DateTime.now());

  DateTime _monthAtPage(int page) {
    final delta = page - _maxMonthsBack;
    return DateTime(_currentMonth.year, _currentMonth.month + delta, 1);
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _maxMonthsBack);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openAddSpend() {
    final targetMonth = _monthAtPage(_pageIndex);
    final now = DateTime.now();
    final spentAt = _pageIndex == _maxMonthsBack
        ? now
        : clampDayInMonth(targetMonth.year, targetMonth.month, now.day);
    showSpendSheet(context, initialSpentAt: spentAt);
  }

  void _goToPage(int page) {
    if (page < 0 || page >= _totalPages) return;
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeMonth = _monthAtPage(_pageIndex);

    return SafeArea(
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.xs),

          // Month switcher (supports past & upcoming months)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed:
                      _pageIndex > 0 ? () => _goToPage(_pageIndex - 1) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Column(
                  children: [
                    Text(
                      DateFormat('MMMM yyyy').format(activeMonth),
                      style: AppTypography.titleSm,
                    ),
                    Text(
                      'Swipe to view other months',
                      style: AppTypography.caption.copyWith(fontSize: 11),
                    ),
                  ],
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: _pageIndex + 1 < _totalPages
                      ? () => _goToPage(_pageIndex + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),

          // Swipeable Monthly Spends Pages
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _totalPages,
              onPageChanged: (index) => setState(() => _pageIndex = index),
              itemBuilder: (context, index) => _MonthSpendsPage(
                month: _monthAtPage(index),
              ),
            ),
          ),

          // Sticky Add Spend bar above the bottom navigation
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            decoration: const BoxDecoration(
              color: AppColors.canvas,
              border: Border(top: BorderSide(color: AppColors.hairline)),
            ),
            child: FilledButton.icon(
              onPressed: _openAddSpend,
              style: FilledButton.styleFrom(shape: const StadiumBorder()),
              icon: const Icon(Icons.add),
              label: const Text('Add Spend'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthSpendsPage extends ConsumerWidget {
  const _MonthSpendsPage({required this.month});

  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spendsAsync = ref.watch(monthSpendsProvider(month));
    final incomesAsync = ref.watch(monthIncomesProvider(month));
    final savedPaise = ref.watch(monthSavingsOutflowProvider(month));
    final loanPaidPaise = ref.watch(monthLoanOutflowProvider(month));

    return spendsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading spends: $e')),
      data: (spends) {
        final totalPaise =
            spends.fold<int>(0, (sum, item) => sum + item.amountPaise);
        final incomes = incomesAsync.value ?? const <Income>[];
        final incomePaise =
            incomes.fold<int>(0, (sum, item) => sum + item.amountPaise);
        final remainingPaise =
            incomePaise - totalPaise - savedPaise - loanPaidPaise;

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          children: [
            Card(
              color: AppColors.signatureCream,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Monthly Total', style: AppTypography.caption),
                        Text(
                          '${spends.length} ${spends.length == 1 ? 'spend' : 'spends'}',
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      formatInr(totalPaise),
                      style: AppTypography.displayMd,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Income ${formatInr(incomePaise)}  •  Saved ${formatInr(savedPaise)}'
                      '${loanPaidPaise > 0 ? '  •  Loans ${formatInr(loanPaidPaise)}' : ''}  •  Balance ${formatInr(remainingPaise)}',
                      style: AppTypography.caption.copyWith(
                        color: remainingPaise < 0
                            ? AppColors.signatureCoral
                            : AppColors.muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    MonthlySpendBarChart(
                      month: month,
                      spends: spends,
                      barColor: AppColors.ink,
                      trackColor: AppColors.ink.withValues(alpha: 0.14),
                      height: 44,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (spends.isEmpty)
              Card(
                color: AppColors.surfaceSoft,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    'No spends in ${DateFormat('MMMM yyyy').format(month)}.',
                    style: AppTypography.bodyMd,
                  ),
                ),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < spends.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _SpendListTile(spend: spends[i]),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SpendListTile extends ConsumerWidget {
  const _SpendListTile({required this.spend});

  final Spend spend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryLabel = SpendCategory.labelFor(spend.category);
    final dateText = DateFormat('d MMM yyyy • h:mm a').format(spend.spentAt);
    final subtitleText = spend.isRecurring
        ? '$categoryLabel • Recurring • $dateText'
        : '$categoryLabel • $dateText';

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xxs,
      ),
      title: Text(
        spend.title,
        style: AppTypography.labelMd,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        subtitleText,
        style: AppTypography.caption,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(formatInr(spend.amountPaise), style: AppTypography.amountRow),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            tooltip: 'Edit spend',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: () => showSpendSheet(context, existing: spend),
          ),
          IconButton(
            tooltip: 'Delete spend',
            icon: const Icon(
              Icons.delete_outline,
              size: 20,
              color: AppColors.signatureCoral,
            ),
            onPressed: () async {
              final db = ref.read(databaseProvider);
              await db.deleteSpend(spend.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Deleted "${spend.title}"'),
                    action: SnackBarAction(
                      label: 'Undo',
                      onPressed: () => db.addSpend(
                        title: spend.title,
                        amountPaise: spend.amountPaise,
                        category: spend.category,
                        isRecurring: spend.isRecurring,
                        spentAt: spend.spentAt,
                      ),
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
