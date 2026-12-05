import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../state/providers.dart';
import 'month_year_picker.dart';
import 'privacy_policy_dialog.dart';

Future<void> showIncomeManagerSheet(BuildContext context, {DateTime? defaultMonth}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (ctx) => _IncomeManagerSheet(
      defaultMonth: normalizeMonth(defaultMonth ?? DateTime.now()),
    ),
  );
}

class _IncomeManagerSheet extends ConsumerStatefulWidget {
  const _IncomeManagerSheet({required this.defaultMonth});

  final DateTime defaultMonth;

  @override
  ConsumerState<_IncomeManagerSheet> createState() => _IncomeManagerSheetState();
}

class _IncomeManagerSheetState extends ConsumerState<_IncomeManagerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();

  bool _isRecurring = true;
  late DateTime _selectedMonth;
  Income? _editingIncome;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedMonth = widget.defaultMonth;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _startEdit(Income income) {
    setState(() {
      _editingIncome = income;
      _titleController.text = income.title;
      _amountController.text = income.amountPaise % 100 == 0
          ? '${income.amountPaise ~/ 100}'
          : (income.amountPaise / 100).toStringAsFixed(2);
      _isRecurring = income.isRecurring;
      _selectedMonth = normalizeMonth(income.month);
    });
  }

  void _cancelEdit() {
    setState(() {
      _editingIncome = null;
      _titleController.clear();
      _amountController.clear();
      _isRecurring = true;
      _selectedMonth = widget.defaultMonth;
    });
  }

  Future<void> _pickMonth() async {
    final picked = await showMonthYearPicker(context, _selectedMonth);
    if (picked != null && mounted) {
      setState(() => _selectedMonth = picked);
    }
  }

  Future<void> _saveIncome() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final paise = parseInrToPaise(_amountController.text)!;
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      final editing = _editingIncome;
      if (editing == null) {
        await db.addIncome(
          title: _titleController.text,
          amountPaise: paise,
          isRecurring: _isRecurring,
          month: _selectedMonth,
        );
      } else {
        await db.updateIncome(
          editing.copyWith(
            title: _titleController.text.trim(),
            amountPaise: paise,
            isRecurring: _isRecurring,
            month: _selectedMonth,
          ),
        );
      }
      if (mounted) {
        _cancelEdit();
        FocusScope.of(context).unfocus();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editName(String currentName) async {
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => _EditNameDialog(initialName: currentName),
    );
    if (updated != null && mounted) {
      await ref.read(databaseProvider).saveUserProfile(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final profileAsync = ref.watch(userProfileProvider);
    final incomesAsync = ref.watch(allIncomesProvider);
    final isEditing = _editingIncome != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Income & Profile', style: AppTypography.titleLg),
                profileAsync.maybeWhen(
                  data: (p) => p == null
                      ? const SizedBox.shrink()
                      : TextButton.icon(
                          onPressed: () => _editName(p.name),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: Text(p.name),
                        ),
                  orElse: () => const SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Add / Edit Income Form
            Form(
              key: _formKey,
              child: Card(
                color: AppColors.surfaceSoft,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isEditing ? 'Edit Income' : 'Add Income',
                            style: AppTypography.labelMd,
                          ),
                          if (isEditing)
                            TextButton(
                              onPressed: _cancelEdit,
                              child: const Text('Cancel'),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TextFormField(
                        controller: _titleController,
                        maxLength: 120,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Source',
                          hintText: 'e.g. Salary, Freelance, Bonus',
                          counterText: '',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter income source'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.xs),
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
                            ? 'Enter valid amount > 0'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        children: [
                          ChoiceChip(
                            label: const Text('Standard (Monthly)'),
                            selected: _isRecurring,
                            onSelected: (_) => setState(() => _isRecurring = true),
                          ),
                          ChoiceChip(
                            label: const Text('One-time (Month)'),
                            selected: !_isRecurring,
                            onSelected: (_) => setState(() => _isRecurring = false),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _pickMonth,
                              child: Text(
                                _isRecurring
                                    ? 'From ${DateFormat('MMM yyyy').format(_selectedMonth)}'
                                    : DateFormat('MMM yyyy').format(_selectedMonth),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          FilledButton(
                            onPressed: _saving ? null : _saveIncome,
                            child: Text(
                              _saving
                                  ? 'Saving...'
                                  : (isEditing ? 'Update' : 'Add'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            const Text('Your Incomes', style: AppTypography.titleSm),
            const SizedBox(height: AppSpacing.xs),
            incomesAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text('Error: $e'),
              data: (incomes) {
                if (incomes.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: Text('No incomes added yet.', style: AppTypography.bodyMd),
                  );
                }
                return Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < incomes.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        _IncomeRow(
                          income: incomes[i],
                          onEdit: () => _startEdit(incomes[i]),
                          onDelete: () {
                            if (_editingIncome?.id == incomes[i].id) {
                              _cancelEdit();
                            }
                            ref.read(databaseProvider).deleteIncome(incomes[i].id);
                          },
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => showPrivacyPolicyDialog(context),
                icon: const Icon(Icons.shield_outlined, size: 18),
                label: const Text('Privacy Policy (100% Offline)'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Update Name'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 80,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Your Name',
          counterText: '',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isNotEmpty) Navigator.of(context).pop(text);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _IncomeRow extends StatelessWidget {
  const _IncomeRow({
    required this.income,
    required this.onEdit,
    required this.onDelete,
  });

  final Income income;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final monthText = DateFormat('MMM yyyy').format(income.month);
    final subtitle = income.isRecurring
        ? 'Standard monthly • From $monthText'
        : 'One-time • $monthText';

    return ListTile(
      onTap: onEdit,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xxs,
      ),
      title: Text(income.title, style: AppTypography.labelMd),
      subtitle: Text(subtitle, style: AppTypography.caption),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(formatInr(income.amountPaise), style: AppTypography.amountRow),
          IconButton(
            tooltip: 'Edit income',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: 'Delete income',
            icon: const Icon(
              Icons.delete_outline,
              size: 20,
              color: AppColors.signatureCoral,
            ),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
