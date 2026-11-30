import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/localization/language_manager.dart';
import '../../core/localization/locale_keys.dart';
import 'country_flag_badge.dart';

/// Reusable dropdown button to switch between the 5 supported languages.
/// Displays a crisp vector country flag and active language label on both
/// Android mobile and Web across Dark and Light modes.
class LanguageDropdownButton extends StatefulWidget {
  final bool isExpanded;
  final bool showChevron;
  final bool compact;
  final EdgeInsetsGeometry? padding;

  const LanguageDropdownButton({
    super.key,
    this.isExpanded = false,
    this.showChevron = true,
    this.compact = false,
    this.padding,
  });

  @override
  State<LanguageDropdownButton> createState() => _LanguageDropdownButtonState();
}

class _LanguageDropdownButtonState extends State<LanguageDropdownButton> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final currentLocale = LanguageManager.watchLocale(context);
    final currentLang = LanguageManager.getLanguageItem(currentLocale);

    final bgColor = isDark
        ? colorScheme.surface.withValues(alpha: 0.85)
        : colorScheme.surface;
    final borderColor = colorScheme.outlineVariant;
    final textColor = colorScheme.onSurface;
    final iconColor = colorScheme.primary;

    final String buttonText = widget.isExpanded
        ? currentLang.nativeName
        : (widget.compact ? currentLang.compactCode : currentLang.buttonLabel);

    return Theme(
      data: theme.copyWith(
        popupMenuTheme: PopupMenuThemeData(
          color: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: colorScheme.outlineVariant,
              width: 1.2,
            ),
          ),
          elevation: 12,
          shadowColor: Colors.black.withValues(alpha: isDark ? 0.4 : 0.15),
        ),
      ),
      child: PopupMenuButton<LanguageItem>(
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        tooltip: '${LocaleKeys.languages.tr()}: ${currentLang.nativeName}',
        onOpened: () {
          setState(() => _isOpen = true);
        },
        onCanceled: () {
          setState(() => _isOpen = false);
        },
        onSelected: (LanguageItem item) async {
          setState(() => _isOpen = false);
          await context.setLocale(item.locale);
        },
        itemBuilder: (BuildContext ctx) {
          return LanguageManager.languages.map((item) {
            final isSelected =
                currentLocale.languageCode == item.locale.languageCode &&
                    currentLocale.scriptCode == item.locale.scriptCode;

            return PopupMenuItem<LanguageItem>(
              value: item,
              padding: EdgeInsets.zero,
              height: 46,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.primary.withValues(alpha: isDark ? 0.18 : 0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: isSelected
                      ? Border.all(
                          color: colorScheme.primary.withValues(alpha: 0.5),
                          width: 1,
                        )
                      : null,
                ),
                child: Row(
                  children: [
                    CountryFlagWidget(
                      languageCode: item.code,
                      width: 26,
                      height: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item.nativeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected
                              ? colorScheme.primary
                              : colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        Icons.check_rounded,
                        color: colorScheme.primary,
                        size: 18,
                      ),
                  ],
                ),
              ),
            );
          }).toList();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: widget.padding ??
              (widget.compact
                  ? const EdgeInsets.symmetric(horizontal: 7, vertical: 5)
                  : const EdgeInsets.symmetric(horizontal: 11, vertical: 7)),
          decoration: BoxDecoration(
            color: _isOpen
                ? colorScheme.primary.withValues(alpha: isDark ? 0.15 : 0.1)
                : bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isOpen ? colorScheme.primary : borderColor,
              width: _isOpen ? 1.4 : 1.0,
            ),
            boxShadow: _isOpen
                ? [
                    BoxShadow(
                      color: colorScheme.primary.withValues(alpha: 0.25),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize:
                widget.isExpanded ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: widget.isExpanded
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.language_rounded,
                    size: widget.compact ? 14 : 15,
                    color: _isOpen ? colorScheme.primary : iconColor,
                  ),
                  SizedBox(width: widget.compact ? 4 : 5),
                  CountryFlagWidget(
                    languageCode: currentLang.code,
                    width: 22,
                    height: 15,
                  ),
                  SizedBox(width: widget.compact ? 4 : 6),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: widget.isExpanded ? 150 : 96,
                    ),
                    child: Text(
                      buttonText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: widget.compact ? 11 : 12,
                        fontWeight: FontWeight.w600,
                        color: _isOpen ? colorScheme.primary : textColor,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.showChevron &&
                  (!widget.compact || widget.isExpanded)) ...[
                if (!widget.isExpanded) const SizedBox(width: 4),
                AnimatedRotation(
                  turns: _isOpen ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: _isOpen
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
