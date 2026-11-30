import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/localization/locale_keys.dart';
import '../../core/theme/theme_controller.dart';

/// Sleek 3-way theme mode switcher (**Auto / System**, **Light**, **Dark**).
/// Renders a labeled segmented bar in the Drawer/Sidebar (`compact: false`)
/// and a compact navbar control on the Landing Page (`compact: true`).
class ThemeSwitcher extends StatelessWidget {
  final bool compact;

  const ThemeSwitcher({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final controller = ThemeScope.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: controller,
      builder: (context, currentMode, _) {
        if (compact) {
          final isNarrow = MediaQuery.sizeOf(context).width < 480;
          if (isNarrow) {
            return _buildCompactPopupMenu(
              context: context,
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

  Widget _buildFullSegmentedBar({
    required ThemeController controller,
    required ThemeMode currentMode,
    required ColorScheme colorScheme,
  }) {
    final options = [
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
    final options = [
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
    required BuildContext context,
    required ThemeController controller,
    required ThemeMode currentMode,
    required ColorScheme colorScheme,
  }) {
    IconData activeIcon;
    switch (currentMode) {
      case ThemeMode.light:
        activeIcon = Icons.light_mode_rounded;
        break;
      case ThemeMode.dark:
        activeIcon = Icons.dark_mode_rounded;
        break;
      case ThemeMode.system:
        activeIcon = Icons.brightness_auto_rounded;
        break;
    }

    final options = [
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

    return PopupMenuButton<ThemeMode>(
      tooltip: LocaleKeys.themeLabel.tr(),
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      onSelected: controller.setThemeMode,
      itemBuilder: (_) => options.map((opt) {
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
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.onSurface,
                  ),
                ),
              ),
              if (isSelected)
                Icon(Icons.check_rounded, size: 17, color: colorScheme.primary),
            ],
          ),
        );
      }).toList(),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Icon(activeIcon, size: 17, color: colorScheme.primary),
      ),
    );
  }
}
