import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/language_manager.dart';
import '../../core/localization/locale_keys.dart';
import '../../core/services/local_storage_service.dart';
import '../../core/services/supabase_service.dart';
import '../../core/utils/responsive.dart';
import '../../shared/widgets/animated_ambient_background.dart';
import '../../shared/widgets/app_brand_logo.dart';
import '../../shared/widgets/theme_switcher.dart';
import '../auth/screens/auth_screen.dart';
import '../auth/widgets/telegram_otp_dialog.dart';
import 'models/user_profile_model.dart';

class ProfileScreen extends StatefulWidget {
  final LocalStorageService? localStorage;
  final VoidCallback? onOpenDrawer;
  final bool isEmbedded;
  final VoidCallback? onProfileUpdated;
  final VoidCallback? onSignOut;
  final VoidCallback? onAccountDeleted;

  const ProfileScreen({
    super.key,
    this.localStorage,
    this.onOpenDrawer,
    this.isEmbedded = false,
    this.onProfileUpdated,
    this.onSignOut,
    this.onAccountDeleted,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _customIdController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  LocalStorageService? _storage;
  UserProfileModel? _profile;
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isSaving = false;
  bool _isDeleting = false;
  String? _errorMessage;
  String? _customIdError;
  String? _phoneError;
  String? _emailError;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _customIdController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _syncControllersFromProfile(UserProfileModel? profile) {
    final userId = SupabaseService.currentUserId ?? '';
    _nameController.text = profile?.fullName ?? '';
    _customIdController.text =
        profile?.customId ?? UserProfileModel.generateDefaultCustomId(userId);
    _phoneController.text = profile?.phoneNumber ?? '';
    _emailController.text = profile?.displayEmail ?? '';
  }

  Future<void> _loadProfile() async {
    if (!SupabaseService.isAuthenticated) {
      if (mounted) {
        setState(() {
          _profile = null;
          _isLoading = false;
        });
      }
      return;
    }

    try {
      final storage = widget.localStorage ?? await LocalStorageService.create();
      _storage = storage;
      final fetched = await SupabaseService.fetchUserProfile(localStorage: storage);
      if (!mounted) return;

      setState(() {
        _profile = fetched;
        if (!_isEditing) {
          _syncControllersFromProfile(fetched);
        }
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  void _enterEditMode() {
    _syncControllersFromProfile(_profile);
    setState(() {
      _isEditing = true;
      _errorMessage = null;
      _customIdError = null;
      _phoneError = null;
      _emailError = null;
    });
  }

  void _cancelEditMode() {
    _syncControllersFromProfile(_profile);
    setState(() {
      _isEditing = false;
      _errorMessage = null;
      _customIdError = null;
      _phoneError = null;
      _emailError = null;
    });
  }

  Future<void> _copyCustomId(String value) async {
    if (value.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: colorScheme.surface,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            Icon(Icons.copy_rounded, size: 17, color: colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                LocaleKeys.profileCopiedId.tr(),
                style: TextStyle(color: colorScheme.onSurface, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveProfile() async {
    setState(() {
      _errorMessage = null;
      _customIdError = null;
      _phoneError = null;
      _emailError = null;
    });

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final result = await SupabaseService.updateUserProfileDetailed(
        fullName: _nameController.text,
        customId: _customIdController.text,
        phoneNumber: _phoneController.text,
        email: _emailController.text,
        localStorage: _storage,
      );

      if (!mounted) return;
      setState(() {
        _profile = result.profile;
        _syncControllersFromProfile(result.profile);
        _isEditing = false;
        _isSaving = false;
      });

      widget.onProfileUpdated?.call();

      final message = result.emailChangeRequested
          ? LocaleKeys.profileSavedEmailNotice.tr()
          : LocaleKeys.profileSavedSuccess.tr();

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primaryGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            message,
            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
        ),
      );
    } on ProfileValidationException catch (e) {
      if (!mounted) return;
      final localizedError = e.localeKey.tr();
      setState(() {
        _isSaving = false;
        if (e.field == 'custom_id') {
          _customIdError = localizedError;
        } else if (e.field == 'phone_number') {
          _phoneError = localizedError;
        } else if (e.field == 'email') {
          _emailError = localizedError;
        } else {
          _errorMessage = localizedError;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _linkTelegram() async {
    await TelegramOtpDialog.launchAndShow(
      context,
      customTitle: LocaleKeys.profileLinkTelegramBtn.tr(),
      onVerifyCode: (code) async {
        await SupabaseService.linkTelegramAccountWithOtp(code: code);
      },
      onAuthSuccess: () async {
        await _loadProfile();
        widget.onProfileUpdated?.call();
        if (!mounted) return;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.primaryGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: Text(
              LocaleKeys.profileTelegramLinkedSuccess.tr(),
              style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmSignOut() async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        title: Text(
          LocaleKeys.signOut.tr(),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        content: Text(
          LocaleKeys.signOutConfirm.tr(),
          style: TextStyle(color: colorScheme.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(LocaleKeys.cancel.tr()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentRed,
              foregroundColor: Colors.white,
            ),
            child: Text(LocaleKeys.signOut.tr()),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      widget.onSignOut?.call();
      await SupabaseService.signOut();
      widget.onProfileUpdated?.call();
      if (!widget.isEmbedded && mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.accentRed.withValues(alpha: 0.45)),
        ),
        title: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.accentRed,
              size: 24,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                LocaleKeys.profileDeleteConfirmTitle.tr(),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Text(
            LocaleKeys.profileDeleteConfirmMsg.tr(),
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style: TextButton.styleFrom(foregroundColor: colorScheme.onSurfaceVariant),
            child: Text(LocaleKeys.cancel.tr()),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.delete_forever_rounded, size: 17),
            label: Text(
              LocaleKeys.profileDeleteConfirmAction.tr(),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentRed,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _executeDeleteAccount();
    }
  }

  Future<void> _executeDeleteAccount() async {
    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });

    try {
      await SupabaseService.deleteUserAccount(localStorage: _storage);
      if (!mounted) return;

      final rootNavigator = Navigator.of(context, rootNavigator: true);
      final messenger = ScaffoldMessenger.maybeOf(context);

      widget.onAccountDeleted?.call();
      widget.onProfileUpdated?.call();

      messenger?.showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primaryGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            LocaleKeys.profileDeletedSuccess.tr(),
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );

      rootNavigator.popUntil((route) => route.isFirst);
      if (!kIsWeb) {
        rootNavigator.push(
          MaterialPageRoute(
            builder: (_) => AuthScreen(onAuthSuccess: widget.onProfileUpdated),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String _getInitials(String? name, String? fallback) {
    final source = (name != null && name.trim().isNotEmpty)
        ? name.trim()
        : (fallback ?? 'MP');
    final parts = source
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return source.substring(0, source.length >= 2 ? 2 : 1).toUpperCase();
  }

  InputDecoration _buildFieldDecoration(
    BuildContext context, {
    required String hint,
    required IconData icon,
    required Color accentColor,
    String? helperText,
    String? errorText,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return InputDecoration(
      filled: true,
      fillColor: colorScheme.surfaceContainer,
      hintText: hint,
      hintStyle: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
      helperText: helperText,
      helperMaxLines: 2,
      helperStyle: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
      errorText: errorText,
      errorMaxLines: 2,
      prefixIcon: Icon(icon, size: 19, color: accentColor),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: accentColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.accentRed, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.accentRed, width: 1.5),
      ),
    );
  }

  Widget _buildFieldLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String label,
    required String? value,
    Widget? trailing,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasValue = value != null && value.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant, width: 0.8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasValue ? value : LocaleKeys.profileNotSet.tr(),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: hasValue ? FontWeight.w600 : FontWeight.normal,
                    fontStyle: hasValue ? FontStyle.normal : FontStyle.italic,
                    color: hasValue
                        ? colorScheme.onSurface
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildAvatar(BuildContext context, String initials) {
    final colorScheme = Theme.of(context).colorScheme;
    final avatarUrl = _profile?.avatarUrl;

    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          avatarUrl,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildInitialsCircle(colorScheme, initials),
        ),
      );
    }

    return _buildInitialsCircle(colorScheme, initials);
  }

  Widget _buildInitialsCircle(ColorScheme colorScheme, String initials) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            colorScheme.primary.withValues(alpha: 0.25),
            colorScheme.secondary.withValues(alpha: 0.22),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.5),
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.bold,
          color: colorScheme.primary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    LanguageManager.watchLocale(context);
    final isLoggedIn = SupabaseService.isAuthenticated;
    final isDesktop = Responsive.isDesktop(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isBusy = _isSaving || _isDeleting;

    final userId = SupabaseService.currentUserId ?? '';
    final customId = _profile?.customId ??
        (userId.isNotEmpty
            ? UserProfileModel.generateDefaultCustomId(userId)
            : 'MP-100000');
    final displayName = _profile?.fullName ??
        SupabaseService.currentUserDisplayName ??
        LocaleKeys.profileNavTitle.tr();
    final initials = _getInitials(_profile?.fullName, displayName);

    final isTelegramLinked = _profile?.isTelegramLinked ??
        (SupabaseService.currentUserTelegramId != null);
    final tgUsername = _profile?.telegramUsername;
    final tgId = _profile?.telegramId ?? SupabaseService.currentUserTelegramId;

    return PopScope(
      canPop: !_isDeleting,
      child: AnimatedAmbientBackground(
        intensity: 0.9,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
          automaticallyImplyLeading: !(widget.isEmbedded && isDesktop),
          leading: (widget.isEmbedded && !isDesktop && widget.onOpenDrawer != null)
              ? IconButton(
                  icon: const Icon(Icons.menu_rounded, size: 26),
                  onPressed: widget.onOpenDrawer,
                )
              : null,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppBrandLogo(size: 28),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  LocaleKeys.profileNavTitle.tr(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 12),
              child: Center(child: ThemeSwitcher(stacked: true)),
            ),
          ],
        ),
        body: SafeArea(
            child: !isLoggedIn
                ? Center(
                    child: SingleChildScrollView(
                      padding: Responsive.adaptivePadding(context),
                      child: ResponsiveContainer(
                        maxWidth: 480,
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: isDark
                                ? colorScheme.surface
                                : Colors.white.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: colorScheme.outlineVariant,
                              width: 0.9,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: colorScheme.primary.withValues(alpha: 0.14),
                                ),
                                child: Icon(
                                  Icons.person_outline_rounded,
                                  size: 40,
                                  color: colorScheme.primary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                LocaleKeys.profileGuestTitle.tr(),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                LocaleKeys.profileGuestDesc.tr(),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 20),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => AuthScreen(
                                          onAuthSuccess: () {
                                            widget.onProfileUpdated?.call();
                                            _loadProfile();
                                          },
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.login_rounded, size: 18),
                                  label: Text(
                                    '${LocaleKeys.signIn.tr()} / ${LocaleKeys.signUp.tr()}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: colorScheme.primary,
                                    foregroundColor: colorScheme.onPrimary,
                                    padding: const EdgeInsets.symmetric(vertical: 13),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    color: colorScheme.primary,
                    backgroundColor: colorScheme.surface,
                    onRefresh: _loadProfile,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: Responsive.adaptivePadding(context),
                      child: ResponsiveContainer(
                        maxWidth: 760,
                        child: _isLoading
                            ? Padding(
                                padding: const EdgeInsets.symmetric(vertical: 80),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: colorScheme.primary,
                                  ),
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // 1. Personal Profile Card (View Mode <-> Edit Mode)
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? colorScheme.surface
                                          : Colors.white.withValues(alpha: 0.78),
                                      gradient: isDark
                                          ? LinearGradient(
                                              colors: [
                                                colorScheme.surface,
                                                colorScheme.surfaceContainerHigh
                                                    .withValues(alpha: 0.75),
                                              ],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            )
                                          : null,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: colorScheme.outlineVariant,
                                        width: 0.9,
                                      ),
                                    ),
                                    child: Form(
                                      key: _formKey,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          // Card Header: Avatar, Name, ID Badge, and Edit Toggle
                                          LayoutBuilder(
                                            builder: (context, headerConstraints) {
                                              final maxNameWidth =
                                                  (headerConstraints.maxWidth - 76)
                                                      .clamp(120.0, 320.0);
                                              return Wrap(
                                                spacing: 12,
                                                runSpacing: 12,
                                                alignment: WrapAlignment.spaceBetween,
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                children: [
                                                  Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      _buildAvatar(context, initials),
                                                      const SizedBox(width: 14),
                                                      ConstrainedBox(
                                                        constraints: BoxConstraints(
                                                          maxWidth: maxNameWidth,
                                                        ),
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment.start,
                                                          children: [
                                                            Text(
                                                              displayName,
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow.ellipsis,
                                                              style: TextStyle(
                                                                fontSize: 18,
                                                                fontWeight: FontWeight.bold,
                                                                color:
                                                                    colorScheme.onSurface,
                                                              ),
                                                            ),
                                                            const SizedBox(height: 5),
                                                            InkWell(
                                                              onTap: () =>
                                                                  _copyCustomId(customId),
                                                              borderRadius:
                                                                  BorderRadius.circular(8),
                                                              child: Container(
                                                                padding: const EdgeInsets
                                                                    .symmetric(
                                                                  horizontal: 8,
                                                                  vertical: 3,
                                                                ),
                                                                decoration: BoxDecoration(
                                                                  color: colorScheme.primary
                                                                      .withValues(
                                                                          alpha: 0.12),
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                          8),
                                                                  border: Border.all(
                                                                    color: colorScheme
                                                                        .primary
                                                                        .withValues(
                                                                            alpha: 0.35),
                                                                  ),
                                                                ),
                                                                child: Row(
                                                                  mainAxisSize:
                                                                      MainAxisSize.min,
                                                                  children: [
                                                                    Icon(
                                                                      Icons.badge_outlined,
                                                                      size: 13,
                                                                      color: colorScheme
                                                                          .primary,
                                                                    ),
                                                                    const SizedBox(
                                                                        width: 5),
                                                                    Flexible(
                                                                      child: Text(
                                                                        customId,
                                                                        overflow:
                                                                            TextOverflow
                                                                                .ellipsis,
                                                                        style: TextStyle(
                                                                          fontSize: 12,
                                                                          fontWeight:
                                                                              FontWeight
                                                                                  .bold,
                                                                          color: colorScheme
                                                                              .primary,
                                                                        ),
                                                                      ),
                                                                    ),
                                                                    const SizedBox(
                                                                        width: 5),
                                                                    Icon(
                                                                      Icons.copy_rounded,
                                                                      size: 12,
                                                                      color: colorScheme
                                                                          .primary,
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  // Top-Right "Tahrirlash / Edit Profile" Toggle
                                                  OutlinedButton.icon(
                                                    onPressed: isBusy
                                                        ? null
                                                        : (_isEditing
                                                            ? _cancelEditMode
                                                            : _enterEditMode),
                                                    icon: Icon(
                                                      _isEditing
                                                          ? Icons.close_rounded
                                                          : Icons.edit_outlined,
                                                      size: 16,
                                                    ),
                                                    label: Text(
                                                      _isEditing
                                                          ? LocaleKeys.cancel.tr()
                                                          : LocaleKeys.profileEditBtn
                                                              .tr(),
                                                      style: const TextStyle(
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                    style: OutlinedButton.styleFrom(
                                                      foregroundColor: _isEditing
                                                          ? colorScheme.onSurfaceVariant
                                                          : colorScheme.primary,
                                                      side: BorderSide(
                                                        color: _isEditing
                                                            ? colorScheme.outlineVariant
                                                            : colorScheme.primary
                                                                .withValues(alpha: 0.55),
                                                      ),
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                        horizontal: 14,
                                                        vertical: 10,
                                                      ),
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(12),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
                                          ),

                                          if (_errorMessage != null) ...[
                                            const SizedBox(height: 16),
                                            Container(
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: AppColors.accentRed
                                                    .withValues(alpha: 0.14),
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: AppColors.accentRed
                                                      .withValues(alpha: 0.45),
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                  const Icon(
                                                    Icons.error_outline_rounded,
                                                    color: AppColors.accentRed,
                                                    size: 18,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    child: Text(
                                                      _errorMessage!,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: colorScheme.onSurface,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],

                                          const SizedBox(height: 20),

                                          if (!_isEditing) ...[
                                            // VIEW MODE (Read-only cards)
                                            _buildInfoRow(
                                              context,
                                              icon: Icons.person_outline_rounded,
                                              iconColor: colorScheme.primary,
                                              label: LocaleKeys.profileFullName.tr(),
                                              value: _profile?.fullName,
                                            ),
                                            const SizedBox(height: 12),
                                            _buildInfoRow(
                                              context,
                                              icon: Icons.badge_outlined,
                                              iconColor: colorScheme.primary,
                                              label: LocaleKeys.profileCustomId.tr(),
                                              value: customId,
                                              trailing: IconButton(
                                                onPressed: () => _copyCustomId(customId),
                                                tooltip: LocaleKeys.profileCustomId.tr(),
                                                icon: Icon(
                                                  Icons.copy_rounded,
                                                  size: 18,
                                                  color: colorScheme.primary,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            _buildInfoRow(
                                              context,
                                              icon: Icons.phone_android_rounded,
                                              iconColor: colorScheme.secondary,
                                              label: LocaleKeys.profilePhoneNumber.tr(),
                                              value: _profile?.phoneNumber,
                                            ),
                                            const SizedBox(height: 12),
                                            _buildInfoRow(
                                              context,
                                              icon: Icons.email_outlined,
                                              iconColor: colorScheme.primary,
                                              label: LocaleKeys.email.tr(),
                                              value: _profile?.displayEmail,
                                            ),
                                          ] else ...[
                                            // EDIT MODE (Validated Form Fields)
                                            _buildFieldLabel(
                                              context,
                                              LocaleKeys.profileFullName.tr(),
                                            ),
                                            TextFormField(
                                              controller: _nameController,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: colorScheme.onSurface,
                                              ),
                                              decoration: _buildFieldDecoration(
                                                context,
                                                hint: LocaleKeys.profileFullNameHint.tr(),
                                                icon: Icons.person_outline_rounded,
                                                accentColor: colorScheme.primary,
                                              ),
                                            ),
                                            const SizedBox(height: 16),

                                            _buildFieldLabel(
                                              context,
                                              LocaleKeys.profileCustomId.tr(),
                                            ),
                                            TextFormField(
                                              controller: _customIdController,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: colorScheme.onSurface,
                                              ),
                                              onChanged: (_) {
                                                if (_customIdError != null) {
                                                  setState(() => _customIdError = null);
                                                }
                                              },
                                              decoration: _buildFieldDecoration(
                                                context,
                                                hint: LocaleKeys.profileCustomIdHint.tr(),
                                                helperText:
                                                    LocaleKeys.profileCustomIdHelper.tr(),
                                                errorText: _customIdError,
                                                icon: Icons.badge_outlined,
                                                accentColor: colorScheme.primary,
                                              ),
                                              validator: (val) {
                                                if (!UserProfileModel.isValidCustomId(
                                                  val,
                                                )) {
                                                  return LocaleKeys.profileCustomIdInvalid
                                                      .tr();
                                                }
                                                return null;
                                              },
                                            ),
                                            const SizedBox(height: 16),

                                            _buildFieldLabel(
                                              context,
                                              LocaleKeys.profilePhoneNumber.tr(),
                                            ),
                                            TextFormField(
                                              controller: _phoneController,
                                              keyboardType: TextInputType.phone,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: colorScheme.onSurface,
                                              ),
                                              onChanged: (_) {
                                                if (_phoneError != null) {
                                                  setState(() => _phoneError = null);
                                                }
                                              },
                                              decoration: _buildFieldDecoration(
                                                context,
                                                hint: LocaleKeys.profilePhoneHint.tr(),
                                                helperText:
                                                    LocaleKeys.profilePhoneHelper.tr(),
                                                errorText: _phoneError,
                                                icon: Icons.phone_android_rounded,
                                                accentColor: colorScheme.secondary,
                                              ),
                                              validator: (val) {
                                                if (!UserProfileModel.isValidPhone(val)) {
                                                  return LocaleKeys.profilePhoneInvalid
                                                      .tr();
                                                }
                                                return null;
                                              },
                                            ),
                                            const SizedBox(height: 16),

                                            _buildFieldLabel(
                                              context,
                                              LocaleKeys.email.tr(),
                                            ),
                                            TextFormField(
                                              controller: _emailController,
                                              keyboardType: TextInputType.emailAddress,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: colorScheme.onSurface,
                                              ),
                                              onChanged: (_) {
                                                if (_emailError != null) {
                                                  setState(() => _emailError = null);
                                                }
                                              },
                                              decoration: _buildFieldDecoration(
                                                context,
                                                hint: LocaleKeys.emailHint.tr(),
                                                helperText:
                                                    LocaleKeys.profileEmailHelper.tr(),
                                                errorText: _emailError,
                                                icon: Icons.email_outlined,
                                                accentColor: colorScheme.primary,
                                              ),
                                              validator: (val) {
                                                if (!UserProfileModel.isValidEmail(val)) {
                                                  return LocaleKeys.invalidEmail.tr();
                                                }
                                                return null;
                                              },
                                            ),
                                            const SizedBox(height: 22),

                                            // Save Changes & Cancel Buttons
                                            Wrap(
                                              spacing: 10,
                                              runSpacing: 10,
                                              alignment: WrapAlignment.end,
                                              children: [
                                                OutlinedButton(
                                                  onPressed:
                                                      isBusy ? null : _cancelEditMode,
                                                  style: OutlinedButton.styleFrom(
                                                    foregroundColor:
                                                        colorScheme.onSurfaceVariant,
                                                    side: BorderSide(
                                                      color: colorScheme.outlineVariant,
                                                    ),
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 18,
                                                      vertical: 12,
                                                    ),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(12),
                                                    ),
                                                  ),
                                                  child: Text(LocaleKeys.cancel.tr()),
                                                ),
                                                ElevatedButton.icon(
                                                  onPressed:
                                                      isBusy ? null : _saveProfile,
                                                  icon: _isSaving
                                                      ? SizedBox(
                                                          width: 15,
                                                          height: 15,
                                                          child:
                                                              CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                            valueColor:
                                                                AlwaysStoppedAnimation<
                                                                    Color>(
                                                              colorScheme.onPrimary,
                                                            ),
                                                          ),
                                                        )
                                                      : const Icon(
                                                          Icons.save_rounded,
                                                          size: 18,
                                                        ),
                                                  label: Text(
                                                    LocaleKeys.profileSaveChanges.tr(),
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: colorScheme.primary,
                                                    foregroundColor:
                                                        colorScheme.onPrimary,
                                                    elevation: 0,
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 20,
                                                      vertical: 12,
                                                    ),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(12),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 18),

                                  // 2. Telegram Status & 1-Click Linking Card
                                  Container(
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? colorScheme.surface
                                          : Colors.white.withValues(alpha: 0.78),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: isTelegramLinked
                                            ? colorScheme.secondary.withValues(alpha: 0.4)
                                            : kTelegramBlue.withValues(alpha: 0.35),
                                        width: 0.9,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: (isTelegramLinked
                                                        ? colorScheme.secondary
                                                        : kTelegramBlue)
                                                    .withValues(alpha: 0.14),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: Icon(
                                                Icons.send_rounded,
                                                size: 18,
                                                color: isTelegramLinked
                                                    ? colorScheme.secondary
                                                    : kTelegramBlue,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                LocaleKeys.profileTelegramStatus.tr(),
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color: colorScheme.onSurface,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: (isTelegramLinked
                                                        ? colorScheme.secondary
                                                        : AppColors.accentAmber)
                                                    .withValues(alpha: 0.18),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                isTelegramLinked
                                                    ? LocaleKeys.profileTelegramLinked
                                                        .tr()
                                                    : LocaleKeys.profileTelegramNotLinked
                                                        .tr(),
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: isTelegramLinked
                                                      ? colorScheme.secondary
                                                      : AppColors.accentAmber,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (isTelegramLinked) ...[
                                          const SizedBox(height: 12),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colorScheme.surfaceContainer,
                                              borderRadius: BorderRadius.circular(12),
                                              border: Border.all(
                                                color: colorScheme.outlineVariant,
                                              ),
                                            ),
                                            child: Text(
                                              tgUsername != null && tgUsername.isNotEmpty
                                                  ? '@${tgUsername.replaceFirst('@', '')} (ID: ${tgId ?? ''})'
                                                  : 'Telegram ID: ${tgId ?? ''}',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: colorScheme.onSurface,
                                              ),
                                            ),
                                          ),
                                        ] else ...[
                                          const SizedBox(height: 14),
                                          ElevatedButton.icon(
                                            onPressed: isBusy ? null : _linkTelegram,
                                            icon: const Icon(
                                              Icons.send_rounded,
                                              size: 16,
                                              color: Colors.white,
                                            ),
                                            label: Text(
                                              LocaleKeys.profileLinkTelegramBtn.tr(),
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: kTelegramBlue,
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              padding: const EdgeInsets.symmetric(
                                                vertical: 12,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),

                                  const SizedBox(height: 18),

                                  // 3. Sign Out & Permanent Account Deletion Card
                                  Container(
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? colorScheme.surface
                                          : Colors.white.withValues(alpha: 0.78),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: colorScheme.outlineVariant,
                                        width: 0.9,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          LocaleKeys.profileAccountActions.tr(),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: colorScheme.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        OutlinedButton.icon(
                                          onPressed: isBusy ? null : _confirmSignOut,
                                          icon: const Icon(Icons.logout_rounded, size: 18),
                                          label: Text(
                                            LocaleKeys.signOut.tr(),
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: colorScheme.onSurface,
                                            side: BorderSide(
                                              color: colorScheme.outlineVariant,
                                            ),
                                            padding:
                                                const EdgeInsets.symmetric(vertical: 12),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Container(
                                          padding: const EdgeInsets.all(14),
                                          decoration: BoxDecoration(
                                            color: AppColors.accentRed
                                                .withValues(alpha: 0.08),
                                            borderRadius: BorderRadius.circular(14),
                                            border: Border.all(
                                              color: AppColors.accentRed
                                                  .withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.stretch,
                                            children: [
                                              Row(
                                                children: [
                                                  const Icon(
                                                    Icons.warning_amber_rounded,
                                                    size: 18,
                                                    color: AppColors.accentRed,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    child: Text(
                                                      LocaleKeys.profileDangerZone.tr(),
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.bold,
                                                        color: AppColors.accentRed,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                LocaleKeys.profileDeleteAccountDesc.tr(),
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  height: 1.4,
                                                  color: colorScheme.onSurfaceVariant,
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              ElevatedButton.icon(
                                                onPressed: isBusy
                                                    ? null
                                                    : _confirmDeleteAccount,
                                                icon: _isDeleting
                                                    ? const SizedBox(
                                                        width: 15,
                                                        height: 15,
                                                        child: CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          valueColor:
                                                              AlwaysStoppedAnimation<
                                                                  Color>(Colors.white),
                                                        ),
                                                      )
                                                    : const Icon(
                                                        Icons.delete_forever_rounded,
                                                        size: 18,
                                                        color: Colors.white,
                                                      ),
                                                label: Text(
                                                  _isDeleting
                                                      ? LocaleKeys.profileDeletingAccount
                                                          .tr()
                                                      : LocaleKeys
                                                          .profileDeletePermanentlyBtn
                                                          .tr(),
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: AppColors.accentRed,
                                                  foregroundColor: Colors.white,
                                                  elevation: 0,
                                                  padding: const EdgeInsets.symmetric(
                                                    vertical: 12,
                                                  ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(12),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 32),
                                ],
                              ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
