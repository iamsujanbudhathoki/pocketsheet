import 'package:flutter/material.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';
import '../widgets/amount_calculator_sheet.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_dialog.dart';
import '../widgets/type_pill_selector.dart';
import '../widgets/wheel_picker_sheets.dart';

class AddTransactionPage extends StatefulWidget {
  final TransactionItem? existing;
  final TransactionType initialType;
  final AppCurrency currency;
  final List<ExpenseCategory>? categories;
  final VoidCallback? onDelete;

  const AddTransactionPage({
    super.key,
    this.existing,
    required this.initialType,
    this.currency = AppCurrency.npr,
    this.categories,
    this.onDelete,
  });

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  late TransactionType _type;
  late String _categoryId;
  late String _category;
  late DateTime _dateTime;
  late double _amount;
  String? _amountError;
  late final TextEditingController _noteController;
  late final TextEditingController _borrowerController;

  @override
  void initState() {
    super.initState();
    _type = widget.existing?.type ?? widget.initialType;
    final available = categoriesForType(
      _type,
      customCategories: widget.categories,
    );
    _category = widget.existing?.category ??
        (available.isNotEmpty ? available.first.name : 'Other');
    _categoryId = widget.existing?.categoryId ??
        (available.isNotEmpty ? available.first.id : '');
    _dateTime = widget.existing?.dateTime ?? DateTime.now();
    _amount = widget.existing?.amount ?? 0;
    _noteController = TextEditingController(text: widget.existing?.note ?? '');
    _borrowerController = TextEditingController(
      text: widget.existing?.borrower ?? '',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    _borrowerController.dispose();
    super.dispose();
  }

  Future<void> _openCalculator() async {
    final result = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AmountCalculatorSheet(initialAmount: _amount),
    );
    if (result != null) {
      setState(() {
        _amount = result;
        if (_amount > 0) _amountError = null;
      });
    }
  }

