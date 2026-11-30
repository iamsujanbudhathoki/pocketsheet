import 'package:flutter/material.dart';

enum TransactionType { expend, income, loan }

enum AppCurrency {
  npr(code: 'NPR', symbol: 'Rs '),
  usd(code: 'USD', symbol: r'$'),
  cad(code: 'CAD', symbol: r'CA$');

  final String code;
  final String symbol;

  const AppCurrency({required this.code, required this.symbol});

  String format(double amount, {bool showSign = false, bool isIncome = false}) {
    final absVal = amount.abs().toStringAsFixed(0);
    if (showSign) {
      final sign = isIncome ? '+' : '-';
      return '$sign$symbol$absVal';
    }
    return amount < 0 ? '-$symbol$absVal' : '$symbol$absVal';
  }
}

/// Supported icon keys for serializing categories to/from Google Sheets.
const Map<String, IconData> kCategoryIcons = {
  'food': Icons.ramen_dining_rounded,
  'social': Icons.volunteer_activism_rounded,
  'traffic': Icons.directions_bus_rounded,
  'shopping': Icons.shopping_cart_rounded,
  'grocery': Icons.storefront_rounded,
  'education': Icons.menu_book_rounded,
  'bills': Icons.receipt_long_rounded,
  'rentals': Icons.home_work_rounded,
  'medical': Icons.medical_services_rounded,
  'investment': Icons.trending_up_rounded,
  'gift': Icons.card_giftcard_rounded,
  'salary': Icons.payments_rounded,
  'freelance': Icons.handshake_rounded,
  'savings': Icons.savings_rounded,
  'loan': Icons.trending_down_rounded,
  'borrow': Icons.trending_up_rounded,
  'other': Icons.more_horiz_rounded,
};

