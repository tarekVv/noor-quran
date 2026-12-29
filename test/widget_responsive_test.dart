import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_quran/core/theme/noor_theme.dart';
import 'package:noor_quran/features/azkar/azkar_controller.dart';
import 'package:noor_quran/features/azkar/azkar_repository.dart';
import 'package:noor_quran/features/more/more_screen.dart';
import 'package:noor_quran/features/quran/flex_mushaf_paginator.dart';
import 'package:noor_quran/features/quran/interactive_mushaf_page.dart';
import 'package:noor_quran/features/quran/mushaf_reader_screen.dart';
import 'package:noor_quran/features/settings/settings_controller.dart';
import 'package:noor_quran/features/settings/settings_screen.dart';
import 'package:noor_quran/features/splash/calligraphic_phrase_painter.dart';
import 'package:noor_quran/features/splash/calligraphic_splash_screen.dart';
import 'package:noor_quran/features/splash/daily_memorial_duas.dart';
import 'package:noor_quran/features/splash/noor_calligraphy_painter.dart';
import 'package:noor_quran/features/sunnah/sunnah_controller.dart';
import 'package:noor_quran/features/sunnah/sunnah_repository.dart';
import 'package:noor_quran/l10n/app_localizations.dart';
import 'package:noor_quran/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await FlexMushafPaginator.ensureLoaded();
  });

  final sampleAzkarJson =
      File('assets/data/azkar_hisn_almuslim.json').readAsStringSync();
  final sampleCategories = AzkarRepository.parseJson(sampleAzkarJson);
  final sampleSunnahJson =
      File('assets/data/sunnah_offline.json').readAsStringSync();
  final sampleSunnahLibrary = SunnahRepository.parseJson(sampleSunnahJson);

  final viewports = <String, Size>{
    'compact_android_360x640': const Size(360, 640),
    'modern_iphone_393x852': const Size(393, 852),
    'ipad_1024x1366': const Size(1024, 1366),
  };

  for (final vp in viewports.entries) {
    for (final locale in ['ar', 'en']) {
      for (final mode in [NoorThemeMode.dark, NoorThemeMode.light]) {
        testWidgets(
          'renders cleanly without overflow on ${vp.key} [$locale / ${mode.name} / 1.3x]',
          (tester) async {
            SharedPreferences.setMockInitialValues({
              'noor.locale': locale,
              'noor.theme': mode.name,
            });
            final prefs = await SharedPreferences.getInstance();

            tester.view.physicalSize = vp.value;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  sharedPreferencesProvider.overrideWithValue(prefs),
                  azkarCategoriesProvider
                      .overrideWith((ref) async => sampleCategories),
                  sunnahLibraryProvider
                      .overrideWith((ref) async => sampleSunnahLibrary),
                ],
                child: MediaQuery(
                  data: MediaQueryData(
                    size: vp.value,
                    textScaler: const TextScaler.linear(1.3),
                  ),
                  child: const NoorApp(skipSplashForTests: true),
                ),
              ),
            );
            await tester.pumpAndSettle();

            final expectedDir =
                locale == 'ar' ? TextDirection.rtl : TextDirection.ltr;
            expect(
              Directionality.of(tester.element(find.byType(Scaffold).first)),
              expectedDir,
            );

            // Tap through all 5 primary tabs checking zero RenderFlex overflow.
            final labels = locale == 'ar'
                ? ['الرئيسية', 'القرآن', 'السنة', 'الأذكار', 'المزيد']
                : ['Home', 'Quran', 'Sunnah', 'Azkar', 'More'];
            for (final label in labels) {
              await tester.tap(find.text(label).last);
              await tester.pumpAndSettle();
            }

            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets('Settings screen switches locale and theme live', (tester) async {
    SharedPreferences.setMockInitialValues({
      'noor.locale': 'ar',
      'noor.theme': 'dark',
    });
    final prefs = await SharedPreferences.getInstance();

    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          azkarCategoriesProvider
              .overrideWith((ref) async => sampleCategories),
          sunnahLibraryProvider
              .overrideWith((ref) async => sampleSunnahLibrary),
        ],
        child: const NoorApp(skipSplashForTests: true),
      ),
    );
    await tester.pumpAndSettle();

    // Tap More tab (المزيد), then Settings (الإعدادات)
    await tester.tap(find.text('المزيد').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsScreen), findsOneWidget);

    // Switch language to English live
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);

    // Switch theme to Mushaf Cream (Light) live
    await tester.tap(find.text('Mushaf Cream'));
    await tester.pumpAndSettle();

    // Switch familiar Arabic font live in Reading Comfort
    await tester.scrollUntilVisible(
      find.text('Aref Ruqaa'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aref Ruqaa'));
    await tester.pumpAndSettle();

    // JSON backup export/import must not appear in Settings
    expect(find.text('Export Local JSON Backup'), findsNothing);
    expect(find.text('Restore Local JSON Backup'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('About & Privacy'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('About & Privacy'), findsOneWidget);
    expect(find.text('Export Local JSON Backup'), findsNothing);
    expect(find.text('Restore Local JSON Backup'), findsNothing);

    expect(tester.takeException(), isNull);
  });

  final mushafCases = <({
    String name,
    Size size,
    String locale,
    NoorThemeMode theme,
    bool twoPage,
    double textScale,
  })>[
    (
      name: 'desktop_1280x800_ar_dark_single',
      size: const Size(1280, 800),
      locale: 'ar',
      theme: NoorThemeMode.dark,
      twoPage: false,
      textScale: 1.0,
    ),
    (
      name: 'desktop_1280x800_ar_dark_spread',
      size: const Size(1280, 800),
      locale: 'ar',
      theme: NoorThemeMode.dark,
      twoPage: true,
      textScale: 1.0,
    ),
    (
      name: 'compact_360x640_ar_dark_1.3x',
      size: const Size(360, 640),
      locale: 'ar',
      theme: NoorThemeMode.dark,
      twoPage: false,
      textScale: 1.3,
    ),
    (
      name: 'compact_360x640_en_light_1.3x',
      size: const Size(360, 640),
      locale: 'en',
      theme: NoorThemeMode.light,
      twoPage: false,
      textScale: 1.3,
    ),
    (
      name: 'modern_393x852_ar_dark_1.3x',
      size: const Size(393, 852),
      locale: 'ar',
      theme: NoorThemeMode.dark,
      twoPage: false,
      textScale: 1.3,
    ),
  ];

  for (final tc in mushafCases) {
    testWidgets(
      'MushafReaderScreen docked bars never overlap content (${tc.name})',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'noor.locale': tc.locale,
          'noor.theme': tc.theme.name,
          'noor.twoPageSpread': tc.twoPage,
        });
        final prefs = await SharedPreferences.getInstance();

        tester.view.physicalSize = tc.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final colors =
            tc.theme == NoorThemeMode.dark ? NoorColors.dark : NoorColors.light;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              locale: Locale(tc.locale),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: NoorTheme.build(colors, isArabic: tc.locale == 'ar'),
              home: MediaQuery(
                data: MediaQueryData(
                  size: tc.size,
                  textScaler: TextScaler.linear(tc.textScale),
                ),
                child: const MushafReaderScreen(initialPage: 5),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        final contentRect =
            tester.getRect(find.byKey(MushafReaderScreen.contentAreaKey));
        // Full-screen reading canvas fills SafeArea cleanly.
        expect(contentRect.top, greaterThanOrEqualTo(-0.5));
        expect(contentRect.bottom, lessThanOrEqualTo(tc.size.height + 0.5));

        // Tap center to reveal overlay bars cleanly within SafeArea.
        await tester.tapAt(contentRect.center);
        await tester.pumpAndSettle();

        final topBarRect =
            tester.getRect(find.byKey(MushafReaderScreen.topBarKey));
        final bottomBarRect =
            tester.getRect(find.byKey(MushafReaderScreen.bottomBarKey));
        expect(topBarRect.top, greaterThanOrEqualTo(-0.5));
        expect(bottomBarRect.bottom, lessThanOrEqualTo(tc.size.height + 0.5));
        expect(
          tester.getRect(find.byKey(MushafReaderScreen.contentAreaKey)),
          equals(contentRect),
        );

        final mushafFinder = find.byType(InteractiveMushafPage);
        expect(mushafFinder, findsWidgets);
        for (final el in mushafFinder.evaluate()) {
          final box = el.renderObject! as RenderBox;
          final origin = box.localToGlobal(Offset.zero);
          final pageRect = origin & box.size;
          expect(
            pageRect.top,
            greaterThanOrEqualTo(contentRect.top - 0.5),
            reason: 'MushafPage top must stay inside content area',
          );
          expect(
            pageRect.bottom,
            lessThanOrEqualTo(contentRect.bottom + 0.5),
            reason: 'MushafPage bottom must stay inside content area',
          );
        }

        // Surah Al-Baqarah title must be visible in the top header.
        expect(
          find.textContaining(tc.locale == 'ar' ? 'البقرة' : 'Baqarah'),
          findsWidgets,
        );
      },
    );
  }

  testWidgets('MushafReaderScreen page 2 renders cleanly frameless',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'noor.locale': 'ar',
      'noor.theme': 'dark',
    });
    final prefs = await SharedPreferences.getInstance();
    const size = Size(393, 852);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: NoorTheme.build(NoorColors.dark, isArabic: true),
          home: const MediaQuery(
            data: MediaQueryData(size: size),
            child: MushafReaderScreen(initialPage: 2),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('mushaf_page_canvas_2')), findsOneWidget);
    expect(find.byType(InteractiveMushafPage), findsOneWidget);
    expect(find.textContaining('البقرة'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'MushafReaderScreen switches live between horizontal swipe and vertical scroll',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'noor.locale': 'ar',
      'noor.theme': 'dark',
    });
    final prefs = await SharedPreferences.getInstance();
    const size = Size(393, 852);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: NoorTheme.build(NoorColors.dark, isArabic: true),
          home: const MediaQuery(
            data: MediaQueryData(size: size),
            child: MushafReaderScreen(initialPage: 2),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Starts horizontal with crisp page snapping
    var pageView = tester.widget<PageView>(find.byType(PageView));
    expect(pageView.scrollDirection, Axis.horizontal);
    expect(pageView.pageSnapping, isTrue);

    // Reveal overlay toolbar first (starts in clean full-screen mode).
    await tester.tapAt(
      tester.getRect(find.byKey(MushafReaderScreen.contentAreaKey)).center,
    );
    await tester.pumpAndSettle();

    // Toggle to vertical continuous scroll
    await tester.tap(find.byKey(MushafReaderScreen.scrollDirectionButtonKey));
    await tester.pumpAndSettle();

    pageView = tester.widget<PageView>(find.byType(PageView));
    expect(pageView.scrollDirection, Axis.vertical);
    expect(pageView.pageSnapping, isFalse);
    expect(find.byKey(const ValueKey('mushaf_page_canvas_2')), findsOneWidget);

    // Scroll vertically upward -> advances smoothly to page 3
    await tester.drag(find.byType(PageView), const Offset(0, -650));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mushaf_page_canvas_3')), findsOneWidget);

    // Toggle cleanly back to horizontal
    await tester.tap(find.byKey(MushafReaderScreen.scrollDirectionButtonKey));
    await tester.pumpAndSettle();
    pageView = tester.widget<PageView>(find.byType(PageView));
    expect(pageView.scrollDirection, Axis.horizontal);
    expect(pageView.pageSnapping, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'MushafReaderScreen removes fullscreen icons and toggles fullscreen on screen tap',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'noor.locale': 'ar',
      'noor.theme': 'dark',
    });
    final prefs = await SharedPreferences.getInstance();

    for (final size in [const Size(393, 852), const Size(1024, 1366)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: NoorTheme.build(NoorColors.dark, isArabic: true),
            home: MediaQuery(
              data: MediaQueryData(size: size),
              child: const MushafReaderScreen(initialPage: 5),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Zero fullscreen icons anywhere initially
      expect(find.byIcon(Icons.fullscreen_rounded), findsNothing);
      expect(find.byIcon(Icons.fullscreen_exit_rounded), findsNothing);

      // Starts in clean full-screen reading mode with overlay bars hidden
      final initialContentRect =
          tester.getRect(find.byKey(MushafReaderScreen.contentAreaKey));
      expect(initialContentRect.top, equals(0));
      expect(initialContentRect.bottom, equals(size.height));
      expect(
        tester.getRect(find.byKey(MushafReaderScreen.topBarKey)).bottom,
        lessThanOrEqualTo(0),
      );
      expect(
        tester.getRect(find.byKey(MushafReaderScreen.bottomBarKey)).top,
        greaterThanOrEqualTo(size.height),
      );

      // Tap center of Mushaf content area -> smoothly slides overlay bars in
      final contentCenter = initialContentRect.center;
      await tester.tapAt(contentCenter);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      final midTopRect =
          tester.getRect(find.byKey(MushafReaderScreen.topBarKey));
      final midBottomRect =
          tester.getRect(find.byKey(MushafReaderScreen.bottomBarKey));
      expect(midTopRect.bottom, greaterThan(0));
      expect(midBottomRect.top, lessThan(size.height));
      expect(
        tester.getRect(find.byKey(MushafReaderScreen.contentAreaKey)),
        equals(initialContentRect),
      );

      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.byKey(MushafReaderScreen.topBarKey)).bottom,
        greaterThan(0),
      );
      expect(
        tester.getRect(find.byKey(MushafReaderScreen.bottomBarKey)).top,
        lessThan(size.height),
      );
      // Still zero floating fullscreen icon!
      expect(find.byIcon(Icons.fullscreen_rounded), findsNothing);
      expect(find.byIcon(Icons.fullscreen_exit_rounded), findsNothing);

      // Tap center again -> smoothly hides top & bottom overlay bars
      await tester.tapAt(contentCenter);
      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.byKey(MushafReaderScreen.topBarKey)).bottom,
        lessThanOrEqualTo(0),
      );
      expect(
        tester.getRect(find.byKey(MushafReaderScreen.bottomBarKey)).top,
        greaterThanOrEqualTo(size.height),
      );
      expect(
        tester.getRect(find.byKey(MushafReaderScreen.contentAreaKey)),
        equals(initialContentRect),
      );
      expect(tester.takeException(), isNull);
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets(
      'MushafReaderScreen resizes Quran font live without overflow and keeps tap fullscreen',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'noor.locale': 'ar',
      'noor.theme': 'dark',
    });
    final prefs = await SharedPreferences.getInstance();

    for (final cfg in [
      (size: const Size(360, 640), scale: 1.3),
      (size: const Size(393, 852), scale: 1.0),
    ]) {
      tester.view.physicalSize = cfg.size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('quran_font_scope_${cfg.size.width}'),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: NoorTheme.build(NoorColors.dark, isArabic: true),
            home: MediaQuery(
              data: MediaQueryData(
                size: cfg.size,
                textScaler: TextScaler.linear(cfg.scale),
              ),
              child: const MushafReaderScreen(initialPage: 5),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default 100% renders standard InteractiveMushafPage
      expect(find.byType(InteractiveMushafPage), findsOneWidget);
      expect(find.byKey(MushafReaderScreen.fontSizeButtonKey), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Reveal overlay toolbar before opening font size sheet
      await tester.tapAt(
        tester.getRect(find.byKey(MushafReaderScreen.contentAreaKey)).center,
      );
      await tester.pumpAndSettle();

      // Open live Quran Font Size sheet and enlarge to 1.45x
      await tester.tap(find.byKey(MushafReaderScreen.fontSizeButtonKey));
      await tester.pumpAndSettle();
      expect(find.byKey(MushafReaderScreen.fontSizeSliderKey), findsOneWidget);

      final slider =
          tester.widget<Slider>(find.byKey(MushafReaderScreen.fontSizeSliderKey));
      slider.onChanged!(1.45);
      await tester.pumpAndSettle();

      // Close sheet cleanly
      Navigator.of(
        tester.element(find.byKey(MushafReaderScreen.fontSizeSliderKey)),
      ).pop();
      await tester.pumpAndSettle();

      // Flex-reflowed enlarged page renders cleanly with > 604 total pages
      expect(find.byType(InteractiveFlexPage), findsOneWidget);
      expect(
        find.textContaining(RegExp(r'/[ \u00A0]*([6-9]\d{2}|[1-9]\d{3})|[٦-٩][٠-٩]{2}|[١-٩][٠-٩]{3}')),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);

      // Tap center hides overlay bars cleanly without re-paginating
      final footerBefore = tester
          .widgetList<Text>(find.textContaining('مصحف ص'))
          .first
          .data;
      final initialRect =
          tester.getRect(find.byKey(MushafReaderScreen.contentAreaKey));
      await tester.tapAt(initialRect.center);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(MushafReaderScreen.topBarKey)).bottom,
        lessThanOrEqualTo(0),
      );
      expect(
        tester.getRect(find.byKey(MushafReaderScreen.bottomBarKey)).top,
        greaterThanOrEqualTo(cfg.size.height),
      );
      final footerAfter = tester
          .widgetList<Text>(find.textContaining('مصحف ص'))
          .first
          .data;
      expect(footerAfter, equals(footerBefore));
      await tester.tapAt(initialRect.center);
      await tester.pumpAndSettle();

      // Reset back to 100% standard Mushaf
      await tester.tap(find.byKey(MushafReaderScreen.fontSizeButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('المصحف القياسي (100%)'));
      await tester.pumpAndSettle();
      Navigator.of(
        tester.element(find.byKey(MushafReaderScreen.fontSizeSliderKey)),
      ).pop();
      await tester.pumpAndSettle();

      expect(find.byType(InteractiveMushafPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  for (final vp in <({String name, Size size, double scale})>[
    (name: 'compact_360x640_1.3x', size: const Size(360, 640), scale: 1.3),
    (name: 'desktop_1280x800_1.0x', size: const Size(1280, 800), scale: 1.0),
  ]) {
    testWidgets(
      'Sources & Licenses hidden by default and opens in modal sheet on tap (${vp.name})',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'noor.locale': 'ar',
          'noor.theme': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();

        tester.view.physicalSize = vp.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              azkarCategoriesProvider
                  .overrideWith((ref) async => sampleCategories),
              sunnahLibraryProvider
                  .overrideWith((ref) async => sampleSunnahLibrary),
            ],
            child: MaterialApp(
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: NoorTheme.build(NoorColors.dark, isArabic: true),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(vp.scale),
                ),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: child!,
                ),
              ),
              home: const SettingsScreen(initialSection: 5),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final sourcesTile = find.byKey(const ValueKey('settings_sources_tile'));
        if (sourcesTile.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            sourcesTile,
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
        }
        expect(sourcesTile, findsOneWidget);

        // Hidden by default
        expect(find.text('https://qurancomplex.gov.sa'), findsNothing);
        expect(find.text('https://everyayah.com'), findsNothing);
        expect(
          find.text('https://github.com/AhmedBaset/hadith-json'),
          findsNothing,
        );

        // Tap to open modal sheet
        await tester.ensureVisible(sourcesTile);
        await tester.tap(sourcesTile);
        await tester.pumpAndSettle();

        final sheetList = find.byKey(const ValueKey('sources_sheet_list'));
        final sheetScrollable = find.descendant(
          of: sheetList,
          matching: find.byType(Scrollable),
        ).first;
        expect(sheetList, findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('https://qurancomplex.gov.sa'),
          200,
          scrollable: sheetScrollable,
        );
        expect(find.text('https://qurancomplex.gov.sa'), findsOneWidget);
        expect(find.text('https://quran.com'), findsOneWidget);
        expect(find.text('https://sunnah.com'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('https://everyayah.com'),
          200,
          scrollable: sheetScrollable,
        );
        expect(find.text('https://everyayah.com'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('https://github.com/AhmedBaset/hadith-json'),
          200,
          scrollable: sheetScrollable,
        );
        expect(
          find.text('https://github.com/AhmedBaset/hadith-json'),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.text('https://www.amgadsamir.com/accountability'),
          200,
          scrollable: sheetScrollable,
        );
        expect(
          find.text('https://www.amgadsamir.com/accountability'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);

        // Close modal sheet cleanly
        await tester.tap(find.byKey(const ValueKey('sources_sheet_close_btn')));
        await tester.pumpAndSettle();
        expect(find.text('https://qurancomplex.gov.sa'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final vp in <({String name, Size size, double scale})>[
    (name: 'compact_360x640_1.3x', size: const Size(360, 640), scale: 1.3),
    (name: 'desktop_1280x800_1.0x', size: const Size(1280, 800), scale: 1.0),
  ]) {
    testWidgets(
      'CalligraphicSplashScreen reveals vocalized Asim prayer and holds >1s (${vp.name})',
      (tester) async {
        tester.view.physicalSize = vp.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var finished = false;
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: NoorTheme.build(NoorColors.dark, isArabic: true),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(vp.scale),
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: child!,
              ),
            ),
            home: CalligraphicSplashScreen(
              onFinished: () => finished = true,
              enableSound: false,
            ),
          ),
        );

        await tester.runAsync(() async {
          await NoorCalligraphyAssets.load();
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();

        // Both fixed dedication phrase & today's rotated vocalized Dua mount cleanly.
        final phraseFinder =
            find.byKey(const ValueKey('splash_dedication_phrase'));
        expect(phraseFinder, findsOneWidget);
        expect(
          tester.getSemantics(phraseFinder).label,
          contains(kAsimPrayerVocalized),
        );
        final duaFinder = find.byKey(const ValueKey('splash_daily_dua'));
        expect(duaFinder, findsOneWidget);
        expect(
          tester.getSemantics(duaFinder).label,
          contains(dailyMemorialDuaForDate(DateTime.now()).vocalized),
        );

        // At t = 6500ms (writing complete), must NOT finish yet.
        await tester.pump(const Duration(milliseconds: 6500));
        expect(finished, isFalse);

        // At t = 7200ms (mid-hold, 700ms after writing), must still NOT finish.
        await tester.pump(const Duration(milliseconds: 700));
        expect(finished, isFalse);

        // Finish full 1200ms hold (>= 7700ms).
        await tester.pump(const Duration(milliseconds: 600));
        expect(finished, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (var duaIdx = 0; duaIdx < kMemorialDuas.length; duaIdx++) {
    testWidgets(
      'CalligraphicSplashScreen renders memorial Dua #${duaIdx + 1} cleanly on 360x640 @ 1.3x',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: NoorTheme.build(NoorColors.dark, isArabic: true),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.3),
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: child!,
              ),
            ),
            home: CalligraphicSplashScreen(
              onFinished: () {},
              enableSound: false,
              debugDuaIndexOverride: duaIdx,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 5200));
        final duaFinder = find.byKey(const ValueKey('splash_daily_dua'));
        expect(duaFinder, findsOneWidget);
        expect(
          tester.getSemantics(duaFinder).label,
          contains(kMemorialDuas[duaIdx].vocalized),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final locale in ['ar', 'en']) {
    testWidgets(
      'MoreScreen hides Shortcuts section while keeping Settings & Daily Tools ($locale)',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'noor.locale': locale,
          'noor.theme': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: NoorTheme.build(
                NoorColors.dark,
                isArabic: locale == 'ar',
              ),
              home: const MoreScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(locale == 'ar' ? 'الإعدادات' : 'Settings'),
          findsOneWidget,
        );
        expect(
          find.text(locale == 'ar' ? 'أدوات يومية' : 'Daily Tools'),
          findsOneWidget,
        );
        expect(find.text('اختصارات'), findsNothing);
        expect(find.text('Shortcuts'), findsNothing);
        expect(
          find.text(locale == 'ar' ? 'التنبيهات المحلية' : 'Offline Reminders'),
          findsNothing,
        );
        expect(
          find.text(locale == 'ar' ? 'عن التطبيق والخصوصية' : 'About & Privacy'),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
