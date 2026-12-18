import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';

/// Opens the in-built calculator as a modal bottom sheet over the current screen.
Future<void> showCalculatorSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (_) => const _CalculatorSheet(),
  );
}

/// Stateful pocket-calculator engine supporting +, -, ×, ÷, %, decimals, and chaining.
class CalculatorEngine {
  String display = '0';
  String expression = '';
  double? _accumulator;
  String? _pendingOp;
  bool _resetOnNextDigit = false;
  bool _hasError = false;

  void inputDigit(String digits) {
    if (_hasError) {
      clear();
    }
    if (_resetOnNextDigit) {
      display = digits == '00' ? '0' : digits;
      _resetOnNextDigit = false;
      return;
    }
    if (display == '0') {
      display = digits == '00' ? '0' : digits;
      return;
    }
    if (display.replaceAll('-', '').replaceAll('.', '').length >= 12) {
      return;
    }
    display = '$display$digits';
  }

  void inputDecimal() {
    if (_hasError) {
      clear();
    }
    if (_resetOnNextDigit) {
      display = '0.';
      _resetOnNextDigit = false;
      return;
    }
    if (!display.contains('.')) {
      display = '$display.';
    }
  }

  void backspace() {
    if (_hasError || _resetOnNextDigit) {
      clear();
      return;
    }
    if (display.length <= 1 || (display.length == 2 && display.startsWith('-'))) {
      display = '0';
    } else {
      display = display.substring(0, display.length - 1);
    }
  }

  void clear() {
    display = '0';
    expression = '';
    _accumulator = null;
    _pendingOp = null;
    _resetOnNextDigit = false;
    _hasError = false;
  }

  void percent() {
    if (_hasError) return;
    final current = double.tryParse(display);
    if (current == null) return;
    final value = (_accumulator != null && (_pendingOp == '+' || _pendingOp == '−'))
        ? _accumulator! * (current / 100.0)
        : current / 100.0;
    display = _formatNumber(value);
    _resetOnNextDigit = false;
  }

  void inputOperator(String op) {
    if (_hasError) {
      clear();
    }
    final current = double.tryParse(display);
    if (current == null) return;

    if (_accumulator != null && _pendingOp != null && !_resetOnNextDigit) {
      final result = _compute(_accumulator!, current, _pendingOp!);
      if (result == null) {
        _setError();
        return;
      }
      _accumulator = result;
      display = _formatNumber(result);
    } else {
      _accumulator = current;
    }

    _pendingOp = op;
    _resetOnNextDigit = true;
    expression = '${_formatNumber(_accumulator!)} $op';
  }

  void evaluate() {
    if (_hasError || _accumulator == null || _pendingOp == null) return;
    final current = double.tryParse(display);
    if (current == null) return;

    final left = _accumulator!;
    final op = _pendingOp!;
    final result = _compute(left, current, op);
    if (result == null) {
      _setError();
      return;
    }

    expression = '${_formatNumber(left)} $op ${_formatNumber(current)} =';
    display = _formatNumber(result);
    _accumulator = null;
    _pendingOp = null;
    _resetOnNextDigit = true;
  }

  String? get activeOperator => _resetOnNextDigit ? _pendingOp : null;

  void _setError() {
    display = 'Error';
    expression = '';
    _accumulator = null;
    _pendingOp = null;
    _resetOnNextDigit = true;
    _hasError = true;
  }

  static double? _compute(double a, double b, String op) {
    switch (op) {
      case '+':
        return a + b;
      case '−':
        return a - b;
      case '×':
        return a * b;
      case '÷':
        if (b == 0) return null;
        return a / b;
      default:
        return b;
    }
  }

  static String _formatNumber(double value) {
    if (!value.isFinite) return 'Error';
    final normalized = double.parse(value.toStringAsPrecision(12));
    if (normalized == normalized.truncateToDouble() &&
        normalized.abs() < 1e12) {
      return normalized.toInt().toString();
    }
    var text = normalized.toString();
    if (text.contains('.') && !text.contains('e') && !text.contains('E')) {
      text = text.replaceFirst(RegExp(r'\.?0+$'), '');
    }
    return text;
  }
}

class _CalculatorSheet extends StatefulWidget {
  const _CalculatorSheet();

  @override
  State<_CalculatorSheet> createState() => _CalculatorSheetState();
}

class _CalculatorSheetState extends State<_CalculatorSheet> {
  final _engine = CalculatorEngine();
  bool _copied = false;

  void _press(VoidCallback action) {
    setState(() {
      _copied = false;
      action();
    });
  }

