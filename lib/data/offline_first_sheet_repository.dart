import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction_item.dart';
import 'google_sheets_service.dart';
import 'sheet_repository.dart';

/// Offline-first repository backed by persistent local storage
/// ([SharedPreferences]) with a durable outbox queue, non-blocking saves,
/// conflict preservation, and a sync audit trail.
class OfflineFirstSheetRepository implements SheetRepository {
  final GoogleSheetsService _googleService;
  final DemoSheetRepository _demoFallback = DemoSheetRepository();

  OfflineFirstSheetRepository(this._googleService);

  String _txKey(String email) => 'ps_tx_$email';
  String _catKey(String email) => 'ps_cat_$email';
  String _budgetKey(String email) => 'ps_budget_$email';
  String _currencyKey(String email) => 'ps_currency_$email';
  String _nameKey(String email) => 'ps_name_$email';
  String _sheetIdKey(String email) => 'ps_sheet_id_$email';
  String _outboxKey(String email) => 'ps_outbox_$email';
  String _conflictsKey(String email) => 'ps_conflicts_$email';
  String _auditKey(String email) => 'ps_audit_$email';
  static const String _activeEmailKey = 'ps_active_email';

  bool _isDemoEmail(String email) =>
      email == 'sujan@gmail.com' || email == 'brother@gmail.com';

  bool get hasDriveAccess => _googleService.hasDriveAccess;

  @override
  Future<List<UserSheetAccount>> listAvailableAccounts() {
    return _demoFallback.listAvailableAccounts();
  }

  Future<UserSheetAccount> signInWithGoogle() async {
    final profile = await _googleService.signIn();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey(profile.email), profile.name);
    await prefs.setString(_activeEmailKey, profile.email);

    final authorized =
        _googleService.hasDriveAccess ||
        await _googleService.authorizeDriveAccess();
    if (!authorized) {
      return loadAccount(profile.email);
    }

