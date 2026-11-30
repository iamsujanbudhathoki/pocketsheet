import 'package:flutter/material.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_card.dart';
import '../widgets/app_header.dart';
import '../widgets/hero_card.dart';
import '../widgets/ring_painter.dart';

class BudgetTab extends StatelessWidget {
  final UserSheetAccount account;
  final DateTime selectedMonth;
  final ValueChanged<DateTime> onMonthChanged;
  final double totalExpend;
  final ValueChanged<double> onUpdateBudget;

  const BudgetTab({
    super.key,
    required this.account,
    required this.selectedMonth,
    required this.onMonthChanged,
    required this.totalExpend,
    required this.onUpdateBudget,
  });

  Future<void> _showEditBudgetDialog(BuildContext context) async {
    final controller = TextEditingController(
      text: account.monthlyBudget.toStringAsFixed(0),
    );
    String? errorText;

    final updated = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final bottomInset = MediaQuery.of(context).viewInsets.bottom;
          return Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.lg + bottomInset,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Budget',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    TextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      autofocus: true,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.surfaceSoftPink,
                        prefixText: account.currency.symbol,
                        errorText: errorText,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          borderSide: const BorderSide(
                            color: AppColors.primaryPink,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: [
                        Expanded(
                          child: AppSecondaryButton(
                            label: 'Cancel',
                            onTap: () => Navigator.pop(context),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: AppPrimaryButton(
                            label: 'Save',
                            onTap: () {
                              final val = double.tryParse(
                                controller.text.trim(),
                              );
                              if (val == null || val < 0) {
                                setSheetState(
                                  () => errorText =
                                      'Enter a valid amount (0 or more)',
                                );
                                return;
                              }
                              Navigator.pop(context, val);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    controller.dispose();
    if (updated != null) {
      onUpdateBudget(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final budget = account.monthlyBudget;
    final remainingRatio = budget <= 0
        ? 0.0
        : ((budget - totalExpend) / budget).clamp(0.0, 1.0);
    final remainingPct = (remainingRatio * 100).round();
    final overBy = totalExpend - budget;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 96),
      children: [
        AppHeader(
          userName: account.name,
          selectedMonth: selectedMonth,
          onMonthChanged: onMonthChanged,
        ),
        const SizedBox(height: AppSpacing.lg),
        HeroCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Budget',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      account.currency.format(budget),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              AppIconButton(
                icon: Icons.edit,
                tooltip: 'Edit budget',
                onTap: () => _showEditBudgetDialog(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.xxl,
          ),
          child: Column(
            children: [
              SizedBox(
                width: 170,
                height: 170,
                child: CustomPaint(
                  painter: RingPainter(progress: remainingRatio),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Remaining', style: AppTypography.caption),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '$remainingPct%',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Expenses: ${account.currency.format(totalExpend)}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                overBy > 0
                    ? 'Over budget by ${account.currency.format(overBy)}'
                    : 'Remaining: ${account.currency.format(budget - totalExpend)}',
                style: TextStyle(
                  color: overBy > 0
                      ? AppColors.primaryPink
                      : AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppPrimaryButton(
          label: 'Edit Budget',
          icon: Icons.edit_outlined,
          onTap: () => _showEditBudgetDialog(context),
        ),
      ],
    );
  }
}
