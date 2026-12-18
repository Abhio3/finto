import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../domain/savings_calculator.dart';
import '../../state/providers.dart';
import '../widgets/charts.dart';

class SavingsScreen extends ConsumerWidget {
  const SavingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savingsAsync = ref.watch(savingsTotalsProvider);

    return SafeArea(
      child: savingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading savings: $e')),
        data: (totals) {
          final activePlans =
              totals.items.where((e) => !e.$1.isCompleted).toList();
          final completedPlans =
              totals.items.where((e) => e.$1.isCompleted).toList();

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Savings', style: AppTypography.titleLg),
                  FilledButton.icon(
                    onPressed: () => _showSavingsSheet(context),
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('Add Plan'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Savings Dashboard Hero Card
              Card(
                color: AppColors.signatureForest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Savings',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.onPrimary.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        formatInr(totals.totalBalancePaise),
                        style: AppTypography.displayHero.copyWith(
                          color: AppColors.onPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: _HeroStat(
                              label: 'Invested',
                              value: formatInr(totals.totalInvestedPaise),
                            ),
                          ),
                          Expanded(
                            child: _HeroStat(
                              label: 'Expected Returns',
                              value: formatInr(totals.totalExpectedReturnsPaise),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Savings Progress',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.onPrimary.withValues(alpha: 0.8),
                            ),
                          ),
                          Text(
                            '${(totals.overallProgress * 100).round()}%',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.signatureMint,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      SubtleProgressBar(
                        progress: totals.overallProgress,
                        fillColor: AppColors.signatureMint,
                        trackColor: AppColors.onPrimary.withValues(alpha: 0.2),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              if (totals.items.isEmpty)
                Card(
                  color: AppColors.surfaceSoft,
                  child: const Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      'No savings plans yet. Tap Add Plan to create a Personal Bank, RD, FD, or Gold goal.',
                      style: AppTypography.bodyMd,
                    ),
                  ),
                ),

              if (activePlans.isNotEmpty) ...[
                const Text('Active Plans', style: AppTypography.titleSm),
                const SizedBox(height: AppSpacing.xs),
                for (final (planItem, metrics) in activePlans) ...[
                  _SavingsPlanCard(
                    item: planItem,
                    metrics: metrics,
                    initiallyExpanded: activePlans.length == 1,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],

              if (completedPlans.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                const Text('Completed Plans', style: AppTypography.titleSm),
                const SizedBox(height: AppSpacing.xs),
                for (final (planItem, metrics) in completedPlans) ...[
                  _SavingsPlanCard(
                    item: planItem,
                    metrics: metrics,
                    initiallyExpanded: false,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: AppColors.onPrimary.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.titleSm.copyWith(
            color: AppColors.onPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SavingsPlanCard extends ConsumerWidget {
  const _SavingsPlanCard({
    required this.item,
    required this.metrics,
    required this.initiallyExpanded,
  });

  final SavingsPlanWithTopUps item;
  final SavingsMetrics metrics;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = item.plan;
    final type = SavingsType.fromStorage(plan.planType);
    final freq = SavingsFrequency.fromStorage(plan.frequency);
    final isGold = type == SavingsType.gold;
    final totalCount = item.installments.length;
    final pct = (metrics.progress * 100).round();

    return Card(
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          childrenPadding: const EdgeInsets.only(bottom: AppSpacing.xs),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  plan.name,
                  style: AppTypography.labelMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: isGold
                      ? AppColors.signatureYellow.withValues(alpha: 0.45)
                      : AppColors.surfaceSoft,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  border: isGold ? null : Border.all(color: AppColors.hairline),
                ),
                child: Text(
                  type.label,
                  style: AppTypography.caption.copyWith(fontSize: 11),
                ),
              ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.xxs),
              Text(
                isGold
                    ? (freq == SavingsFrequency.oneTime
                        ? 'One-time • Started ${DateFormat('d MMM yyyy').format(plan.startDate)}'
                        : '${formatInr(plan.amountPaise)} / ${freq.label.toLowerCase()} • ${item.paidCount}/$totalCount paid')
                    : type == SavingsType.fd
                        ? '${formatInr(plan.amountPaise)} principal • ${plan.annualReturnPercent.toStringAsFixed(1)}% p.a.'
                        : '${formatInr(plan.amountPaise)} / ${freq.label.toLowerCase()} • ${plan.annualReturnPercent.toStringAsFixed(1)}% p.a. • ${item.paidCount}/$totalCount paid',
                style: AppTypography.caption,
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Text(
                    'Balance: ${formatInr(metrics.currentBalancePaise)}',
                    style: AppTypography.amountRow,
                  ),
                  if (!isGold) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '+${formatInr(metrics.expectedReturnsPaise)} est.',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.success,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text('$pct%', style: AppTypography.caption),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              SubtleProgressBar(
                progress: metrics.progress,
                fillColor: item.isCompleted
                    ? AppColors.success
                    : AppColors.signatureForest,
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit plan',
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: () => _showSavingsSheet(context, existing: item),
              ),
              IconButton(
                tooltip: 'Delete plan',
                icon: const Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: AppColors.signatureCoral,
                ),
                onPressed: () => _confirmDelete(context, ref, plan),
              ),
            ],
          ),
          children: [
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Payment Schedule (${item.paidCount}/$totalCount)',
                    style: AppTypography.caption,
                  ),
                  TextButton.icon(
                    onPressed: () => _showTopUpDialog(context, ref, plan),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Top Up'),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < item.installments.length; i++) ...[
              const Divider(height: 1),
              _SavingsInstallmentRow(installment: item.installments[i]),
            ],
            if (item.topUps.isNotEmpty) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Extra Top-Ups: ${item.topUps.map((t) => formatInr(t.amountPaise)).join(', ')}',
                    style: AppTypography.caption,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showTopUpDialog(
    BuildContext context,
    WidgetRef ref,
    SavingsPlan plan,
  ) async {
    final amountPaise = await showDialog<int>(
      context: context,
      builder: (ctx) => _TopUpDialog(planName: plan.name),
    );
    if (amountPaise != null) {
      await ref.read(databaseProvider).addSavingsTopUp(
            planId: plan.id,
            amountPaise: amountPaise,
          );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    SavingsPlan plan,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Savings Plan'),
        content: Text('Delete "${plan.name}" and all its payment schedule?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.signatureCoral),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(databaseProvider).deleteSavingsPlan(plan.id);
    }
  }
}

class _SavingsInstallmentRow extends ConsumerWidget {
  const _SavingsInstallmentRow({required this.installment});

  final SavingsInstallment installment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPaid = installment.isPaid;
    final dueText = DateFormat('d MMM yyyy').format(installment.dueDate);

    return InkWell(
      onTap: () =>
          ref.read(databaseProvider).toggleSavingsInstallmentPaid(installment),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Icon(
              isPaid ? Icons.check_circle : Icons.radio_button_unchecked,
              color: isPaid ? AppColors.success : AppColors.muted,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Due $dueText', style: AppTypography.bodyMd),
                  if (isPaid && installment.paidAt != null)
                    Text(
                      'Paid on ${DateFormat('d MMM yyyy').format(installment.paidAt!)}',
                      style: AppTypography.caption.copyWith(fontSize: 11),
                    ),
                ],
              ),
            ),
            Text(formatInr(installment.amountPaise), style: AppTypography.amountRow),
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isPaid
                    ? AppColors.signatureMint.withValues(alpha: 0.45)
                    : AppColors.signaturePeach.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(AppRadii.full),
              ),
              child: Text(
                isPaid ? 'Paid' : 'Pending',
                style: AppTypography.caption.copyWith(
                  color: isPaid ? AppColors.signatureForest : AppColors.signatureCoral,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopUpDialog extends StatefulWidget {
  const _TopUpDialog({required this.planName});

  final String planName;

  @override
  State<_TopUpDialog> createState() => _TopUpDialogState();
}

class _TopUpDialogState extends State<_TopUpDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Top Up ${widget.planName}'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
          ],
          decoration: const InputDecoration(
            labelText: 'Deposit Amount (₹)',
            prefixText: '₹ ',
          ),
          validator: (v) =>
              parseInrToPaise(v ?? '') == null ? 'Enter valid amount > 0' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!formKeyValid()) return;
            Navigator.of(context).pop(parseInrToPaise(_controller.text));
          },
          child: const Text('Add'),
        ),
      ],
    );
  }

  bool formKeyValid() => _formKey.currentState?.validate() ?? false;
}

Future<void> _showSavingsSheet(
  BuildContext context, {
  SavingsPlanWithTopUps? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (ctx) => _SavingsPlanSheet(existing: existing),
  );
}

class _SavingsPlanSheet extends ConsumerStatefulWidget {
  const _SavingsPlanSheet({this.existing});

  final SavingsPlanWithTopUps? existing;

  @override
  ConsumerState<_SavingsPlanSheet> createState() => _SavingsPlanSheetState();
}

class _SavingsPlanSheetState extends ConsumerState<_SavingsPlanSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late final TextEditingController _returnsController;
  late final TextEditingController _durationController;

  late SavingsType _type;
  late SavingsFrequency _frequency;
  late DateTime _startDate;
  DateTime? _endDate;
  String? _dateError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      final p = existing.plan;
      _nameController = TextEditingController(text: p.name);
      _amountController = TextEditingController(
        text: p.amountPaise % 100 == 0
            ? '${p.amountPaise ~/ 100}'
            : (p.amountPaise / 100).toStringAsFixed(2),
      );
      _returnsController = TextEditingController(
        text: p.annualReturnPercent.toString(),
      );
      _type = SavingsType.fromStorage(p.planType);
      _frequency = SavingsFrequency.fromStorage(p.frequency);
      _startDate = p.startDate;
      _endDate = p.endDate;
      _durationController = TextEditingController(
        text: (p.endDate != null && existing.installments.isNotEmpty)
            ? '${existing.installments.length}'
            : '',
      );
    } else {
      _nameController = TextEditingController();
      _amountController = TextEditingController();
      _returnsController = TextEditingController(text: '7.0');
      _durationController = TextEditingController();
      _type = SavingsType.rd;
      _frequency = SavingsFrequency.monthly;
      _startDate = DateTime.now();
      _endDate = null;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _returnsController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  String get _durationLabel => switch (_frequency) {
        SavingsFrequency.daily => 'No. of days (Opt.)',
        SavingsFrequency.weekly => 'No. of weeks (Opt.)',
        SavingsFrequency.monthly => 'No. of months (Opt.)',
        SavingsFrequency.yearly => 'No. of years (Opt.)',
        SavingsFrequency.oneTime => 'Duration',
      };

  DateTime _calculateEndDate(DateTime start, SavingsFrequency freq, int count) {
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

  void _syncEndDateFromDuration(String raw) {
    final count = int.tryParse(raw.trim());
    if (count == null || count < 1 || count > 600) {
      if (raw.trim().isEmpty) {
        setState(() {
          _endDate = null;
          _dateError = null;
        });
      }
      return;
    }
    setState(() {
      _endDate = _calculateEndDate(_startDate, _frequency, count);
      _dateError = null;
    });
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : (_endDate ?? _startDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2060),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        final count = int.tryParse(_durationController.text.trim());
        if (count != null && count >= 1 && count <= 600) {
          _endDate = _calculateEndDate(_startDate, _frequency, count);
        }
      } else {
        _endDate = picked;
        _durationController.clear();
      }
      _dateError = (_endDate != null && _endDate!.isBefore(_startDate))
          ? 'End date must be on or after Start date'
          : null;
    });
  }

