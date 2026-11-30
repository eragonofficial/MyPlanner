import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';

import 'core/localization/language_manager.dart';
import 'core/localization/locale_keys.dart';
import 'core/services/audio_player_service.dart';
import 'core/services/local_storage_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'core/utils/responsive.dart';
import 'features/auth/screens/auth_screen.dart';
import 'features/landing/landing_page.dart';
import 'features/planner/controllers/planner_controller.dart';
import 'features/planner/data/planner_repository.dart';
import 'features/planner/screens/planner_screen.dart';
import 'features/planner/screens/yearly_dashboard_screen.dart';
import 'features/pomodoro/controllers/pomodoro_controller.dart';
import 'features/pomodoro/screens/pomodoro_screen.dart';
import 'features/profile/profile_screen.dart';
import 'shared/widgets/app_drawer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  // Core services needed for initial frame cleanly
  final localStorage = await LocalStorageService.create();
  final themeController = await ThemeController.create();
  await SupabaseService.initialize();
  final audioPlayer = AudioPlayerService();

  // Initialize Repositories and Controllers (cached data renders immediately)
  final plannerRepository = PlannerRepository(localStorage);
  final plannerController = PlannerController(plannerRepository);
  final pomodoroController = PomodoroController(audioPlayer);

  runApp(
    EasyLocalization(
      supportedLocales: LanguageManager.supportedLocales,
      path: LanguageManager.path,
      fallbackLocale: LanguageManager.fallbackLocale,
      startLocale: LanguageManager.en,
      useOnlyLangCode: false,
      useFallbackTranslations: true,
      saveLocale: true,
      assetLoader: const WebSafeRootBundleAssetLoader(),
      child: MyPlannerApp(
        plannerController: plannerController,
        pomodoroController: pomodoroController,
        localStorage: localStorage,
        themeController: themeController,
      ),
    ),
  );

  // Defer notification engine setup until after the first frame renders
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    if (!kIsWeb) {
      await NotificationService().initialize();
      await NotificationService().requestPermissions();
    }
  });
}

class MyPlannerApp extends StatelessWidget {
  final PlannerController plannerController;
  final PomodoroController pomodoroController;
  final LocalStorageService localStorage;
  final ThemeController themeController;

  const MyPlannerApp({
    super.key,
    required this.plannerController,
    required this.pomodoroController,
    required this.localStorage,
    required this.themeController,
  });

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      controller: themeController,
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: themeController,
        builder: (context, themeMode, _) {
          return MaterialApp(
            title: LocaleKeys.appName.tr(),
            onGenerateTitle: (_) => LocaleKeys.appName.tr(),
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            home: MainShell(
              plannerController: plannerController,
              pomodoroController: pomodoroController,
              localStorage: localStorage,
            ),
          );
        },
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  final PlannerController plannerController;
  final PomodoroController pomodoroController;
  final LocalStorageService localStorage;

