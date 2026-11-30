import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../data/offline_first_sheet_repository.dart';
import '../data/sheet_repository.dart';
import '../models/transaction_item.dart';

/// Manages authentication state, Drive authorization, offline outbox status,
/// category CRUD, and automatic background synchronization.
class PocketSheetController extends ChangeNotifier {
  final SheetRepository _repository;

  PocketSheetController(this._repository);

  List<UserSheetAccount> _availableAccounts = const [];
  UserSheetAccount? _activeAccount;
  bool _isLoading = false;
  bool _isSyncing = false;
  bool _isOnline = true;
  int _pendingSyncCount = 0;
  String? _authError;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  List<UserSheetAccount> get availableAccounts => _availableAccounts;
  UserSheetAccount? get activeAccount => _activeAccount;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  bool get isOnline => _isOnline;
  int get pendingSyncCount => _pendingSyncCount;
  String? get authError => _authError;

  bool get isGoogleSession {
    final email = _activeAccount?.email;
    return email != null &&
        email != 'sujan@gmail.com' &&
        email != 'brother@gmail.com';
  }

  bool get hasDriveAccess {
    final repo = _repository;
    if (!isGoogleSession || repo is! OfflineFirstSheetRepository) return true;
    return repo.hasDriveAccess;
  }

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();
    if (kDebugMode) {
      _availableAccounts = await _repository.listAvailableAccounts();
    }
    final repo = _repository;
    if (repo is OfflineFirstSheetRepository) {
      _activeAccount = await repo.restoreLastSignedInAccount();
      await _refreshPendingCount();
    }
    _listenToConnectivity();
    _isLoading = false;
    notifyListeners();
  }

  void _listenToConnectivity() {
    try {
      _connectivitySub = Connectivity().onConnectivityChanged.listen((
        results,
      ) async {
        final online = results.any((r) => r != ConnectivityResult.none);
        if (_isOnline != online) {
          _isOnline = online;
          notifyListeners();
        }
        if (online && isGoogleSession && _pendingSyncCount > 0) {
          await syncNow();
        }
      });
    } on MissingPluginException {
      // Widget tests without platform channels stay online by default.
    } catch (_) {}
  }

  Future<void> signIn(String email) async {
    _authError = null;
    _isLoading = true;
    notifyListeners();
    _activeAccount = await _repository.loadAccount(email);
    await _refreshPendingCount();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> signInWithGoogle() async {
    final repo = _repository;
    if (repo is! OfflineFirstSheetRepository) return;
    _authError = null;
    _isLoading = true;
    notifyListeners();
    try {
      _activeAccount = await repo.signInWithGoogle();
      await _refreshPendingCount();
    } catch (e) {
      _authError =
          'Google Sign-In unavailable ($e). Check OAuth configuration, or use Offline Demo below.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> reconnectDrive() async {
    final email = _activeAccount?.email;
    final repo = _repository;
    if (email == null || repo is! OfflineFirstSheetRepository) return;
    _isSyncing = true;
    notifyListeners();
    await repo.reconnectDrive(email);
    _activeAccount = await _repository.loadAccount(email);
    await _refreshPendingCount();
    _isSyncing = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    final repo = _repository;
    if (isGoogleSession && repo is OfflineFirstSheetRepository) {
      try {
        await repo.signOutGoogle();
      } catch (_) {}
    }
    _activeAccount = null;
    _pendingSyncCount = 0;
    _authError = null;
    notifyListeners();
  }

  Future<void> syncNow() async {
    final email = _activeAccount?.email;
    final repo = _repository;
    if (email == null || repo is! OfflineFirstSheetRepository || _isSyncing) {
      return;
    }
    _isSyncing = true;
    notifyListeners();
    await repo.syncPending(email);
    _activeAccount = await _repository.loadAccount(email);
    await _refreshPendingCount();
    _isSyncing = false;
    notifyListeners();
  }

  Future<void> saveTransaction(
    TransactionItem item, {
    bool isEdit = false,
  }) async {
    final email = _activeAccount?.email;
    if (email == null) return;
    await _repository.saveTransaction(email, item, isEdit: isEdit);
    _activeAccount = await _repository.loadAccount(email);
    await _refreshPendingCount();
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    final email = _activeAccount?.email;
    if (email == null) return;
    await _repository.deleteTransaction(email, id);
    _activeAccount = await _repository.loadAccount(email);
    await _refreshPendingCount();
    notifyListeners();
  }

  Future<void> updateBudget(double budget) async {
    final email = _activeAccount?.email;
    if (email == null) return;
    await _repository.updateMonthlyBudget(email, budget);
    _activeAccount = await _repository.loadAccount(email);
    await _refreshPendingCount();
    notifyListeners();
  }

  Future<void> updateCurrency(AppCurrency currency) async {
    final email = _activeAccount?.email;
    if (email == null) return;
    await _repository.updateCurrency(email, currency);
    _activeAccount = await _repository.loadAccount(email);
    await _refreshPendingCount();
    notifyListeners();
  }

  Future<void> saveCategory(
    ExpenseCategory category, {
    bool isEdit = false,
  }) async {
    final email = _activeAccount?.email;
    if (email == null) return;
    await _repository.saveCategory(email, category, isEdit: isEdit);
    _activeAccount = await _repository.loadAccount(email);
    await _refreshPendingCount();
    notifyListeners();
  }

  Future<void> reorderCategories(List<ExpenseCategory> reordered) async {
    final email = _activeAccount?.email;
    if (email == null) return;
    await _repository.reorderCategories(email, reordered);
    _activeAccount = await _repository.loadAccount(email);
    await _refreshPendingCount();
    notifyListeners();
  }

  Future<void> resolveConflict(
    String transactionId, {
    required bool keepLocal,
  }) async {
    final email = _activeAccount?.email;
    final repo = _repository;
    if (email == null || repo is! OfflineFirstSheetRepository) return;
    await repo.resolveConflict(email, transactionId, keepLocal: keepLocal);
    _activeAccount = await _repository.loadAccount(email);
    await _refreshPendingCount();
    notifyListeners();
  }

  Future<void> _refreshPendingCount() async {
    final email = _activeAccount?.email;
    final repo = _repository;
    if (email == null || repo is! OfflineFirstSheetRepository) {
      _pendingSyncCount = 0;
      return;
    }
    _pendingSyncCount = await repo.getPendingCount(email);
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}
