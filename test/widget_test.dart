import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:my_planner_app/core/localization/language_manager.dart';
import 'package:my_planner_app/core/localization/locale_keys.dart';
import 'package:my_planner_app/core/theme/app_theme.dart';
import 'package:my_planner_app/core/theme/theme_controller.dart';
import 'package:my_planner_app/shared/widgets/app_drawer.dart';
import 'package:my_planner_app/shared/widgets/language_dropdown_button.dart';
import 'package:my_planner_app/shared/widgets/theme_switcher.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('All 5 JSON translation files parse cleanly and have required keys', () async {
    final expectedTranslations = <String, Map<String, String>>{
      'assets/translations/uz-Latn.json': {
        LocaleKeys.profileNavTitle: 'Shaxsiy profil',
        LocaleKeys.deletedPlans: 'Tashlangan rejalar',
        LocaleKeys.profileEditBtn: 'Tahrirlash',
        LocaleKeys.profileFullName: 'Ism va familiya',
        LocaleKeys.profileCustomId: 'Unikal ID raqam',
        LocaleKeys.profilePhoneNumber: 'Telefon raqami',
        LocaleKeys.profileNotSet: 'Kiritilmagan',
        LocaleKeys.profileTelegramStatus: 'Telegram holati',
        LocaleKeys.profileTelegramLinked: 'Ulangan',
        LocaleKeys.profileAccountActions: 'Hisob boshqaruvi',
        LocaleKeys.dailyReminderTitle: 'Bildirishnomalar',
        LocaleKeys.contactPhoneLabel: 'Aloqa uchun',
      },
      'assets/translations/uz-Cyrl.json': {
        LocaleKeys.profileNavTitle: 'Шахсий профиль',
        LocaleKeys.deletedPlans: 'Ташланган режалар',
        LocaleKeys.profileEditBtn: 'Таҳрирлаш',
        LocaleKeys.profileFullName: 'Исм ва фамилия',
        LocaleKeys.profileCustomId: 'Уникал ID рақам',
        LocaleKeys.profilePhoneNumber: 'Телефон рақами',
        LocaleKeys.profileNotSet: 'Киритилмаган',
        LocaleKeys.profileTelegramStatus: 'Telegram ҳолати',
        LocaleKeys.profileTelegramLinked: 'Уланган',
        LocaleKeys.profileAccountActions: 'Ҳисоб бошқаруви',
        LocaleKeys.dailyReminderTitle: 'Билдиришномалар',
        LocaleKeys.contactPhoneLabel: 'Алоқа учун',
      },
      'assets/translations/ru.json': {
        LocaleKeys.profileNavTitle: 'Профиль',
        LocaleKeys.deletedPlans: 'Удалённые планы',
        LocaleKeys.profileEditBtn: 'Редактировать',
        LocaleKeys.profileFullName: 'Имя и фамилия',
        LocaleKeys.profileCustomId: 'Уникальный ID',
        LocaleKeys.profilePhoneNumber: 'Номер телефона',
        LocaleKeys.profileNotSet: 'Не указано',
        LocaleKeys.profileTelegramStatus: 'Статус Telegram',
        LocaleKeys.profileTelegramLinked: 'Подключено',
        LocaleKeys.profileAccountActions: 'Управление аккаунтом',
        LocaleKeys.dailyReminderTitle: 'Уведомления',
        LocaleKeys.contactPhoneLabel: 'Телефон поддержки',
      },
      'assets/translations/en.json': {
        LocaleKeys.profileNavTitle: 'Profile',
        LocaleKeys.deletedPlans: 'Deleted Plans',
        LocaleKeys.profileEditBtn: 'Edit',
        LocaleKeys.profileFullName: 'Full Name',
        LocaleKeys.profileCustomId: 'Unique ID',
        LocaleKeys.profilePhoneNumber: 'Phone Number',
        LocaleKeys.profileNotSet: 'Not set',
        LocaleKeys.profileTelegramStatus: 'Telegram Status',
        LocaleKeys.profileTelegramLinked: 'Linked',
        LocaleKeys.profileAccountActions: 'Account Actions',
        LocaleKeys.dailyReminderTitle: 'Notifications',
        LocaleKeys.contactPhoneLabel: 'Phone Support',
      },
      'assets/translations/ko.json': {
        LocaleKeys.profileNavTitle: '프로필',
        LocaleKeys.deletedPlans: '삭제된 계획',
        LocaleKeys.profileEditBtn: '수정',
        LocaleKeys.profileFullName: '이름',
        LocaleKeys.profileCustomId: '고유 ID',
        LocaleKeys.profilePhoneNumber: '전화번호',
        LocaleKeys.profileNotSet: '미설정',
        LocaleKeys.profileTelegramStatus: '텔레그램 상태',
        LocaleKeys.profileTelegramLinked: '연결됨',
        LocaleKeys.profileAccountActions: '계정 관리',
        LocaleKeys.dailyReminderTitle: '알림',
        LocaleKeys.contactPhoneLabel: '전화 문의',
      },
    };

    for (final entry in expectedTranslations.entries) {
      final raw = await rootBundle.loadString(entry.key);
      final map = json.decode(raw) as Map<String, dynamic>;
      for (final kv in entry.value.entries) {
        expect(map[kv.key], kv.value, reason: '${entry.key} -> ${kv.key}');
      }
    }
  });

  test('LanguageManager resolves all 5 supported locales accurately', () {
    expect(LanguageManager.getLanguageItem(LanguageManager.uzLatn).buttonLabel, "O'zbekcha");
    expect(LanguageManager.getLanguageItem(LanguageManager.uzLatn).nativeName, "O'zbekcha (Lotin)");

    expect(LanguageManager.getLanguageItem(LanguageManager.uzCyrl).buttonLabel, 'Ўзбекча');
    expect(LanguageManager.getLanguageItem(LanguageManager.uzCyrl).nativeName, 'Ўзбекча (Кирилл)');

    expect(LanguageManager.getLanguageItem(LanguageManager.ru).buttonLabel, 'Русский');
    expect(LanguageManager.getLanguageItem(LanguageManager.ru).nativeName, 'Русский');

    expect(LanguageManager.getLanguageItem(LanguageManager.en).buttonLabel, 'English');
    expect(LanguageManager.getLanguageItem(LanguageManager.en).nativeName, 'English');

    expect(LanguageManager.getLanguageItem(LanguageManager.ko).buttonLabel, '한국어');
    expect(LanguageManager.getLanguageItem(LanguageManager.ko).nativeName, '한국어');
  });

  testWidgets('LanguageDropdownButton shows active language and updates UI immediately across locales', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: LanguageManager.supportedLocales,
        path: LanguageManager.path,
        fallbackLocale: LanguageManager.fallbackLocale,
        startLocale: LanguageManager.uzLatn,
        useOnlyLangCode: false,
        saveLocale: false,
        assetLoader: const WebSafeRootBundleAssetLoader(),
        child: Builder(
          builder: (context) {
            return MaterialApp(
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              home: Builder(
                builder: (innerCtx) {
                  LanguageManager.watchLocale(innerCtx);
                  return Scaffold(
                    appBar: AppBar(
                      actions: const [
                        Center(child: LanguageDropdownButton()),
                      ],
                    ),
                    body: Column(
                      children: [
                        Text(LocaleKeys.profileNavTitle.tr()),
                        Text(LocaleKeys.deletedPlans.tr()),
                        Text(LocaleKeys.dailyReminderTitle.tr()),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );

    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    // Active language displays on button and body uses uz-Latn translations.
    expect(find.text("O'zbekcha"), findsOneWidget);
    expect(find.text('Shaxsiy profil'), findsOneWidget);
    expect(find.text('Tashlangan rejalar'), findsOneWidget);
    expect(find.text('Bildirishnomalar'), findsOneWidget);

    // Open dropdown menu -> all 5 explicit options appear.
    await tester.tap(find.byType(LanguageDropdownButton));
    await tester.pumpAndSettle();

    expect(find.text("O'zbekcha (Lotin)"), findsOneWidget);
    expect(find.text('Ўзбекча (Кирилл)'), findsOneWidget);
    expect(find.text('Русский'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('한국어'), findsOneWidget);

    // Select Russian -> entire UI updates immediately.
    await tester.tap(find.text('Русский'));
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Русский'), findsOneWidget);
    expect(find.text('Профиль'), findsOneWidget);
    expect(find.text('Удалённые планы'), findsOneWidget);
    expect(find.text('Уведомления'), findsOneWidget);
  });

  testWidgets('AppDrawer renders trash icon, single-line notifications label, and profile at bottom', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    final themeController = ThemeController(ThemeMode.dark);

    await tester.pumpWidget(
      ThemeScope(
        controller: themeController,
        child: EasyLocalization(
          supportedLocales: LanguageManager.supportedLocales,
          path: LanguageManager.path,
          fallbackLocale: LanguageManager.fallbackLocale,
          startLocale: LanguageManager.uzLatn,
          useOnlyLangCode: false,
          saveLocale: false,
          assetLoader: const WebSafeRootBundleAssetLoader(),
          child: Builder(
            builder: (context) {
              return MaterialApp(
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                locale: context.locale,
                home: Scaffold(
                  body: AppDrawer(
                    currentModule: MainModule.planner,
                    onSelectModule: (_) {},
                    activePeriod: null,
                    onSelectPeriod: (_) {},
                    totalTasks: 4,
                    getPeriodCount: (_) => 1,
                    isTrashSelected: false,
                    onSelectTrash: () {},
                    deletedTasksCount: 2,
                    isPomodoroRunning: false,
                    isCloudOnline: false,
                    isPermanentSidebar: true,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    // Verify Trash icon & label exist.
    expect(find.text('Tashlangan rejalar'), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);

    // Verify Notifications label is single-line with ellipsis overflow.
    final notifFinder = find.text('Bildirishnomalar');
    expect(notifFinder, findsOneWidget);
    final notifText = tester.widget<Text>(notifFinder);
    expect(notifText.maxLines, 1);
    expect(notifText.overflow, TextOverflow.ellipsis);

    // Verify Profile item sits below Notifications in vertical sidebar order.
    final profileFinder = find.text('Shaxsiy profil');
    expect(profileFinder, findsOneWidget);
    expect(find.byIcon(Icons.person_outline), findsOneWidget);

    final notifY = tester.getTopLeft(notifFinder).dy;
    final profileY = tester.getTopLeft(profileFinder).dy;
    expect(profileY, greaterThan(notifY));
  });

  testWidgets('ThemeSwitcher renders 3 explicit icons right of LanguageDropdownButton and updates ThemeController', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    final themeController = ThemeController(ThemeMode.system);

    await tester.pumpWidget(
      ThemeScope(
        controller: themeController,
        child: EasyLocalization(
          supportedLocales: LanguageManager.supportedLocales,
          path: LanguageManager.path,
          fallbackLocale: LanguageManager.fallbackLocale,
          startLocale: LanguageManager.uzLatn,
          useOnlyLangCode: false,
          saveLocale: false,
          assetLoader: const WebSafeRootBundleAssetLoader(),
          child: Builder(
            builder: (context) {
              return MaterialApp(
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                locale: context.locale,
                home: Scaffold(
                  appBar: AppBar(
                    actions: const [
                      Center(child: LanguageDropdownButton()),
                      SizedBox(width: 6),
                      Center(child: ThemeSwitcher(stacked: true)),
                    ],
                  ),
                  body: const Center(child: ThemeSwitcher(compact: true)),
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    // Language switcher stays to the LEFT of ThemeSwitcher inside the AppBar.
    final langX = tester.getTopLeft(find.byType(LanguageDropdownButton)).dx;
    final appBarThemeSwitcher = find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(ThemeSwitcher),
    );
    final themeX = tester.getTopLeft(appBarThemeSwitcher).dx;
    expect(themeX, greaterThan(langX));

    // All 3 explicit icons appear in both stacked and compact switchers with size 16 and non-null color.
    for (final iconData in [
      Icons.brightness_auto_rounded,
      Icons.light_mode_rounded,
      Icons.dark_mode_rounded,
    ]) {
      final matches = tester.widgetList<Icon>(find.byIcon(iconData)).toList();
      expect(matches.length, 2, reason: 'Expected $iconData in stacked and compact switchers');
      for (final icon in matches) {
        expect(icon.size, 16);
        expect(icon.color, isNotNull);
      }
    }

    // Tooltips use exact uz-Latn labels.
    expect(find.byTooltip('Avto (Tizim)'), findsNWidgets(2));
    expect(find.byTooltip('Kunduzgi'), findsNWidgets(2));
    expect(find.byTooltip('Tungi'), findsNWidgets(2));

    // Tapping Light, Dark, and System updates ThemeController immediately.
    await tester.tap(find.byIcon(Icons.light_mode_rounded).first);
    await tester.pumpAndSettle();
    expect(themeController.value, ThemeMode.light);

    await tester.tap(find.byIcon(Icons.dark_mode_rounded).first);
    await tester.pumpAndSettle();
    expect(themeController.value, ThemeMode.dark);

    await tester.tap(find.byIcon(Icons.brightness_auto_rounded).first);
    await tester.pumpAndSettle();
    expect(themeController.value, ThemeMode.system);
  });
}
