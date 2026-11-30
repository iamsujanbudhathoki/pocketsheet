import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_buttons.dart';

/// Shows a 3-column Day / Month / Year wheel picker bottom sheet matching
/// PocketSheet's soft-pink selection bar and standard Cancel / Save footer.
Future<DateTime?> showDateWheelSheet(
  BuildContext context, {
  required DateTime initialDate,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DateWheelSheet(initialDate: initialDate),
  );
}

/// Shows a 2-column Hour / Minute wheel picker bottom sheet with the same
/// unified design language as [showDateWheelSheet].
Future<TimeOfDay?> showTimeWheelSheet(
  BuildContext context, {
  required TimeOfDay initialTime,
}) {
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TimeWheelSheet(initialTime: initialTime),
  );
}

class _DateWheelSheet extends StatefulWidget {
  final DateTime initialDate;

  const _DateWheelSheet({required this.initialDate});

  @override
  State<_DateWheelSheet> createState() => _DateWheelSheetState();
}

class _DateWheelSheetState extends State<_DateWheelSheet> {
  static const int _startYear = 2020;
  static const int _endYear = 2035;

  late int _day;
  late int _month;
  late int _year;

  late final FixedExtentScrollController _dayController;
  late final FixedExtentScrollController _monthController;
  late final FixedExtentScrollController _yearController;

  @override
  void initState() {
    super.initState();
    _day = widget.initialDate.day;
    _month = widget.initialDate.month;
    _year = widget.initialDate.year.clamp(_startYear, _endYear);

    _dayController = FixedExtentScrollController(initialItem: _day - 1);
    _monthController = FixedExtentScrollController(initialItem: _month - 1);
    _yearController = FixedExtentScrollController(
      initialItem: _year - _startYear,
    );
  }

  @override
  void dispose() {
    _dayController.dispose();
    _monthController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  void _clampDay() {
    final maxDays = _daysInMonth(_year, _month);
    if (_day > maxDays) {
      _day = maxDays;
      _dayController.jumpToItem(_day - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxDays = _daysInMonth(_year, _month);
    return _WheelSheetShell(
      title: 'Select date',
      wheel: Stack(
        alignment: Alignment.center,
        children: [
          const _SelectionBar(),
          Row(
            children: [
              Expanded(
                child: _WheelColumn(
                  controller: _dayController,
                  itemCount: maxDays,
                  selectedIndex: _day - 1,
                  labelBuilder: (i) => (i + 1).toString().padLeft(2, '0'),
                  onChanged: (i) => setState(() => _day = i + 1),
                ),
              ),
              Expanded(
                child: _WheelColumn(
                  controller: _monthController,
                  itemCount: 12,
                  selectedIndex: _month - 1,
                  labelBuilder: (i) => (i + 1).toString().padLeft(2, '0'),
                  onChanged: (i) {
                    setState(() {
                      _month = i + 1;
                      _clampDay();
                    });
                  },
                ),
              ),
              Expanded(
                child: _WheelColumn(
                  controller: _yearController,
                  itemCount: _endYear - _startYear + 1,
                  selectedIndex: _year - _startYear,
                  labelBuilder: (i) => '${_startYear + i}',
                  onChanged: (i) {
                    setState(() {
                      _year = _startYear + i;
                      _clampDay();
                    });
                  },
                ),
              ),
            ],
          ),
        ],
      ),
      onSave: () => Navigator.pop(context, DateTime(_year, _month, _day)),
    );
  }
}

class _TimeWheelSheet extends StatefulWidget {
  final TimeOfDay initialTime;

  const _TimeWheelSheet({required this.initialTime});

  @override
  State<_TimeWheelSheet> createState() => _TimeWheelSheetState();
}

class _TimeWheelSheetState extends State<_TimeWheelSheet> {
  late int _hour;
  late int _minute;

  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;

  @override
  void initState() {
    super.initState();
    _hour = widget.initialTime.hour;
    _minute = widget.initialTime.minute;
    _hourController = FixedExtentScrollController(initialItem: _hour);
    _minuteController = FixedExtentScrollController(initialItem: _minute);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _WheelSheetShell(
      title: 'Select time',
      wheel: Stack(
        alignment: Alignment.center,
        children: [
          const _SelectionBar(),
          Row(
            children: [
              Expanded(
                child: _WheelColumn(
                  controller: _hourController,
                  itemCount: 24,
                  selectedIndex: _hour,
                  labelBuilder: (i) => i.toString().padLeft(2, '0'),
                  onChanged: (i) => setState(() => _hour = i),
                ),
              ),
              Expanded(
                child: _WheelColumn(
                  controller: _minuteController,
                  itemCount: 60,
                  selectedIndex: _minute,
                  labelBuilder: (i) => i.toString().padLeft(2, '0'),
                  onChanged: (i) => setState(() => _minute = i),
                ),
              ),
            ],
          ),
        ],
      ),
      onSave: () =>
          Navigator.pop(context, TimeOfDay(hour: _hour, minute: _minute)),
    );
  }
}

class _WheelSheetShell extends StatelessWidget {
  final String title;
  final Widget wheel;
  final VoidCallback onSave;

  const _WheelSheetShell({
    required this.title,
    required this.wheel,
    required this.onSave,
  });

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
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(height: 176, child: wheel),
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
                    child: AppPrimaryButton(label: 'Save', onTap: onSave),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surfaceSoftPink,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    );
  }
}

class _WheelColumn extends StatelessWidget {
  final FixedExtentScrollController controller;
  final int itemCount;
  final int selectedIndex;
  final String Function(int) labelBuilder;
  final ValueChanged<int> onChanged;

  const _WheelColumn({
    required this.controller,
    required this.itemCount,
    required this.selectedIndex,
    required this.labelBuilder,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: 48,
      perspective: 0.002,
      diameterRatio: 1.6,
      physics: const FixedExtentScrollPhysics(),
      onSelectedItemChanged: onChanged,
      childDelegate: ListWheelChildBuilderDelegate(
        childCount: itemCount,
        builder: (context, index) {
          final isSelected = index == selectedIndex;
          return Center(
            child: Text(
              labelBuilder(index),
              style: TextStyle(
                fontSize: isSelected ? 17 : 15,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color: isSelected
                    ? AppColors.textPrimary
                    : AppColors.textMuted,
              ),
            ),
          );
        },
      ),
    );
  }
}
