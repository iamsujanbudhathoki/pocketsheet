import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';

enum StatisticsChartType { bar, horizontalBar, donut, trend }

/// Analytics chart card supporting Bar, Horizontal Bar, Donut, and Daily Trend
/// visualizations with loading, empty, error, and interactive selection states.
class StatisticsChartCard extends StatelessWidget {
  final Map<String, double> byCategory;
  final List<TransactionItem> transactions;
  final double total;
  final AppCurrency currency;
  final StatisticsChartType chartType;
  final String? selectedCategory;
  final ValueChanged<String?> onSelectCategory;
  final String emptyLabel;
  final bool isLoading;
  final String? errorMessage;

  const StatisticsChartCard({
    super.key,
    required this.byCategory,
    required this.transactions,
    required this.total,
    required this.currency,
    required this.chartType,
    required this.selectedCategory,
    required this.onSelectCategory,
    required this.emptyLabel,
    this.isLoading = false,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const AppCard(
        child: SizedBox(
          height: 200,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.primaryPink,
                ),
                SizedBox(height: AppSpacing.md),
                Text('Loading chart data...', style: AppTypography.caption),
              ],
            ),
          ),
        ),
      );
    }

    if (errorMessage != null) {
      return AppCard(
        child: SizedBox(
          height: 200,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.danger,
                  size: 28,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.danger, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (total <= 0 || byCategory.isEmpty) {
      return AppCard(
        child: SizedBox(
          height: 180,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(
                    color: AppColors.softPink,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.bar_chart_rounded,
                    color: AppColors.primaryPink,
                    size: 26,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(emptyLabel, style: AppTypography.caption),
              ],
            ),
          ),
        ),
      );
    }

    return AppCard(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: switch (chartType) {
          StatisticsChartType.bar => _BarChartView(
            key: const ValueKey('bar'),
            byCategory: byCategory,
            currency: currency,
            selectedCategory: selectedCategory,
            onSelectCategory: onSelectCategory,
          ),
          StatisticsChartType.horizontalBar => _HorizontalBarChartView(
            key: const ValueKey('horizontal'),
            byCategory: byCategory,
            total: total,
            currency: currency,
            selectedCategory: selectedCategory,
            onSelectCategory: onSelectCategory,
          ),
          StatisticsChartType.donut => _DonutChartView(
            key: const ValueKey('donut'),
            byCategory: byCategory,
            total: total,
            currency: currency,
            selectedCategory: selectedCategory,
            onSelectCategory: onSelectCategory,
          ),
          StatisticsChartType.trend => _DailyTrendChartView(
            key: const ValueKey('trend'),
            transactions: transactions,
            currency: currency,
          ),
        },
      ),
    );
  }
}

class _BarChartView extends StatelessWidget {
  final Map<String, double> byCategory;
  final AppCurrency currency;
  final String? selectedCategory;
  final ValueChanged<String?> onSelectCategory;

