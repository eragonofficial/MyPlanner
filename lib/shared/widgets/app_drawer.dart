import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/language_manager.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/services/supabase_service.dart';
import '../../features/auth/screens/auth_screen.dart';
import '../../features/planner/models/note_model.dart';
import '../../features/planner/controllers/planner_controller.dart';
import '../../features/planner/widgets/daily_reminder_settings_sheet.dart';
import '../../../core/services/local_storage_service.dart';
import 'language_dropdown_button.dart';
import 'theme_switcher.dart';
import 'bouncy_button.dart';
import 'pulsing_badge.dart';
import 'app_brand_logo.dart';
import '../../features/feedback/widgets/feedback_dialog.dart';

enum MainModule {
  planner,
  pomodoro,
  dashboard,
  profile,
}

class AppDrawer extends StatelessWidget {
  final MainModule currentModule;
  final Function(MainModule) onSelectModule;
  final PeriodType? activePeriod;
  final Function(PeriodType?) onSelectPeriod;
  final int totalTasks;
  final int Function(PeriodType) getPeriodCount;
  final bool isTrashSelected;
  final VoidCallback? onSelectTrash;
  final int deletedTasksCount;
  final bool isPomodoroRunning;
  final bool isCloudOnline;
  final SyncStatus? syncStatus;
  final VoidCallback? onAuthChanged;
  final VoidCallback? onSignOut;
  final VoidCallback? onSyncNow;
  final VoidCallback? onOpenDashboard;
  final LocalStorageService? localStorage;
  final bool isPermanentSidebar;

  const AppDrawer({
    super.key,
    required this.currentModule,
    required this.onSelectModule,
    required this.activePeriod,
    required this.onSelectPeriod,
    required this.totalTasks,
    required this.getPeriodCount,
    this.isTrashSelected = false,
    this.onSelectTrash,
    this.deletedTasksCount = 0,
    required this.isPomodoroRunning,
    required this.isCloudOnline,
    this.syncStatus,
    this.onAuthChanged,
    this.onSignOut,
    this.onSyncNow,
    this.onOpenDashboard,
    this.localStorage,
    this.isPermanentSidebar = false,
  });

  void _closeDrawerIfTemporary(BuildContext context) {
    if (!isPermanentSidebar) {
      Navigator.of(context).pop();
    }
  }

