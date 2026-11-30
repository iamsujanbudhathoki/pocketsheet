import 'package:flutter/material.dart';
import '../models/transaction_item.dart';
import '../state/pocket_sheet_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/responsive_frame.dart';
import 'add_transaction_page.dart';
import 'budget_tab.dart';
import 'home_tab.dart';
import 'manage_categories_page.dart';
import 'setting_tab.dart';
import 'statistics_tab.dart';

class MainShell extends StatefulWidget {
  final PocketSheetController controller;
  final UserSheetAccount account;

  const MainShell({
    super.key,
    required this.controller,
    required this.account,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _navIndex = 0;
  DateTime _selectedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );
  TransactionType _selectedType = TransactionType.expend;
  bool _hideBalance = false;

  List<TransactionItem> get _monthTransactions {
    return widget.account.activeTransactions
        .where(
          (t) =>
              t.dateTime.year == _selectedMonth.year &&
              t.dateTime.month == _selectedMonth.month,
        )
        .toList();
  }

  double get _totalExpend => _monthTransactions
      .where((t) => t.type == TransactionType.expend)
      .fold(0, (s, t) => s + t.amount);

  double get _totalIncome => _monthTransactions
      .where((t) => t.type == TransactionType.income)
      .fold(0, (s, t) => s + t.amount);

  double get _totalBalance => _totalIncome - _totalExpend;

  Future<void> _openAddOrEdit({TransactionItem? existing}) async {
    final result = await Navigator.of(context).push<TransactionItem>(
      MaterialPageRoute(
        builder: (_) => ResponsiveAppFrame(
          child: AddTransactionPage(
            existing: existing,
            initialType: existing?.type ?? _selectedType,
            currency: widget.account.currency,
            categories: widget.account.categories,
            onDelete: existing == null
                ? null
                : () => widget.controller.deleteTransaction(existing.id),
          ),
        ),
      ),
    );
    if (result != null) {
      await widget.controller.saveTransaction(result, isEdit: existing != null);
      if (mounted) {
        setState(() {
          _selectedMonth = DateTime(
            result.dateTime.year,
            result.dateTime.month,
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              existing != null
                  ? 'Updated row in ${widget.account.sheetTitle}'
                  : 'Synced new row to ${widget.account.sheetTitle}',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _deleteWithUndo(TransactionItem item) async {
    await widget.controller.deleteTransaction(item.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Removed ${item.category} from ${widget.account.sheetTitle}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => widget.controller.saveTransaction(item),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final monthTx = _monthTransactions;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: IndexedStack(
              index: _navIndex,
              children: [
                HomeTab(
                  account: widget.account,
                  transactions: monthTx,
                  selectedMonth: _selectedMonth,
                  onMonthChanged: (m) => setState(() => _selectedMonth = m),
                  selectedType: _selectedType,
                  onTypeChanged: (t) => setState(() => _selectedType = t),
                  hideBalance: _hideBalance,
                  onToggleHideBalance: () =>
                      setState(() => _hideBalance = !_hideBalance),
                  totalBalance: _totalBalance,
                  totalExpend: _totalExpend,
                  onTapTransaction: (item) => _openAddOrEdit(existing: item),
                  onDeleteTransaction: _deleteWithUndo,
                  onQuickAdd: () => _openAddOrEdit(),
                ),
                StatisticsTab(
                  account: widget.account,
                  transactions: monthTx,
                  selectedMonth: _selectedMonth,
                  onMonthChanged: (m) => setState(() => _selectedMonth = m),
                  selectedType: _selectedType,
                  onTypeChanged: (t) => setState(() => _selectedType = t),
                  hideBalance: _hideBalance,
                  totalBalance: _totalBalance,
                  onJumpHome: () => setState(() => _navIndex = 0),
                ),
                BudgetTab(
                  account: widget.account,
                  selectedMonth: _selectedMonth,
                  onMonthChanged: (m) => setState(() => _selectedMonth = m),
                  totalExpend: _totalExpend,
                  onUpdateBudget: widget.controller.updateBudget,
                ),
                SettingTab(
                  account: widget.account,
                  selectedMonth: _selectedMonth,
                  onMonthChanged: (m) => setState(() => _selectedMonth = m),
                  onSignOut: widget.controller.signOut,
                  onCurrencyChanged: widget.controller.updateCurrency,
                  onTapTransaction: (item) => _openAddOrEdit(existing: item),
                  onManageCategories: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ResponsiveAppFrame(
                        child: ManageCategoriesPage(
                          categories: widget.account.categories,
                          onSave: widget.controller.saveCategory,
                          onReorder: widget.controller.reorderCategories,
                        ),
                      ),
                    ),
                  ),
                  isGoogleSession: widget.controller.isGoogleSession,
                  hasDriveAccess: widget.controller.hasDriveAccess,
                  isOnline: widget.controller.isOnline,
                  isSyncing: widget.controller.isSyncing,
                  pendingSyncCount: widget.controller.pendingSyncCount,
                  onSyncNow: widget.controller.syncNow,
                  onReconnectDrive: widget.controller.reconnectDrive,
                  onResolveConflict: widget.controller.resolveConflict,
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Tooltip(
        message: 'Add Transaction',
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: AppGradients.hero,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryPink.withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
            border: Border.all(color: Colors.white, width: 3),
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: () => _openAddOrEdit(),
              customBorder: const CircleBorder(),
              child: const Icon(Icons.add, color: Colors.white, size: 30),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          boxShadow: AppShadows.bottomBar,
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: Row(
              children: [
                Expanded(
                  child: _NavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Home',
                    selected: _navIndex == 0,
                    onTap: () => setState(() => _navIndex = 0),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.bar_chart_outlined,
                    activeIcon: Icons.bar_chart_rounded,
                    label: 'Statistics',
                    selected: _navIndex == 1,
                    onTap: () => setState(() => _navIndex = 1),
                  ),
                ),
                const SizedBox(width: 56),
                Expanded(
                  child: _NavItem(
                    icon: Icons.account_balance_wallet_outlined,
                    activeIcon: Icons.account_balance_wallet_rounded,
                    label: 'Budget',
                    selected: _navIndex == 2,
                    onTap: () => setState(() => _navIndex = 2),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.tune_rounded,
                    activeIcon: Icons.tune_rounded,
                    label: 'Setting',
                    selected: _navIndex == 3,
                    onTap: () => setState(() => _navIndex = 3),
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

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryPink : Colors.grey.shade500;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: selected ? 20 : 0,
              height: 3,
              margin: const EdgeInsets.only(bottom: 5),
              decoration: BoxDecoration(
                color: selected ? AppColors.primaryPink : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Icon(selected ? activeIcon : icon, color: color, size: 22),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
