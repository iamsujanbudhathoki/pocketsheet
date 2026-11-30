import 'package:flutter/material.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';

class TransactionTile extends StatelessWidget {
  final TransactionItem item;
  final AppCurrency currency;
  final List<ExpenseCategory>? customCategories;
  final VoidCallback onTap;

  const TransactionTile({
    super.key,
    required this.item,
    required this.currency,
    this.customCategories,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cat = categoryByName(
      item.category,
      customCategories: customCategories,
      categoryId: item.categoryId,
    );
    final isIncome = item.type == TransactionType.income;
    final timeStr =
        '${item.dateTime.hour.toString().padLeft(2, '0')}:${item.dateTime.minute.toString().padLeft(2, '0')}';

    final subtitleParts = <String>[];
    if (item.borrower.isNotEmpty) subtitleParts.add(item.borrower);
    if (item.note.isNotEmpty) subtitleParts.add(item.note);
    final subtitleText = subtitleParts.isEmpty
        ? '${item.dateTime.day}/${item.dateTime.month}'
        : subtitleParts.join(' • ');

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 4,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          onTap: onTap,
          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: cat.bgColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(cat.icon, color: cat.iconColor),
          ),
          title: Text(
            item.category,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: Text(
            subtitleText,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                currency.format(item.amount, showSign: true, isIncome: isIncome),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: isIncome
                      ? AppColors.incomeGreen
                      : AppColors.primaryPink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                timeStr,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