    await syncPending(profile.email);
    return loadAccount(profile.email);
  }

  /// Restores the last signed-in Google account from local storage even
  /// when offline, then silently refreshes Google auth in the background.
  Future<UserSheetAccount?> restoreLastSignedInAccount() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_activeEmailKey);
    if (email == null || email.isEmpty) return null;
    final account = await loadAccount(email);
    unawaited(_googleService.trySilentSignIn().then((signedIn) {
      if (signedIn && _googleService.hasDriveAccess) {
        return syncPending(email);
      }
      return Future<bool>.value(false);
    }));
    return account;
  }

  Future<bool> reconnectDrive(String email) async {
    final ok = await _googleService.authorizeDriveAccess();
    if (ok) {
      await syncPending(email);
    }
    return ok;
  }

  Future<void> signOutGoogle() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_activeEmailKey);
    await _googleService.signOut();
  }

  Future<int> getPendingCount(String email) async {
    if (_isDemoEmail(email)) return 0;
    final prefs = await SharedPreferences.getInstance();
    return _readOutbox(prefs, email).length;
  }

  /// Two-way synchronization:
  /// 1. Pulls remote Transactions, Categories, and Settings from Google Sheets.
  /// 2. Merges remote & local records, preserving any conflicting edits.
  /// 3. Saves merged state locally, pushes to Google Sheets, and logs audit entry.
  Future<bool> syncPending(String email) async {
    if (_isDemoEmail(email)) return true;
    final prefs = await SharedPreferences.getInstance();
    final local = await loadAccount(email);
    try {
      var sheetId = prefs.getString(_sheetIdKey(email));
      sheetId ??= await _googleService.ensureUserSpreadsheet(local.name);
      await prefs.setString(_sheetIdKey(email), sheetId);

      final remote = await _googleService.fetchAccountData(sheetId);
      final outbox = _readOutbox(prefs, email);
      final pendingTxIds = outbox
          .where((o) => o.entityType == 'transaction')
          .map((o) => o.entityId)
          .toSet();
      final pendingCategoryIds = outbox
          .where((o) => o.entityType == 'category')
          .map((o) => o.entityId)
          .toSet();

      final merged = mergeAccountData(
        local: local,
        remote: remote,
        hasLocalPendingSettings: outbox.any((o) => o.entityType == 'settings'),
        pendingTxIds: pendingTxIds,
        pendingCategoryIds: pendingCategoryIds,
      );

      await _saveLocalAccount(prefs, merged);
      await _googleService.pushAccountData(sheetId, merged);
      await _writeOutbox(prefs, email, const []);
      await _appendAudit(
        prefs,
        email,
        SyncAuditEntry(
          timestamp: DateTime.now(),
          action: merged.conflicts.length > local.conflicts.length
              ? 'Synced with conflicts'
              : 'Synced with Google Sheets',
          details:
              '${merged.activeTransactions.length} transactions, ${merged.categories.length} categories',
        ),
      );
      return true;
    } catch (_) {
      final outbox = _readOutbox(prefs, email)
          .map((o) => o.incrementRetry())
          .toList();
      await _writeOutbox(prefs, email, outbox);
      await _appendAudit(
        prefs,
        email,
        SyncAuditEntry(
          timestamp: DateTime.now(),
          action: 'Sync deferred (offline)',
          details: '${outbox.length} operation(s) queued',
        ),
      );
      return false;
    }
  }

  Future<void> resolveConflict(
    String email,
    String transactionId, {
    required bool keepLocal,
  }) async {
    if (_isDemoEmail(email)) return;
    final prefs = await SharedPreferences.getInstance();
    final account = await loadAccount(email);
    final conflict = account.conflicts.where(
      (c) => c.transactionId == transactionId,
    );
    if (conflict.isEmpty) return;

    final chosen = keepLocal
        ? conflict.first.localVersion.copyWith(updatedAt: DateTime.now())
        : conflict.first.remoteVersion.copyWith(updatedAt: DateTime.now());

    final updatedTx = account.transactions
        .map((t) => t.id == transactionId ? chosen : t)
        .toList();
    final remainingConflicts = account.conflicts
        .where((c) => c.transactionId != transactionId)
        .toList();

    await _saveLocalAccount(
      prefs,
      account.copyWith(transactions: updatedTx, conflicts: remainingConflicts),
    );
    await _appendAudit(
      prefs,
      email,
      SyncAuditEntry(
        timestamp: DateTime.now(),
        action: 'Conflict resolved',
        details: keepLocal ? 'Kept local version' : 'Applied Google Sheet version',
      ),
    );
    await _enqueueAndTriggerBackgroundSync(
      prefs,
      email,
      SyncOutboxOp(
        opId: 'resolve_${transactionId}_${DateTime.now().microsecondsSinceEpoch}',
        entityType: 'transaction',
        entityId: transactionId,
        action: 'upsert',
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Pure, deterministic two-way merge for Categories and Transactions.
  /// - Categories merge by `category_id`, newer `updatedAt` wins.
  /// - Transactions merge by `id`; if a transaction has a pending offline edit
  ///   AND differs from a newer/changed remote record, a [SyncConflict] is
  ///   preserved instead of silently overwriting either edit.
  static UserSheetAccount mergeAccountData({
    required UserSheetAccount local,
    required RemoteSheetSnapshot remote,
    bool hasLocalPendingSettings = false,
    Set<String> pendingTxIds = const {},
    Set<String> pendingCategoryIds = const {},
  }) {
    final Map<String, ExpenseCategory> catMap = {
      for (final c in remote.categories) c.id: c,
    };
    for (final c in local.categories) {
      final existing = catMap[c.id];
      if (existing == null ||
          pendingCategoryIds.contains(c.id) ||
          c.updatedAt.isAfter(existing.updatedAt)) {
        catMap[c.id] = c;
      }
    }
    final mergedCategories = catMap.values.toList()
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

    final Map<String, TransactionItem> txMap = {
      for (final t in remote.transactions) t.id: t,
    };
    final conflicts = List<SyncConflict>.from(local.conflicts);

    for (final localTx in local.transactions) {
      final remoteTx = txMap[localTx.id];
      if (remoteTx == null) {
        txMap[localTx.id] = localTx;
        continue;
      }

      final differs =
          localTx.amount != remoteTx.amount ||
          localTx.category != remoteTx.category ||
          localTx.note != remoteTx.note ||
          localTx.isDeleted != remoteTx.isDeleted;

      if (differs && pendingTxIds.contains(localTx.id)) {
        // Preserve both versions as an explicit conflict instead of overwriting.
        txMap[localTx.id] = localTx;
        if (!conflicts.any((c) => c.transactionId == localTx.id)) {
          conflicts.add(
            SyncConflict(
              transactionId: localTx.id,
              localVersion: localTx,
              remoteVersion: remoteTx,
              detectedAt: DateTime.now(),
            ),
          );
        }
      } else if (localTx.updatedAt.isAfter(remoteTx.updatedAt)) {
        txMap[localTx.id] = localTx;
      }
    }

    final mergedTransactions = txMap.values.map((t) {
      if (t.categoryId.isNotEmpty && catMap.containsKey(t.categoryId)) {
        final catName = catMap[t.categoryId]!.name;
        if (t.category != catName) {
          return t.copyWith(category: catName, updatedAt: t.updatedAt);
        }
      }
      return t;
    }).toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));

    return local.copyWith(
      monthlyBudget:
          hasLocalPendingSettings ? local.monthlyBudget : remote.budget,
      currency: hasLocalPendingSettings ? local.currency : remote.currency,
      categories: mergedCategories,
      transactions: mergedTransactions,
      conflicts: conflicts,
    );
  }

  @override
  Future<UserSheetAccount> loadAccount(String email) async {
    if (_isDemoEmail(email)) return _demoFallback.loadAccount(email);
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_nameKey(email)) ?? email.split('@').first;
    final rawTx = prefs.getString(_txKey(email));
    final List<TransactionItem> transactions = rawTx == null
        ? []
        : (jsonDecode(rawTx) as List<dynamic>)
              .map((e) => TransactionItem.fromJson(e as Map<String, dynamic>))
              .toList();
    final rawCat = prefs.getString(_catKey(email));
    final List<ExpenseCategory> categories = rawCat == null
        ? defaultAllCategories()
        : (jsonDecode(rawCat) as List<dynamic>)
              .map((e) => ExpenseCategory.fromJson(e as Map<String, dynamic>))
              .toList();
    final rawConflicts = prefs.getString(_conflictsKey(email));
    final List<SyncConflict> conflicts = rawConflicts == null
        ? []
        : (jsonDecode(rawConflicts) as List<dynamic>)
              .map((e) => SyncConflict.fromJson(e as Map<String, dynamic>))
              .toList();
    final rawAudit = prefs.getString(_auditKey(email));
    final List<SyncAuditEntry> auditLog = rawAudit == null
        ? []
        : (jsonDecode(rawAudit) as List<dynamic>)
              .map((e) => SyncAuditEntry.fromJson(e as Map<String, dynamic>))
              .toList();
    final budget = prefs.getDouble(_budgetKey(email)) ?? 10000;
    final currCode = prefs.getString(_currencyKey(email)) ?? AppCurrency.npr.code;
    final currency = AppCurrency.values.firstWhere(
      (c) => c.code == currCode,
      orElse: () => AppCurrency.npr,
    );
    return UserSheetAccount(
      name: name,
      email: email,
      sheetTitle: 'PocketSheet - $name',
      monthlyBudget: budget,
      currency: currency,
      transactions: transactions,
      categories: categories,
      conflicts: conflicts,
      auditLog: auditLog,
    );
  }

  @override
  Future<void> saveTransaction(
    String email,
    TransactionItem item, {
    bool isEdit = false,
  }) async {
    if (_isDemoEmail(email)) {
      return _demoFallback.saveTransaction(email, item, isEdit: isEdit);
    }
    final prefs = await SharedPreferences.getInstance();
    final account = await loadAccount(email);
    final updated = List<TransactionItem>.from(account.transactions);
    if (isEdit) {
      final idx = updated.indexWhere((t) => t.id == item.id);
      if (idx != -1) updated[idx] = item;
    } else {
      updated.insert(0, item);
    }
    await _saveLocalAccount(prefs, account.copyWith(transactions: updated));
    await _enqueueAndTriggerBackgroundSync(
      prefs,
      email,
      SyncOutboxOp(
        opId: 'tx_${item.id}_${DateTime.now().microsecondsSinceEpoch}',
        entityType: 'transaction',
        entityId: item.id,
        action: 'upsert',
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> deleteTransaction(String email, String transactionId) async {
    if (_isDemoEmail(email)) {
      return _demoFallback.deleteTransaction(email, transactionId);
    }
    final prefs = await SharedPreferences.getInstance();
    final account = await loadAccount(email);
    final updated = account.transactions
        .map(
          (t) => t.id == transactionId
              ? t.copyWith(isDeleted: true, updatedAt: DateTime.now())
              : t,
        )
        .toList();
    await _saveLocalAccount(prefs, account.copyWith(transactions: updated));
    await _enqueueAndTriggerBackgroundSync(
      prefs,
      email,
      SyncOutboxOp(
        opId: 'tx_del_${transactionId}_${DateTime.now().microsecondsSinceEpoch}',
        entityType: 'transaction',
        entityId: transactionId,
        action: 'delete',
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> updateMonthlyBudget(String email, double budget) async {
    if (_isDemoEmail(email)) {
      return _demoFallback.updateMonthlyBudget(email, budget);
    }
    final prefs = await SharedPreferences.getInstance();
    final account = await loadAccount(email);
    await _saveLocalAccount(prefs, account.copyWith(monthlyBudget: budget));
    await _enqueueAndTriggerBackgroundSync(
      prefs,
      email,
      SyncOutboxOp(
        opId: 'budget_${DateTime.now().microsecondsSinceEpoch}',
        entityType: 'settings',
        entityId: 'budget',
        action: 'upsert',
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> updateCurrency(String email, AppCurrency currency) async {
    if (_isDemoEmail(email)) {
      return _demoFallback.updateCurrency(email, currency);
    }
    final prefs = await SharedPreferences.getInstance();
    final account = await loadAccount(email);
    await _saveLocalAccount(prefs, account.copyWith(currency: currency));
    await _enqueueAndTriggerBackgroundSync(
      prefs,
      email,
      SyncOutboxOp(
        opId: 'currency_${DateTime.now().microsecondsSinceEpoch}',
        entityType: 'settings',
        entityId: 'currency',
        action: 'upsert',
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> saveCategory(
    String email,
    ExpenseCategory category, {
    bool isEdit = false,
  }) async {
    if (_isDemoEmail(email)) {
      return _demoFallback.saveCategory(email, category, isEdit: isEdit);
    }
    final prefs = await SharedPreferences.getInstance();
    final account = await loadAccount(email);
    final updated = List<ExpenseCategory>.from(account.categories);
    if (isEdit) {
      final idx = updated.indexWhere((c) => c.id == category.id);
      if (idx != -1) updated[idx] = category;
    } else {
      updated.add(category);
    }
    final updatedTx = account.transactions.map((t) {
      if (t.categoryId == category.id) {
        return t.copyWith(category: category.name, updatedAt: t.updatedAt);
      }
      return t;
    }).toList();
    await _saveLocalAccount(
      prefs,
      account.copyWith(categories: updated, transactions: updatedTx),
    );
    await _enqueueAndTriggerBackgroundSync(
      prefs,
      email,
      SyncOutboxOp(
        opId: 'cat_${category.id}_${DateTime.now().microsecondsSinceEpoch}',
        entityType: 'category',
        entityId: category.id,
        action: 'upsert',
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> reorderCategories(
    String email,
    List<ExpenseCategory> reordered,
  ) async {
    if (_isDemoEmail(email)) {
      return _demoFallback.reorderCategories(email, reordered);
    }
    final prefs = await SharedPreferences.getInstance();
    final account = await loadAccount(email);
    final map = {for (final c in reordered) c.id: c};
    final updated = account.categories.map((c) => map[c.id] ?? c).toList();
    await _saveLocalAccount(prefs, account.copyWith(categories: updated));
    await _enqueueAndTriggerBackgroundSync(
      prefs,
      email,
      SyncOutboxOp(
        opId: 'cat_reorder_${DateTime.now().microsecondsSinceEpoch}',
        entityType: 'category',
        entityId: 'reorder',
        action: 'upsert',
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> _saveLocalAccount(
    SharedPreferences prefs,
    UserSheetAccount account,
  ) async {
    await prefs.setString(
      _txKey(account.email),
      jsonEncode(account.transactions.map((t) => t.toJson()).toList()),
    );
    await prefs.setString(
      _catKey(account.email),
      jsonEncode(account.categories.map((c) => c.toJson()).toList()),
    );
    await prefs.setString(
      _conflictsKey(account.email),
      jsonEncode(account.conflicts.map((c) => c.toJson()).toList()),
    );
    await prefs.setDouble(_budgetKey(account.email), account.monthlyBudget);
    await prefs.setString(_currencyKey(account.email), account.currency.code);
  }

  Future<void> _appendAudit(
    SharedPreferences prefs,
    String email,
    SyncAuditEntry entry,
  ) async {
    final raw = prefs.getString(_auditKey(email));
    final list = raw == null
        ? <SyncAuditEntry>[]
        : (jsonDecode(raw) as List<dynamic>)
              .map((e) => SyncAuditEntry.fromJson(e as Map<String, dynamic>))
              .toList();
    list.insert(0, entry);
    if (list.length > 50) list.removeRange(50, list.length);
    await prefs.setString(
      _auditKey(email),
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  List<SyncOutboxOp> _readOutbox(SharedPreferences prefs, String email) {
    final raw = prefs.getString(_outboxKey(email));
    if (raw == null) return [];
    return (jsonDecode(raw) as List<dynamic>)
        .map((e) => SyncOutboxOp.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _writeOutbox(
    SharedPreferences prefs,
    String email,
    List<SyncOutboxOp> ops,
  ) async {
    await prefs.setString(
      _outboxKey(email),
      jsonEncode(ops.map((o) => o.toJson()).toList()),
    );
  }

  /// Non-blocking save: writes to outbox immediately and triggers background
  /// sync without making the user wait for Google Sheets.
  Future<void> _enqueueAndTriggerBackgroundSync(
    SharedPreferences prefs,
    String email,
    SyncOutboxOp op,
  ) async {
    final outbox = _readOutbox(prefs, email)..add(op);
    await _writeOutbox(prefs, email, outbox);
    await _appendAudit(
      prefs,
      email,
      SyncAuditEntry(
        timestamp: DateTime.now(),
        action: 'Saved locally (${op.entityType})',
        details: 'Queued ${op.action}',
      ),
    );
    if (_googleService.hasDriveAccess) {
      unawaited(syncPending(email));
    }
  }
}
