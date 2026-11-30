import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';

class TypePillSelector extends StatelessWidget {
  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;

  const TypePillSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(32),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          _pill(TransactionType.expend, 'Expend', Icons.north_east),
          _pill(TransactionType.income, 'Income', Icons.south_west),
          _pill(TransactionType.loan, 'Loan', Icons.swap_horiz),
        ],
      ),
    );
  }

  Widget _pill(TransactionType type, String label, IconData icon) {
    final active = selected == type;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onChanged(type);
          },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: active ? AppGradients.hero : null,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: active
                    ? Colors.white.withValues(alpha: 0.25)
                    : AppColors.softPink,
                child: Icon(
                  icon,
                  size: 14,
                  color: active ? Colors.white : AppColors.primaryPink,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: active ? Colors.white : Colors.grey.shade700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
