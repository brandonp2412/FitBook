import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:fit_book/bottom_nav.dart';
import 'package:fit_book/crash_logger.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/database/failed_migrations_page.dart';
import 'package:fit_book/diary/diary_page.dart';
import 'package:fit_book/diary/diary_state.dart';
import 'package:fit_book/diary/repeat_entries.dart';
import 'package:fit_book/food/food_page.dart';
import 'package:fit_book/graph_page.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/logging.dart';
import 'package:fit_book/reminders.dart';
import 'package:fit_book/settings/automatic_backup.dart';
import 'package:fit_book/settings/navigation_animation.dart';
import 'package:fit_book/settings/settings_page.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:fit_book/settings/whats_new.dart';
import 'package:fit_book/utils.dart';
import 'package:fit_book/update_notice.dart';
import 'package:fit_book/weight/weight_page.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

final ValueNotifier<int> dbVersion = ValueNotifier<int>(0);
AppDatabase _db = AppDatabase();

AppDatabase get db => _db;

set db(AppDatabase value) {
  _db = value;
  dbVersion.value++;
}

MethodChannel androidChannel = const MethodChannel(
  "com.presley.fit_book/android",
);

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      await CrashLogger.install(fileName: 'fitbook-crash.log');
      installTalkerErrorHandlers();
      talker.info('Starting FitBook');
      await startApp();
    },
    (error, stack) {
      talker.handle(error, stack, 'Uncaught zone error');
      CrashLogger.instance?.record(error, stack, context: 'zone');
    },
  );
}

/// Android runs this in a headless engine so that only the app's own SQLite
/// library ever opens the live database file.
@pragma('vm:entry-point')
Future<void> automaticBackupMain() => automaticBackupEntryPoint();

Future<void> startApp() async {
  Setting settings;
  try {
    settings = await (db.settings.select()).getSingle();
  } catch (error, stack) {
    talker.handle(error, stack, 'Unable to load database');
    return runApp(
      FailedMigrationsPage(error: error, onRetry: retryDatabase),
    );
  }

  final state = SettingsState(settings);
  talker.info('Loaded application settings');

  // Notification taps must be registered in the UI isolate, including
  // launches from a terminated state and when reminders are now disabled.
  try {
    await initializeReminderNotificationNavigation();
  } catch (error, stack) {
    talker.handle(
      error,
      stack,
      'Unable to initialize notification routing',
    );
  }

  if (!kIsWeb &&
      Platform.isAndroid &&
      settings.automaticBackups &&
      settings.backupPath != null) {
    unawaited(
      androidChannel.invokeMethod('scheduleBackups').catchError((
        Object error,
        StackTrace stack,
      ) {
        talker.handle(error, stack, 'Unable to schedule automatic backups');
      }),
    );
  }

  // Configure background checks without delaying the first frame.
  unawaited(
    (settings.reminders ? setupReminders : cancelReminders)().catchError((
      Object error,
      StackTrace stack,
    ) {
      talker.handle(error, stack, 'Unable to configure meal reminders');
    }),
  );

  runApp(appProviders(state));

  try {
    final pkgInfo = await PackageInfo.fromPlatform();
    OpenFoodAPIConfiguration.userAgent = UserAgent(
      name: '${pkgInfo.appName}/${pkgInfo.version} (brandon@presley.nz)',
      url: 'https://github.com/brandonp2412/FitBook',
    );
    OpenFoodAPIConfiguration.globalUser = User(
      userId: state.value.offLogin ?? '',
      password: state.value.offPassword ?? '',
    );
    talker.info('Configured Open Food Facts client for ${pkgInfo.version}');
  } catch (error, stackTrace) {
    talker.handle(
      error,
      stackTrace,
      'Unable to configure Open Food Facts client',
    );
  }
}

Future<void> retryDatabase() async {
  try {
    await db.close();
  } catch (error, stack) {
    talker.handle(error, stack, 'Unable to close failed database');
  }
  db = AppDatabase();
  await startApp();
}

Widget appProviders(SettingsState state) => MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => state),
        ChangeNotifierProvider(create: (context) => DiaryState()),
      ],
      child: const App(),
    );

class App extends StatelessWidget {
  const App({super.key});

