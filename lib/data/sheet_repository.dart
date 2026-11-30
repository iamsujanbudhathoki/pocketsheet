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
