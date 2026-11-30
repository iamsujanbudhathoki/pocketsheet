import 'package:flutter/material.dart';
import 'data/google_sheets_service.dart';
import 'data/offline_first_sheet_repository.dart';
import 'data/sheet_repository.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'state/pocket_sheet_controller.dart';
import 'theme/app_theme.dart';
import 'widgets/responsive_frame.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    PocketSheetApp(
      repository: OfflineFirstSheetRepository(GoogleSheetsService()),
    ),
  );
}

class PocketSheetApp extends StatefulWidget {
  final SheetRepository repository;

  const PocketSheetApp({super.key, required this.repository});

  @override
  State<PocketSheetApp> createState() => _PocketSheetAppState();
}

class _PocketSheetAppState extends State<PocketSheetApp> {
  late final PocketSheetController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PocketSheetController(widget.repository)..init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PocketSheet',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_controller.isLoading && _controller.availableAccounts.isEmpty) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final active = _controller.activeAccount;
          if (active == null) {
            return ResponsiveAppFrame(
              child: LoginScreen(
                accounts: _controller.availableAccounts,
                onSignIn: _controller.signIn,
                onGoogleSignIn: _controller.signInWithGoogle,
                isLoading: _controller.isLoading,
                errorMessage: _controller.authError,
              ),
            );
          }

          return ResponsiveAppFrame(
            child: MainShell(controller: _controller, account: active),
          );
        },
      ),
    );
  }
}
