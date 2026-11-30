import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/language_manager.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/services/supabase_service.dart';
import '../../../shared/widgets/auth_guard_modal.dart';
import '../../../shared/widgets/animated_aurora_background.dart';
import '../../../shared/widgets/bouncy_button.dart';
import '../../../shared/widgets/pulsing_badge.dart';
import '../../../shared/widgets/language_dropdown_button.dart';
import '../../../shared/widgets/theme_switcher.dart';
import '../../../shared/widgets/app_brand_logo.dart';
import '../controllers/planner_controller.dart';
import '../models/note_model.dart';
import '../widgets/calendar_navigator_bar.dart';
import '../widgets/note_card.dart';
import '../widgets/trash_note_card.dart';
import '../widgets/add_edit_note_dialog.dart';
import 'yearly_dashboard_screen.dart';
import '../../feedback/widgets/feedback_dialog.dart';
import '../../profile/profile_screen.dart';

class PlannerScreen extends StatelessWidget {
  final PlannerController controller;
  final VoidCallback onOpenDrawer;
  final VoidCallback? onOpenProfile;

  const PlannerScreen({
    super.key,
    required this.controller,
    required this.onOpenDrawer,
    this.onOpenProfile,
  });

  bool _checkAuth(BuildContext context) {
    if (!SupabaseService.isAuthenticated) {
      AuthGuardModal.show(context, onAuthSuccess: controller.syncWithCloud);
      return false;
    }
    return true;
  }

  void _showAddEditDialog(BuildContext context, [NoteModel? existingNote]) {
    if (!_checkAuth(context)) return;

    showDialog(
      context: context,
      builder: (ctx) => AddEditNoteDialog(
        existingNote: existingNote,
        initialPeriod: controller.activePeriod ?? PeriodType.daily,
        initialDate: controller.selectedDate,
        onSave: ({
          required String title,
          required String description,
          required DateTime targetDate,
          required PriorityLevel priority,
          required PeriodType periodType,
          DateTime? reminderTime,
        }) {
          if (existingNote != null) {
            final updated = existingNote.copyWith(
              title: title,
              description: description,
              targetDate: targetDate,
              priority: priority,
              periodType: periodType,
              reminderTime: reminderTime,
              clearReminderTime: reminderTime == null,
            );
            controller.updateNote(updated);
          } else {
            controller.addNote(
              title: title,
              description: description,
              targetDate: targetDate,
              priority: priority,
              periodType: periodType,
              reminderTime: reminderTime,
            );
          }
        },
      ),
    );
  }

