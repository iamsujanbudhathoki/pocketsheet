import 'package:flutter/material.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_header.dart';
import '../widgets/hero_card.dart';
import '../widgets/month_picker_dialog.dart';
import '../widgets/transaction_tile.dart';
import '../widgets/type_pill_selector.dart';

class HomeTab extends StatefulWidget {
  final UserSheetAccount account;
  final List<TransactionItem> transactions;
  final DateTime selectedMonth;
  final ValueChanged<DateTime> onMonthChanged;
  final TransactionType selectedType;
  final ValueChanged<TransactionType> onTypeChanged;
  final bool hideBalance;
  final VoidCallback onToggleHideBalance;
  final double totalBalance;
  final double totalExpend;
  final ValueChanged<TransactionItem> onTapTransaction;
  final ValueChanged<TransactionItem> onDeleteTransaction;
  final VoidCallback onQuickAdd;

  const HomeTab({
    super.key,
    required this.account,
    required this.transactions,
    required this.selectedMonth,
    required this.onMonthChanged,
    required this.selectedType,
    required this.onTypeChanged,
    required this.hideBalance,
    required this.onToggleHideBalance,
    required this.totalBalance,
    required this.totalExpend,
    required this.onTapTransaction,
    required this.onDeleteTransaction,
    required this.onQuickAdd,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  String _searchQuery = '';

  String _formatBalance(double value) {
    if (widget.hideBalance) return '${widget.account.currency.symbol}••••';
    return widget.account.currency.format(value);
  }

  String _dayHeader(DateTime d) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final now = DateTime.now();
    final isToday =
        d.year == now.year && d.month == now.month && d.day == now.day;
    final label = '${months[d.month - 1]} ${d.day}';
    return isToday ? 'Today, $label' : label;
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = widget.transactions.where((t) {
      if (t.type != widget.selectedType) return false;
      if (q.isEmpty) return true;
      return t.category.toLowerCase().contains(q) ||
          t.note.toLowerCase().contains(q) ||
          t.borrower.toLowerCase().contains(q);
    }).toList();

    // Group transactions by calendar day while preserving order.
    final Map<String, List<TransactionItem>> grouped = {};
    for (final item in filtered) {
      final d = item.dateTime;
      final key = '${d.year}-${d.month}-${d.day}';
      grouped.putIfAbsent(key, () => []).add(item);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 96),
      children: [
        AppHeader(
          userName: widget.account.name,
          selectedMonth: widget.selectedMonth,
          onMonthChanged: widget.onMonthChanged,
        ),
        const SizedBox(height: 16),
        HeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total balance',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  InkWell(
                    onTap: widget.onToggleHideBalance,
                    child: Icon(
                      _hideBalanceIcon(),
                      color: Colors.white70,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _formatBalance(widget.totalBalance),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.bar_chart_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Total expenditure',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.account.currency.format(widget.totalExpend),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        TypePillSelector(
          selected: widget.selectedType,
          onChanged: widget.onTypeChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: const InputDecoration(
            hintText: 'Search category, note, or borrower...',
            prefixIcon: Icon(Icons.search, size: 20, color: AppColors.textMuted),
            isDense: true,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: AppColors.softPink,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.receipt_long_rounded,
                    color: AppColors.primaryPink,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  q.isNotEmpty
                      ? 'No matches for "$_searchQuery"'
                      : 'No ${widget.selectedType.name} records for ${formatMonthYear(widget.selectedMonth)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: 190,
                  child: AppSecondaryButton(
                    label: 'Add Transaction',
                    icon: Icons.add,
                    onTap: widget.onQuickAdd,
                  ),
                ),
              ],
            ),
          )
        else
          ...grouped.values.map((dayItems) {
            final dayTotal = dayItems.fold(0.0, (s, t) => s + t.amount);
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _dayHeader(dayItems.first.dateTime),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          widget.account.currency.format(dayTotal),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...dayItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Dismissible(
                        key: ValueKey(item.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: AppColors.primaryPink,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Icon(
                            Icons.delete_outline,
                            color: Colors.white,
                          ),
                        ),
                        onDismissed: (_) => widget.onDeleteTransaction(item),
                        child: TransactionTile(
                          item: item,
                          currency: widget.account.currency,
                          customCategories: widget.account.categories,
                          onTap: () => widget.onTapTransaction(item),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  IconData _hideBalanceIcon() => widget.hideBalance
      ? Icons.visibility_off_outlined
      : Icons.visibility_outlined;
}