  const MainShell({
    super.key,
    required this.plannerController,
    required this.pomodoroController,
    required this.localStorage,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  MainModule _currentModule = MainModule.planner;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Cross-Platform Realtime Subscription (Web + Android)
    SupabaseService.subscribeToNotes(() {
      if (mounted) {
        widget.plannerController.syncWithCloud();
      }
    });

    // Auth State Changes (Safe Guest-to-Account merge on login)
    SupabaseService.authStateChanges?.listen((data) {
      if (mounted) {
        widget.plannerController.handleAuthChanged();
        if (!SupabaseService.isAuthenticated &&
            _currentModule == MainModule.profile) {
          _currentModule = MainModule.planner;
        }
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SupabaseService.unsubscribeRealtime();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Automatic background sync pull on app resume
    if (state == AppLifecycleState.resumed) {
      widget.plannerController.syncWithCloud();
    }
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _openAuthScreen(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AuthScreen(
          onAuthSuccess: () {
            widget.plannerController.handleAuthChanged();
            if (mounted) setState(() {});
          },
        ),
      ),
    );
  }

  void _switchModule(MainModule module) {
    setState(() {
      _currentModule = module;
    });
  }

  @override
  Widget build(BuildContext context) {
    LanguageManager.watchLocale(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: theme.scaffoldBackgroundColor,
      systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
    );

    // Website Behavior (kIsWeb): Unauthenticated users see the modern Landing Page
    if (kIsWeb && !SupabaseService.isAuthenticated) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlayStyle,
        child: LandingPage(
          onSignInPressed: () => _openAuthScreen(context),
        ),
      );
    }

    final isDesktop = Responsive.isDesktop(context);
    int moduleIndex;
    switch (_currentModule) {
      case MainModule.planner:
        moduleIndex = 0;
        break;
      case MainModule.pomodoro:
        moduleIndex = 1;
        break;
      case MainModule.dashboard:
        moduleIndex = 2;
        break;
      case MainModule.profile:
        moduleIndex = 3;
        break;
    }

    Widget buildSidebar({required bool isPermanent}) {
      return AppDrawer(
        currentModule: _currentModule,
        onSelectModule: _switchModule,
        activePeriod: widget.plannerController.activePeriod,
        onSelectPeriod: (period) {
          widget.plannerController.setPeriodType(period);
        },
        totalTasks: widget.plannerController.allNotes.length,
        getPeriodCount: (type) =>
            widget.plannerController.getCountForPeriod(type),
        isTrashSelected: widget.plannerController.isTrashView,
        onSelectTrash: () {
          widget.plannerController.openTrashView();
        },
        deletedTasksCount: widget.plannerController.deletedNotesCount,
        isPomodoroRunning: widget.pomodoroController.isRunning,
        isCloudOnline: widget.plannerController.isCloudSyncAvailable,
        syncStatus: widget.plannerController.syncStatus,
        onSyncNow: () =>
            widget.plannerController.syncWithCloud(showLoading: true),
        onSignOut: () => widget.plannerController.handleSignOut(),
        localStorage: widget.localStorage,
        onAuthChanged: () {
          widget.plannerController.syncWithCloud();
          setState(() {});
        },
        onOpenDashboard: () => _switchModule(MainModule.dashboard),
        isPermanentSidebar: isPermanent,
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: AnimatedBuilder(
        animation: Listenable.merge([widget.plannerController, widget.pomodoroController]),
        builder: (context, _) {
          final contentStack = IndexedStack(
            index: moduleIndex,
            children: [
              PlannerScreen(
                controller: widget.plannerController,
                onOpenDrawer: _openDrawer,
                onOpenProfile: () => _switchModule(MainModule.profile),
              ),
              PomodoroScreen(
                controller: widget.pomodoroController,
                onOpenDrawer: _openDrawer,
              ),
              YearlyDashboardScreen(
                controller: widget.plannerController,
                onOpenDrawer: _openDrawer,
                isEmbedded: true,
              ),
              ProfileScreen(
                key: ValueKey('profile_${SupabaseService.currentUserId ?? 'guest'}'),
                localStorage: widget.localStorage,
                onOpenDrawer: _openDrawer,
                isEmbedded: true,
                onProfileUpdated: () {
                  widget.plannerController.syncWithCloud();
                  if (mounted) setState(() {});
                },
                onSignOut: () {
                  widget.plannerController.handleSignOut();
                  if (mounted) {
                    setState(() => _currentModule = MainModule.planner);
                  }
                },
                onAccountDeleted: () {
                  widget.plannerController.handleSignOut();
                  if (mounted) {
                    setState(() => _currentModule = MainModule.planner);
                  }
                },
              ),
            ],
          );

          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: theme.scaffoldBackgroundColor,
            drawer: isDesktop ? null : buildSidebar(isPermanent: false),
            body: isDesktop
                ? Row(
                    children: [
                      buildSidebar(isPermanent: true),
                      Expanded(child: contentStack),
                    ],
                  )
                : contentStack,
          );
        },
      ),
    );
  }
}
