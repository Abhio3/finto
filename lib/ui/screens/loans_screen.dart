import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../state/providers.dart';
import '../widgets/charts.dart';
import '../widgets/month_year_picker.dart';

class LoansScreen extends ConsumerWidget {
  const LoansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loansAsync = ref.watch(loansProvider);

    return SafeArea(
      child: loansAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading loans: $e')),
        data: (loans) {
          final activeLoans = loans.where((l) => !l.isFullyPaid).toList();
          final pastLoans = loans.where((l) => l.isFullyPaid).toList();
          final totalPending =
              loans.fold<int>(0, (sum, l) => sum + l.pendingPaise);
          final totalPaid = loans.fold<int>(0, (sum, l) => sum + l.paidPaise);
          final totalAll = totalPending + totalPaid;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Loans', style: AppTypography.titleLg),
                  FilledButton.icon(
                    onPressed: () => _showLoanSheet(context),
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('Add Loan'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Loans Overview Banner
              Card(
                color: AppColors.signatureCream,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Pending', style: AppTypography.caption),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        formatInr(totalPending),
                        style: AppTypography.displayMd,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Paid: ${formatInr(totalPaid)}',
                            style: AppTypography.caption,
                          ),
                          Text(
                            '${loans.length} ${loans.length == 1 ? 'loan' : 'loans'}',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      SubtleProgressBar(
                        progress: totalAll == 0 ? 0 : totalPaid / totalAll,
                        fillColor: AppColors.ink,
                        trackColor: AppColors.ink.withValues(alpha: 0.14),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              if (loans.isEmpty)
                Card(
                  color: AppColors.surfaceSoft,
                  child: const Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      'No loan payments added yet. Tap Add Loan to track EMIs and due dates.',
                      style: AppTypography.bodyMd,
                    ),
                  ),
                ),

              if (activeLoans.isNotEmpty) ...[
                const Text('Active Loans', style: AppTypography.titleSm),
                const SizedBox(height: AppSpacing.xs),
                for (final item in activeLoans) ...[
                  _LoanCard(item: item, initiallyExpanded: activeLoans.length == 1),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],

              if (pastLoans.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                const Text('Past Loans (Completed)', style: AppTypography.titleSm),
                const SizedBox(height: AppSpacing.xs),
                for (final item in pastLoans) ...[
                  _LoanCard(item: item, initiallyExpanded: false),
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

class _LoanCard extends ConsumerWidget {
  const _LoanCard({
    required this.item,
    required this.initiallyExpanded,
  });

  final LoanWithInstallments item;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loan = item.loan;
    final fromLabel = DateFormat('MMM yyyy').format(loan.fromMonth);
    final toLabel = DateFormat('MMM yyyy').format(loan.toMonth);
    final totalCount = item.installments.length;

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
                  loan.title,
                  style: AppTypography.labelMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${formatInr(loan.amountPaise)}/mo',
                style: AppTypography.amountRow,
              ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.xxs),
              Text(
                '$fromLabel – $toLabel • Due day ${loan.dueDay} • ${item.paidCount}/$totalCount paid',
                style: AppTypography.caption,
              ),
              const SizedBox(height: AppSpacing.xs),
              SubtleProgressBar(
                progress: totalCount == 0 ? 0 : item.paidCount / totalCount,
                fillColor: item.isFullyPaid
                    ? AppColors.success
                    : AppColors.signatureCoral,
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit loan',
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: () => _showLoanSheet(context, existing: item),
              ),
              IconButton(
                tooltip: 'Delete loan',
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: () => _confirmDelete(context, ref, loan),
              ),
            ],
          ),
          children: [
            const Divider(height: 1),
            for (var i = 0; i < item.installments.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              _InstallmentRow(installment: item.installments[i]),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Loan loan,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Loan'),
        content: Text('Delete "${loan.title}" and all its payment history?'),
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
      await ref.read(databaseProvider).deleteLoan(loan.id);
    }
  }
}

class _InstallmentRow extends ConsumerWidget {
  const _InstallmentRow({required this.installment});

  final LoanInstallment installment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPaid = installment.isPaid;
    final dueText = DateFormat('d MMM yyyy').format(installment.dueDate);

    return InkWell(
      onTap: () => ref.read(databaseProvider).toggleInstallmentPaid(installment),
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

Future<void> _showLoanSheet(
  BuildContext context, {
  LoanWithInstallments? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (ctx) => _LoanSheet(existing: existing),
  );
}

class _LoanSheet extends ConsumerStatefulWidget {
  const _LoanSheet({this.existing});

  final LoanWithInstallments? existing;

  @override
  ConsumerState<_LoanSheet> createState() => _LoanSheetState();
}

class _LoanSheetState extends ConsumerState<_LoanSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;

  late int _dueDay;
  late DateTime _fromMonth;
  late DateTime _toMonth;
  String? _rangeError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      final loan = existing.loan;
      _titleController = TextEditingController(text: loan.title);
      _amountController = TextEditingController(
        text: loan.amountPaise % 100 == 0
            ? '${loan.amountPaise ~/ 100}'
            : (loan.amountPaise / 100).toStringAsFixed(2),
      );
      _dueDay = loan.dueDay.clamp(1, 31);
      _fromMonth = normalizeMonth(loan.fromMonth);
      _toMonth = normalizeMonth(loan.toMonth);
    } else {
      final now = DateTime.now();
      _titleController = TextEditingController();
      _amountController = TextEditingController();
      _dueDay = now.day.clamp(1, 28);
      _fromMonth = normalizeMonth(now);
      _toMonth = DateTime(now.year, now.month + 5, 1);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDay() async {
    final initial = clampDayInMonth(_fromMonth.year, _fromMonth.month, _dueDay);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Select due date',
    );
    if (picked != null && mounted) {
      setState(() => _dueDay = picked.day);
    }
  }

  Future<void> _pickMonth({required bool isFrom}) async {
    final initial = isFrom ? _fromMonth : _toMonth;
    final selected = await showMonthYearPicker(context, initial);
    if (selected == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _fromMonth = selected;
        if (_toMonth.isBefore(_fromMonth)) {
          _toMonth = _fromMonth;
        }
      } else {
        _toMonth = selected;
      }
      _rangeError = _toMonth.isBefore(_fromMonth)
          ? 'To month must be on or after From month'
          : null;
    });
  }

  Future<void> _submit() async {
    final monthsCount = monthsBetween(_fromMonth, _toMonth).length;
    if (_toMonth.isBefore(_fromMonth)) {
      setState(() => _rangeError = 'To month must be on or after From month');
      return;
    }
    if (monthsCount > 600) {
      setState(() => _rangeError = 'Loan range cannot exceed 600 months');
      return;
    }
    if (!_formKey.currentState!.validate() || _saving) return;
    final paise = parseInrToPaise(_amountController.text)!;
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      final existing = widget.existing;
      if (existing == null) {
        await db.createLoanWithInstallments(
          title: _titleController.text,
          amountPaise: paise,
          dueDay: _dueDay,
          fromMonth: _fromMonth,
          toMonth: _toMonth,
        );
      } else {
        await db.updateLoanWithInstallments(
          existingLoan: existing.loan,
          existingInstallments: existing.installments,
          title: _titleController.text,
          amountPaise: paise,
          dueDay: _dueDay,
          fromMonth: _fromMonth,
          toMonth: _toMonth,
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
    final count = monthsBetween(_fromMonth, _toMonth).length;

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
                isEdit ? 'Edit Loan Payment' : 'Add Loan Payment',
                style: AppTypography.titleLg,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _titleController,
                autofocus: !isEdit,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'What are you paying for?',
                  hintText: 'e.g. Car EMI, Home Loan, Laptop EMI',
                  counterText: '',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a loan name' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Amount (₹)',
                  prefixText: '₹ ',
                  hintText: '0',
                ),
                validator: (v) =>
                    parseInrToPaise(v ?? '') == null ? 'Enter a valid amount > 0' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _pickDueDay,
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Due date (day of month)',
                            style: AppTypography.caption,
                          ),
                          Text('Day $_dueDay of every month'),
                        ],
                      ),
                      const Spacer(),
                      const Icon(Icons.calendar_today_outlined, size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _pickMonth(isFrom: true),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('From month', style: AppTypography.caption),
                          Text(DateFormat('MMM yyyy').format(_fromMonth)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _pickMonth(isFrom: false),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('To month', style: AppTypography.caption),
                          Text(DateFormat('MMM yyyy').format(_toMonth)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (_rangeError != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _rangeError!,
                  style: AppTypography.caption.copyWith(color: AppColors.signatureCoral),
                ),
              ] else ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  isEdit
                      ? '$count monthly ${count == 1 ? 'installment' : 'installments'} (paid status kept)'
                      : 'Creates $count monthly ${count == 1 ? 'installment' : 'installments'}',
                  style: AppTypography.caption,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: Text(_saving ? 'Saving...' : (isEdit ? 'Update Loan' : 'Save Loan')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