  Future<void> _submit() async {
    final isGold = _type == SavingsType.gold;
    final effectiveEndDate =
        _frequency == SavingsFrequency.oneTime ? null : _endDate;
    if (effectiveEndDate != null && effectiveEndDate.isBefore(_startDate)) {
      setState(() => _dateError = 'End date must be on or after Start date');
      return;
    }
    if (!_formKey.currentState!.validate() || _saving) return;

    final paise = parseInrToPaise(_amountController.text)!;
    final rate = isGold ? 0.0 : double.parse(_returnsController.text.trim());
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      final existing = widget.existing;
      if (existing == null) {
        await db.createSavingsPlan(
          name: _nameController.text,
          planType: _type.storageValue,
          amountPaise: paise,
          annualReturnPercent: rate,
          frequency: _frequency.storageValue,
          startDate: _startDate,
          endDate: effectiveEndDate,
        );
      } else {
        await db.updateSavingsPlanWithInstallments(
          existingPlan: existing.plan,
          existingInstallments: existing.installments,
          name: _nameController.text,
          planType: _type.storageValue,
          amountPaise: paise,
          annualReturnPercent: rate,
          frequency: _frequency.storageValue,
          startDate: _startDate,
          endDate: effectiveEndDate,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isGold = _type == SavingsType.gold;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + bottomInset,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEdit ? 'Edit Savings Plan' : 'Add Savings Plan',
                style: AppTypography.titleLg,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _nameController,
                autofocus: !isEdit,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Plan name',
                  hintText: isGold
                      ? 'e.g. Digital Gold, 24K Coin'
                      : 'e.g. Emergency Fund, SBI RD',
                  counterText: '',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a plan name' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text('Type', style: AppTypography.caption),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  for (final t in SavingsType.values)
                    ChoiceChip(
                      label: Text(t.label),
                      selected: _type == t,
                      onSelected: (_) => setState(() {
                        _type = t;
                        if (t == SavingsType.gold) {
                          _dateError = null;
                          if (_frequency == SavingsFrequency.oneTime) {
                            _frequency = SavingsFrequency.monthly;
                          }
                        } else if (_frequency == SavingsFrequency.oneTime) {
                          _frequency = SavingsFrequency.monthly;
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (isGold) ...[
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Amount (₹)',
                    prefixText: '₹ ',
                  ),
                  validator: (v) => parseInrToPaise(v ?? '') == null
                      ? 'Invalid amount'
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text('Frequency', style: AppTypography.caption),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    for (final f in SavingsFrequency.values)
                      ChoiceChip(
                        label: Text(f.label),
                        selected: _frequency == f,
                        onSelected: (_) {
                          setState(() => _frequency = f);
                          _syncEndDateFromDuration(_durationController.text);
                        },
                      ),
                  ],
                ),
              ] else ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _amountController,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                        ],
                        decoration: InputDecoration(
                          labelText: _type == SavingsType.fd
                              ? 'Principal (₹)'
                              : 'Amount (₹)',
                          prefixText: '₹ ',
                        ),
                        validator: (v) => parseInrToPaise(v ?? '') == null
                            ? 'Invalid amount'
                            : null,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _returnsController,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Annual Returns',
                          suffixText: '%',
                        ),
                        validator: (v) {
                          final parsed = double.tryParse((v ?? '').trim());
                          if (parsed == null || parsed < 0 || parsed > 100) {
                            return '0 - 100%';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _type == SavingsType.fd
                      ? 'Compounding Frequency'
                      : 'Frequency',
                  style: AppTypography.caption,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    for (final f in SavingsFrequency.values
                        .where((f) => f != SavingsFrequency.oneTime))
                      ChoiceChip(
                        label: Text(f.label),
                        selected: _frequency == f,
                        onSelected: (_) {
                          setState(() => _frequency = f);
                          _syncEndDateFromDuration(_durationController.text);
                        },
                      ),
                  ],
                ),
              ],
              if (_frequency != SavingsFrequency.oneTime) ...[
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _durationController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: _syncEndDateFromDuration,
                  decoration: InputDecoration(
                    labelText: _durationLabel,
                    hintText: 'e.g. 12',
                  ),
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (text.isEmpty) return null;
                    final n = int.tryParse(text);
                    if (n == null || n < 1 || n > 600) {
                      return 'Enter 1 to 600';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _pickDate(isStart: true),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isGold && _frequency == SavingsFrequency.oneTime
                                ? 'Purchase date'
                                : 'Start date',
                            style: AppTypography.caption,
                          ),
                          Text(DateFormat('d MMM yyyy').format(_startDate)),
                        ],
                      ),
                    ),
                  ),
                  if (_frequency != SavingsFrequency.oneTime) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _pickDate(isStart: false),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'End date (Opt.)',
                                    style: AppTypography.caption,
                                  ),
                                  Text(
                                    _endDate == null
                                        ? 'None'
                                        : DateFormat('d MMM yyyy').format(_endDate!),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            if (_endDate != null)
                              GestureDetector(
                                onTap: () => setState(() {
                                  _endDate = null;
                                  _durationController.clear();
                                  _dateError = null;
                                }),
                                child: const Icon(Icons.close, size: 16),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (_frequency != SavingsFrequency.oneTime && _dateError != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _dateError!,
                  style: AppTypography.caption.copyWith(color: AppColors.signatureCoral),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: Text(
                  _saving ? 'Saving...' : (isEdit ? 'Update Plan' : 'Save Plan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
