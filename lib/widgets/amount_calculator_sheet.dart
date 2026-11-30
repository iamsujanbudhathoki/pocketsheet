import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import 'app_buttons.dart';

/// Calculator-style bottom sheet for entering transaction amounts.
class AmountCalculatorSheet extends StatefulWidget {
  final double initialAmount;

  const AmountCalculatorSheet({super.key, this.initialAmount = 0});

  @override
  State<AmountCalculatorSheet> createState() => _AmountCalculatorSheetState();
}

class _AmountCalculatorSheetState extends State<AmountCalculatorSheet> {
  String _expression = '0';

  @override
  void initState() {
    super.initState();
    if (widget.initialAmount > 0) {
      _expression = widget.initialAmount.truncateToDouble() == widget.initialAmount
          ? widget.initialAmount.toStringAsFixed(0)
          : widget.initialAmount.toString();
    }
  }

  void _onKey(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (key == 'C') {
        _expression = '0';
        return;
      }
      if (key == '⌫') {
        if (_expression.length <= 1) {
          _expression = '0';
        } else {
          _expression = _expression.substring(0, _expression.length - 1);
        }
        return;
      }
      if (key == '=') {
        final result = _evaluate(_expression);
        _expression = _formatResult(result);
        return;
      }
      const ops = {'+', '-', '×', '÷'};
      if (ops.contains(key)) {
        final last = _expression[_expression.length - 1];
        if (ops.contains(last)) {
          _expression =
              _expression.substring(0, _expression.length - 1) + key;
        } else {
          _expression += key;
        }
        return;
      }
      if (key == '.') {
        final parts = _expression.split(RegExp(r'[+\-×÷]'));
        if (parts.last.contains('.')) return;
        _expression += '.';
        return;
      }
      if (_expression == '0') {
        _expression = key == '00' ? '0' : key;
      } else {
        _expression += key;
      }
    });
  }

  double _evaluate(String expr) {
    final normalized = expr.replaceAll('×', '*').replaceAll('÷', '/');
    final tokens = <String>[];
    final buffer = StringBuffer();
    for (var i = 0; i < normalized.length; i++) {
      final ch = normalized[i];
      if ('+-*/'.contains(ch) && i > 0) {
        if (buffer.isNotEmpty) {
          tokens.add(buffer.toString());
          buffer.clear();
        }
        tokens.add(ch);
      } else {
        buffer.write(ch);
      }
    }
    if (buffer.isNotEmpty) tokens.add(buffer.toString());
    if (tokens.isEmpty) return 0;

    // First pass: * and /
    final reduced = <String>[tokens.first];
    for (var i = 1; i < tokens.length - 1; i += 2) {
      final op = tokens[i];
      final right = double.tryParse(tokens[i + 1]) ?? 0;
      if (op == '*' || op == '/') {
        final left = double.tryParse(reduced.removeLast()) ?? 0;
        final val = op == '*' ? left * right : (right == 0 ? 0 : left / right);
        reduced.add(val.toString());
      } else {
        reduced.add(op);
        reduced.add(right.toString());
      }
    }

    // Second pass: + and -
    var total = double.tryParse(reduced.first) ?? 0;
    for (var i = 1; i < reduced.length - 1; i += 2) {
      final op = reduced[i];
      final right = double.tryParse(reduced[i + 1]) ?? 0;
      total = op == '+' ? total + right : total - right;
    }
    return total < 0 ? 0 : total;
  }

  String _formatResult(double val) {
    if (val.truncateToDouble() == val) return val.toStringAsFixed(0);
    return val.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Amount',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3F5),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              _expression,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 14),
          _buildRow(['C', '+', '-', '⌫'], isOperatorRow: true),
          const SizedBox(height: 8),
          _buildRow(['7', '8', '9', '×'], lastIsOp: true),
          const SizedBox(height: 8),
          _buildRow(['4', '5', '6', '÷'], lastIsOp: true),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      _buildThreeKeys(['1', '2', '3']),
                      const SizedBox(height: 8),
                      _buildThreeKeys(['00', '0', '.']),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CalcButton(
                    label: '=',
                    isOperator: true,
                    onTap: () => _onKey('='),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppPrimaryButton(
            label: 'Continue',
            onTap: () => Navigator.pop(context, _evaluate(_expression)),
          ),
        ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(
    List<String> keys, {
    bool isOperatorRow = false,
    bool lastIsOp = false,
  }) {
    return Row(
      children: List.generate(keys.length, (i) {
        final key = keys[i];
        final isOp = isOperatorRow || (lastIsOp && i == keys.length - 1);
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i == keys.length - 1 ? 0 : 8),
            child: _CalcButton(
              label: key,
              isOperator: isOp,
              isDarkBackspace: key == '⌫',
              onTap: () => _onKey(key),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildThreeKeys(List<String> keys) {
    return Row(
      children: List.generate(keys.length, (i) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i == keys.length - 1 ? 0 : 8),
            child: _CalcButton(
              label: keys[i],
              onTap: () => _onKey(keys[i]),
            ),
          ),
        );
      }),
    );
  }
}

class _CalcButton extends StatelessWidget {
  final String label;
  final bool isOperator;
  final bool isDarkBackspace;
  final VoidCallback onTap;

  const _CalcButton({
    required this.label,
    required this.onTap,
    this.isOperator = false,
    this.isDarkBackspace = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isOperator ? const Color(0xFFD1D5DB) : const Color(0xFFF3F4F6),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          child: isDarkBackspace
              ? const Icon(Icons.backspace_rounded, size: 20)
              : Text(
                  label,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
        ),
      ),
    );
  }
}
