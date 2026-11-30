import 'package:flutter/material.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_card.dart';
import '../widgets/app_header.dart';
import '../widgets/hero_card.dart';
import '../widgets/month_picker_dialog.dart';
import '../widgets/statistics_chart_card.dart';
import '../widgets/type_pill_selector.dart';

class StatisticsTab extends StatefulWidget {
  final UserSheetAccount account;
  final List<TransactionItem> transactions;
  final DateTime selectedMonth;
  final ValueChanged<DateTime> onMonthChanged;
  final TransactionType selectedType;
  final ValueChanged<TransactionType> onTypeChanged;
  final bool hideBalance;
  final double totalBalance;
  final VoidCallback onJumpHome;

  const StatisticsTab({
    super.key,
    required this.account,
    required this.transactions,
    required this.selectedMonth,
    required this.onMonthChanged,
    required this.selectedType,
    required this.onTypeChanged,
    required this.hideBalance,
    required this.totalBalance,
    required this.onJumpHome,
  });

  @override
  State<StatisticsTab> createState() => _StatisticsTabState();
}

class _StatisticsTabState extends State<StatisticsTab> {
  StatisticsChartType _chartType = StatisticsChartType.bar;
  String? _selectedCategory;

  String _formatBalance(double value) {
    if (widget.hideBalance) return '${widget.account.currency.symbol}••••';
    return widget.account.currency.format(value);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.transactions
        .where((t) => t.type == widget.selectedType)
        .toList();
    final Map<String, double> byCategory = {};
    for (final t in filtered) {
      byCategory[t.category] = (byCategory[t.category] ?? 0) + t.amount;
    }
    final total = byCategory.values.fold(0.0, (a, b) => a + b);

    final activeSelection =
        _selectedCategory != null && byCategory.containsKey(_selectedCategory)
        ? _selectedCategory
        : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 96),
      children: [
        AppHeader(
          userName: widget.account.name,
          selectedMonth: widget.selectedMonth,
          onMonthChanged: widget.onMonthChanged,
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
                      'Total balance',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatBalance(widget.totalBalance),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              AppIconButton(
                icon: Icons.chevron_right,
                tooltip: 'Back to Home',
                onTap: widget.onJumpHome,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        TypePillSelector(
          selected: widget.selectedType,
          onChanged: (t) {
            setState(() => _selectedCategory = null);
            widget.onTypeChanged(t);
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: Text(
                formatMonthYear(widget.selectedMonth),
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sectionTitle,
              ),
            ),
            _ChartModeSwitcher(
              selected: _chartType,
              onChanged: (mode) => setState(() => _chartType = mode),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        StatisticsChartCard(
          byCategory: byCategory,
          transactions: filtered,
          total: total,
          currency: widget.account.currency,
          chartType: _chartType,
          selectedCategory: activeSelection,
          onSelectCategory: (cat) => setState(() => _selectedCategory = cat),
          emptyLabel:
              'No data for ${widget.selectedType.name} in ${formatMonthYear(widget.selectedMonth)}',
        ),
        if (activeSelection != null) ...[
          const SizedBox(height: AppSpacing.md),
          _SelectedCategoryBanner(
            category: activeSelection,
            amount: byCategory[activeSelection]!,
            total: total,
            count: filtered.where((t) => t.category == activeSelection).length,
            currency: widget.account.currency,
            onClear: () => setState(() => _selectedCategory = null),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Breakdown • ${formatMonthYear(widget.selectedMonth)}',
          style: AppTypography.sectionTitle,
        ),
        const SizedBox(height: AppSpacing.md),
        ...byCategory.entries.map((entry) {
          final cat = categoryByName(entry.key);
          final ratio = total == 0 ? 0.0 : entry.value / total;
          final isSelected = activeSelection == entry.key;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              onTap: () => setState(
                () => _selectedCategory = isSelected ? null : entry.key,
              ),
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: cat.bgColor,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Icon(cat.icon, color: cat.iconColor, size: 20),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          entry.key,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: isSelected
                                ? AppColors.primaryPink
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        widget.account.currency.format(entry.value),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 7,
                      backgroundColor: AppColors.surfaceMuted,
                      color: cat.iconColor,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _ChartModeSwitcher extends StatelessWidget {
  final StatisticsChartType selected;
  final ValueChanged<StatisticsChartType> onChanged;

  const _ChartModeSwitcher({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _modeButton(
            StatisticsChartType.bar,
            Icons.bar_chart_rounded,
            'Bar chart',
          ),
          _modeButton(
            StatisticsChartType.horizontalBar,
            Icons.align_horizontal_left_rounded,
            'Horizontal bar chart',
          ),
          _modeButton(
            StatisticsChartType.donut,
            Icons.pie_chart_outline_rounded,
            'Donut chart',
          ),
          _modeButton(
            StatisticsChartType.trend,
            Icons.show_chart_rounded,
            'Daily trend chart',
          ),
        ],
      ),
    );
  }

  Widget _modeButton(
    StatisticsChartType mode,
    IconData icon,
    String tooltip,
  ) {
    final active = selected == mode;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () => onChanged(mode),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 38,
          height: 36,
          decoration: BoxDecoration(
            color: active ? AppColors.softPink : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 18,
            color: active ? AppColors.primaryPink : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _SelectedCategoryBanner extends StatelessWidget {
  final String category;
  final double amount;
  final double total;
  final int count;
  final AppCurrency currency;
  final VoidCallback onClear;

  const _SelectedCategoryBanner({
    required this.category,
    required this.amount,
    required this.total,
    required this.count,
    required this.currency,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total <= 0 ? 0 : ((amount / total) * 100).round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoftPink,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.primaryPink.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$category • ${currency.format(amount)} ($pct%) • $count tx',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          InkWell(
            onTap: onClear,
            child: const Icon(
              Icons.close,
              size: 18,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
