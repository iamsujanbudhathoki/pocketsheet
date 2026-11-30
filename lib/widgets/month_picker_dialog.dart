import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_buttons.dart';
import 'app_dialog.dart';

const List<String> kShortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatMonthYear(DateTime date) =>
    '${kShortMonths[date.month - 1]} ${date.year}';

/// Rounded month-and-year picker dialog built on [AppDialogShell].
class MonthPickerDialog extends StatefulWidget {
  final DateTime initialMonth;

  const MonthPickerDialog({super.key, required this.initialMonth});

  static Future<DateTime?> show(BuildContext context, DateTime initialMonth) {
    return showDialog<DateTime>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.25),
      builder: (_) => MonthPickerDialog(initialMonth: initialMonth),
    );
  }

  @override
  State<MonthPickerDialog> createState() => _MonthPickerDialogState();
}

class _MonthPickerDialogState extends State<MonthPickerDialog> {
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    _year = widget.initialMonth.year;
    _month = widget.initialMonth.month;
  }

  void _selectThisMonth() {
    final now = DateTime.now();
    setState(() {
      _year = now.year;
      _month = now.month;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      title: 'Select month',
      trailingHeader: InkWell(
        onTap: _selectThisMonth,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: const Text(
            'This month',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppIconButton(
                icon: Icons.chevron_left,
                tooltip: 'Previous year',
                onTap: () => setState(() => _year--),
              ),
              Text(
                '$_year',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              AppIconButton(
                icon: Icons.chevron_right,
                tooltip: 'Next year',
                onTap: () => setState(() => _year++),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 12,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 8,
              childAspectRatio: 2.0,
            ),
            itemBuilder: (context, index) {
              final m = index + 1;
              final selected = m == _month;
              return Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: InkWell(
                  onTap: () => setState(() => _month = m),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: selected ? AppGradients.hero : null,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Text(
                      kShortMonths[index],
                      style: TextStyle(
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      footer: Row(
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
              onTap: () => Navigator.pop(context, DateTime(_year, _month)),
            ),
          ),
        ],
      ),
    );
  }
}
