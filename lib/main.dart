import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/services/local_notifications_service.dart';
import 'core/theme/noor_theme.dart';
import 'features/audio/noor_audio_handler.dart';
import 'features/azkar/accountability_controller.dart';
import 'features/azkar/azkar_controller.dart';
import 'features/settings/settings_controller.dart';
import 'features/shell/noor_app_shell.dart';
import 'features/splash/calligraphic_splash_screen.dart';
import 'l10n/app_localizations.dart';

/// Elastic, fluid scroll behavior across touch, mouse, trackpad, and stylus.
class NoorScrollBehavior extends MaterialScrollBehavior {
  const NoorScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final prefs = await SharedPreferences.getInstance();
  await LocalNotificationsService.instance.init();
  await NoorAudioHandler.init();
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
  ThemeData? _cachedTheme;
  String? _cachedThemeKey;
  bool? _lastSystemOverlayIsDark;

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

  ThemeData _resolveTheme({
    required NoorThemeMode themeMode,
    required bool isArabic,
    required NoorArabicFont arabicFont,
    required Brightness platformBrightness,
  }) {
    final key =
        '${themeMode.name}:$isArabic:${arabicFont.name}:${platformBrightness.name}';
    final cached = _cachedTheme;
    if (cached != null && _cachedThemeKey == key) return cached;

    final colors = switch (themeMode) {
      NoorThemeMode.dark => NoorColors.dark,
      NoorThemeMode.light => NoorColors.light,
      NoorThemeMode.sepia => NoorColors.sepia,
      NoorThemeMode.system => platformBrightness == Brightness.dark
          ? NoorColors.dark
          : NoorColors.light,
    };
    final built = NoorTheme.build(
      colors,
      isArabic: isArabic,
      arabicFont: arabicFont,
    );
    _cachedTheme = built;
    _cachedThemeKey = key;
    return built;
  }

  @override
  Widget build(BuildContext context) {
    final appPrefs = ref.watch(
      settingsProvider.select(
        (s) => (
          locale: s.locale,
          isArabic: s.isArabic,
          themeMode: s.themeMode,
          arabicFont: s.arabicFont,
        ),
      ),
    );
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final activeTheme = _resolveTheme(
      themeMode: appPrefs.themeMode,
      isArabic: appPrefs.isArabic,
      arabicFont: appPrefs.arabicFont,
      platformBrightness: platformBrightness,
    );
    final isDark = activeTheme.brightness == Brightness.dark;

    if (_lastSystemOverlayIsDark != isDark) {
      _lastSystemOverlayIsDark = isDark;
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
    }

    return MaterialApp(
      title: appPrefs.isArabic ? 'نور' : 'Noor',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const NoorScrollBehavior(),
      locale: appPrefs.locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: activeTheme,
      darkTheme: activeTheme,
      themeMode: appPrefs.themeMode == NoorThemeMode.system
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
