import '../models/transaction_item.dart';

/// Abstraction for per-user sheet storage.
abstract class SheetRepository {
  Future<List<UserSheetAccount>> listAvailableAccounts();
  Future<UserSheetAccount> loadAccount(String email);
  Future<void> saveTransaction(
    String email,
    TransactionItem item, {
    bool isEdit = false,
  });
  Future<void> deleteTransaction(String email, String transactionId);
  Future<void> updateMonthlyBudget(String email, double budget);
  Future<void> updateCurrency(String email, AppCurrency currency);
  Future<void> saveCategory(
    String email,
    ExpenseCategory category, {
    bool isEdit = false,
  });
  Future<void> reorderCategories(String email, List<ExpenseCategory> reordered);
}

class DemoSheetRepository implements SheetRepository {
  late final Map<String, UserSheetAccount> _store = () {
    final now = DateTime.now();
    final d1 = DateTime(now.year, now.month, now.day, 18, 10);
    final d2 = now.day > 1
        ? DateTime(now.year, now.month, now.day - 1, 13, 25)
        : DateTime(now.year, now.month, now.day, 13, 25);
    final d3 = now.day > 2
        ? DateTime(now.year, now.month, now.day - 2, 10, 0)
        : DateTime(now.year, now.month, now.day, 10, 0);
    return {
      'sujan@gmail.com': UserSheetAccount(
        name: 'Sujan',
        email: 'sujan@gmail.com',
        sheetTitle: 'PocketSheet - Sujan',
        monthlyBudget: 10000,
        transactions: [
          TransactionItem(
            id: '1',
            dateTime: d1,
            type: TransactionType.expend,
            categoryId: 'cat_expend_food',
            category: 'Food',
            amount: 700,
            note: 'yoo',
          ),
          TransactionItem(
            id: '2',
            dateTime: d2,
            type: TransactionType.expend,
            categoryId: 'cat_expend_traffic',
            category: 'Traffic',
            amount: 120,
            note: 'Metro & auto',
          ),
          TransactionItem(
            id: '3',
            dateTime: d3,
            type: TransactionType.income,
            categoryId: 'cat_income_investment',
            category: 'Investment',
            amount: 5000,
            note: 'Freelance project',
          ),
        ],
      ),
      'brother@gmail.com': UserSheetAccount(
        name: 'Brother',
        email: 'brother@gmail.com',
        sheetTitle: 'PocketSheet - Brother',
        monthlyBudget: 8000,
        transactions: [
          TransactionItem(
            id: '101',
            dateTime: d1,
            type: TransactionType.expend,
            categoryId: 'cat_expend_shopping',
            category: 'Shopping',
            amount: 1800,
            note: 'Headphones',
          ),
          TransactionItem(
            id: '102',
            dateTime: d2,
            type: TransactionType.expend,
            categoryId: 'cat_expend_bills',
            category: 'Bills',
            amount: 950,
            note: 'Internet bill',
          ),
        ],
      ),
    };
  }();

  @override
  Future<List<UserSheetAccount>> listAvailableAccounts() async {
    return _store.values.toList(growable: false);
  }

  @override
  Future<UserSheetAccount> loadAccount(String email) async {
    return _store[email]!;
  }

  @override
  Future<void> saveTransaction(
    String email,
    TransactionItem item, {
    bool isEdit = false,
  }) async {
    final account = _store[email]!;
    final updated = List<TransactionItem>.from(account.transactions);
    if (isEdit) {
      final idx = updated.indexWhere((t) => t.id == item.id);
      if (idx != -1) updated[idx] = item;
    } else {
      updated.insert(0, item);
    }
    _store[email] = account.copyWith(transactions: updated);
  }

  @override
  Future<void> deleteTransaction(String email, String transactionId) async {
    final account = _store[email]!;
    final updated = account.transactions
        .map(
          (t) => t.id == transactionId
              ? t.copyWith(isDeleted: true, updatedAt: DateTime.now())
              : t,
        )
        .toList();
    _store[email] = account.copyWith(transactions: updated);
  }

  @override
  Future<void> updateMonthlyBudget(String email, double budget) async {
    final account = _store[email]!;
    _store[email] = account.copyWith(monthlyBudget: budget);
  }

  @override
  Future<void> updateCurrency(String email, AppCurrency currency) async {
    final account = _store[email]!;
    _store[email] = account.copyWith(currency: currency);
  }

  @override
  Future<void> saveCategory(
    String email,
    ExpenseCategory category, {
    bool isEdit = false,
  }) async {
    final account = _store[email]!;
    final updated = List<ExpenseCategory>.from(account.categories);
    if (isEdit) {
      final idx = updated.indexWhere((c) => c.id == category.id);
      if (idx != -1) updated[idx] = category;
    } else {
      updated.add(category);
    }
    // Keep transaction category display names synced when a category is renamed.
    final updatedTx = account.transactions.map((t) {
      if (t.categoryId == category.id) {
        return t.copyWith(category: category.name, updatedAt: t.updatedAt);
      }
      return t;
    }).toList();
    _store[email] = account.copyWith(
      categories: updated,
      transactions: updatedTx,
    );
  }

  @override
  Future<void> reorderCategories(
    String email,
    List<ExpenseCategory> reordered,
  ) async {
    final account = _store[email]!;
    final map = {for (final c in reordered) c.id: c};
    final updated = account.categories
        .map((c) => map[c.id] ?? c)
        .toList();
    _store[email] = account.copyWith(categories: updated);
  }
}
