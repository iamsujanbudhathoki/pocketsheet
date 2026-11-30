import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketsheet/data/google_sheets_service.dart';
import 'package:pocketsheet/data/offline_first_sheet_repository.dart';
import 'package:pocketsheet/data/sheet_repository.dart';
import 'package:pocketsheet/main.dart';
import 'package:pocketsheet/models/transaction_item.dart';
import 'package:pocketsheet/widgets/month_picker_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('PocketSheet isolates user sheets and navigates tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(PocketSheetApp(repository: _FakeSheetRepository()));
    await tester.pumpAndSettle();

    expect(find.text('PocketSheet'), findsOneWidget);
    expect(find.text('Continue as Sujan'), findsOneWidget);
    expect(find.text('Continue as Brother'), findsOneWidget);

    await tester.tap(find.text('Continue as Sujan'));
    await tester.pumpAndSettle();

    expect(find.text('yoo'), findsOneWidget);
    expect(find.text('Headphones'), findsNothing);

    await tester.tap(find.text('Budget'));
    await tester.pumpAndSettle();
    expect(find.text('Total Budget'), findsOneWidget);

    await tester.tap(find.text('Setting'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Synced Google Sheet Rows'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Switch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue as Brother'));
    await tester.pumpAndSettle();

    expect(find.text('Headphones'), findsOneWidget);
    expect(find.text('yoo'), findsNothing);
  });

  testWidgets('Calculator keypad enters amount and Loan shows Borrower', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(PocketSheetApp(repository: _FakeSheetRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as Sujan'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    // Open calculator sheet and compute 200 + 50 = 250
    await tester.tap(find.byKey(const Key('amount_field')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('2'));
    await tester.tap(find.text('00'));
    await tester.tap(find.text('+'));
    await tester.tap(find.text('5'));
    await tester.tap(find.text('0').last);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Switch to Loan and verify Borrower field appears
    await tester.tap(find.text('Loan').first);
    await tester.pumpAndSettle();
    expect(find.text('Borrower (optional)'), findsOneWidget);
    expect(find.text('Borrow'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -150));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Ravi');
    await tester.enterText(find.byType(TextField).last, 'Dinner split');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Add Transaction'), findsNothing);

    await tester.tap(find.text('Loan').first);
    await tester.pumpAndSettle();
    expect(find.text('Ravi • Dinner split'), findsOneWidget);
  });

  testWidgets('Top-right month pill opens Select month dialog', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(PocketSheetApp(repository: _FakeSheetRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as Sujan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(formatMonthYear(DateTime.now())));
    await tester.pumpAndSettle();

    expect(find.text('Select month'), findsOneWidget);
    expect(find.text('This month'), findsOneWidget);

    await tester.tap(find.text('Oct'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Oct 2026'), findsOneWidget);
  });

  testWidgets('Currency selector in Setting supports NPR, USD, and CAD', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(PocketSheetApp(repository: _FakeSheetRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as Sujan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Setting'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -250));
    await tester.pumpAndSettle();

    expect(find.text('NPR'), findsOneWidget);
    expect(find.text('USD'), findsOneWidget);
    expect(find.text('CAD'), findsOneWidget);

    await tester.tap(find.text('USD'));
    await tester.pumpAndSettle();
    expect(find.text(r'$700'), findsOneWidget);

    await tester.tap(find.text('CAD'));
    await tester.pumpAndSettle();
    expect(find.text(r'CA$700'), findsOneWidget);
  });

  testWidgets('All screens fit cleanly on compact 360x640 mobile viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(PocketSheetApp(repository: _FakeSheetRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as Sujan'));
    await tester.pumpAndSettle();

    for (final tab in ['Statistics', 'Budget', 'Setting', 'Home']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text(formatMonthYear(DateTime.now())));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('amount_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  });

  testWidgets('Inline validation and delete confirmation dialog work', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(PocketSheetApp(repository: _FakeSheetRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as Sujan'));
    await tester.pumpAndSettle();

    // Open Add Transaction and tap Save with 0 amount -> inline error
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    expect(find.text('Please enter an amount greater than 0'), findsWidgets);

    // Go back and tap existing transaction to test delete confirmation
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    await tester.tap(find.text('yoo'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Delete transaction?'), findsOneWidget);
    expect(find.text('Cancel'), findsWidgets);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('Statistics tab switches across Bar, Horizontal, Donut, and Trend', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(PocketSheetApp(repository: _FakeSheetRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as Sujan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Statistics'));
    await tester.pumpAndSettle();

    // Switch to Horizontal bar chart
    await tester.tap(find.byIcon(Icons.align_horizontal_left_rounded));
    await tester.pumpAndSettle();

    // Switch to Donut chart
    await tester.tap(find.byIcon(Icons.pie_chart_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Total'), findsOneWidget);

    // Switch to Daily trend chart
    await tester.tap(find.byIcon(Icons.show_chart_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Daily Trend'), findsOneWidget);

    // Switch back to Bar chart
    await tester.tap(find.byIcon(Icons.bar_chart_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Daily Trend'), findsNothing);
  });

  testWidgets('Date and Time open custom wheel picker sheets', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(PocketSheetApp(repository: _FakeSheetRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as Sujan'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Select date'), findsOneWidget);
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.access_time));
    await tester.pumpAndSettle();
    expect(find.text('Select time'), findsOneWidget);
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
  });

  test('OfflineFirstSheetRepository persists locally and queues sync when offline', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = OfflineFirstSheetRepository(GoogleSheetsService());
    const email = 'user@gmail.com';

    final tx = TransactionItem(
      id: 'offline-1',
      dateTime: DateTime(2026, 11, 30, 12, 0),
      type: TransactionType.expend,
      category: 'Food',
      amount: 450,
      note: 'Offline momo',
    );

    await repo.saveTransaction(email, tx);
    await repo.updateMonthlyBudget(email, 12000);
    await repo.updateCurrency(email, AppCurrency.usd);

    final loaded = await repo.loadAccount(email);
    expect(loaded.transactions.length, 1);
    expect(loaded.transactions.first.note, 'Offline momo');
    expect(loaded.monthlyBudget, 12000);
    expect(loaded.currency, AppCurrency.usd);
    expect(await repo.getPendingCount(email), 3);

    // Offline edit & soft-delete survive reload
    await repo.saveTransaction(
      email,
      tx.copyWith(amount: 600, note: 'Updated momo'),
      isEdit: true,
    );
    await repo.deleteTransaction(email, tx.id);
    final afterDelete = await repo.loadAccount(email);
    expect(afterDelete.activeTransactions, isEmpty);
    expect(afterDelete.transactions.first.isDeleted, isTrue);
    expect(afterDelete.auditLog, isNotEmpty);
  });

  test('Two-way merge preserves conflicts when pending local edit differs from Sheets', () {
    final older = DateTime(2026, 12, 1, 9, 0);
    final newer = DateTime(2026, 12, 1, 10, 0);

    final local = UserSheetAccount(
      name: 'Sujan',
      email: 'sujan@gmail.com',
      sheetTitle: 'PocketSheet - Sujan',
      monthlyBudget: 10000,
      categories: [
        ExpenseCategory(
          id: 'cat_expend_food',
          name: 'Food',
          type: TransactionType.expend,
          iconKey: 'food',
          icon: Icons.ramen_dining_rounded,
          iconColor: Colors.orange,
          bgColor: Colors.orange.shade50,
          updatedAt: older,
        ),
      ],
      transactions: [
        TransactionItem(
          id: 'tx-1',
          dateTime: older,
          type: TransactionType.expend,
          categoryId: 'cat_expend_food',
          category: 'Food',
          amount: 500,
          note: 'Local edit',
          updatedAt: newer,
        ),
      ],
    );

    final remote = RemoteSheetSnapshot(
      categories: [
        ExpenseCategory(
          id: 'cat_expend_food',
          name: 'Dining Out',
          type: TransactionType.expend,
          iconKey: 'food',
          icon: Icons.ramen_dining_rounded,
          iconColor: Colors.orange,
          bgColor: Colors.orange.shade50,
          updatedAt: newer,
        ),
        ExpenseCategory(
          id: 'cat_sheets_custom',
          name: 'Pets',
          type: TransactionType.expend,
          iconKey: 'other',
          icon: Icons.pets,
          iconColor: Colors.teal,
          bgColor: Colors.teal.shade50,
          updatedAt: newer,
        ),
      ],
      transactions: [
        TransactionItem(
          id: 'tx-1',
          dateTime: older,
          type: TransactionType.expend,
          categoryId: 'cat_expend_food',
          category: 'Food',
          amount: 400,
          note: 'Sheet edit',
          updatedAt: newer,
        ),
      ],
      budget: 15000,
      currency: AppCurrency.usd,
    );

    final merged = OfflineFirstSheetRepository.mergeAccountData(
      local: local,
      remote: remote,
      pendingTxIds: {'tx-1'},
    );

    // Remote category created in Sheets ('Pets') is imported
    expect(merged.categories.any((c) => c.name == 'Pets'), isTrue);
    // Remote category rename ('Food' -> 'Dining Out') wins and updates tx label
    expect(merged.transactions.first.category, 'Dining Out');
    // Conflict is preserved explicitly instead of silently overwriting
    expect(merged.conflicts.length, 1);
    expect(merged.conflicts.first.localVersion.amount, 500);
    expect(merged.conflicts.first.remoteVersion.amount, 400);
  });

  testWidgets('Home search and Manage Categories UI work cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(PocketSheetApp(repository: _FakeSheetRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as Sujan'));
    await tester.pumpAndSettle();

    // Search filters transactions
    await tester.enterText(find.byType(TextField).first, 'Metro');
    await tester.pumpAndSettle();
    expect(find.text('Metro & auto'), findsOneWidget);
    expect(find.text('yoo'), findsNothing);

    // Navigate to Manage Categories
    await tester.tap(find.text('Setting'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage Categories'));
    await tester.pumpAndSettle();
    expect(find.text('Manage Categories'), findsOneWidget);
  });
}

class _FakeSheetRepository implements SheetRepository {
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
  Future<List<UserSheetAccount>> listAvailableAccounts() async =>
      _store.values.toList(growable: false);

  @override
  Future<UserSheetAccount> loadAccount(String email) async => _store[email]!;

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
    _store[email] = _store[email]!.copyWith(monthlyBudget: budget);
  }

  @override
  Future<void> updateCurrency(String email, AppCurrency currency) async {
    _store[email] = _store[email]!.copyWith(currency: currency);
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
    _store[email] = account.copyWith(categories: updated);
  }

  @override
  Future<void> reorderCategories(
    String email,
    List<ExpenseCategory> reordered,
  ) async {
    final account = _store[email]!;
    final map = {for (final c in reordered) c.id: c};
    _store[email] = account.copyWith(
      categories: account.categories.map((c) => map[c.id] ?? c).toList(),
    );
  }
}