  void _openAuthScreen(BuildContext context) async {
    _closeDrawerIfTemporary(context);
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AuthScreen(onAuthSuccess: onAuthChanged),
      ),
    );
    if (result == true) {
      onAuthChanged?.call();
    }
  }

  void _confirmSignOut(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    showDialog(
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
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(LocaleKeys.cancel.tr()),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              _closeDrawerIfTemporary(context);
              onSignOut?.call();
              await SupabaseService.signOut();
              onAuthChanged?.call();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentRed,
              foregroundColor: Colors.white,
            ),
            child: Text(LocaleKeys.signOut.tr()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    LanguageManager.watchLocale(context);
    final isLoggedIn = SupabaseService.isAuthenticated;
    final displayName = SupabaseService.currentUserDisplayName;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final drawerContent = SafeArea(
      child: Column(
        children: [
          // Header with Account / Sync info
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: colorScheme.outlineVariant, width: 0.8),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    if (isLoggedIn) {
                      onSelectModule(MainModule.profile);
                      _closeDrawerIfTemporary(context);
                    } else {
                      _openAuthScreen(context);
                    }
                  },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                      child: Row(
                        children: [
                          const AppBrandLogo(size: 44),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isLoggedIn
                                      ? (displayName ?? LocaleKeys.appName.tr())
                                      : LocaleKeys.guestUser.tr(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                if (!isLoggedIn) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    LocaleKeys.navSyncOffline.tr(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (isLoggedIn)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.person_outline,
                                size: 18,
                                color: colorScheme.primary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Auth Action & Sync Buttons
                  if (isLoggedIn)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _confirmSignOut(context),
                            icon: const Icon(Icons.logout_rounded, size: 15),
                            label: Text(
                              LocaleKeys.signOut.tr(),
                              style: const TextStyle(fontSize: 12),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.accentRed,
                              side: BorderSide(color: AppColors.accentRed.withValues(alpha: 0.4)),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        if (onSyncNow != null) ...[
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: () {
                              _closeDrawerIfTemporary(context);
                              onSyncNow!();
                            },
                            icon: const Icon(Icons.sync_rounded, size: 15),
                            label: Text(
                              LocaleKeys.syncNow.tr(),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ],
                      ],
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _openAuthScreen(context),
                        icon: const Icon(Icons.cloud_upload_outlined, size: 16),
                        label: Text(
                          '${LocaleKeys.signIn.tr()} / ${LocaleKeys.signUp.tr()}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Navigation Modules & Tree List
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  // Expandable Tree Node: "Mening Rejalarim" (My Plans)
                  _staggerItem(0, _buildPlannerTreeNode(context)),

                  // Module: Pomodoro
                  _staggerItem(
                    1,
                    _buildNavItem(
                      context: context,
                      icon: Icons.timer_outlined,
                      title: LocaleKeys.navPomodoro.tr(),
                      isSelected: currentModule == MainModule.pomodoro,
                      badge: isPomodoroRunning ? '●' : null,
                      badgeColor: AppColors.primaryGreen,
                      onTap: () {
                        onSelectModule(MainModule.pomodoro);
                        _closeDrawerIfTemporary(context);
                      },
                    ),
                  ),

                  // Analytics Dashboard
                  _staggerItem(
                    2,
                    _buildNavItem(
                      context: context,
                      icon: Icons.insights_rounded,
                      title: LocaleKeys.analytics.tr(),
                      isSelected: currentModule == MainModule.dashboard,
                      onTap: () {
                        onSelectModule(MainModule.dashboard);
                        _closeDrawerIfTemporary(context);
                      },
                    ),
                  ),

                  // Daily Reminder Settings Button
                  _staggerItem(3, _buildDailyReminderTile(context)),

                  // Feedback & Suggestions Button
                  _staggerItem(
                    4,
                    _buildNavItem(
                      context: context,
                      icon: Icons.rate_review_outlined,
                      title: LocaleKeys.feedbackTitle.tr(),
                      isSelected: false,
                      onTap: () {
                        if (isPermanentSidebar) {
                          FeedbackDialog.show(context);
                        } else {
                          final rootCtx = Navigator.of(context).context;
                          Navigator.of(context).pop();
                          FeedbackDialog.show(rootCtx);
                        }
                      },
                    ),
                  ),

                  // Personal Profile ("Shaxsiy profil") at bottom of navigation sections
                  _staggerItem(
                    5,
                    _buildNavItem(
                      context: context,
                      icon: Icons.person_outline,
                      title: LocaleKeys.profileNavTitle.tr(),
                      isSelected: currentModule == MainModule.profile,
                      onTap: () {
                        if (isLoggedIn) {
                          onSelectModule(MainModule.profile);
                          _closeDrawerIfTemporary(context);
                        } else {
                          _openAuthScreen(context);
                        }
                      },
                    ),
                  ),

                  Divider(color: colorScheme.outlineVariant, height: 24),

                  // Theme Mode Selector Section (System / Light / Dark)
                  _staggerItem(
                    6,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                          child: Row(
                            children: [
                              Icon(
                                Icons.palette_outlined,
                                size: 16,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                LocaleKeys.themeLabel.tr(),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          child: ThemeSwitcher(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Language Selector Section
                  _staggerItem(
                    7,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                          child: Row(
                            children: [
                              Icon(
                                Icons.translate_rounded,
                                size: 16,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                LocaleKeys.navLanguage.tr(),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          child: LanguageDropdownButton(isExpanded: true),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: colorScheme.outlineVariant, width: 0.8),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      LocaleKeys.navAppVersion.tr(),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PulsingBadge(
                        glowColor: isCloudOnline
                            ? AppColors.primaryGreen
                            : AppColors.accentAmber,
                        maxScale: 1.25,
                        duration: const Duration(milliseconds: 1800),
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isCloudOnline
                                ? AppColors.primaryGreen
                                : AppColors.accentAmber,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isCloudOnline ? LocaleKeys.navSyncOnline.tr() : LocaleKeys.syncStatusOffline.tr(),
                        style: TextStyle(
                          fontSize: 11,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );

    if (isPermanentSidebar) {
      return Container(
        width: 280,
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border(
            right: BorderSide(color: colorScheme.outlineVariant, width: 0.8),
          ),
        ),
        child: drawerContent,
      );
    }

    return Drawer(
      backgroundColor: theme.cardColor,
      child: drawerContent,
    );
  }

  Widget _staggerItem(int index, Widget child) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 220 + index * 45),
      curve: Curves.easeOutCubic,
      builder: (context, value, c) {
        return Transform.translate(
          offset: Offset(-14 * (1.0 - value), 0),
          child: Opacity(
            opacity: value.clamp(0.0, 1.0),
            child: c,
          ),
        );
      },
      child: child,
    );
  }

  Widget _buildDailyReminderTile(BuildContext context) {
    final storage = localStorage;
    final isEnabled = storage?.isDailyReminderEnabled() ?? false;
    final reminderTime = storage?.getDailyReminderTime() ?? '09:00';
    final interval = storage?.getReminderIntervalHours() ?? 2;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: BouncyButton(
        onTap: () async {
          if (isPermanentSidebar) {
            final storageService = storage ?? await LocalStorageService.create();
            if (context.mounted) {
              DailyReminderSettingsSheet.show(context, storageService);
            }
          } else {
            final rootCtx = Navigator.of(context).context;
            Navigator.of(context).pop();
            final storageService = storage ?? await LocalStorageService.create();
            if (rootCtx.mounted) {
              DailyReminderSettingsSheet.show(rootCtx, storageService);
            }
          }
        },
        child: ListTile(
          horizontalTitleGap: 10,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: Icon(
            Icons.notifications_active_outlined,
            color: isEnabled ? colorScheme.primary : colorScheme.onSurfaceVariant,
            size: 22,
          ),
          title: Text(
            LocaleKeys.dailyReminderTitle.tr(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurface,
            ),
          ),
          trailing: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 112),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isEnabled
                    ? colorScheme.primary.withValues(alpha: 0.14)
                    : colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isEnabled
                      ? colorScheme.primary.withValues(alpha: 0.4)
                      : colorScheme.outlineVariant,
                  width: 0.8,
                ),
              ),
              child: Text(
                isEnabled
                    ? '$reminderTime (${interval == 1 ? LocaleKeys.reminderEvery1Hour.tr() : LocaleKeys.reminderEvery2Hours.tr()})'
                    : LocaleKeys.taskPending.tr(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isEnabled ? colorScheme.primary : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Expandable Tree Node with Visual Branch Lines
  Widget _buildPlannerTreeNode(BuildContext context) {
    final isPlannerSelected = currentModule == MainModule.planner;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      decoration: BoxDecoration(
        color: isPlannerSelected
            ? colorScheme.primary.withValues(alpha: 0.08)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isPlannerSelected
              ? colorScheme.primary.withValues(alpha: 0.25)
              : Colors.transparent,
          width: 1,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(
            dividerColor: Colors.transparent,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
          ),
          child: ExpansionTile(
          initiallyExpanded: true,
          maintainState: true,
          leading: Icon(
            Icons.folder_special_rounded,
            color: isPlannerSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
            size: 22,
          ),
          title: Text(
            LocaleKeys.navPlanner.tr(), // Plural: "Mening Rejalarim" / "My Plans"
            style: TextStyle(
              fontSize: 15,
              fontWeight: isPlannerSelected ? FontWeight.bold : FontWeight.w600,
              color: isPlannerSelected ? colorScheme.primary : colorScheme.onSurface,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (totalTasks > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$totalTasks',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              Icon(Icons.expand_more_rounded, color: colorScheme.onSurfaceVariant, size: 20),
            ],
          ),
          children: [
            // "All Plans" root overview option
            _buildTreeBranchItem(
              context: context,
              title: LocaleKeys.allPlans.tr(),
              icon: Icons.dashboard_outlined,
              isSelected: isPlannerSelected && !isTrashSelected && activePeriod == null,
              count: totalTasks,
              isLast: false,
              onTap: () {
                onSelectModule(MainModule.planner);
                onSelectPeriod(null); // Show all plans overview
                _closeDrawerIfTemporary(context);
              },
            ),

            // 4 Time-Horizon Sub-Items with Tree Branch Line
            ...PeriodType.values.map((period) {
              final isSelected =
                  isPlannerSelected && !isTrashSelected && activePeriod == period;
              final count = getPeriodCount(period);

              return _buildTreeBranchItem(
                context: context,
                title: period.labelKey.tr(),
                icon: _getPeriodIcon(period),
                isSelected: isSelected,
                count: count,
                isLast: false,
                onTap: () {
                  onSelectModule(MainModule.planner);
                  onSelectPeriod(period);
                  _closeDrawerIfTemporary(context);
                },
              );
            }),

            // Deleted Plans (Trash) Sub-Item
            _buildTreeBranchItem(
              context: context,
              title: LocaleKeys.deletedPlans.tr(),
              icon: Icons.delete_outline,
              isSelected: isPlannerSelected && isTrashSelected,
              count: deletedTasksCount,
              isLast: true,
              accentColor: AppColors.accentRed,
              onTap: () {
                onSelectModule(MainModule.planner);
                onSelectTrash?.call();
                _closeDrawerIfTemporary(context);
              },
            ),
            const SizedBox(height: 6),
          ],
        ),
        ),
      ),
    );
  }

  IconData _getPeriodIcon(PeriodType period) {
    switch (period) {
      case PeriodType.daily:
        return Icons.today_rounded;
      case PeriodType.weekly:
        return Icons.date_range_rounded;
      case PeriodType.monthly:
        return Icons.calendar_month_rounded;
      case PeriodType.yearly:
        return Icons.event_note_rounded;
    }
  }

  /// Single Tree Branch Item with visual branch guides
  Widget _buildTreeBranchItem({
    required BuildContext context,
    required String title,
    required IconData icon,
    required bool isSelected,
    required int count,
    required bool isLast,
    Color? accentColor,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final activeColor = accentColor ?? colorScheme.primary;

    return Container(
      margin: const EdgeInsets.only(left: 18, right: 8, bottom: 2),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // Visual tree branch line: Vertical line + horizontal elbow
            SizedBox(
              width: 24,
              child: CustomPaint(
                painter: _TreeBranchPainter(
                  isLast: isLast,
                  lineColor: colorScheme.outlineVariant,
                ),
              ),
            ),

            // Branch Item Content
            Expanded(
              child: BouncyButton(
                onTap: onTap,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? activeColor.withValues(alpha: 0.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: isSelected
                        ? Border.all(color: activeColor.withValues(alpha: 0.5), width: 1)
                        : null,
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: activeColor.withValues(alpha: 0.16),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: isSelected ? 3 : 0,
                        height: 14,
                        margin: EdgeInsets.only(right: isSelected ? 6 : 0),
                        decoration: BoxDecoration(
                          color: activeColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Icon(
                        icon,
                        size: 16,
                        color: isSelected
                            ? activeColor
                            : (accentColor != null
                                ? accentColor.withValues(alpha: 0.85)
                                : colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected ? activeColor : colorScheme.onSurface,
                          ),
                        ),
                      ),
                      if (count > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? activeColor.withValues(alpha: 0.2)
                                : (accentColor != null
                                    ? accentColor.withValues(alpha: 0.14)
                                    : colorScheme.surfaceContainer),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? activeColor
                                  : (accentColor ?? colorScheme.onSurfaceVariant),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required bool isSelected,
    String? badge,
    Color? badgeColor,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: BouncyButton(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: isSelected
                ? colorScheme.primary.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: isSelected
                ? Border.all(color: colorScheme.primary.withValues(alpha: 0.5), width: 1)
                : null,
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: colorScheme.primary.withValues(alpha: 0.16),
                      blurRadius: 10,
                    ),
                  ]
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: isSelected ? 3.5 : 0,
                  height: 20,
                  margin: EdgeInsets.only(right: isSelected ? 8 : 0),
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Icon(
                  icon,
                  color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                  size: 22,
                ),
              ],
            ),
            title: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? colorScheme.primary : colorScheme.onSurface,
              ),
            ),
            trailing: badge != null
                ? PulsingBadge(
                    glowColor: badgeColor ?? AppColors.primaryGreen,
                    maxScale: 1.15,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: (badgeColor ?? AppColors.primaryGreen).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: (badgeColor ?? AppColors.primaryGreen).withValues(alpha: 0.6),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        badge,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: badgeColor ?? AppColors.primaryGreen,
                        ),
                      ),
                    ),
                  )
                : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom Painter for Tree Branch Lines
class _TreeBranchPainter extends CustomPainter {
  final bool isLast;
  final Color lineColor;

  _TreeBranchPainter({required this.isLast, required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final startX = size.width / 2;
    final midY = size.height / 2;

    // Vertical line (half if last item, full height otherwise)
    canvas.drawLine(
      Offset(startX, 0),
      Offset(startX, isLast ? midY : size.height),
      paint,
    );

    // Horizontal elbow to item
    canvas.drawLine(
      Offset(startX, midY),
      Offset(size.width, midY),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _TreeBranchPainter oldDelegate) {
    return oldDelegate.isLast != isLast || oldDelegate.lineColor != lineColor;
  }
}
