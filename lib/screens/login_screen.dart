import 'package:flutter/material.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_card.dart';

class LoginScreen extends StatelessWidget {
  final List<UserSheetAccount> accounts;
  final ValueChanged<String> onSignIn;
  final VoidCallback? onGoogleSignIn;
  final bool isLoading;
  final String? errorMessage;

  const LoginScreen({
    super.key,
    required this.accounts,
    required this.onSignIn,
    this.onGoogleSignIn,
    this.isLoading = false,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: AppGradients.hero,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryPink.withValues(alpha: 0.28),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.table_chart_rounded,
                    size: 44,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const Text(
                  'PocketSheet',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Track expenses offline or online.\nEach Google login syncs to its own Google Drive sheet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted, height: 1.4),
                ),
                const SizedBox(height: AppSpacing.xl),
                if (onGoogleSignIn != null) ...[
                  AppPrimaryButton(
                    label: 'Continue with Google',
                    icon: Icons.login_rounded,
                    isLoading: isLoading,
                    onTap: isLoading ? null : onGoogleSignIn,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Requests Google Drive (app files) & Sheets access',
                    style: AppTypography.caption,
                    textAlign: TextAlign.center,
                  ),
                ],
                if (errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.dangerSoft,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Text(
                      errorMessage!,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
                if (accounts.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xl),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Or try Offline Demo',
                      style: AppTypography.fieldLabel,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ...accounts.map(
                  (account) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      onTap: () => onSignIn(account.email),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.softPink,
                            foregroundColor: AppColors.primaryPink,
                            child: Text(
                              account.name[0],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Continue as ${account.name}',
                                  style: AppTypography.sectionTitle,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${account.email} • ${account.sheetTitle}',
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption,
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                            color: AppColors.primaryPink,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