  void _showDangerConfirmDialog({
    required BuildContext context,
    required String title,
    required String message,
    required String confirmLabel,
    required VoidCallback onConfirm,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        title: Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        content: Text(
          message,
          style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(LocaleKeys.cancel.tr()),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              onConfirm();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentRed,
              foregroundColor: Colors.white,
            ),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, NoteModel note) {
    if (!_checkAuth(context)) return;
    final messenger = ScaffoldMessenger.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    _showDangerConfirmDialog(
      context: context,
      title: LocaleKeys.deleteConfirmTitle.tr(),
      message: LocaleKeys.deleteConfirmMsg.tr(),
      confirmLabel: LocaleKeys.delete.tr(),
      onConfirm: () {
        controller.deleteNote(note.id);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            backgroundColor: colorScheme.surface,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            content: Row(
              children: [
                const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.accentRed,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    LocaleKeys.movedToTrashSuccess.tr(),
                    style: TextStyle(
                      color: colorScheme.onSurface,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            action: SnackBarAction(
              label: LocaleKeys.restorePlan.tr(),
              textColor: colorScheme.primary,
              onPressed: () => controller.restoreNote(note.id),
            ),
          ),
        );
      },
    );
  }

  void _confirmPermanentDelete(BuildContext context, NoteModel note) {
    if (!_checkAuth(context)) return;
    _showDangerConfirmDialog(
      context: context,
      title: LocaleKeys.deletePermanentlyConfirmTitle.tr(),
      message: LocaleKeys.deletePermanentlyConfirmMsg.tr(),
      confirmLabel: LocaleKeys.deletePermanently.tr(),
      onConfirm: () => controller.deleteNotePermanently(note.id),
    );
  }

  void _confirmEmptyTrash(BuildContext context) {
    if (!_checkAuth(context)) return;
    _showDangerConfirmDialog(
      context: context,
      title: LocaleKeys.emptyTrashConfirmTitle.tr(),
      message: LocaleKeys.emptyTrashConfirmMsg.tr(),
      confirmLabel: LocaleKeys.emptyTrash.tr(),
      onConfirm: () => controller.emptyTrash(),
    );
  }

  List<NoteModel> _getSampleGuestNotes() {
    return [
      NoteModel(
        id: 'sample-1',
        title: LocaleKeys.sampleNote1Title.tr(),
        description: LocaleKeys.sampleNote1Desc.tr(),
        periodType: PeriodType.daily,
        targetDate: controller.selectedDate,
        priority: PriorityLevel.high,
        isCompleted: false,
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        updatedAt: DateTime.now(),
      ),
      NoteModel(
        id: 'sample-2',
        title: LocaleKeys.sampleNote2Title.tr(),
        description: LocaleKeys.sampleNote2Desc.tr(),
        periodType: PeriodType.daily,
        targetDate: controller.selectedDate,
        priority: PriorityLevel.medium,
        isCompleted: true,
        createdAt: DateTime.now().subtract(const Duration(hours: 6)),
        updatedAt: DateTime.now(),
      ),
    ];
  }

  Color _getSyncBadgeBg(bool isGuest, SyncStatus status) {
    if (isGuest) return AppColors.accentAmber.withValues(alpha: 0.15);
    switch (status) {
      case SyncStatus.synced:
        return AppColors.primaryGreen.withValues(alpha: 0.15);
      case SyncStatus.syncing:
        return AppColors.primaryCyan.withValues(alpha: 0.15);
      case SyncStatus.offline:
        return AppColors.accentAmber.withValues(alpha: 0.15);
      case SyncStatus.error:
        return AppColors.accentRed.withValues(alpha: 0.15);
    }
  }

  Color _getSyncBadgeBorder(bool isGuest, SyncStatus status) {
    if (isGuest) return AppColors.accentAmber.withValues(alpha: 0.4);
    switch (status) {
      case SyncStatus.synced:
        return AppColors.primaryGreen.withValues(alpha: 0.4);
      case SyncStatus.syncing:
        return AppColors.primaryCyan.withValues(alpha: 0.4);
      case SyncStatus.offline:
        return AppColors.accentAmber.withValues(alpha: 0.4);
      case SyncStatus.error:
        return AppColors.accentRed.withValues(alpha: 0.4);
    }
  }

  Color _getSyncTextColor(bool isGuest, SyncStatus status) {
    if (isGuest) return AppColors.accentAmber;
    switch (status) {
      case SyncStatus.synced:
        return AppColors.primaryGreen;
      case SyncStatus.syncing:
        return AppColors.primaryCyan;
      case SyncStatus.offline:
        return AppColors.accentAmber;
      case SyncStatus.error:
        return AppColors.accentRed;
    }
  }

  Widget _buildSyncIcon(bool isGuest, SyncStatus status) {
    if (isGuest) {
      return const Icon(Icons.person_outline_rounded, size: 14, color: AppColors.accentAmber);
    }
    switch (status) {
      case SyncStatus.synced:
        return const Icon(Icons.cloud_done_rounded, size: 14, color: AppColors.primaryGreen);
      case SyncStatus.syncing:
        return const SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(
            strokeWidth: 1.6,
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryCyan),
          ),
        );
      case SyncStatus.offline:
        return const Icon(Icons.cloud_off_rounded, size: 14, color: AppColors.accentAmber);
      case SyncStatus.error:
        return const Icon(Icons.sync_problem_rounded, size: 14, color: AppColors.accentRed);
    }
  }

