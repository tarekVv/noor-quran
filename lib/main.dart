import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/services/local_notifications_service.dart';
import 'core/theme/noor_theme.dart';
import 'features/azkar/accountability_controller.dart';
import 'features/azkar/azkar_controller.dart';
import 'features/settings/settings_controller.dart';
import 'features/shell/noor_app_shell.dart';
import 'features/splash/calligraphic_splash_screen.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final prefs = await SharedPreferences.getInstance();
  await LocalNotificationsService.instance.init();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const NoorApp(),
    ),
  );
}

class NoorApp extends ConsumerStatefulWidget {
  const NoorApp({super.key, this.skipSplashForTests = false});

  final bool skipSplashForTests;

  @override
  ConsumerState<NoorApp> createState() => _NoorAppState();
}

class _NoorAppState extends ConsumerState<NoorApp>
    with WidgetsBindingObserver {
  late bool _showSplash;
  Timer? _midnightTimer;

  @override
  void initState() {
    super.initState();
    _showSplash = !widget.skipSplashForTests;
    WidgetsBinding.instance.addObserver(this);
    if (!widget.skipSplashForTests) {
      _scheduleMidnightTimer();
    }
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(azkarProgressProvider.notifier).checkMidnightReset();
      ref.read(accountabilityProvider.notifier).syncTodayIfRolledOver();
      if (!widget.skipSplashForTests) {
        _scheduleMidnightTimer();
      }
    }
  }

  void _scheduleMidnightTimer() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1, 0, 0, 2);
    final delay = nextMidnight.difference(now);
    _midnightTimer = Timer(delay, () {
      if (!mounted) return;
      ref.read(azkarProgressProvider.notifier).checkMidnightReset();
      ref.read(accountabilityProvider.notifier).syncTodayIfRolledOver();
      _scheduleMidnightTimer();
    });
  }

  ThemeData _resolveTheme(NoorSettings settings, Brightness platformBrightness) {
    final colors = switch (settings.themeMode) {
      NoorThemeMode.dark => NoorColors.dark,
      NoorThemeMode.light => NoorColors.light,
      NoorThemeMode.sepia => NoorColors.sepia,
      NoorThemeMode.system => platformBrightness == Brightness.dark
          ? NoorColors.dark
          : NoorColors.light,
    };
    return NoorTheme.build(
      colors,
      isArabic: settings.isArabic,
      arabicFont: settings.arabicFont,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final activeTheme = _resolveTheme(settings, platformBrightness);
    final isDark = activeTheme.brightness == Brightness.dark;

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
    );

    return MaterialApp(
      title: settings.isArabic ? 'نور' : 'Noor',
      debugShowCheckedModeBanner: false,
      locale: settings.locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: activeTheme,
      darkTheme: activeTheme,
      themeMode: settings.themeMode == NoorThemeMode.system
          ? ThemeMode.system
          : (isDark ? ThemeMode.dark : ThemeMode.light),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeInOut,
        switchOutCurve: Curves.easeInOut,
        child: _showSplash
            ? CalligraphicSplashScreen(
                key: const ValueKey('splash'),
                onFinished: () {
                  if (mounted) setState(() => _showSplash = false);
                },
              )
            : const NoorAppShell(key: ValueKey('shell')),
      ),
    );
  }
}