  Brightness _getCurrentBrightness(Setting settings, BuildContext context) {
    if (settings.themeMode == 'ThemeMode.dark' ||
        settings.themeMode == 'ThemeMode.amoled') {
      return Brightness.dark;
    }
    if (settings.themeMode == 'ThemeMode.system') {
      return MediaQuery.of(context).platformBrightness;
    }
    return Brightness.light;
  }

  void _setSystemUIStyle(Brightness brightness) {
    final iconBrightness =
        brightness == Brightness.dark ? Brightness.light : Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarIconBrightness: iconBrightness,
        systemNavigationBarIconBrightness: iconBrightness,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsState>().value;

    final defaultTheme = ColorScheme.fromSeed(seedColor: Colors.blue);
    final defaultDark = ColorScheme.fromSeed(
      seedColor: Colors.blue,
      brightness: Brightness.dark,
    );

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final currentBrightness = _getCurrentBrightness(settings, context);
        _setSystemUIStyle(currentBrightness);

        return MaterialApp(
          onGenerateTitle: (context) => context.l10n.appTitle,
          debugShowCheckedModeBanner: false,
          locale: localeFromPreference(settings.locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          localeListResolutionCallback: resolveAppLocale,
          theme: ThemeData(
            colorScheme: settings.systemColors ? lightDynamic : defaultTheme,
            fontFamily: 'Manrope',
            popupMenuTheme: const PopupMenuThemeData(
              menuPadding: EdgeInsets.zero,
            ),
            useMaterial3: true,
            sliderTheme: const SliderThemeData(
              trackHeight: 3,
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: RoundSliderOverlayShape(overlayRadius: 14),
            ),
            pageTransitionsTheme: navigationTransitionsTheme(
              settings.navigationAnimation,
            ),
          ),
          darkTheme: ThemeData(
            colorScheme:
                (settings.systemColors ? darkDynamic : defaultDark)?.copyWith(
              surface: settings.themeMode == 'ThemeMode.amoled'
                  ? Colors.black
                  : null,
            ),
            fontFamily: 'Manrope',
            useMaterial3: true,
            sliderTheme: const SliderThemeData(
              trackHeight: 3,
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: RoundSliderOverlayShape(overlayRadius: 14),
            ),
            popupMenuTheme: const PopupMenuThemeData(
              menuPadding: EdgeInsets.zero,
            ),
            inputDecorationTheme: const InputDecorationTheme(
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
            pageTransitionsTheme: navigationTransitionsTheme(
              settings.navigationAnimation,
            ),
          ),
          themeMode: settings.themeMode == 'ThemeMode.amoled'
              ? ThemeMode.dark
              : ThemeMode.values.byName(
                  settings.themeMode.replaceAll('ThemeMode.', ''),
                ),
          home: const HomePage(),
        );
      },
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  Timer? _repeatTimer;

  void _refreshRepeats() {
    _repeatTimer?.cancel();
    unawaited(
      materializeRepeatEntries(db).catchError((Object error, StackTrace stack) {
        talker.handle(
          error,
          stack,
          'Unable to materialize recurring diary entries',
        );
      }),
    );
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _repeatTimer = Timer(tomorrow.difference(now), _refreshRepeats);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshRepeats();
  }

  final _pageController = PageController();
  final _diaryPageKey = GlobalKey<DiaryPageState>();
  var _currentIndex = 0;
  var _diaryNavigationScheduled = false;

  Widget _pageForTab(String tab) {
    switch (tab) {
      case 'DiaryPage':
        return DiaryPage(key: _diaryPageKey);
      case 'GraphPage':
        return const GraphPage();
      case 'FoodPage':
        return const FoodPage();
      case 'WeightPage':
        return const WeightPage();
      default:
        return Builder(
          builder: (context) => ErrorWidget(context.l10n.invalidTabSettings),
        );
    }
  }

  Widget _buildTabPage(String tab, int index) {
    return RepaintBoundary(child: _pageForTab(tab));
  }

  void _onDiaryReminderTap() {
    if (!openDiaryFromReminder.value || _diaryNavigationScheduled) return;
    _diaryNavigationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _diaryNavigationScheduled = false;
      if (!mounted || !openDiaryFromReminder.value) return;

      // A reminder should take the user out of settings/details, not just
      // select a tab behind the currently visible route.
      Navigator.of(context).popUntil((route) => route.isFirst);
      final tabs = context.read<SettingsState>().value.tabs.split(',');
      final diaryIndex = tabs.indexOf('DiaryPage');
      if (diaryIndex == -1) {
        // The diary might be hidden in the user's custom tab configuration.
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const DiaryPage()));
      } else {
        if (_currentIndex != diaryIndex) {
          setState(() => _currentIndex = diaryIndex);
        }
        if (_pageController.hasClients) {
          _pageController.jumpToPage(diaryIndex);
        }
        _diaryPageKey.currentState?.navigatorKey.currentState?.popUntil(
          (route) => route.isFirst,
        );
      }
      openDiaryFromReminder.value = false;
    });
    // A notification callback may arrive between frames (app in background).
    // Scheduling the callback alone does not request a new Flutter frame.
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    dbVersion.addListener(_refreshRepeats);
    _refreshRepeats();
    openDiaryFromReminder.addListener(_onDiaryReminderTap);
    _onDiaryReminderTap();

    final info = PackageInfo.fromPlatform();
    info.then((pkg) async {
      final buildNumber = int.tryParse(pkg.buildNumber);
      if (buildNumber == null) return;
      final meta = await (db.metadata.select()..limit(1)).getSingleOrNull();
      if (meta?.buildNumber == buildNumber) return;
      if (meta == null) {
        await db.metadata.insertOne(
          MetadataCompanion(buildNumber: Value(buildNumber)),
        );
      } else {
        await db.metadata.update().write(
              MetadataCompanion(buildNumber: Value(buildNumber)),
            );
      }

      if (meta == null ||
          buildNumber <= meta.buildNumber ||
          !mounted ||
          !await updateNoticesEnabled() ||
          !await claimUpdateNotice()) {
        return;
      }
      talker.info('Detected FitBook update to ${pkg.version}');
      if (mounted)
        toast(
          context,
          context.l10n.newVersion(pkg.version),
          SnackBarAction(
            label: context.l10n.changes,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const WhatsNew()),
            ),
          ),
        );
    }).catchError((error, stackTrace) {
      talker.handle(error, stackTrace, 'Unable to check FitBook version');
    });
  }

  @override
  void dispose() {
    openDiaryFromReminder.removeListener(_onDiaryReminderTap);
    _repeatTimer?.cancel();
    dbVersion.removeListener(_refreshRepeats);
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabsSetting = context.select<SettingsState, String>(
      (settings) => settings.value.tabs,
    );
    final tabs = tabsSetting.split(',');
    final scrollableTabs = context.select<SettingsState, bool>(
      (settings) => settings.value.scrollableTabs,
    );

    void selectTab(int index, {required bool animate}) {
      if (index == _currentIndex) return;
      if (_pageController.hasClients) {
        if (animate) {
          _pageController.animateToPage(
            index,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
          );
        } else {
          _pageController.jumpToPage(index);
        }
      }
      setState(() => _currentIndex = index);
    }

    Widget pages({required bool desktop}) => ValueListenableBuilder<int>(
          valueListenable: dbVersion,
          builder: (context, generation, child) => PageView.builder(
            key: ValueKey(generation),
            controller: _pageController,
            physics: switch (true) {
              _ when desktop => const NeverScrollableScrollPhysics(),
              _ => scrollableTabs
                  ? const AlwaysScrollableScrollPhysics()
                  : const NeverScrollableScrollPhysics()
            },
            itemCount: tabs.length,
            onPageChanged: (i) => setState(() => _currentIndex = i),
            itemBuilder: (context, index) => _buildTabPage(tabs[index], index),
          ),
        );

    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= largeScreenBreakpoint;
            if (wide) {
              return Row(
                children: [
                  SideNav(
                    tabs: tabs,
                    currentIndex: _currentIndex,
                    onTap: (index) => selectTab(index, animate: false),
                    onOpenSettings: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const SettingsPage(),
                      ),
                    ),
                  ),
                  Expanded(child: pages(desktop: true)),
                ],
              );
            }

            return Stack(
              children: [
                pages(desktop: false),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: BottomNav(
                    tabs: tabs,
                    currentIndex: _currentIndex,
                    onTap: (index) => selectTab(index, animate: true),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
