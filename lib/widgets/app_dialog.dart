import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_buttons.dart';

/// Shared dialog shell enforcing consistent backdrop blur, title, content,
/// and Cancel + Primary/Destructive footer across the entire app.
class AppDialogShell extends StatelessWidget {
  final String title;
  final Widget? trailingHeader;
  final Widget content;
  final Widget footer;

  const AppDialogShell({
    super.key,
    required this.title,
    this.trailingHeader,
    required this.content,
    required this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
      child: Dialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (trailingHeader != null) ...[
                      const SizedBox(width: AppSpacing.sm),
                      trailingHeader!,
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                content,
                const SizedBox(height: AppSpacing.xl),
                footer,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Standardized confirmation dialog for destructive actions.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Delete',
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.25),
    builder: (context) => AppDialogShell(
      title: title,
      content: Text(
        message,
        style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
      ),
      footer: Row(
        children: [
          Expanded(
            child: AppSecondaryButton(
              label: 'Cancel',
              onTap: () => Navigator.pop(context, false),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: AppDestructiveButton(
              label: confirmLabel,
              onTap: () => Navigator.pop(context, true),
            ),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}
