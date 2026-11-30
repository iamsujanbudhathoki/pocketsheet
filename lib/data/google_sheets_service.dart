import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/sheets/v4.dart' as sheets;
import '../models/transaction_item.dart';

class GoogleUserProfile {
  final String name;
  final String email;

  const GoogleUserProfile({required this.name, required this.email});
}

class RemoteSheetSnapshot {
  final List<TransactionItem> transactions;
  final List<ExpenseCategory> categories;
  final double budget;
  final AppCurrency currency;

  const RemoteSheetSnapshot({
    required this.transactions,
    required this.categories,
    required this.budget,
    required this.currency,
  });
}

/// Handles Google OAuth authentication, separate Drive authorization,
/// and 3-tab Google Sheets template management (`Transactions`, `Categories`, `Settings`).
class GoogleSheetsService {
  static const int templateVersion = 2;
  static const List<String> driveScopes = [
    drive.DriveApi.driveFileScope,
    sheets.SheetsApi.spreadsheetsScope,
  ];

  bool _initialized = false;
  GoogleSignInAccount? _currentUser;
  bool _hasDriveAccess = false;

  bool get hasDriveAccess => _hasDriveAccess;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize();
    _initialized = true;
  }

  /// Step 1: Authenticate Google identity.
  Future<GoogleUserProfile> signIn() async {
    await _ensureInitialized();
    final account = await GoogleSignIn.instance.authenticate();
    _currentUser = account;
    _hasDriveAccess = await checkDriveAccess();
    return GoogleUserProfile(
      name: (account.displayName ?? '').trim().isEmpty
          ? account.email.split('@').first
          : account.displayName!.trim(),
      email: account.email,
    );
  }

  /// Attempts silent authentication on app startup without prompting UI.
  Future<bool> trySilentSignIn() async {
    try {
      await _ensureInitialized();
      final account = await GoogleSignIn.instance
          .attemptLightweightAuthentication();
      if (account == null) return false;
      _currentUser = account;
      _hasDriveAccess = await checkDriveAccess();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Step 2: Check or request Google Drive & Sheets permissions separately.
  Future<bool> checkDriveAccess() async {
    final user = _currentUser;
    if (user == null) return false;
    final auth = await user.authorizationClient.authorizationForScopes(
      driveScopes,
    );
    _hasDriveAccess = auth != null;
    return _hasDriveAccess;
  }

  Future<bool> authorizeDriveAccess() async {
    final user = _currentUser;
    if (user == null) return false;
    final auth = await user.authorizationClient.authorizeScopes(driveScopes);
    _hasDriveAccess = auth.accessToken.isNotEmpty;
    return _hasDriveAccess;
  }

  Future<void> signOut() async {
    await _ensureInitialized();
    await GoogleSignIn.instance.signOut();
    _currentUser = null;
    _hasDriveAccess = false;
  }

  Future<dynamic> _getAuthorizedClient() async {
    final user = _currentUser;
    if (user == null) throw StateError('Not signed in to Google');
    final existing = await user.authorizationClient.authorizationForScopes(
      driveScopes,
    );
    final auth =
        existing ?? await user.authorizationClient.authorizeScopes(driveScopes);
    _hasDriveAccess = true;
    return auth.authClient(scopes: driveScopes);
  }

  Future<String> _ensurePocketSheetFolder(drive.DriveApi driveApi) async {
    const folderName = 'PocketSheet';
    final existing = await driveApi.files.list(
      q: "mimeType='application/vnd.google-apps.folder' and trashed=false and name='$folderName'",
      spaces: 'drive',
      $fields: 'files(id, name)',
    );
    if (existing.files != null && existing.files!.isNotEmpty) {
      return existing.files!.first.id!;
    }
    final created = await driveApi.files.create(
      drive.File()
        ..name = folderName
        ..mimeType = 'application/vnd.google-apps.folder',
    );
    return created.id!;
  }

  /// Finds or creates the `PocketSheet` folder and the standardized 3-tab
  /// PocketSheet template inside the user's Google Drive.
  Future<String> ensureUserSpreadsheet(String userName) async {
    final client = await _getAuthorizedClient();
    try {
      final driveApi = drive.DriveApi(client);
      final folderId = await _ensurePocketSheetFolder(driveApi);
      final sheetTitle = 'PocketSheet - $userName';
      final files = await driveApi.files.list(
        q: "mimeType='application/vnd.google-apps.spreadsheet' and trashed=false and name='$sheetTitle'",
        spaces: 'drive',
        $fields: 'files(id, name, parents)',
      );
      if (files.files != null && files.files!.isNotEmpty) {
        return files.files!.first.id!;
      }

      final sheetsApi = sheets.SheetsApi(client);
      final created = await sheetsApi.spreadsheets.create(
        sheets.Spreadsheet(
          properties: sheets.SpreadsheetProperties(title: sheetTitle),
          sheets: [
            sheets.Sheet(
              properties: sheets.SheetProperties(title: 'Transactions'),
            ),
            sheets.Sheet(
              properties: sheets.SheetProperties(title: 'Categories'),
            ),
            sheets.Sheet(
              properties: sheets.SheetProperties(title: 'Settings'),
            ),
          ],
        ),
      );
      final id = created.spreadsheetId!;

      // Move newly created spreadsheet into the dedicated PocketSheet folder.
      await driveApi.files.update(
        drive.File(),
        id,
        addParents: folderId,
      );

      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange(
          values: [
            [
              'ID',
              'Date',
              'Time',
              'Type',
              'Category',
              'Amount',
              'Note',
              'Borrower',
              'CategoryID',
              'UpdatedAt',
              'IsDeleted',
            ],
          ],
        ),
        id,
        'Transactions!A1:K1',
        valueInputOption: 'RAW',
      );

      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange(
          values: [
            [
              'category_id',
              'category_name',
              'category_type',
              'description',
              'icon',
              'color',
              'is_active',
              'display_order',
              'created_at',
              'updated_at',
            ],
            ...defaultAllCategories().map((c) => c.toSheetRow()),
          ],
        ),
        id,
        'Categories!A1:J',
        valueInputOption: 'USER_ENTERED',
      );

      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange(
          values: [
            ['MonthlyBudget', 'Currency', 'TemplateVersion', 'LastSyncedAt'],
            [
              10000,
              AppCurrency.npr.code,
              templateVersion,
              DateTime.now().toIso8601String(),
            ],
          ],
        ),
        id,
        'Settings!A1:D2',
        valueInputOption: 'USER_ENTERED',
      );
      return id;
    } finally {
      client.close();
    }
  }

  /// Reads and validates remote Transactions, Categories, and Settings.
  Future<RemoteSheetSnapshot> fetchAccountData(String spreadsheetId) async {
    final client = await _getAuthorizedClient();
    try {
      final sheetsApi = sheets.SheetsApi(client);

      final txRes = await sheetsApi.spreadsheets.values.get(
        spreadsheetId,
        'Transactions!A2:K',
      );
      final transactions = <TransactionItem>[];
      for (final row in txRes.values ?? const <List<Object?>>[]) {
        if (row.isEmpty) continue;
        try {
          transactions.add(TransactionItem.fromSheetRow(row));
        } catch (_) {
          // Skip malformed rows safely without corrupting local data.
        }
      }

      final catRes = await sheetsApi.spreadsheets.values.get(
        spreadsheetId,
        'Categories!A2:J',
      );
      final categories = <ExpenseCategory>[];
      for (final row in catRes.values ?? const <List<Object?>>[]) {
        if (row.isEmpty) continue;
        try {
          categories.add(ExpenseCategory.fromSheetRow(row));
        } catch (_) {
          // Skip malformed category rows safely.
        }
      }

      double budget = 10000;
      AppCurrency currency = AppCurrency.npr;
      final settingsRes = await sheetsApi.spreadsheets.values.get(
        spreadsheetId,
        'Settings!A2:D2',
      );
      final sRows = settingsRes.values ?? const [];
      if (sRows.isNotEmpty && sRows.first.isNotEmpty) {
        budget = double.tryParse(sRows.first[0].toString()) ?? 10000;
        if (sRows.first.length > 1) {
          final code = sRows.first[1].toString();
          currency = AppCurrency.values.firstWhere(
            (c) => c.code == code,
            orElse: () => AppCurrency.npr,
          );
        }
      }

      return RemoteSheetSnapshot(
        transactions: transactions,
        categories: categories.isEmpty ? defaultAllCategories() : categories,
        budget: budget,
        currency: currency,
      );
    } finally {
      client.close();
    }
  }

  /// Pushes the merged local state to Transactions, Categories, and Settings.
  Future<void> pushAccountData(
    String spreadsheetId,
    UserSheetAccount account,
  ) async {
    final client = await _getAuthorizedClient();
    try {
      final sheetsApi = sheets.SheetsApi(client);

      await sheetsApi.spreadsheets.values.clear(
        sheets.ClearValuesRequest(),
        spreadsheetId,
        'Transactions!A2:K',
      );
      if (account.transactions.isNotEmpty) {
        await sheetsApi.spreadsheets.values.update(
          sheets.ValueRange(
            values: account.transactions.map((t) => t.toSheetRow()).toList(),
          ),
          spreadsheetId,
          'Transactions!A2:K',
          valueInputOption: 'USER_ENTERED',
        );
      }

      await sheetsApi.spreadsheets.values.clear(
        sheets.ClearValuesRequest(),
        spreadsheetId,
        'Categories!A2:J',
      );
      if (account.categories.isNotEmpty) {
        await sheetsApi.spreadsheets.values.update(
          sheets.ValueRange(
            values: account.categories.map((c) => c.toSheetRow()).toList(),
          ),
          spreadsheetId,
          'Categories!A2:J',
          valueInputOption: 'USER_ENTERED',
        );
      }

      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange(
          values: [
            [
              account.monthlyBudget,
              account.currency.code,
              templateVersion,
              DateTime.now().toIso8601String(),
            ],
          ],
        ),
        spreadsheetId,
        'Settings!A2:D2',
        valueInputOption: 'USER_ENTERED',
      );
    } finally {
      client.close();
    }
  }
}
