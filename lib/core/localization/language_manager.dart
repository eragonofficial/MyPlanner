import 'dart:convert';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'locale_keys.dart';

/// Cache-busting Web translation loader that bypasses stale 1-year immutable
/// HTTP caches on existing browsers while falling back to the bundled asset loader.
class WebSafeRootBundleAssetLoader extends RootBundleAssetLoader {
  static const String _translationsVersion = '20261130v5';

  const WebSafeRootBundleAssetLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    if (kIsWeb) {
      final localePath = getLocalePath(path, locale);
      final normalizedPath =
          localePath.startsWith('/') ? localePath.substring(1) : localePath;
      final cacheBustUri = Uri.base.resolve(
        '/assets/$normalizedPath?v=$_translationsVersion',
      );
      try {
        final response =
            await http.get(cacheBustUri).timeout(const Duration(seconds: 5));
        if (response.statusCode == 200) {
          final decoded = json.decode(utf8.decode(response.bodyBytes));
          if (decoded is Map<String, dynamic>) {
            return decoded;
          }
        }
      } catch (_) {
        // Fallback cleanly to rootBundle below when offline or unavailable.
      }
    }
    return super.load(path, locale);
  }
}

class LanguageManager {
  static const String path = 'assets/translations';

  static const Locale uzLatn =
      Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn');
  static const Locale uzCyrl =
      Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl');
  static const Locale ru = Locale('ru');
  static const Locale en = Locale('en');
  static const Locale ko = Locale('ko');

  static const Locale fallbackLocale = en;

  static const List<Locale> supportedLocales = [
    uzLatn,
    uzCyrl,
    ru,
    en,
    ko,
  ];

  static final List<LanguageItem> languages = [
    const LanguageItem(
      locale: uzLatn,
      titleKey: LocaleKeys.langUzLatn,
      code: 'uz-Latn',
      flag: '🇺🇿',
      shortName: 'UZ (Latn)',
      compactCode: 'UZ',
      buttonLabel: "O'zbekcha",
      nativeName: "O'zbekcha (Lotin)",
    ),
    const LanguageItem(
      locale: uzCyrl,
      titleKey: LocaleKeys.langUzCyrl,
      code: 'uz-Cyrl',
      flag: '🇺🇿',
      shortName: 'ЎЗ (Кир)',
      compactCode: 'ЎЗ',
      buttonLabel: 'Ўзбекча',
      nativeName: 'Ўзбекча (Кирилл)',
    ),
    const LanguageItem(
      locale: ru,
      titleKey: LocaleKeys.langRu,
      code: 'ru',
      flag: '🇷🇺',
      shortName: 'RU',
      compactCode: 'RU',
      buttonLabel: 'Русский',
      nativeName: 'Русский',
    ),
    const LanguageItem(
      locale: en,
      titleKey: LocaleKeys.langEn,
      code: 'en',
      flag: '🇺🇸',
      shortName: 'EN',
      compactCode: 'EN',
      buttonLabel: 'English',
      nativeName: 'English',
    ),
    const LanguageItem(
      locale: ko,
      titleKey: LocaleKeys.langKo,
      code: 'ko',
      flag: '🇰🇷',
      shortName: 'KO',
      compactCode: 'KO',
      buttonLabel: '한국어',
      nativeName: '한국어',
    ),
  ];

  /// Subscribes the widget's [BuildContext] to locale and EasyLocalization
  /// updates so `.tr()` calls rebuild immediately on language change.
  static Locale watchLocale(BuildContext context) {
    final activeLocale = context.locale;
    Localizations.maybeLocaleOf(context);
    return activeLocale;
  }

  static LanguageItem getLanguageItem(Locale locale) {
    for (final item in languages) {
      if (item.locale.languageCode == locale.languageCode &&
          item.locale.scriptCode == locale.scriptCode) {
        return item;
      }
    }
    for (final item in languages) {
      if (item.locale.languageCode == locale.languageCode) {
        return item;
      }
    }
    return languages[3]; // Default English
  }
}

class LanguageItem {
  final Locale locale;
  final String titleKey;
  final String code;
  final String flag;
  final String shortName;
  final String compactCode;
  final String buttonLabel;
  final String nativeName;

  const LanguageItem({
    required this.locale,
    required this.titleKey,
    required this.code,
    required this.flag,
    required this.shortName,
    required this.compactCode,
    required this.buttonLabel,
    required this.nativeName,
  });
}