  void _onTypeChanged(TransactionType next) {
    setState(() {
      _type = next;
      final available = categoriesForType(
        next,
        customCategories: widget.categories,
      );
      if (available.isNotEmpty &&
          !available.any((c) => c.id == _categoryId || c.name == _category)) {
        _category = available.first.name;
        _categoryId = available.first.id;
      }
    });
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Delete transaction?',
      message: 'This will remove the row from your Google Sheet.',
    );
    if (confirmed && mounted) {
      widget.onDelete?.call();
      Navigator.pop(context);
    }
  }

  void _save() {
    if (_amount <= 0) {
      setState(() => _amountError = 'Please enter an amount greater than 0');
      return;
    }

    final item =
        widget.existing?.copyWith(
          dateTime: _dateTime,
          type: _type,
          categoryId: _categoryId,
          category: _category,
          amount: _amount,
          note: _noteController.text.trim(),
          borrower: _type == TransactionType.loan
              ? _borrowerController.text.trim()
              : '',
        ) ??
        TransactionItem(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          dateTime: _dateTime,
          type: _type,
          categoryId: _categoryId,
          category: _category,
          amount: _amount,
          note: _noteController.text.trim(),
          borrower: _type == TransactionType.loan
              ? _borrowerController.text.trim()
              : '',
        );
    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final dateStr =
        '${_dateTime.day.toString().padLeft(2, '0')}/${_dateTime.month.toString().padLeft(2, '0')}/${_dateTime.year}';
    final timeStr =
        '${_dateTime.hour.toString().padLeft(2, '0')}:${_dateTime.minute.toString().padLeft(2, '0')}';
    final amountText = _amount.truncateToDouble() == _amount
        ? _amount.toStringAsFixed(0)
        : _amount.toStringAsFixed(2);
    final categories = categoriesForType(
      _type,
      customCategories: widget.categories,
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                  child: Row(
                    children: [
                      AppIconButton(
                        icon: Icons.chevron_left,
                        tooltip: 'Back',
                        onTap: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          isEdit ? 'Edit Transaction' : 'Add Transaction',
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      if (widget.onDelete != null) ...[
                        AppIconButton(
                          icon: Icons.delete_outline,
                          tooltip: 'Delete transaction',
                          iconColor: AppColors.danger,
                          onTap: _confirmDelete,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      AppIconButton(
                        icon: Icons.check,
                        tooltip: isEdit ? 'Update' : 'Save',
                        iconColor: AppColors.primaryPink,
                        onTap: _save,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                    children: [
                      TypePillSelector(
                        selected: _type,
                        onChanged: _onTypeChanged,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      const Text(
                        'Amount *',
                        style: AppTypography.fieldLabel,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: InkWell(
                          key: const Key('amount_field'),
                          onTap: _openCalculator,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: _amountError != null
                                    ? AppColors.danger
                                    : AppColors.border,
                                width: _amountError != null ? 1.5 : 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    amountText,
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: _amount <= 0
                                          ? AppColors.textMuted
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  widget.currency.code,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (_amountError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _amountError!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      const Text(
                        'Category',
                        style: AppTypography.fieldLabel,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      GridView.count(
                        crossAxisCount: 4,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 8,
                        childAspectRatio: 0.9,
                        children: categories.map((cat) {
                          final selected =
                              _categoryId == cat.id || _category == cat.name;
                          return InkWell(
                            onTap: () => setState(() {
                              _category = cat.name;
                              _categoryId = cat.id;
                            }),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            child: Column(
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: cat.bgColor,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                    border: selected
                                        ? Border.all(
                                            color: cat.iconColor,
                                            width: 2.2,
                                          )
                                        : null,
                                  ),
                                  child: Icon(cat.icon, color: cat.iconColor),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  cat.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.normal,
                                    color: selected
                                        ? cat.iconColor
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      if (_type == TransactionType.loan) ...[
                        const SizedBox(height: AppSpacing.lg),
                        const Text(
                          'Borrower (optional)',
                          style: AppTypography.fieldLabel,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextField(
                          controller: _borrowerController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(hintText: 'Name'),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      const Text(
                        'Note (optional)',
                        style: AppTypography.fieldLabel,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextField(
                        controller: _noteController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _save(),
                        decoration: const InputDecoration(
                          hintText: 'Add a description',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: _DateTimeBox(
                              label: 'Date',
                              icon: Icons.calendar_today_outlined,
                              value: dateStr,
                              onTap: () async {
                                final picked = await showDateWheelSheet(
                                  context,
                                  initialDate: _dateTime,
                                );
                                if (picked != null) {
                                  setState(() {
                                    _dateTime = DateTime(
                                      picked.year,
                                      picked.month,
                                      picked.day,
                                      _dateTime.hour,
                                      _dateTime.minute,
                                    );
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: _DateTimeBox(
                              label: 'Time',
                              icon: Icons.access_time,
                              value: timeStr,
                              onTap: () async {
                                final picked = await showTimeWheelSheet(
                                  context,
                                  initialTime: TimeOfDay.fromDateTime(
                                    _dateTime,
                                  ),
                                );
                                if (picked != null) {
                                  setState(() {
                                    _dateTime = DateTime(
                                      _dateTime.year,
                                      _dateTime.month,
                                      _dateTime.day,
                                      picked.hour,
                                      picked.minute,
                                    );
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    boxShadow: AppShadows.bottomBar,
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        18,
                        AppSpacing.md,
                        18,
                        AppSpacing.md,
                      ),
                      child: Row(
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
                              label: isEdit ? 'Update' : 'Save',
                              onTap: _save,
                            ),
                          ),
                        ],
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

class _DateTimeBox extends StatelessWidget {
  final String label;
  final IconData icon;
  final String value;
  final VoidCallback onTap;

  const _DateTimeBox({
    required this.label,
    required this.icon,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.fieldLabel),
        const SizedBox(height: AppSpacing.sm),
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.border, width: 1.2),
              ),
              child: Row(
                children: [
                  Icon(icon, color: AppColors.primaryPink, size: 18),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(value, style: AppTypography.body),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