class ExpenseCategory {
  final String id;
  final String name;
  final TransactionType type;
  final String description;
  final String iconKey;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final bool isActive;
  final int displayOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  ExpenseCategory({
    String? id,
    required this.name,
    this.type = TransactionType.expend,
    this.description = '',
    this.iconKey = 'other',
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    this.isActive = true,
    this.displayOrder = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? 'cat_${type.name}_${name.toLowerCase()}',
       createdAt = createdAt ?? DateTime(2026, 1, 1),
       updatedAt = updatedAt ?? DateTime(2026, 1, 1);

  ExpenseCategory copyWith({
    String? name,
    TransactionType? type,
    String? description,
    String? iconKey,
    IconData? icon,
    Color? iconColor,
    Color? bgColor,
    bool? isActive,
    int? displayOrder,
    DateTime? updatedAt,
  }) {
    return ExpenseCategory(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      description: description ?? this.description,
      iconKey: iconKey ?? this.iconKey,
      icon: icon ?? this.icon,
      iconColor: iconColor ?? this.iconColor,
      bgColor: bgColor ?? this.bgColor,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  /// `[category_id, category_name, category_type, description, icon, color, is_active, display_order, created_at, updated_at]`
  List<Object> toSheetRow() {
    final hex = iconColor.toARGB32().toRadixString(16).padLeft(8, '0');
    return [
      id,
      name,
      type.name,
      description,
      iconKey,
      '#$hex',
      isActive ? 'TRUE' : 'FALSE',
      displayOrder,
      createdAt.toIso8601String(),
      updatedAt.toIso8601String(),
    ];
  }

  factory ExpenseCategory.fromSheetRow(List<Object?> row) {
    String cell(int i) => i < row.length ? (row[i]?.toString().trim() ?? '') : '';
    final id = cell(0);
    final name = cell(1);
    if (id.isEmpty || name.isEmpty) {
      throw const FormatException('Category row missing id or name');
    }
    final typeName = cell(2).toLowerCase();
    final type = TransactionType.values.firstWhere(
      (t) => t.name == typeName || (typeName == 'expense' && t == TransactionType.expend),
      orElse: () => TransactionType.expend,
    );
    final iconKey = cell(4).isEmpty ? 'other' : cell(4);
    final icon = kCategoryIcons[iconKey] ?? Icons.more_horiz_rounded;
    final colorRaw = cell(5).replaceFirst('#', '');
    final parsedInt = int.tryParse(colorRaw, radix: 16);
    final color = parsedInt != null
        ? Color(colorRaw.length == 6 ? (0xFF000000 | parsedInt) : parsedInt)
        : const Color(0xFF6B7280);
    final isActiveRaw = cell(6).toUpperCase();
    final isActive = isActiveRaw != 'FALSE' && isActiveRaw != '0';
    final displayOrder = int.tryParse(cell(7)) ?? 0;
    final created = DateTime.tryParse(cell(8)) ?? DateTime(2026, 1, 1);
    final updated = DateTime.tryParse(cell(9)) ?? created;

    return ExpenseCategory(
      id: id,
      name: name,
      type: type,
      description: cell(3),
      iconKey: iconKey,
      icon: icon,
      iconColor: color,
      bgColor: color.withValues(alpha: 0.14),
      isActive: isActive,
      displayOrder: displayOrder,
      createdAt: created,
      updatedAt: updated,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'description': description,
    'iconKey': iconKey,
    'color': iconColor.toARGB32(),
    'isActive': isActive,
    'displayOrder': displayOrder,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory ExpenseCategory.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? 'expend';
    final type = TransactionType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => TransactionType.expend,
    );
    final iconKey = json['iconKey'] as String? ?? 'other';
    final color = Color((json['color'] as int?) ?? 0xFF6B7280);
    return ExpenseCategory(
      id: json['id'] as String?,
      name: json['name'] as String? ?? 'Other',
      type: type,
      description: json['description'] as String? ?? '',
      iconKey: iconKey,
      icon: kCategoryIcons[iconKey] ?? Icons.more_horiz_rounded,
      iconColor: color,
      bgColor: color.withValues(alpha: 0.14),
      isActive: json['isActive'] as bool? ?? true,
      displayOrder: json['displayOrder'] as int? ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
    );
  }
}

final List<ExpenseCategory> expendCategories = [
  ExpenseCategory(
    id: 'cat_expend_food',
    name: 'Food',
    type: TransactionType.expend,
    iconKey: 'food',
    icon: Icons.ramen_dining_rounded,
    iconColor: const Color(0xFFE66A1F),
    bgColor: const Color(0xFFFFEFE5),
    displayOrder: 0,
  ),
  ExpenseCategory(
    id: 'cat_expend_social',
    name: 'Social',
    type: TransactionType.expend,
    iconKey: 'social',
    icon: Icons.volunteer_activism_rounded,
    iconColor: const Color(0xFFF59E0B),
    bgColor: const Color(0xFFFFF5E0),
    displayOrder: 1,
  ),
  ExpenseCategory(
    id: 'cat_expend_traffic',
    name: 'Traffic',
    type: TransactionType.expend,
    iconKey: 'traffic',
    icon: Icons.directions_bus_rounded,
    iconColor: const Color(0xFF10B981),
    bgColor: const Color(0xFFE6F9F2),
    displayOrder: 2,
  ),
  ExpenseCategory(
    id: 'cat_expend_shopping',
    name: 'Shopping',
    type: TransactionType.expend,
    iconKey: 'shopping',
    icon: Icons.shopping_cart_rounded,
    iconColor: const Color(0xFFEF476F),
    bgColor: const Color(0xFFFFE8EE),
    displayOrder: 3,
  ),
  ExpenseCategory(
    id: 'cat_expend_grocery',
    name: 'Grocery',
    type: TransactionType.expend,
    iconKey: 'grocery',
    icon: Icons.storefront_rounded,
    iconColor: const Color(0xFF06B6D4),
    bgColor: const Color(0xFFE5F9FC),
    displayOrder: 4,
  ),
  ExpenseCategory(
    id: 'cat_expend_education',
    name: 'Education',
    type: TransactionType.expend,
    iconKey: 'education',
    icon: Icons.menu_book_rounded,
    iconColor: const Color(0xFF3B82F6),
    bgColor: const Color(0xFFE8F1FF),
    displayOrder: 5,
  ),
  ExpenseCategory(
    id: 'cat_expend_bills',
    name: 'Bills',
    type: TransactionType.expend,
    iconKey: 'bills',
    icon: Icons.receipt_long_rounded,
    iconColor: const Color(0xFF65A30D),
    bgColor: const Color(0xFFF0F9E4),
    displayOrder: 6,
  ),
  ExpenseCategory(
    id: 'cat_expend_rentals',
    name: 'Rentals',
    type: TransactionType.expend,
    iconKey: 'rentals',
    icon: Icons.home_work_rounded,
    iconColor: const Color(0xFF6366F1),
    bgColor: const Color(0xFFEDEDFF),
    displayOrder: 7,
  ),
  ExpenseCategory(
    id: 'cat_expend_medical',
    name: 'Medical',
    type: TransactionType.expend,
    iconKey: 'medical',
    icon: Icons.medical_services_rounded,
    iconColor: const Color(0xFFEF4444),
    bgColor: const Color(0xFFFFEAEA),
    displayOrder: 8,
  ),
  ExpenseCategory(
    id: 'cat_expend_investment',
    name: 'Investment',
    type: TransactionType.expend,
    iconKey: 'investment',
    icon: Icons.trending_up_rounded,
    iconColor: const Color(0xFF7C3AED),
    bgColor: const Color(0xFFF1EBFF),
    displayOrder: 9,
  ),
  ExpenseCategory(
    id: 'cat_expend_gift',
    name: 'Gift',
    type: TransactionType.expend,
    iconKey: 'gift',
    icon: Icons.card_giftcard_rounded,
    iconColor: const Color(0xFFEC4899),
    bgColor: const Color(0xFFFFE9F4),
    displayOrder: 10,
  ),
  ExpenseCategory(
    id: 'cat_expend_other',
    name: 'Other',
    type: TransactionType.expend,
    iconKey: 'other',
    icon: Icons.more_horiz_rounded,
    iconColor: const Color(0xFF6B7280),
    bgColor: const Color(0xFFF3F4F6),
    displayOrder: 11,
  ),
];

final List<ExpenseCategory> incomeCategories = [
  ExpenseCategory(
    id: 'cat_income_salary',
    name: 'Salary',
    type: TransactionType.income,
    iconKey: 'salary',
    icon: Icons.payments_rounded,
    iconColor: const Color(0xFF10B981),
    bgColor: const Color(0xFFE6F9F2),
    displayOrder: 0,
  ),
  ExpenseCategory(
    id: 'cat_income_bonus',
    name: 'Bonus',
    type: TransactionType.income,
    iconKey: 'social',
    icon: Icons.volunteer_activism_rounded,
    iconColor: const Color(0xFF7C3AED),
    bgColor: const Color(0xFFF1EBFF),
    displayOrder: 1,
  ),
  ExpenseCategory(
    id: 'cat_income_freelance',
    name: 'Freelance',
    type: TransactionType.income,
    iconKey: 'freelance',
    icon: Icons.handshake_rounded,
    iconColor: const Color(0xFF3B82F6),
    bgColor: const Color(0xFFE8F1FF),
    displayOrder: 2,
  ),
  ExpenseCategory(
    id: 'cat_income_investment',
    name: 'Investment',
    type: TransactionType.income,
    iconKey: 'savings',
    icon: Icons.savings_rounded,
    iconColor: const Color(0xFF65A30D),
    bgColor: const Color(0xFFF0F9E4),
    displayOrder: 3,
  ),
  ExpenseCategory(
    id: 'cat_income_gift',
    name: 'Gift',
    type: TransactionType.income,
    iconKey: 'gift',
    icon: Icons.card_giftcard_rounded,
    iconColor: const Color(0xFFEC4899),
    bgColor: const Color(0xFFFFE9F4),
    displayOrder: 4,
  ),
  ExpenseCategory(
    id: 'cat_income_other',
    name: 'Other',
    type: TransactionType.income,
    iconKey: 'other',
    icon: Icons.more_horiz_rounded,
    iconColor: const Color(0xFF6B7280),
    bgColor: const Color(0xFFF3F4F6),
    displayOrder: 5,
  ),
];

final List<ExpenseCategory> loanCategories = [
  ExpenseCategory(
    id: 'cat_loan_loan',
    name: 'Loan',
    type: TransactionType.loan,
    iconKey: 'loan',
    icon: Icons.trending_down_rounded,
    iconColor: const Color(0xFFEF476F),
    bgColor: const Color(0xFFFFE8EE),
    displayOrder: 0,
  ),
  ExpenseCategory(
    id: 'cat_loan_borrow',
    name: 'Borrow',
    type: TransactionType.loan,
    iconKey: 'borrow',
    icon: Icons.trending_up_rounded,
    iconColor: const Color(0xFF10B981),
    bgColor: const Color(0xFFE6F9F2),
    displayOrder: 1,
  ),
];

List<ExpenseCategory> defaultAllCategories() => [
  ...expendCategories,
  ...incomeCategories,
  ...loanCategories,
];

List<ExpenseCategory> categoriesForType(
  TransactionType type, {
  List<ExpenseCategory>? customCategories,
}) {
  final source = customCategories ?? defaultAllCategories();
  final list = source
      .where((c) => c.type == type && c.isActive)
      .toList()
    ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
  return list;
}

ExpenseCategory categoryByName(
  String name, {
  List<ExpenseCategory>? customCategories,
  String? categoryId,
}) {
  final all = customCategories ?? defaultAllCategories();
  if (categoryId != null && categoryId.isNotEmpty) {
    final byId = all.where((c) => c.id == categoryId);
    if (byId.isNotEmpty) return byId.first;
  }
  return all.firstWhere(
    (c) => c.name == name,
    orElse: () => expendCategories.last,
  );
}

class TransactionItem {
  final String id;
  final DateTime dateTime;
  final TransactionType type;
  final String categoryId;
  final String category;
  final double amount;
  final String note;
  final String borrower;
  final DateTime updatedAt;
  final bool isDeleted;

  TransactionItem({
    required this.id,
    required this.dateTime,
    required this.type,
    this.categoryId = '',
    required this.category,
    required this.amount,
    required this.note,
    this.borrower = '',
    DateTime? updatedAt,
    this.isDeleted = false,
  }) : updatedAt = updatedAt ?? dateTime;

  TransactionItem copyWith({
    DateTime? dateTime,
    TransactionType? type,
    String? categoryId,
    String? category,
    double? amount,
    String? note,
    String? borrower,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return TransactionItem(
      id: id,
      dateTime: dateTime ?? this.dateTime,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      borrower: borrower ?? this.borrower,
      updatedAt: updatedAt ?? DateTime.now(),
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  /// `[ID, Date, Time, Type, Category, Amount, Note, Borrower, CategoryID, UpdatedAt, IsDeleted]`
  List<Object> toSheetRow() {
    final d = dateTime;
    final date =
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final time =
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return [
      id,
      date,
      time,
      type.name,
      category,
      amount,
      note,
      borrower,
      categoryId,
      updatedAt.toIso8601String(),
      isDeleted ? 'TRUE' : 'FALSE',
    ];
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'dateTime': dateTime.toIso8601String(),
    'type': type.name,
    'categoryId': categoryId,
    'category': category,
    'amount': amount,
    'note': note,
    'borrower': borrower,
    'updatedAt': updatedAt.toIso8601String(),
    'isDeleted': isDeleted,
  };

  factory TransactionItem.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? 'expend';
    final type = TransactionType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => TransactionType.expend,
    );
    final dt =
        DateTime.tryParse(json['dateTime'] as String? ?? '') ?? DateTime.now();
    return TransactionItem(
      id: json['id'] as String? ?? '',
      dateTime: dt,
      type: type,
      categoryId: json['categoryId'] as String? ?? '',
      category: json['category'] as String? ?? 'Other',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      note: json['note'] as String? ?? '',
      borrower: json['borrower'] as String? ?? '',
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? dt,
      isDeleted: json['isDeleted'] as bool? ?? false,
    );
  }

  factory TransactionItem.fromSheetRow(List<Object?> row) {
    String cell(int i) => i < row.length ? (row[i]?.toString() ?? '') : '';
    final datePart = cell(1);
    final timePart = cell(2);
    final parsed =
        DateTime.tryParse('${datePart}T$timePart:00') ??
        DateTime.tryParse(datePart) ??
        DateTime.now();
    final typeName = cell(3);
    final type = TransactionType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => TransactionType.expend,
    );
    final updated = DateTime.tryParse(cell(9)) ?? parsed;
    final deletedRaw = cell(10).trim().toUpperCase();
    return TransactionItem(
      id: cell(0).isEmpty
          ? DateTime.now().microsecondsSinceEpoch.toString()
          : cell(0),
      dateTime: parsed,
      type: type,
      categoryId: cell(8),
      category: cell(4).isEmpty ? 'Other' : cell(4),
      amount: double.tryParse(cell(5)) ?? 0,
      note: cell(6),
      borrower: cell(7),
      updatedAt: updated,
      isDeleted: deletedRaw == 'TRUE' || deletedRaw == '1',
    );
  }
}

/// Persistent outbox operation for reliable offline-to-online sync.
class SyncOutboxOp {
  final String opId;
  final String entityType; // 'transaction', 'category', 'settings'
  final String entityId;
  final String action; // 'upsert', 'delete'
  final DateTime timestamp;
  final int retryCount;

  const SyncOutboxOp({
    required this.opId,
    required this.entityType,
    required this.entityId,
    required this.action,
    required this.timestamp,
    this.retryCount = 0,
  });

  SyncOutboxOp incrementRetry() => SyncOutboxOp(
    opId: opId,
    entityType: entityType,
    entityId: entityId,
    action: action,
    timestamp: timestamp,
    retryCount: retryCount + 1,
  );

  Map<String, dynamic> toJson() => {
    'opId': opId,
    'entityType': entityType,
    'entityId': entityId,
    'action': action,
    'timestamp': timestamp.toIso8601String(),
    'retryCount': retryCount,
  };

  factory SyncOutboxOp.fromJson(Map<String, dynamic> json) => SyncOutboxOp(
    opId: json['opId'] as String? ?? '',
    entityType: json['entityType'] as String? ?? 'transaction',
    entityId: json['entityId'] as String? ?? '',
    action: json['action'] as String? ?? 'upsert',
    timestamp:
        DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime.now(),
    retryCount: json['retryCount'] as int? ?? 0,
  );
}

/// Preserved conflict when both local offline edits and Google Sheets differ.
class SyncConflict {
  final String transactionId;
  final TransactionItem localVersion;
  final TransactionItem remoteVersion;
  final DateTime detectedAt;

  const SyncConflict({
    required this.transactionId,
    required this.localVersion,
    required this.remoteVersion,
    required this.detectedAt,
  });

  Map<String, dynamic> toJson() => {
    'transactionId': transactionId,
    'localVersion': localVersion.toJson(),
    'remoteVersion': remoteVersion.toJson(),
    'detectedAt': detectedAt.toIso8601String(),
  };

  factory SyncConflict.fromJson(Map<String, dynamic> json) => SyncConflict(
    transactionId: json['transactionId'] as String? ?? '',
    localVersion: TransactionItem.fromJson(
      json['localVersion'] as Map<String, dynamic>,
    ),
    remoteVersion: TransactionItem.fromJson(
      json['remoteVersion'] as Map<String, dynamic>,
    ),
    detectedAt:
        DateTime.tryParse(json['detectedAt'] as String? ?? '') ?? DateTime.now(),
  );
}

/// Audit trail entry for synchronization operations.
class SyncAuditEntry {
  final DateTime timestamp;
  final String action;
  final String details;

  const SyncAuditEntry({
    required this.timestamp,
    required this.action,
    required this.details,
  });

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'action': action,
    'details': details,
  };

  factory SyncAuditEntry.fromJson(Map<String, dynamic> json) => SyncAuditEntry(
    timestamp:
        DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime.now(),
    action: json['action'] as String? ?? '',
    details: json['details'] as String? ?? '',
  );
}

class UserSheetAccount {
  final String name;
  final String email;
  final String sheetTitle;
  final double monthlyBudget;
  final AppCurrency currency;
  final List<TransactionItem> transactions;
  final List<ExpenseCategory> categories;
  final List<SyncConflict> conflicts;
  final List<SyncAuditEntry> auditLog;

  UserSheetAccount({
    required this.name,
    required this.email,
    required this.sheetTitle,
    required this.monthlyBudget,
    this.currency = AppCurrency.npr,
    required this.transactions,
    List<ExpenseCategory>? categories,
    this.conflicts = const [],
    this.auditLog = const [],
  }) : categories = categories ?? defaultAllCategories();

  List<TransactionItem> get activeTransactions =>
      transactions.where((t) => !t.isDeleted).toList();

  UserSheetAccount copyWith({
    double? monthlyBudget,
    AppCurrency? currency,
    List<TransactionItem>? transactions,
    List<ExpenseCategory>? categories,
    List<SyncConflict>? conflicts,
    List<SyncAuditEntry>? auditLog,
  }) {
    return UserSheetAccount(
      name: name,
      email: email,
      sheetTitle: sheetTitle,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      currency: currency ?? this.currency,
      transactions: transactions ?? this.transactions,
      categories: categories ?? this.categories,
      conflicts: conflicts ?? this.conflicts,
      auditLog: auditLog ?? this.auditLog,
    );
  }
}
