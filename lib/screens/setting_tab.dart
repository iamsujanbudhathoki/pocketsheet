import 'package:flutter/material.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_card.dart';
import '../widgets/app_header.dart';

class SettingTab extends StatelessWidget {
  final UserSheetAccount account;
  final DateTime selectedMonth;
  final ValueChanged<DateTime> onMonthChanged;
  final VoidCallback onSignOut;
  final ValueChanged<AppCurrency> onCurrencyChanged;
  final ValueChanged<TransactionItem> onTapTransaction;
  final VoidCallback? onManageCategories;
  final bool isGoogleSession;
  final bool hasDriveAccess;
  final bool isOnline;
  final bool isSyncing;
  final int pendingSyncCount;
  final VoidCallback onSyncNow;
  final VoidCallback? onReconnectDrive;
  final Future<void> Function(String transactionId, {required bool keepLocal})?
      onResolveConflict;

  const SettingTab({
    super.key,
    required this.account,
    required this.selectedMonth,
    required this.onMonthChanged,
    required this.onSignOut,
    required this.onCurrencyChanged,
    required this.onTapTransaction,
    this.onManageCategories,
    this.isGoogleSession = false,
    this.hasDriveAccess = true,
    this.isOnline = true,
    this.isSyncing = false,
    this.pendingSyncCount = 0,
    this.onSyncNow = _noop,
    this.onReconnectDrive,
    this.onResolveConflict,
  });

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    final items = account.activeTransactions;
    final syncText = !isGoogleSession
        ? 'Offline Demo Mode (local only)'
        : !hasDriveAccess
        ? 'Google Drive access needed'
        : isSyncing
        ? 'Syncing to Google Drive...'
        : !isOnline || pendingSyncCount > 0
        ? 'Offline Queue • $pendingSyncCount pending'
        : 'Synced to Google Drive';

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 96),
      children: [
        AppHeader(
          userName: account.name,
          selectedMonth: selectedMonth,
          onMonthChanged: onMonthChanged,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.softPink,
                foregroundColor: AppColors.primaryPink,
                child: Text(
                  account.name[0],
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(account.name, style: AppTypography.sectionTitle),
                    const SizedBox(height: 2),
                    Text(
                      '${account.email}\nSheet: ${account.sheetTitle}',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                width: 92,
                child: AppSecondaryButton(label: 'Switch', onTap: onSignOut),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Row(
            children: [
              Icon(
                !isGoogleSession
                    ? Icons.offline_pin_outlined
                    : !hasDriveAccess
                    ? Icons.warning_amber_rounded
                    : pendingSyncCount > 0 || !isOnline
                    ? Icons.cloud_off_rounded
                    : Icons.cloud_done_rounded,
                color: !isGoogleSession
                    ? AppColors.textMuted
                    : !hasDriveAccess
                    ? AppColors.danger
                    : pendingSyncCount > 0 || !isOnline
                    ? AppColors.accentPeach
                    : AppColors.incomeGreen,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Sync Status', style: AppTypography.sectionTitle),
                    const SizedBox(height: 2),
                    Text(syncText, style: AppTypography.caption),
                  ],
                ),
              ),
              if (isGoogleSession && !hasDriveAccess && onReconnectDrive != null)
                SizedBox(
                  width: 112,
                  child: AppPrimaryButton(
                    label: 'Reconnect',
                    isLoading: isSyncing,
                    onTap: isSyncing ? null : onReconnectDrive,
                  ),
                )
              else if (isGoogleSession)
                SizedBox(
                  width: 96,
                  child: AppPrimaryButton(
                    label: 'Sync',
                    isLoading: isSyncing,
                    onTap: isSyncing ? null : onSyncNow,
                  ),
                ),
            ],
          ),
        ),
        if (account.conflicts.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ...account.conflicts.map(
            (conflict) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.danger,
                          size: 18,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Sync Conflict: ${conflict.localVersion.category}',
                            style: AppTypography.sectionTitle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Local: ${account.currency.format(conflict.localVersion.amount)} (${conflict.localVersion.note})\n'
                      'Sheet: ${account.currency.format(conflict.remoteVersion.amount)} (${conflict.remoteVersion.note})',
                      style: AppTypography.caption,
                    ),
                    if (onResolveConflict != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: AppSecondaryButton(
                              label: 'Use Sheet',
                              onTap: () => onResolveConflict!(
                                conflict.transactionId,
                                keepLocal: false,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppPrimaryButton(
                              label: 'Keep Mine',
                              onTap: () => onResolveConflict!(
                                conflict.transactionId,
                                keepLocal: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
        if (account.auditLog.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Sync Audit Trail', style: AppTypography.sectionTitle),
                const SizedBox(height: AppSpacing.sm),
                ...account.auditLog.take(5).map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${entry.action} — ${entry.details}',
                      style: AppTypography.caption,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (onManageCategories != null) ...[
          const SizedBox(height: AppSpacing.md),
          AppCard(
            onTap: onManageCategories,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.softPink,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: const Icon(
                    Icons.category_outlined,
                    color: AppColors.primaryPink,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Manage Categories',
                        style: AppTypography.sectionTitle,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${account.categories.where((c) => c.isActive).length} active • Two-way Sheet sync',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Currency', style: AppTypography.sectionTitle),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: AppCurrency.values.map((curr) {
                  final selected = account.currency == curr;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: curr == AppCurrency.values.last
                            ? 0
                            : AppSpacing.sm,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: InkWell(
                          onTap: () => onCurrencyChanged(curr),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: Container(
                            height: 40,
                            decoration: BoxDecoration(
                              gradient: selected ? AppGradients.hero : null,
                              color: selected ? null : AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              curr.code,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            const Icon(
              Icons.table_chart_outlined,
              size: AppSizes.iconSm,
              color: AppColors.incomeGreen,
            ),
            const SizedBox(width: AppSpacing.sm),
            const Expanded(
              child: Text(
                'Synced Google Sheet Rows',
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sectionTitle,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text('${items.length} rows', style: AppTypography.caption),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              showCheckboxColumn: false,
              headingRowColor: const WidgetStatePropertyAll(
                AppColors.surfaceMuted,
              ),
              headingTextStyle: AppTypography.fieldLabel,
              dataTextStyle: AppTypography.body,
              horizontalMargin: 16,
              columnSpacing: 20,
              dividerThickness: 0.6,
              columns: const [
                DataColumn(label: Text('Row')),
                DataColumn(label: Text('Date')),
                DataColumn(label: Text('Type')),
                DataColumn(label: Text('Category')),
                DataColumn(label: Text('Amount'), numeric: true),
                DataColumn(label: Text('Note')),
              ],
              rows: List.generate(items.length, (i) {
                final t = items[i];
                final d = t.dateTime;
                final dateStr =
                    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
                return DataRow(
                  onSelectChanged: (_) => onTapTransaction(t),
                  cells: [
                    DataCell(Text('${i + 2}')),
                    DataCell(Text(dateStr)),
                    DataCell(Text(t.type.name)),
                    DataCell(Text(t.category)),
                    DataCell(Text(account.currency.format(t.amount))),
                    DataCell(Text(t.note)),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}
