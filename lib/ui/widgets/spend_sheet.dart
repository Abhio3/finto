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
  DateTime? initialSpentAt,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (ctx) => _SpendSheetContent(
      existing: existing,
      initialSpentAt: initialSpentAt,
    ),
  );
}

class _SpendSheetContent extends ConsumerStatefulWidget {
  const _SpendSheetContent({this.existing, this.initialSpentAt});

  final Spend? existing;
  final DateTime? initialSpentAt;

  @override
  ConsumerState<_SpendSheetContent> createState() => _SpendSheetContentState();
}

/// Prompts the user for a new custom spend category name and returns its normalized storage key.
Future<String?> promptCustomSpendCategory(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (_) => const _NewCategoryDialog(),
  );
}

class _NewCategoryDialog extends StatefulWidget {
  const _NewCategoryDialog();

  @override
  State<_NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends State<_NewCategoryDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(SpendCategory.normalizeStorage(_controller.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Category'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          maxLength: 24,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Category name',
            hintText: 'e.g. Travel, Health',
          ),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Enter a category name' : null,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }
}

class _SpendSheetContentState extends ConsumerState<_SpendSheetContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late String _category;
  String? _draftCustomCategory;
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
        ? SpendCategory.misc.storageValue
        : SpendCategory.normalizeStorage(e.category);
    _isRecurring = e?.isRecurring ?? false;
    _spentAt = e?.spentAt ?? widget.initialSpentAt ?? DateTime.now();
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
          category: _category,
          isRecurring: _isRecurring,
          spentAt: _spentAt,
        );
      } else {
        await db.updateSpend(
          widget.existing!.copyWith(
            title: _titleController.text.trim(),
            amountPaise: paise,
            category: _category,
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

  Future<void> _addCustomCategory() async {
    final created = await promptCustomSpendCategory(context);
    if (created == null || !mounted) return;
    setState(() {
      _draftCustomCategory = created;
      _category = created;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final baseCategories = ref.watch(spendCategoriesProvider).value ??
        [for (final c in SpendCategory.values) c.storageValue];
    final categories = SpendCategory.mergeCategories([
      ...baseCategories,
      _category,
      ?_draftCustomCategory,
    ]);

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
                  for (final c in categories)
                    Builder(
                      builder: (context) {
                        final selected =
                            _category.toLowerCase() == c.toLowerCase();
                        return ChoiceChip(
                          label: Text(SpendCategory.labelFor(c)),
                          selected: selected,
                          checkmarkColor: AppColors.ink,
                          selectedColor: AppColors.signatureYellow,
                          labelStyle: TextStyle(
                            color: AppColors.ink,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w400,
                          ),
                          onSelected: (_) => setState(() => _category = c),
                        );
                      },
                    ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.add,
                      size: 16,
                      color: AppColors.onPrimary,
                    ),
                    label: const Text(
                      'New',
                      style: TextStyle(color: AppColors.onPrimary),
                    ),
                    backgroundColor: AppColors.primary,
                    side: BorderSide.none,
                    onPressed: _addCustomCategory,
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
