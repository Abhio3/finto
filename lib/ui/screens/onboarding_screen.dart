import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../state/providers.dart';
import '../widgets/month_year_picker.dart';
import '../widgets/privacy_policy_dialog.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _incomeTitleController = TextEditingController(text: 'Salary');
  final _incomeAmountController = TextEditingController();

  bool _isRecurring = true;
  DateTime _selectedMonth = normalizeMonth(DateTime.now());
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _incomeTitleController.dispose();
    _incomeAmountController.dispose();
    super.dispose();
  }

  Future<void> _pickMonth() async {
    final picked = await showMonthYearPicker(context, _selectedMonth);
    if (picked != null && mounted) {
      setState(() => _selectedMonth = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final paise = parseInrToPaise(_incomeAmountController.text)!;
    setState(() => _saving = true);
    try {
      await ref.read(databaseProvider).completeOnboarding(
            name: _nameController.text,
            incomeTitle: _incomeTitleController.text,
            incomeAmountPaise: paise,
            isRecurring: _isRecurring,
            incomeMonth: _selectedMonth,
          );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Welcome', style: AppTypography.displayHero),
                    const SizedBox(height: AppSpacing.xs),
                    const Text(
                      'Set your name and starting income. You can add more incomes anytime.',
                      style: AppTypography.bodyMd,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    TextFormField(
                      controller: _nameController,
                      autofocus: true,
                      maxLength: 80,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Your Name',
                        hintText: 'e.g. Abhishek',
                        counterText: '',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _incomeTitleController,
                      maxLength: 120,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Income Source',
                        hintText: 'e.g. Salary, Freelance',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _incomeAmountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                      ],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(
                        labelText: 'Income Amount (₹)',
                        prefixText: '₹ ',
                        hintText: '50,000',
                      ),
                      validator: (v) => parseInrToPaise(v ?? '') == null
                          ? 'Enter a valid amount > 0'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const Text('Income Type', style: AppTypography.caption),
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
                          label: const Text('One-time (Specific Month)'),
                          selected: !_isRecurring,
                          onSelected: (_) => setState(() => _isRecurring = false),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      onPressed: _pickMonth,
                      icon: const Icon(Icons.calendar_month_outlined, size: 18),
                      label: Text(
                        _isRecurring
                            ? 'Starts from ${DateFormat('MMM yyyy').format(_selectedMonth)}'
                            : 'For ${DateFormat('MMM yyyy').format(_selectedMonth)}',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: Text(_saving ? 'Setting up...' : 'Continue'),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextButton(
                      onPressed: () => showPrivacyPolicyDialog(context),
                      child: const Text('Offline Privacy Policy'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
