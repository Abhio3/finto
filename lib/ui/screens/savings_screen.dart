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
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Savings', style: AppTypography.titleLg),
                  FilledButton.icon(
                    onPressed: () => _showAddSavingsSheet(context),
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

              const Text('Your Plans', style: AppTypography.titleSm),
              const SizedBox(height: AppSpacing.xs),
              if (totals.items.isEmpty)
                Card(
                  color: AppColors.surfaceSoft,
                  child: const Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      'No savings plans yet. Tap Add Plan to create a Personal Bank, RD, or FD goal.',
                      style: AppTypography.bodyMd,
                    ),
                  ),
                )
              else
                for (final (planItem, metrics) in totals.items) ...[
                  _SavingsPlanCard(item: planItem, metrics: metrics),
                  const SizedBox(height: AppSpacing.sm),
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
  const _SavingsPlanCard({required this.item, required this.metrics});

  final SavingsPlanWithTopUps item;
  final SavingsMetrics metrics;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = item.plan;
    final type = SavingsType.fromStorage(plan.planType);
    final freq = SavingsFrequency.fromStorage(plan.frequency);
    final isGold = type == SavingsType.gold;
    final pct = (metrics.progress * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    plan.name,
                    style: AppTypography.labelMd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isGold
                        ? AppColors.signatureYellow.withValues(alpha: 0.45)
                        : AppColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    border: isGold ? null : Border.all(color: AppColors.hairline),
                  ),
                  child: Text(type.label, style: AppTypography.caption),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              isGold
                  ? 'Gold savings • Started ${DateFormat('d MMM yyyy').format(plan.startDate)}'
                  : type == SavingsType.fd
                      ? '${formatInr(plan.amountPaise)} principal • ${plan.annualReturnPercent.toStringAsFixed(1)}% p.a. (${freq.label})'
                      : '${formatInr(plan.amountPaise)} / ${freq.label.toLowerCase()} • ${plan.annualReturnPercent.toStringAsFixed(1)}% p.a.',
              style: AppTypography.caption,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Balance', style: AppTypography.caption),
                      Text(
                        formatInr(metrics.currentBalancePaise),
                        style: AppTypography.titleSm.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isGold)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          metrics.hasExplicitEndDate
                              ? 'Expected Returns'
                              : 'Expected Returns (1 yr est.)',
                          style: AppTypography.caption,
                        ),
                        Text(
                          '+${formatInr(metrics.expectedReturnsPaise)}',
                          style: AppTypography.titleSm.copyWith(
                            color: AppColors.success,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (!isGold) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Started ${DateFormat('d MMM yyyy').format(plan.startDate)}'
                    '${plan.endDate != null ? ' • Ends ${DateFormat('d MMM yyyy').format(plan.endDate!)}' : ''}',
                    style: AppTypography.caption.copyWith(fontSize: 12),
                  ),
                  Text('$pct%', style: AppTypography.caption),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              SubtleProgressBar(
                progress: metrics.progress,
                fillColor: AppColors.signatureForest,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _showTopUpDialog(context, ref, plan),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Top Up'),
                ),
                const SizedBox(width: AppSpacing.xs),
                IconButton(
                  tooltip: 'Delete plan',
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.signatureCoral,
                  ),
                  onPressed: () => _confirmDelete(context, ref, plan),
                ),
              ],
            ),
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
        content: Text('Delete "${plan.name}"?'),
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
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(parseInrToPaise(_controller.text));
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}

Future<void> _showAddSavingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (ctx) => const _AddSavingsPlanSheet(),
  );
}

class _AddSavingsPlanSheet extends ConsumerStatefulWidget {
  const _AddSavingsPlanSheet();

  @override
  ConsumerState<_AddSavingsPlanSheet> createState() => _AddSavingsPlanSheetState();
}

class _AddSavingsPlanSheetState extends ConsumerState<_AddSavingsPlanSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _returnsController = TextEditingController(text: '7.0');

  SavingsType _type = SavingsType.rd;
  SavingsFrequency _frequency = SavingsFrequency.monthly;
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  String? _dateError;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _returnsController.dispose();
    super.dispose();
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
      } else {
        _endDate = picked;
      }
      _dateError = (_endDate != null && _endDate!.isBefore(_startDate))
          ? 'End date must be on or after Start date'
          : null;
    });
  }

  Future<void> _submit() async {
    final isGold = _type == SavingsType.gold;
    if (!isGold && _endDate != null && _endDate!.isBefore(_startDate)) {
      setState(() => _dateError = 'End date must be on or after Start date');
      return;
    }
    if (!_formKey.currentState!.validate() || _saving) return;

    final paise = parseInrToPaise(_amountController.text)!;
    final rate = isGold ? 0.0 : double.parse(_returnsController.text.trim());
    setState(() => _saving = true);
    try {
      await ref.read(databaseProvider).createSavingsPlan(
            name: _nameController.text,
            planType: _type.storageValue,
            amountPaise: paise,
            annualReturnPercent: rate,
            frequency: isGold ? SavingsFrequency.yearly.storageValue : _frequency.storageValue,
            startDate: _startDate,
            endDate: isGold ? null : _endDate,
          );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
              const Text('Add Savings Plan', style: AppTypography.titleLg),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _nameController,
                autofocus: true,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Plan name',
                  hintText: isGold ? 'e.g. Digital Gold, 24K Coin' : 'e.g. Emergency Fund, SBI RD',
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
                        if (t == SavingsType.gold) _dateError = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (isGold)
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
                )
              else ...[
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
                    for (final f in SavingsFrequency.values)
                      ChoiceChip(
                        label: Text(f.label),
                        selected: _frequency == f,
                        onSelected: (_) => setState(() => _frequency = f),
                      ),
                  ],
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
                            isGold ? 'Purchase date' : 'Start date',
                            style: AppTypography.caption,
                          ),
                          Text(DateFormat('d MMM yyyy').format(_startDate)),
                        ],
                      ),
                    ),
                  ),
                  if (!isGold) ...[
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
              if (!isGold && _dateError != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _dateError!,
                  style: AppTypography.caption.copyWith(color: AppColors.signatureCoral),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: Text(_saving ? 'Saving...' : 'Save Plan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