  Future<void> _copyResult() async {
    if (_engine.display == 'Error') return;
    await Clipboard.setData(ClipboardData(text: _engine.display));
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeOp = _engine.activeOperator;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.hairline,
              borderRadius: BorderRadius.circular(AppRadii.full),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              const Text('Calculator', style: AppTypography.titleSm),
              const Spacer(),
              TextButton.icon(
                onPressed: _copyResult,
                icon: Icon(
                  _copied ? Icons.check_rounded : Icons.copy_rounded,
                  size: 16,
                  color: _copied ? AppColors.success : AppColors.muted,
                ),
                label: Text(
                  _copied ? 'Copied' : 'Copy',
                  style: AppTypography.caption.copyWith(
                    color: _copied ? AppColors.success : AppColors.muted,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppRadii.lg),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(
                  height: 20,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      _engine.expression,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMd.copyWith(
                        color: AppColors.muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    _engine.display,
                    key: const Key('calculator_display'),
                    maxLines: 1,
                    style: AppTypography.displayHero.copyWith(
                      fontSize: 38,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildRow([
            _CalcKey(
              label: 'C',
              variant: _KeyVariant.clear,
              onTap: () => _press(_engine.clear),
            ),
            _CalcKey(
              label: '⌫',
              variant: _KeyVariant.utility,
              onTap: () => _press(_engine.backspace),
            ),
            _CalcKey(
              label: '%',
              variant: _KeyVariant.utility,
              onTap: () => _press(_engine.percent),
            ),
            _CalcKey(
              label: '÷',
              variant: activeOp == '÷' ? _KeyVariant.opActive : _KeyVariant.op,
              onTap: () => _press(() => _engine.inputOperator('÷')),
            ),
          ]),
          const SizedBox(height: AppSpacing.xs),
          _buildRow([
            _CalcKey(label: '7', onTap: () => _press(() => _engine.inputDigit('7'))),
            _CalcKey(label: '8', onTap: () => _press(() => _engine.inputDigit('8'))),
            _CalcKey(label: '9', onTap: () => _press(() => _engine.inputDigit('9'))),
            _CalcKey(
              label: '×',
              variant: activeOp == '×' ? _KeyVariant.opActive : _KeyVariant.op,
              onTap: () => _press(() => _engine.inputOperator('×')),
            ),
          ]),
          const SizedBox(height: AppSpacing.xs),
          _buildRow([
            _CalcKey(label: '4', onTap: () => _press(() => _engine.inputDigit('4'))),
            _CalcKey(label: '5', onTap: () => _press(() => _engine.inputDigit('5'))),
            _CalcKey(label: '6', onTap: () => _press(() => _engine.inputDigit('6'))),
            _CalcKey(
              label: '−',
              variant: activeOp == '−' ? _KeyVariant.opActive : _KeyVariant.op,
              onTap: () => _press(() => _engine.inputOperator('−')),
            ),
          ]),
          const SizedBox(height: AppSpacing.xs),
          _buildRow([
            _CalcKey(label: '1', onTap: () => _press(() => _engine.inputDigit('1'))),
            _CalcKey(label: '2', onTap: () => _press(() => _engine.inputDigit('2'))),
            _CalcKey(label: '3', onTap: () => _press(() => _engine.inputDigit('3'))),
            _CalcKey(
              label: '+',
              variant: activeOp == '+' ? _KeyVariant.opActive : _KeyVariant.op,
              onTap: () => _press(() => _engine.inputOperator('+')),
            ),
          ]),
          const SizedBox(height: AppSpacing.xs),
          _buildRow([
            _CalcKey(label: '00', onTap: () => _press(() => _engine.inputDigit('00'))),
            _CalcKey(label: '0', onTap: () => _press(() => _engine.inputDigit('0'))),
            _CalcKey(label: '.', onTap: () => _press(_engine.inputDecimal)),
            _CalcKey(
              label: '=',
              variant: _KeyVariant.equals,
              onTap: () => _press(_engine.evaluate),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildRow(List<Widget> children) {
    return Row(
      children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          Expanded(child: children[i]),
        ],
      ],
    );
  }
}

enum _KeyVariant { digit, utility, clear, op, opActive, equals }

class _CalcKey extends StatelessWidget {
  const _CalcKey({
    required this.label,
    required this.onTap,
    this.variant = _KeyVariant.digit,
  });

  final String label;
  final VoidCallback onTap;
  final _KeyVariant variant;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (variant) {
      _KeyVariant.digit => (
        AppColors.surfaceSoft,
        AppColors.ink,
        AppColors.hairline,
      ),
      _KeyVariant.utility => (
        AppColors.surfaceStrong.withValues(alpha: 0.45),
        AppColors.ink,
        Colors.transparent,
      ),
      _KeyVariant.clear => (
        AppColors.signatureCoral.withValues(alpha: 0.1),
        AppColors.signatureCoral,
        Colors.transparent,
      ),
      _KeyVariant.op => (
        AppColors.signatureCream,
        AppColors.ink,
        Colors.transparent,
      ),
      _KeyVariant.opActive => (
        AppColors.primary,
        AppColors.onPrimary,
        Colors.transparent,
      ),
      _KeyVariant.equals => (
        AppColors.primary,
        AppColors.onPrimary,
        Colors.transparent,
      ),
    };

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: border == Colors.transparent
            ? BorderSide.none
            : BorderSide(color: border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: SizedBox(
          height: 54,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: variant == _KeyVariant.op ||
                        variant == _KeyVariant.opActive ||
                        variant == _KeyVariant.equals
                    ? 22
                    : 19,
                fontWeight: FontWeight.w500,
                color: fg,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