  const _BarChartView({
    super.key,
    required this.byCategory,
    required this.currency,
    required this.selectedCategory,
    required this.onSelectCategory,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = byCategory.values.reduce((a, b) => a > b ? a : b);
    final steps = [maxVal, maxVal * 0.75, maxVal * 0.5, maxVal * 0.25, 0.0];

    return SizedBox(
      height: 205,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 24, top: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: steps
                  .map(
                    (v) => Text(
                      v.toStringAsFixed(0),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 24, top: 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(
                      5,
                      (_) => const Divider(
                        height: 1,
                        thickness: 0.8,
                        color: AppColors.border,
                      ),
                    ),
                  ),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: constraints.maxWidth,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: byCategory.entries.map((entry) {
                            final cat = categoryByName(entry.key);
                            final isSelected = selectedCategory == entry.key;
                            final dimmed =
                                selectedCategory != null && !isSelected;
                            final ratio = maxVal <= 0
                                ? 0.1
                                : (entry.value / maxVal).clamp(0.08, 1.0);
                            return GestureDetector(
                              onTap: () => onSelectCategory(
                                isSelected ? null : entry.key,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: Opacity(
                                  opacity: dimmed ? 0.35 : 1.0,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Tooltip(
                                        message:
                                            '${entry.key}: ${currency.format(entry.value)}',
                                        child: Container(
                                          width: 18,
                                          height: 158 * ratio,
                                          decoration: BoxDecoration(
                                            color: cat.iconColor,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: isSelected
                                                ? Border.all(
                                                    color:
                                                        AppColors.textPrimary,
                                                    width: 1.5,
                                                  )
                                                : null,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        entry.key,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.normal,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HorizontalBarChartView extends StatelessWidget {
  final Map<String, double> byCategory;
  final double total;
  final AppCurrency currency;
  final String? selectedCategory;
  final ValueChanged<String?> onSelectCategory;

  const _HorizontalBarChartView({
    super.key,
    required this.byCategory,
    required this.total,
    required this.currency,
    required this.selectedCategory,
    required this.onSelectCategory,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxVal = sorted.first.value;

    return Column(
      children: sorted.map((entry) {
        final cat = categoryByName(entry.key);
        final isSelected = selectedCategory == entry.key;
        final dimmed = selectedCategory != null && !isSelected;
        final pct = ((entry.value / total) * 100).round();
        final ratio = maxVal <= 0 ? 0.0 : (entry.value / maxVal).clamp(0.05, 1.0);

        return InkWell(
          onTap: () => onSelectCategory(isSelected ? null : entry.key),
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Opacity(
            opacity: dimmed ? 0.4 : 1.0,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.key,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        '${currency.format(entry.value)} ($pct%)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 8,
                      backgroundColor: AppColors.surfaceMuted,
                      color: cat.iconColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _DonutChartView extends StatelessWidget {
  final Map<String, double> byCategory;
  final double total;
  final AppCurrency currency;
  final String? selectedCategory;
  final ValueChanged<String?> onSelectCategory;

  const _DonutChartView({
    super.key,
    required this.byCategory,
    required this.total,
    required this.currency,
    required this.selectedCategory,
    required this.onSelectCategory,
  });

  @override
  Widget build(BuildContext context) {
    final segments = byCategory.entries.map((e) {
      final cat = categoryByName(e.key);
      return _DonutSegment(label: e.key, value: e.value, color: cat.iconColor);
    }).toList();

    final centerTitle = selectedCategory ?? 'Total';
    final centerAmount = selectedCategory != null
        ? (byCategory[selectedCategory!] ?? total)
        : total;

    return Column(
      children: [
        SizedBox(
          width: 156,
          height: 156,
          child: CustomPaint(
            painter: _DonutPainter(
              segments: segments,
              total: total,
              selectedCategory: selectedCategory,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(centerTitle, style: AppTypography.caption),
                  const SizedBox(height: 2),
                  Text(
                    currency.format(centerAmount),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.center,
          children: segments.map((seg) {
            final pct = ((seg.value / total) * 100).round();
            final isSelected = selectedCategory == seg.label;
            return InkWell(
              onTap: () => onSelectCategory(isSelected ? null : seg.label),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.softPink
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: seg.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${seg.label} ($pct%)',
                      style: TextStyle(
                        fontSize: 12,
                        color: isSelected
                            ? AppColors.primaryPink
                            : AppColors.textSecondary,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _DailyTrendChartView extends StatelessWidget {
  final List<TransactionItem> transactions;
  final AppCurrency currency;

  const _DailyTrendChartView({
    super.key,
    required this.transactions,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final Map<int, double> byDay = {};
    for (final t in transactions) {
      byDay[t.dateTime.day] = (byDay[t.dateTime.day] ?? 0) + t.amount;
    }
    final sortedDays = byDay.keys.toList()..sort();
    final values = sortedDays.map((d) => byDay[d]!).toList();
    final maxVal = values.isEmpty ? 0.0 : values.reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Daily Trend', style: AppTypography.fieldLabel),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 165,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      maxVal.toStringAsFixed(0),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      (maxVal / 2).toStringAsFixed(0),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const Text(
                      '0',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _TrendLinePainter(
                          values: values,
                          maxVal: maxVal,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: sortedDays
                          .map(
                            (day) => Tooltip(
                              message:
                                  'Day $day: ${currency.format(byDay[day]!)}',
                              child: Text(
                                '$day',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TrendLinePainter extends CustomPainter {
  final List<double> values;
  final double maxVal;

  const _TrendLinePainter({required this.values, required this.maxVal});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 0.8;
    for (final y in [0.0, size.height / 2, size.height]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (values.isEmpty || maxVal <= 0) return;

    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : (i / (values.length - 1)) * size.width;
      final y = size.height - ((values[i] / maxVal) * size.height);
      points.add(Offset(x, y.clamp(4.0, size.height - 4.0)));
    }

    if (points.length > 1) {
      final areaPath = Path()..moveTo(points.first.dx, size.height);
      for (final p in points) {
        areaPath.lineTo(p.dx, p.dy);
      }
      areaPath.lineTo(points.last.dx, size.height);
      areaPath.close();

      final areaPaint = Paint()
        ..color = AppColors.primaryPink.withValues(alpha: 0.14)
        ..style = PaintingStyle.fill;
      canvas.drawPath(areaPath, areaPaint);

      final linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
      }
      final linePaint = Paint()
        ..color = AppColors.primaryPink
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(linePath, linePaint);
    }

    final dotPaint = Paint()..color = AppColors.primaryPink;
    for (final p in points) {
      canvas.drawCircle(p, 4.5, dotPaint);
      canvas.drawCircle(
        p,
        2.2,
        Paint()..color = AppColors.surface,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendLinePainter oldDelegate) =>
      oldDelegate.maxVal != maxVal || oldDelegate.values.length != values.length;
}

class _DonutSegment {
  final String label;
  final double value;
  final Color color;

  const _DonutSegment({
    required this.label,
    required this.value,
    required this.color,
  });
}

class _DonutPainter extends CustomPainter {
  final List<_DonutSegment> segments;
  final double total;
  final String? selectedCategory;

  const _DonutPainter({
    required this.segments,
    required this.total,
    required this.selectedCategory,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.width - 24) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    if (total <= 0 || segments.isEmpty) return;

    var startAngle = -math.pi / 2;
    final gap = segments.length > 1 ? 0.04 : 0.0;

    for (final seg in segments) {
      final sweep = (seg.value / total) * (2 * math.pi) - gap;
      if (sweep <= 0) continue;
      final dimmed = selectedCategory != null && selectedCategory != seg.label;
      final paint = Paint()
        ..color = dimmed ? seg.color.withValues(alpha: 0.25) : seg.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = selectedCategory == seg.label ? 26 : 22
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.total != total ||
      oldDelegate.segments.length != segments.length ||
      oldDelegate.selectedCategory != selectedCategory;
}
