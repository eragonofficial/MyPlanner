import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/localization/language_manager.dart';
import '../../core/localization/locale_keys.dart';
import '../../core/theme/theme_controller.dart';

/// Sleek 3-way theme mode switcher (**Avto / Tizim**, **Kunduzgi**, **Tungi**).
/// Renders a labeled segmented bar in the Drawer/Sidebar (`compact: false`,
/// `stacked: false`), a compact 3-icon bar (`compact: true`), or a vertically
/// stacked header button with dropdown menu (`stacked: true`) displaying explicit
/// left Material icons for every theme mode across Web and Android.
class ThemeSwitcher extends StatelessWidget {
  final bool compact;
  final bool stacked;

  const ThemeSwitcher({
    super.key,
    this.compact = false,
    this.stacked = false,
  });

  List<({ThemeMode mode, String label})> _themeOptions() => [
        (
          mode: ThemeMode.system,
          label: LocaleKeys.themeSystem.tr(),
        ),
        (
          mode: ThemeMode.light,
          label: LocaleKeys.themeLight.tr(),
        ),
        (
          mode: ThemeMode.dark,
          label: LocaleKeys.themeDark.tr(),
        ),
      ];

  String _activeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return LocaleKeys.themeLight.tr();
      case ThemeMode.dark:
        return LocaleKeys.themeDark.tr();
      case ThemeMode.system:
        return LocaleKeys.themeSystem.tr();
    }
  }

  /// Uses literal `Icon(...)` calls so release icon tree-shaking keeps every
  /// glyph intact on Web and Android.
  Icon _buildModeIcon(
    ThemeMode mode, {
    required double size,
    required Color color,
  }) {
    switch (mode) {
      case ThemeMode.system:
        return Icon(Icons.smartphone_rounded, size: size, color: color);
      case ThemeMode.light:
        return Icon(Icons.wb_sunny_rounded, size: size, color: color);
      case ThemeMode.dark:
        return Icon(Icons.nightlight_round, size: size, color: color);
    }
  }

  List<PopupMenuEntry<ThemeMode>> _buildPopupMenuItems({
    required ThemeMode currentMode,
    required ColorScheme colorScheme,
  }) {
    return _themeOptions().map((opt) {
      final isSelected = currentMode == opt.mode;
      final itemColor =
          isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant;

      return PopupMenuItem<ThemeMode>(
        value: opt.mode,
        child: Row(
          children: [
            _buildModeIcon(opt.mode, size: 18, color: itemColor),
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
    final isVeryNarrow = MediaQuery.sizeOf(context).width < 360;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: controller,
      builder: (context, currentMode, _) {
        if (stacked) {
          return _buildStackedHeaderSwitcher(
            controller: controller,
            currentMode: currentMode,
            colorScheme: colorScheme,
            isVeryNarrow: isVeryNarrow,
          );
        }

        if (compact) {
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

  Widget _buildStackedHeaderSwitcher({
    required ThemeController controller,
    required ThemeMode currentMode,
    required ColorScheme colorScheme,
    required bool isVeryNarrow,
  }) {
    final activeLabel = _activeLabel(currentMode);

    return PopupMenuButton<ThemeMode>(
      tooltip: '${LocaleKeys.themeLabel.tr()}: $activeLabel',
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
                _buildModeIcon(
                  currentMode,
                  size: 15,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 4),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isVeryNarrow ? 44 : 68,
                  ),
                  child: Text(
                    activeLabel,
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
                        _buildModeIcon(opt.mode, size: 18, color: itemColor),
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
                  child: _buildModeIcon(opt.mode, size: 18, color: iconColor),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
