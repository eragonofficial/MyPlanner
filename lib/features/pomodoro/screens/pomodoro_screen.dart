import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/language_manager.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/language_dropdown_button.dart';
import '../../../shared/widgets/theme_switcher.dart';
import '../../../shared/widgets/animated_aurora_background.dart';
import '../../../shared/widgets/bouncy_button.dart';
import '../../../shared/widgets/pulsing_badge.dart';
import '../../../shared/widgets/app_brand_logo.dart';
import '../controllers/pomodoro_controller.dart';
import '../models/pomodoro_state.dart';
import '../widgets/glass_card.dart';
import '../widgets/timer_display.dart';
import '../widgets/session_dots.dart';
import '../widgets/ambient_sound_bar.dart';

class PomodoroScreen extends StatefulWidget {
  final PomodoroController controller;
  final VoidCallback onOpenDrawer;

  const PomodoroScreen({
    super.key,
    required this.controller,
    required this.onOpenDrawer,
  });

  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen> {
  @override
  void initState() {
    super.initState();
    widget.controller.onAssetMissingNotice = _showAssetMissingNotice;
    widget.controller.onNotification = _showNotificationDialog;
    widget.controller.preloadSounds();
  }

  void _showAssetMissingNotice(String soundKey) {
    if (!mounted) return;
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: colorScheme.surface,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        content: Row(
          children: [
            Icon(Icons.info_outline, color: colorScheme.secondary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                LocaleKeys.soundMissingNotice.tr(args: [soundKey]),
                style: TextStyle(fontSize: 12, color: colorScheme.onSurface),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showNotificationDialog(String titleKey, String messageKey) {
    if (!mounted) return;
    final colorScheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colorScheme.secondary),
        ),
        title: Text(
          titleKey.tr(),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: colorScheme.secondary,
          ),
        ),
        content: Text(
          messageKey.tr(),
          style: TextStyle(color: colorScheme.onSurface),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.secondary,
              foregroundColor: colorScheme.onSecondary,
            ),
            child: Text(LocaleKeys.ok.tr()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    LanguageManager.watchLocale(context);
    final controller = widget.controller;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final currentSession = (controller.completedSessions + 1)
            .clamp(1, controller.targetSessions);
        final size = MediaQuery.sizeOf(context);
        final isDesktop = Responsive.isDesktop(context);
        final isCompactHeight = size.height < 680;
        final isVeryNarrow = size.width < 360;

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: AnimatedAuroraBackground(
            intensity: 0.9,
            child: Container(
              decoration: BoxDecoration(
                gradient: isDark
                    ? AppColors.darkNatureGradient
                    : AppColors.lightNatureGradient,
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    // Top App Bar with Drawer button, Title, Theme Switcher, and Language Dropdown
                    ResponsiveContainer(
                      maxWidth: Responsive.contentMaxWidth(context),
                      padding: EdgeInsets.symmetric(
                        horizontal: isVeryNarrow ? 10 : 16,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          if (!isDesktop)
                            IconButton(
                              icon: const Icon(Icons.menu_rounded, size: 26),
                              onPressed: widget.onOpenDrawer,
                            ),
                          AppBrandLogo(size: isVeryNarrow ? 26 : 30),
                          SizedBox(width: isVeryNarrow ? 8 : 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  LocaleKeys.pomodoroTitle.tr(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: isVeryNarrow ? 16 : 18,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                Text(
                                  LocaleKeys.pomodoroSubtitle.tr(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Language Selector Dropdown
                          LanguageDropdownButton(
                            compact: size.width < 380,
                            showChevron: size.width >= 420,
                            padding: isVeryNarrow
                                ? const EdgeInsets.symmetric(horizontal: 7, vertical: 5)
                                : null,
                          ),
                          SizedBox(width: isVeryNarrow ? 4 : 6),
                          // Vertically stacked 3-mode Theme Switcher beside Languages
                          const ThemeSwitcher(stacked: true),
                        ],
                      ),
                    ),

                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: ResponsiveContainer(
                          maxWidth: 820,
                          padding: EdgeInsets.symmetric(
                            horizontal: isDesktop ? 24 : 0,
                          ),
                          child: Column(
                            children: [
                              SizedBox(height: isCompactHeight ? 6 : 12),

                              // Mode Toggles (25+5 vs 50+10) & Session Selector
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isVeryNarrow ? 12 : 16,
                                ),
                                child: isVeryNarrow
                                    ? Column(
                                        children: [
                                          _buildModeSelector(controller),
                                          const SizedBox(height: 8),
                                          _buildSessionSelector(controller),
                                        ],
                                      )
                                    : Row(
                                        children: [
                                          Expanded(
                                            flex: 5,
                                            child: _buildModeSelector(controller),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            flex: 6,
                                            child: _buildSessionSelector(controller),
                                          ),
                                        ],
                                      ),
                              ),

                              SizedBox(height: isCompactHeight ? 10 : 18),

                              // Session Progress Visual Dots
                              SessionDots(
                                targetSessions: controller.targetSessions,
                                completedSessions: controller.completedSessions,
                                isRunning: controller.isRunning,
                                activeColor: controller.phase.color,
                              ),

                              SizedBox(height: isCompactHeight ? 12 : 24),

                              // Large Countdown Timer Display
                              TimerDisplay(
                                formattedTime: controller.formattedTime,
                                progress: controller.progress,
                                phase: controller.phase,
                                currentSession: currentSession,
                                totalSessions: controller.targetSessions,
                                isRunning: controller.isRunning && !controller.isPaused,
                              ),

                              SizedBox(height: isCompactHeight ? 16 : 32),

                              // Action Buttons: Play, Pause, Reset
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // Reset Button
                                    BouncyButton(
                                      onTap: controller.reset,
                                      child: IconButton.filledTonal(
                                        onPressed: controller.reset,
                                        iconSize: isCompactHeight ? 22 : 26,
                                        style: IconButton.styleFrom(
                                          backgroundColor: isDark
                                              ? AppColors.glassSurface
                                              : colorScheme.surfaceContainer,
                                          foregroundColor: colorScheme.onSurfaceVariant,
                                          padding: EdgeInsets.all(isCompactHeight ? 12 : 16),
                                        ),
                                        icon: const Icon(Icons.refresh_rounded),
                                      ),
                                    ),
                                    SizedBox(width: isVeryNarrow ? 16 : 24),

                                    // Main Play / Pause Button with living pulse
                                    BouncyButton(
                                      onTap: () {
                                        if (!controller.isRunning) {
                                          controller.start();
                                        } else if (controller.isPaused) {
                                          controller.resume();
                                        } else {
                                          controller.pause();
                                        }
                                      },
                                      child: PulsingBadge(
                                        glowColor: controller.phase.color,
                                        maxScale: 1.05,
                                        animate: controller.isRunning && !controller.isPaused,
                                        duration: const Duration(milliseconds: 2000),
                                        child: Container(
                                          width: isCompactHeight ? 64 : 76,
                                          height: isCompactHeight ? 64 : 76,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: controller.phase == PomodoroPhase.focus
                                                ? AppColors.focusGradient
                                                : AppColors.breakGradient,
                                            boxShadow: [
                                              BoxShadow(
                                                color: controller.phase.color.withValues(alpha: 0.45),
                                                blurRadius: 20,
                                                spreadRadius: 2,
                                              ),
                                            ],
                                          ),
                                          child: Icon(
                                            controller.isRunning && !controller.isPaused
                                                ? Icons.pause_rounded
                                                : Icons.play_arrow_rounded,
                                            size: isCompactHeight ? 34 : 40,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: isVeryNarrow ? 16 : 24),

                                    // Skip / Next session button
                                    BouncyButton(
                                      onTap: controller.isRunning
                                          ? () => controller.reset()
                                          : null,
                                      child: IconButton.filledTonal(
                                        onPressed: controller.isRunning
                                            ? () => controller.reset()
                                            : null,
                                        iconSize: isCompactHeight ? 22 : 26,
                                        style: IconButton.styleFrom(
                                          backgroundColor: isDark
                                              ? AppColors.glassSurface
                                              : colorScheme.surfaceContainer,
                                          foregroundColor: colorScheme.onSurfaceVariant,
                                          padding: EdgeInsets.all(isCompactHeight ? 12 : 16),
                                        ),
                                        icon: const Icon(Icons.skip_next_rounded),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: isCompactHeight ? 14 : 24),

                              // Bottom Ambient Nature Sound Bar
                              AmbientSoundBar(
                                activeSounds: controller.activeSounds,
                                onToggleSound: controller.toggleAmbientSound,
                                onClearAllSounds: controller.clearAllSounds,
                                volume: controller.volume,
                                onVolumeChanged: controller.setVolume,
                                isPaused: controller.isPaused,
                                isSoundBuffering: controller.isSoundBuffering,
                              ),

                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildModeSelector(PomodoroController controller) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return GlassCard(
      padding: const EdgeInsets.all(4),
      borderRadius: 14,
      child: Row(
        children: PomodoroTimerMode.values.map((mode) {
          final isSelected = controller.mode == mode;
          return Expanded(
            child: BouncyButton(
              onTap: () => controller.setMode(mode),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isDark
                          ? AppColors.glassSurfaceLight
                          : colorScheme.secondary.withValues(alpha: 0.14))
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: isSelected
                      ? Border.all(
                          color: colorScheme.secondary.withValues(alpha: 0.55),
                          width: 1,
                        )
                      : null,
                ),
                child: Text(
                  mode.labelKey.tr(),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? colorScheme.secondary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSessionSelector(PomodoroController controller) {
    final colorScheme = Theme.of(context).colorScheme;

    return GlassCard(
      padding: const EdgeInsets.all(4),
      borderRadius: 14,
      child: Row(
        children: [1, 2, 3, 4].map((count) {
          final isSelected = controller.targetSessions == count;
          return Expanded(
            child: BouncyButton(
              onTap: () => controller.setTargetSessions(count),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.secondary.withValues(alpha: 0.18)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: isSelected
                      ? Border.all(
                          color: colorScheme.secondary,
                          width: 1,
                        )
                      : null,
                ),
                child: Text(
                  '${count}S',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? colorScheme.secondary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
