import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/locale_keys.dart';
import '../../core/utils/responsive.dart';
import '../../features/auth/screens/auth_screen.dart';
import '../../features/auth/widgets/telegram_otp_dialog.dart';
import 'app_brand_logo.dart';

class AuthGuardModal extends StatelessWidget {
  final VoidCallback? onAuthSuccess;

  const AuthGuardModal({super.key, this.onAuthSuccess});

  static Future<bool?> show(BuildContext context, {VoidCallback? onAuthSuccess}) {
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: const BoxConstraints(
        maxWidth: Responsive.modalMaxContentWidth,
      ),
      builder: (ctx) => AuthGuardModal(onAuthSuccess: onAuthSuccess),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: Responsive.modalMaxContentWidth,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: EdgeInsets.fromLTRB(24, 16, 24, 32 + viewInsetsBottom),
            decoration: BoxDecoration(
              color: isDark
                  ? colorScheme.surface.withValues(alpha: 0.95)
                  : colorScheme.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(color: colorScheme.outlineVariant, width: 0.9),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 24),
                    decoration: BoxDecoration(
                      color: colorScheme.outline.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // Official Brand Logo
                  const AppBrandLogo(size: 64),
                  const SizedBox(height: 20),

                  // Title
                  Text(
                    LocaleKeys.authGuardTitle.tr(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Description
                  Text(
                    LocaleKeys.authGuardMessage.tr(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Primary "Sign Up / Log In" button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.of(context).pop();
                        final result = await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AuthScreen(onAuthSuccess: onAuthSuccess),
                          ),
                        );
                        if (result == true) {
                          onAuthSuccess?.call();
                        }
                      },
                      icon: const Icon(Icons.login_rounded, size: 20),
                      label: Text(
                        LocaleKeys.authGuardAction.tr(),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Quick Continue with Telegram OTP Button
                  SizedBox(
                    width: double.infinity,
                    child: TelegramSignInButton(
                      onPressed: () {
                        TelegramOtpDialog.launchAndShow(
                          context,
                          onAuthSuccess: () {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: AppColors.primaryGreen,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  content: Text(
                                    LocaleKeys.signInSuccess.tr(),
                                    style: const TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              );
                              Navigator.of(context).pop(true);
                            }
                            onAuthSuccess?.call();
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Secondary "Continue Exploring" button
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      LocaleKeys.authGuardDismiss.tr(),
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
