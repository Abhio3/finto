import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../domain/spend_category.dart';
import '../../state/providers.dart';

Future<void> showSpendSheet(
  BuildContext context, {
  Spend? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (ctx) => _SpendSheetContent(existing: existing),
  );
}

class _SpendSheetContent extends ConsumerStatefulWidget {
  const _SpendSheetContent({this.existing});

  final Spend? existing;

  @override
  ConsumerState<_SpendSheetContent> createState() => _SpendSheetContentState();
}

class _SpendSheetContentState extends ConsumerState<_SpendSheetContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late SpendCategory _category;
  late bool _isRecurring;
  late DateTime _spentAt;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController = TextEditingController(text: e?.title ?? '');
    _amountController = TextEditingController(
      text: e == null
          ? ''
          : (e.amountPaise % 100 == 0
              ? '${e.amountPaise ~/ 100}'
              : (e.amountPaise / 100).toStringAsFixed(2)),
    );
    _category = e == null
        ? SpendCategory.misc
        : SpendCategory.fromStorage(e.category);
    _isRecurring = e?.isRecurring ?? false;
    _spentAt = e?.spentAt ?? DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _spentAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_spentAt),
    );
    if (!mounted) return;
    setState(() {
      _spentAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime?.hour ?? _spentAt.hour,
        pickedTime?.minute ?? _spentAt.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final paise = parseInrToPaise(_amountController.text)!;
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      if (widget.existing == null) {
        await db.addSpend(
          title: _titleController.text,
          amountPaise: paise,
          category: _category.storageValue,
          isRecurring: _isRecurring,
          spentAt: _spentAt,
        );
      } else {
        await db.updateSpend(
          widget.existing!.copyWith(
            title: _titleController.text.trim(),
            amountPaise: paise,
            category: _category.storageValue,
            isRecurring: _isRecurring,
            spentAt: _spentAt,
          ),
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
                isEdit ? 'Edit Spend' : 'Add Spend',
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
                  labelText: 'What did you spend on?',
                  hintText: 'e.g. Groceries, Metro, Coffee',
                  counterText: '',
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Enter a description' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                ],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'Amount (₹)',
                  prefixText: '₹ ',
                  hintText: '0',
                ),
                validator: (val) => parseInrToPaise(val ?? '') == null
                    ? 'Enter a valid amount > 0'
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text('Category', style: AppTypography.caption),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xxs,
                children: [
                  for (final c in SpendCategory.values)
                    ChoiceChip(
                      label: Text(c.label),
                      selected: _category == c,
                      onSelected: (_) => setState(() => _category = c),
                    ),
                ],
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _isRecurring,
                onChanged: (v) => setState(() => _isRecurring = v ?? false),
                title: const Text(
                  'Recurring spend (every month)',
                  style: AppTypography.bodyMd,
                ),
              ),
              if (isEdit) ...[
                OutlinedButton.icon(
                  onPressed: _pickDateTime,
                  icon: const Icon(Icons.schedule, size: 18),
                  label: Text(DateFormat('d MMM yyyy, h:mm a').format(_spentAt)),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: Text(_saving ? 'Saving...' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
