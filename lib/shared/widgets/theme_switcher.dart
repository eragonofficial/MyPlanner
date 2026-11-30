import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/localization/language_manager.dart';
import '../../core/localization/locale_keys.dart';
import '../../core/theme/theme_controller.dart';

/// Sleek 3-way theme mode switcher (**Auto (System)**, **Light**, **Dark**).
/// Renders a labeled segmented bar in the Drawer/Sidebar (`compact: false`,
/// `stacked: false`) and a compact 3-icon segmented bar in top `AppBar` /
/// navigation headers (`compact: true` or `stacked: true`).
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

  @override
  Widget build(BuildContext context) {
    LanguageManager.watchLocale(context);
    final controller = ThemeScope.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isVeryNarrow = MediaQuery.sizeOf(context).width < 360;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: controller,
      builder: (context, currentMode, _) {
        if (stacked || compact) {
          return _buildCompactSegmentedBar(
            controller: controller,
            currentMode: currentMode,
            colorScheme: colorScheme,
            isVeryNarrow: isVeryNarrow,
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
          final itemColor =
              isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant;

          return Expanded(
            child: Tooltip(
              message: opt.label,
              child: Material(
                type: MaterialType.transparency,
                borderRadius: BorderRadius.circular(9),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => controller.setThemeMode(opt.mode),
                  borderRadius: BorderRadius.circular(9),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colorScheme.primary.withValues(alpha: 0.18)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      border: isSelected
                          ? Border.all(
                              color: colorScheme.primary.withValues(alpha: 0.65),
                              width: 1.1,
                            )
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          opt.icon,
                          size: 16,
                          color: itemColor,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            opt.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: itemColor,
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
        }).toList(),
      ),
    );
  }

  Widget _buildCompactSegmentedBar({
    required ThemeController controller,
    required ThemeMode currentMode,
    required ColorScheme colorScheme,
    required bool isVeryNarrow,
  }) {
    final options = _themeOptions();

    return Container(
      padding: EdgeInsets.all(isVeryNarrow ? 2 : 3),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: colorScheme.outlineVariant, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((opt) {
          final isSelected = currentMode == opt.mode;
          final iconColor =
              isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant;

          return Tooltip(
            message: opt.label,
            child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(8),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => controller.setThemeMode(opt.mode),
                borderRadius: BorderRadius.circular(8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: EdgeInsets.all(isVeryNarrow ? 4 : 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colorScheme.primary.withValues(alpha: 0.18)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: isSelected
                        ? Border.all(
                            color: colorScheme.primary.withValues(alpha: 0.65),
                            width: 1.1,
                          )
                        : null,
                  ),
                  child: Icon(
                    opt.icon,
                    size: 16,
                    color: iconColor,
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
