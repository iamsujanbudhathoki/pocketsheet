import 'package:flutter/material.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_card.dart';
import '../widgets/app_dialog.dart';
import '../widgets/type_pill_selector.dart';

/// Manage categories (create, rename, activate/deactivate, and reorder).
/// Changes sync two-way with the Google Sheets `Categories` tab.
class ManageCategoriesPage extends StatefulWidget {
  final List<ExpenseCategory> categories;
  final Future<void> Function(ExpenseCategory category, {bool isEdit}) onSave;
  final Future<void> Function(List<ExpenseCategory> reordered) onReorder;

  const ManageCategoriesPage({
    super.key,
    required this.categories,
    required this.onSave,
    required this.onReorder,
  });

  @override
  State<ManageCategoriesPage> createState() => _ManageCategoriesPageState();
}

class _ManageCategoriesPageState extends State<ManageCategoriesPage> {
  TransactionType _type = TransactionType.expend;
  late List<ExpenseCategory> _all;

  @override
  void initState() {
    super.initState();
    _all = List<ExpenseCategory>.from(widget.categories);
  }

  List<ExpenseCategory> get _filtered => _all
      .where((c) => c.type == _type)
      .toList()
    ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

  Future<void> _openCategoryForm({ExpenseCategory? existing}) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final descController = TextEditingController(
      text: existing?.description ?? '',
    );
    String selectedIcon = existing?.iconKey ?? 'other';
    Color selectedColor = existing?.iconColor ?? const Color(0xFFE66A1F);
    String? errorText;

    const palette = [
      Color(0xFFE66A1F),
      Color(0xFF10B981),
      Color(0xFF3B82F6),
      Color(0xFFEF476F),
      Color(0xFF7C3AED),
      Color(0xFFF59E0B),
    ];

    final saved = await showDialog<ExpenseCategory>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.25),
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AppDialogShell(
          title: existing != null ? 'Edit Category' : 'New Category',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Category name *',
                  hintText: 'e.g. Subscriptions',
                  errorText: errorText,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: descController,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  hintText: 'Short note',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: palette.map((c) {
                  final active = c.toARGB32() == selectedColor.toARGB32();
                  return GestureDetector(
                    onTap: () => setDialogState(() => selectedColor = c),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: active
                            ? Border.all(color: AppColors.textPrimary, width: 2.5)
                            : null,
                      ),
                    ),
                  );
                }).toList(),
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
                  onTap: () {
                    final name = nameController.text.trim();
                    if (name.isEmpty) {
                      setDialogState(() => errorText = 'Name is required');
                      return;
                    }
                    final cat =
                        existing?.copyWith(
                          name: name,
                          description: descController.text.trim(),
                          iconKey: selectedIcon,
                          icon: kCategoryIcons[selectedIcon],
                          iconColor: selectedColor,
                          bgColor: selectedColor.withValues(alpha: 0.14),
                        ) ??
                        ExpenseCategory(
                          id: 'cat_${_type.name}_${DateTime.now().microsecondsSinceEpoch}',
                          name: name,
                          type: _type,
                          description: descController.text.trim(),
                          iconKey: selectedIcon,
                          icon: kCategoryIcons[selectedIcon] ?? Icons.category,
                          iconColor: selectedColor,
                          bgColor: selectedColor.withValues(alpha: 0.14),
                          displayOrder: _filtered.length,
                          createdAt: DateTime.now(),
                          updatedAt: DateTime.now(),
                        );
                    Navigator.pop(context, cat);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    nameController.dispose();
    descController.dispose();

    if (saved != null) {
      await widget.onSave(saved, isEdit: existing != null);
      setState(() {
        if (existing != null) {
          final idx = _all.indexWhere((c) => c.id == saved.id);
          if (idx != -1) _all[idx] = saved;
        } else {
          _all.add(saved);
        }
      });
    }
  }

  Future<void> _toggleActive(ExpenseCategory cat, bool value) async {
    final updated = cat.copyWith(isActive: value, updatedAt: DateTime.now());
    await widget.onSave(updated, isEdit: true);
    setState(() {
      final idx = _all.indexWhere((c) => c.id == updated.id);
      if (idx != -1) _all[idx] = updated;
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Scaffold(
      body: SafeArea(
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
                  const Expanded(
                    child: Text(
                      'Manage Categories',
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.pageTitle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppIconButton(
                    icon: Icons.add,
                    tooltip: 'Add category',
                    iconColor: AppColors.primaryPink,
                    onTap: () => _openCategoryForm(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: TypePillSelector(
                selected: _type,
                onChanged: (t) => setState(() => _type = t),
              ),
            ),
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                itemCount: items.length,
                onReorder: (oldIndex, newIndex) async {
                  if (newIndex > oldIndex) newIndex--;
                  final list = List<ExpenseCategory>.from(items);
                  final moved = list.removeAt(oldIndex);
                  list.insert(newIndex, moved);
                  final updated = [
                    for (var i = 0; i < list.length; i++)
                      list[i].copyWith(
                        displayOrder: i,
                        updatedAt: DateTime.now(),
                      ),
                  ];
                  setState(() {
                    for (final c in updated) {
                      final idx = _all.indexWhere((x) => x.id == c.id);
                      if (idx != -1) _all[idx] = c;
                    }
                  });
                  await widget.onReorder(updated);
                },
                itemBuilder: (context, index) {
                  final cat = items[index];
                  return Padding(
                    key: ValueKey(cat.id),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      onTap: () => _openCategoryForm(existing: cat),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: cat.bgColor,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Icon(cat.icon, color: cat.iconColor, size: 20),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cat.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: cat.isActive
                                        ? AppColors.textPrimary
                                        : AppColors.textMuted,
                                  ),
                                ),
                                if (cat.description.isNotEmpty)
                                  Text(
                                    cat.description,
                                    style: AppTypography.caption,
                                  ),
                              ],
                            ),
                          ),
                          Switch(
                            value: cat.isActive,
                            activeThumbColor: AppColors.primaryPink,
                            onChanged: (v) => _toggleActive(cat, v),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