  String _getSyncBadgeText(bool isGuest, SyncStatus status) {
    if (isGuest) return LocaleKeys.guestModeBadge.tr();
    switch (status) {
      case SyncStatus.synced:
        return LocaleKeys.syncStatusSynced.tr();
      case SyncStatus.syncing:
        return LocaleKeys.syncStatusSyncing.tr();
      case SyncStatus.offline:
        return LocaleKeys.syncStatusOffline.tr();
      case SyncStatus.error:
        return LocaleKeys.syncStatusError.tr();
    }
  }

  Widget _buildFilterTabsRow(BuildContext context) {
    final uncompletedCount = controller.uncompletedCountForActivePeriod;
    final isUncompletedSelected =
        controller.currentFilterTab == PlanFilterTab.uncompleted;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant, width: 0.9),
      ),
      child: Row(
        children: [
          // Active Plans Tab
          Expanded(
            child: InkWell(
              onTap: () => controller.setFilterTab(PlanFilterTab.active),
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                decoration: BoxDecoration(
                  color: !isUncompletedSelected
                      ? colorScheme.primary.withValues(alpha: 0.16)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: !isUncompletedSelected
                      ? Border.all(color: colorScheme.primary, width: 1)
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 15,
                      color: !isUncompletedSelected
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        LocaleKeys.allPlansTab.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: !isUncompletedSelected
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: !isUncompletedSelected
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          // Uncompleted (Overdue) Plans Tab with Badge
          Expanded(
            child: InkWell(
              onTap: () => controller.setFilterTab(PlanFilterTab.uncompleted),
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                decoration: BoxDecoration(
                  color: isUncompletedSelected
                      ? AppColors.accentRed.withValues(alpha: 0.2)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: isUncompletedSelected
                      ? Border.all(color: AppColors.accentRed, width: 1)
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 15,
                      color: isUncompletedSelected
                          ? AppColors.accentRed
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        LocaleKeys.uncompletedPlansTab.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isUncompletedSelected
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: isUncompletedSelected
                              ? AppColors.accentRed
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (uncompletedCount > 0) ...[
                      const SizedBox(width: 6),
                      PulsingBadge(
                        glowColor: AppColors.accentRed,
                        maxScale: 1.12,
                        duration: const Duration(milliseconds: 1600),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.accentRed,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$uncompletedCount',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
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
        ],
      ),
    );
  }

  Widget _buildStaggerCard({
    required Key cardKey,
    required int index,
    required Widget child,
  }) {
    final delayMs = (index * 35).clamp(0, 300);

    return TweenAnimationBuilder<double>(
      key: cardKey,
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 320 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, animVal, inner) {
        return Transform.translate(
          offset: Offset(0, 18 * (1.0 - animVal)),
          child: Opacity(
            opacity: animVal.clamp(0.0, 1.0),
            child: inner,
          ),
        );
      },
      child: child,
    );
  }

  Widget _buildAnimatedTrashCard(
    BuildContext context,
    NoteModel note,
    int index,
  ) {
    return _buildStaggerCard(
      cardKey: ValueKey('trash_stagger_${note.id}'),
      index: index,
      child: TrashNoteCard(
        note: note,
        onRestore: () async {
          if (!_checkAuth(context)) return;
          await controller.restoreNote(note.id);
          if (context.mounted) {
            final colorScheme = Theme.of(context).colorScheme;
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: colorScheme.surface,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                content: Row(
                  children: [
                    const Icon(
                      Icons.restore_from_trash_rounded,
                      color: AppColors.primaryGreen,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        LocaleKeys.planRestoredSuccess.tr(),
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
        },
        onPermanentDelete: () {
          if (!_checkAuth(context)) return;
          _confirmPermanentDelete(context, note);
        },
      ),
    );
  }

  Widget _buildAnimatedNoteCard(
    BuildContext context,
    NoteModel note,
    int index,
  ) {
    return _buildStaggerCard(
      cardKey: ValueKey('stagger_${note.id}'),
      index: index,
      child: NoteCard(
        note: note,
        onToggle: () {
          if (!_checkAuth(context)) return;
          controller.toggleComplete(note);
        },
        onEdit: () {
          if (!_checkAuth(context)) return;
          _showAddEditDialog(context, note);
        },
        onDelete: () {
          if (!_checkAuth(context)) return;
          _confirmDelete(context, note);
        },
        onReschedule: () async {
          if (!_checkAuth(context)) return;
          await controller.rescheduleNote(note);
          if (context.mounted) {
            final colorScheme = Theme.of(context).colorScheme;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: colorScheme.surface,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                content: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.primaryGreen,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      LocaleKeys.rescheduledSuccess.tr(),
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildTrashHeaderCard(BuildContext context, int deletedCount) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        gradient: isDark
            ? LinearGradient(
                colors: [
                  colorScheme.surface,
                  colorScheme.surfaceContainerHigh.withValues(alpha: 0.8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.accentRed.withValues(alpha: 0.35),
          width: 0.9,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.accentRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.accentRed.withValues(alpha: 0.35),
                  ),
                ),
                child: const Icon(
                  Icons.delete_sweep_rounded,
                  color: AppColors.accentRed,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            LocaleKeys.deletedPlans.tr(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentRed.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.accentRed.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            '$deletedCount',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.accentRed,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      LocaleKeys.trashSubtitle.tr(),
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (deletedCount > 0) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _confirmEmptyTrash(context),
                icon: const Icon(Icons.delete_forever_rounded, size: 18),
                label: Text(
                  LocaleKeys.emptyTrash.tr(),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentRed,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPlanListCard(
    BuildContext context,
    NoteModel note,
    int index,
    bool isTrashView,
  ) {
    return isTrashView
        ? _buildAnimatedTrashCard(context, note, index)
        : _buildAnimatedNoteCard(context, note, index);
  }

  @override
  Widget build(BuildContext context) {
    LanguageManager.watchLocale(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final isGuest = !SupabaseService.isAuthenticated;
        final isTrashView = controller.isTrashView;
        final isUncompletedTab =
            !isTrashView && controller.currentFilterTab == PlanFilterTab.uncompleted;
        final realNotes = controller.displayNotes;
        final isUsingSampleNotes =
            isGuest && !isTrashView && controller.allNotes.isEmpty && realNotes.isEmpty;
        final displayNotes =
            isUsingSampleNotes ? _getSampleGuestNotes() : realNotes;

        final total = isUsingSampleNotes
            ? displayNotes.length
            : (isUncompletedTab
                ? controller.uncompletedCountForActivePeriod
                : controller.totalForActivePeriod);
        final completed = isUsingSampleNotes
            ? displayNotes.where((n) => n.isCompleted).length
            : (isUncompletedTab ? 0 : controller.completedForActivePeriod);
        final progress = total > 0 ? (completed / total) : 0.0;

        // Current period display title (Dynamic based on Trash vs Active vs Uncompleted)
        String headerTitle;
        if (isTrashView) {
          headerTitle = LocaleKeys.deletedPlans.tr();
        } else if (isUncompletedTab) {
          switch (controller.activePeriod) {
            case PeriodType.daily:
              headerTitle = LocaleKeys.uncompletedDailyPlans.tr();
              break;
            case PeriodType.weekly:
              headerTitle = LocaleKeys.uncompletedWeeklyPlans.tr();
              break;
            case PeriodType.monthly:
              headerTitle = LocaleKeys.uncompletedMonthlyPlans.tr();
              break;
            case PeriodType.yearly:
              headerTitle = LocaleKeys.uncompletedYearlyPlans.tr();
              break;
            case null:
              headerTitle = LocaleKeys.uncompletedPlans.tr();
              break;
          }
        } else {
          headerTitle = controller.isAllPlansSelected
              ? LocaleKeys.allPlans.tr()
              : controller.activePeriod!.labelKey.tr();
        }

        final isDesktop = Responsive.isDesktop(context);
        final screenWidth = MediaQuery.sizeOf(context).width;
        final isVeryNarrow = screenWidth < 360;
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final isDark = theme.brightness == Brightness.dark;

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leadingWidth: isVeryNarrow ? 42 : null,
            titleSpacing: isDesktop ? 16 : (isVeryNarrow ? 0 : 4),
            leading: isDesktop
                ? null
                : IconButton(
                    icon: const Icon(Icons.menu_rounded, size: 26),
                    onPressed: onOpenDrawer,
                  ),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppBrandLogo(size: isVeryNarrow ? 24 : 28),
                SizedBox(width: isVeryNarrow ? 6 : 10),
                Flexible(
                  child: Text(
                    isTrashView
                        ? LocaleKeys.deletedPlans.tr()
                        : LocaleKeys.plannerTitle.tr(), // "Mening Rejalarim" / "My Plans"
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: isVeryNarrow ? 16 : 18,
                      color: colorScheme.onSurface,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              // Language Selector shifted left to make room for Theme Switcher
              Padding(
                padding: EdgeInsets.only(right: isVeryNarrow ? 4 : 6),
                child: Center(
                  child: LanguageDropdownButton(
                    compact: screenWidth < 400,
                    showChevron: screenWidth >= 440,
                    padding: EdgeInsets.symmetric(
                      horizontal: screenWidth < 400 ? 7 : 9,
                      vertical: 5,
                    ),
                  ),
                ),
              ),
              // Vertically stacked 3-mode Theme Switcher (Auto / Light / Dark)
              Padding(
                padding: EdgeInsets.only(right: isVeryNarrow ? 2 : 6),
                child: const Center(child: ThemeSwitcher(stacked: true)),
              ),
              // Analytics Dashboard Shortcut Button (Mobile & Tablet; Desktop uses sidebar)
              if (!isDesktop)
                IconButton(
                  icon: Icon(Icons.insights_rounded, color: colorScheme.primary, size: 22),
                  visualDensity:
                      isVeryNarrow ? VisualDensity.compact : VisualDensity.standard,
                  tooltip: LocaleKeys.analytics.tr(),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => YearlyDashboardScreen(controller: controller),
                      ),
                    );
                  },
                ),
              // Feedback shortcut button on wide viewports
              if (screenWidth >= 700)
                IconButton(
                  icon: Icon(Icons.rate_review_outlined, color: colorScheme.onSurfaceVariant, size: 21),
                  tooltip: LocaleKeys.feedbackTitle.tr(),
                  onPressed: () => FeedbackDialog.show(context),
                ),
              // Personal Profile shortcut button on Tablet & Desktop
              if (screenWidth >= 600)
                IconButton(
                  icon: Icon(
                    Icons.person_outline,
                    color: colorScheme.primary,
                    size: 22,
                  ),
                  tooltip: LocaleKeys.profileNavTitle.tr(),
                  onPressed: () {
                    if (!_checkAuth(context)) return;
                    if (onOpenProfile != null) {
                      onOpenProfile!();
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProfileScreen(
                            onProfileUpdated: controller.syncWithCloud,
                            onSignOut: controller.handleSignOut,
                            onAccountDeleted: controller.handleSignOut,
                          ),
                        ),
                      );
                    }
                  },
                ),
              // Bulletproof Cloud Sync / Guest Status Indicator
              BouncyButton(
                onTap: isGuest
                    ? () => AuthGuardModal.show(context, onAuthSuccess: controller.syncWithCloud)
                    : () => controller.syncWithCloud(),
                child: PulsingBadge(
                  glowColor: _getSyncBadgeBorder(isGuest, controller.syncStatus),
                  maxScale: 1.04,
                  animate: controller.syncStatus == SyncStatus.syncing,
                  child: Container(
                    margin: EdgeInsets.only(right: isVeryNarrow ? 8 : 16),
                    padding: EdgeInsets.symmetric(
                      horizontal: isVeryNarrow ? 7 : 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _getSyncBadgeBg(isGuest, controller.syncStatus),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _getSyncBadgeBorder(isGuest, controller.syncStatus),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildSyncIcon(isGuest, controller.syncStatus),
                        if (screenWidth >= 480) ...[
                          const SizedBox(width: 5),
                          Text(
                            _getSyncBadgeText(isGuest, controller.syncStatus),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: _getSyncTextColor(isGuest, controller.syncStatus),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: AnimatedAuroraBackground(
            intensity: 0.75,
            child: RefreshIndicator(
              color: colorScheme.primary,
              backgroundColor: colorScheme.surface,
              onRefresh: controller.syncWithCloud,
              child: ResponsiveContainer(
                maxWidth: Responsive.contentMaxWidth(context),
                padding: EdgeInsets.symmetric(
                  horizontal: Responsive.isMobile(context) ? 0 : 16,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = Responsive.gridColumnsForWidth(constraints.maxWidth);
                    return CustomScrollView(
                  slivers: [
                // Guest Banner (when unauthenticated)
                if (isGuest)
                  SliverToBoxAdapter(
                    child: GestureDetector(
                      onTap: () => AuthGuardModal.show(context, onAuthSuccess: controller.syncWithCloud),
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              colorScheme.primary.withValues(alpha: 0.12),
                              AppColors.accentIndigo.withValues(alpha: 0.12),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline_rounded, color: colorScheme.primary, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                LocaleKeys.authGuardMessage.tr(),
                                style: TextStyle(fontSize: 12, color: colorScheme.onSurface),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: colorScheme.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                LocaleKeys.signIn.tr(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Header with Trash summary OR Progress summary & Active Period Filter Badge
                SliverToBoxAdapter(
                  child: isTrashView
                      ? _buildTrashHeaderCard(context, displayNotes.length)
                      : Container(
                          margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colorScheme.surface,
                            gradient: isDark
                                ? LinearGradient(
                                    colors: [
                                      colorScheme.surface,
                                      colorScheme.surfaceContainerHigh.withValues(alpha: 0.8),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: colorScheme.outlineVariant, width: 0.9),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            InkWell(
                                              onTap: isDesktop ? null : onOpenDrawer,
                                              borderRadius: BorderRadius.circular(8),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: colorScheme.primary.withValues(alpha: 0.14),
                                                  borderRadius: BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: colorScheme.primary.withValues(alpha: 0.4),
                                                    width: 0.8,
                                                  ),
                                                ),
                                                child: Text(
                                                  headerTitle,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: colorScheme.primary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                LocaleKeys.plannerSubtitle.tr(),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: colorScheme.onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          LocaleKeys.completedCount.tr(args: [
                                            '$completed',
                                            '$total',
                                          ]),
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Circular / Percent Badge
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: colorScheme.secondary.withValues(alpha: 0.15),
                                      border: Border.all(
                                        color: colorScheme.secondary.withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Text(
                                      '${(progress * 100).toInt()}%',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.secondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              // Progress bar
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 6,
                                  backgroundColor: colorScheme.surfaceContainerHigh,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    colorScheme.secondary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Prominent "+ Create New Plan" action button inside dashboard header
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () => _showAddEditDialog(context),
                                      icon: const Icon(Icons.add_task_rounded, size: 18),
                                      label: Text(
                                        LocaleKeys.createNewPlan.tr(),
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: colorScheme.primary,
                                        foregroundColor: colorScheme.onPrimary,
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  // Link to 365-Day Analytics
                                  InkWell(
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => YearlyDashboardScreen(controller: controller),
                                        ),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: colorScheme.primary.withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: colorScheme.primary.withValues(alpha: 0.25),
                                          width: 0.8,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.auto_graph_rounded,
                                            size: 16,
                                            color: colorScheme.primary,
                                          ),
                                          const SizedBox(width: 4),
                                          Icon(
                                            Icons.arrow_forward_ios_rounded,
                                            size: 11,
                                            color: colorScheme.primary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                ),

                // Dynamic Real Calendar Navigator Bar (when viewing a specific period in active mode)
                if (!isTrashView && controller.activePeriod != null && !isUncompletedTab)
                  SliverToBoxAdapter(
                    child: CalendarNavigatorBar(controller: controller),
                  ),

                // Sub-Tab Switcher: Active Plans vs Uncompleted Plans
                if (!isTrashView)
                  SliverToBoxAdapter(
                    child: _buildFilterTabsRow(context),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 8)),

                // Notes List or Empty State
                if (displayNotes.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isTrashView
                                    ? AppColors.accentRed.withValues(alpha: 0.12)
                                    : (isUncompletedTab
                                        ? colorScheme.secondary.withValues(alpha: 0.15)
                                        : colorScheme.surfaceContainer),
                                border: Border.all(
                                  color: isTrashView
                                      ? AppColors.accentRed.withValues(alpha: 0.35)
                                      : (isUncompletedTab
                                          ? colorScheme.secondary.withValues(alpha: 0.4)
                                          : colorScheme.outlineVariant),
                                ),
                              ),
                              child: Icon(
                                isTrashView
                                    ? Icons.delete_outline_rounded
                                    : (isUncompletedTab
                                        ? Icons.task_alt_rounded
                                        : Icons.assignment_outlined),
                                size: 48,
                                color: isTrashView
                                    ? AppColors.accentRed
                                    : (isUncompletedTab
                                        ? colorScheme.secondary
                                        : colorScheme.onSurfaceVariant),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isTrashView
                                  ? LocaleKeys.trashEmptyTitle.tr()
                                  : (isUncompletedTab
                                      ? LocaleKeys.noUncompletedPlans.tr()
                                      : LocaleKeys.emptyTasksTitle.tr()),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isTrashView
                                  ? LocaleKeys.trashEmptyDesc.tr()
                                  : (isUncompletedTab
                                      ? LocaleKeys.plannerSubtitle.tr()
                                      : LocaleKeys.emptyTasksDesc.tr()),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 20),
                            if (isTrashView)
                              ElevatedButton.icon(
                                onPressed: () =>
                                    controller.setPeriodType(controller.activePeriod),
                                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                                label: Text(
                                  controller.isAllPlansSelected
                                      ? LocaleKeys.allPlans.tr()
                                      : controller.activePeriod!.labelKey.tr(),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: colorScheme.primary,
                                  foregroundColor: colorScheme.onPrimary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              )
                            else if (isUncompletedTab)
                              ElevatedButton.icon(
                                onPressed: () =>
                                    controller.setFilterTab(PlanFilterTab.active),
                                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                                label: Text(LocaleKeys.allPlansTab.tr()),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: colorScheme.primary,
                                  foregroundColor: colorScheme.onPrimary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              )
                            else
                              ElevatedButton.icon(
                                onPressed: () => _showAddEditDialog(context),
                                icon: const Icon(Icons.add, size: 18),
                                label: Text(LocaleKeys.addTaskBtn.tr()),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: colorScheme.primary,
                                  foregroundColor: colorScheme.onPrimary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (columns > 1)
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, rowIndex) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var col = 0; col < columns; col++)
                              Expanded(
                                child: (rowIndex * columns + col) < displayNotes.length
                                    ? _buildPlanListCard(
                                        context,
                                        displayNotes[rowIndex * columns + col],
                                        rowIndex * columns + col,
                                        isTrashView,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                          ],
                        );
                      },
                      childCount: (displayNotes.length / columns).ceil(),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildPlanListCard(
                        context,
                        displayNotes[index],
                        index,
                        isTrashView,
                      ),
                      childCount: displayNotes.length,
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 80)),
              ],
            );
                  },
                ),
          ),
        ),
      ),
          floatingActionButton: isTrashView
              ? null
              : BouncyButton(
                  onTap: () => _showAddEditDialog(context),
                  child: FloatingActionButton.extended(
                    onPressed: () => _showAddEditDialog(context),
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    elevation: 4,
                    icon: const Icon(Icons.add_rounded, size: 22),
                    label: Text(
                      LocaleKeys.createNewPlan.tr(),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ),
        );
      },
    );
  }
}
