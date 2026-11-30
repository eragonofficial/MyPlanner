import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/localization/language_manager.dart';
import '../../core/localization/locale_keys.dart';
import '../../core/theme/theme_controller.dart';

/// Sleek 3-way theme mode switcher (**Auto / System**, **Light**, **Dark**).
/// Renders a labeled segmented bar in the Drawer/Sidebar (`compact: false`),
/// a compact header bar selector (`compact: true`), or a vertically stacked
/// 2-line pill designed for mobile & web `AppBar`s (`stacked: true`).
class ThemeSwitcher extends StatelessWidget {
  final bool compact;
  final bool stacked;

  const ThemeSwitcher({
    super.key,
    this.compact = false,
    this.stacked = false,
  });

  List<({ThemeMode mode, IconData icon, String label})> _themeOptions() => [
        (
          mode: ThemeMode.system,
          icon: Icons.brightness_auto_rounded,
          label: LocaleKeys.themeSystem.tr(),
        ),
        (
          mode: ThemeMode.light,
          icon: Icons.light_mode_rounded,
          label: LocaleKeys.themeLight.tr(),
        ),
        (
          mode: ThemeMode.dark,
          icon: Icons.dark_mode_rounded,
          label: LocaleKeys.themeDark.tr(),
        ),
      ];

  ({IconData icon, String label}) _activeMeta(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return (
          icon: Icons.light_mode_rounded,
          label: LocaleKeys.themeLight.tr(),
        );
      case ThemeMode.dark:
        return (
          icon: Icons.dark_mode_rounded,
          label: LocaleKeys.themeDark.tr(),
        );
      case ThemeMode.system:
        return (
          icon: Icons.brightness_auto_rounded,
          label: LocaleKeys.themeSystem.tr(),
        );
    }
  }

  List<PopupMenuEntry<ThemeMode>> _buildPopupMenuItems({
    required ThemeMode currentMode,
    required ColorScheme colorScheme,
  }) {
    return _themeOptions().map((opt) {
      final isSelected = currentMode == opt.mode;
      return PopupMenuItem<ThemeMode>(
        value: opt.mode,
        child: Row(
          children: [
            Icon(
              opt.icon,
              size: 18,
              color: isSelected
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                opt.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color:
                      isSelected ? colorScheme.primary : colorScheme.onSurface,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check_rounded, size: 17, color: colorScheme.primary),
          ],
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    LanguageManager.watchLocale(context);
    final controller = ThemeScope.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: controller,
      builder: (context, currentMode, _) {
        if (stacked) {
          return _buildStackedHeaderSwitcher(
            context: context,
            controller: controller,
            currentMode: currentMode,
            colorScheme: colorScheme,
          );
        }

        if (compact) {
          final isNarrow = MediaQuery.sizeOf(context).width < 480;
          if (isNarrow) {
            return _buildCompactPopupMenu(
              controller: controller,
              currentMode: currentMode,
              colorScheme: colorScheme,
            );
          }
          return _buildCompactSegmentedBar(
            controller: controller,
            currentMode: currentMode,
            colorScheme: colorScheme,
          );
        }

        return _buildFullSegmentedBar(
          controller: controller,
          currentMode: currentMode,
          colorScheme: colorScheme,
        );
      },
    );
  }

  Widget _buildStackedHeaderSwitcher({
    required BuildContext context,
    required ThemeController controller,
    required ThemeMode currentMode,
    required ColorScheme colorScheme,
  }) {
    final isVeryNarrow = MediaQuery.sizeOf(context).width < 360;
    final activeMeta = _activeMeta(currentMode);

    return PopupMenuButton<ThemeMode>(
      tooltip: '${LocaleKeys.themeLabel.tr()}: ${activeMeta.label}',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      onSelected: controller.setThemeMode,
      itemBuilder: (_) => _buildPopupMenuItems(
        currentMode: currentMode,
        colorScheme: colorScheme,
      ),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isVeryNarrow ? 6 : 8,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: colorScheme.outlineVariant, width: 1.0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  LocaleKeys.themeLabel.tr(),
                  style: TextStyle(
                    fontSize: 9,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 11,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(activeMeta.icon, size: 13, color: colorScheme.primary),
                const SizedBox(width: 3),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isVeryNarrow ? 44 : 66,
                  ),
                  child: Text(
                    activeMeta.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.1,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullSegmentedBar({
    required ThemeController controller,
    required ThemeMode currentMode,
    required ColorScheme colorScheme,
  }) {
    final options = _themeOptions();

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant, width: 1.0),
      ),
      child: Row(
        children: options.map((opt) {
          final isSelected = currentMode == opt.mode;
          return Expanded(
            child: Tooltip(
              message: opt.label,
              child: InkWell(
                onTap: () => controller.setThemeMode(opt.mode),
                borderRadius: BorderRadius.circular(9),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colorScheme.primary.withValues(alpha: 0.16)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    border: isSelected
                        ? Border.all(
                            color: colorScheme.primary.withValues(alpha: 0.55),
                            width: 1.0,
                          )
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        opt.icon,
                        size: 14,
                        color: isSelected
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          opt.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected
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
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCompactSegmentedBar({
    required ThemeController controller,
    required ThemeMode currentMode,
    required ColorScheme colorScheme,
  }) {
    final options = _themeOptions();

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: colorScheme.outlineVariant, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((opt) {
          final isSelected = currentMode == opt.mode;
          return Tooltip(
            message: opt.label,
            child: InkWell(
              onTap: () => controller.setThemeMode(opt.mode),
              borderRadius: BorderRadius.circular(8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.primary.withValues(alpha: 0.16)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: isSelected
                      ? Border.all(
                          color: colorScheme.primary.withValues(alpha: 0.5),
                        )
                      : null,
                ),
                child: Icon(
                  opt.icon,
                  size: 16,
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCompactPopupMenu({
    required ThemeController controller,
    required ThemeMode currentMode,
    required ColorScheme colorScheme,
  }) {
    final activeMeta = _activeMeta(currentMode);

    return PopupMenuButton<ThemeMode>(
      tooltip: LocaleKeys.themeLabel.tr(),
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      onSelected: controller.setThemeMode,
      itemBuilder: (_) => _buildPopupMenuItems(
        currentMode: currentMode,
        colorScheme: colorScheme,
      ),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Icon(activeMeta.icon, size: 17, color: colorScheme.primary),
      ),
    );
  }
}
