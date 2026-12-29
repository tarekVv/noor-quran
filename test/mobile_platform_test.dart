import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_text/mushaf_text.dart';
import 'package:noor_quran/core/theme/noor_theme.dart';
import 'package:noor_quran/features/azkar/azkar_controller.dart';
import 'package:noor_quran/features/azkar/azkar_repository.dart';
import 'package:noor_quran/features/azkar/azkar_screen.dart';
import 'package:noor_quran/features/home/home_screen.dart';
import 'package:noor_quran/features/khatmah/khatmah_screen.dart';
import 'package:noor_quran/features/quran/interactive_mushaf_page.dart';
import 'package:noor_quran/features/quran/mushaf_reader_screen.dart';
import 'package:noor_quran/features/quran/quran_controller.dart';
import 'package:noor_quran/features/quran/quran_search_screen.dart';
import 'package:noor_quran/features/quran/surah_reader_screen.dart';
import 'package:noor_quran/features/quran/tafsir_repository.dart';
import 'package:noor_quran/features/settings/settings_controller.dart';
import 'package:noor_quran/features/settings/settings_screen.dart';
import 'package:noor_quran/features/splash/calligraphic_splash_screen.dart';
import 'package:noor_quran/features/splash/noor_calligraphy_painter.dart';
import 'package:noor_quran/features/sunnah/sunnah_controller.dart';
import 'package:noor_quran/features/sunnah/sunnah_repository.dart';
import 'package:noor_quran/features/tasbih/tasbih_screen.dart';
import 'package:noor_quran/l10n/app_localizations.dart';
import 'package:noor_quran/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef _PhoneProfile = ({
  String name,
  Size size,
  EdgeInsets padding,
  TargetPlatform platform,
  String locale,
  NoorThemeMode theme,
  double textScale,
});

Widget _themedPhoneApp({
  required SharedPreferences prefs,
  required List<dynamic> overrides,
  required _PhoneProfile profile,
  required Widget home,
}) {
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      ...overrides.cast<Override>(),
    ],
    child: Consumer(
      builder: (context, ref, _) {
        final settings = ref.watch(settingsProvider);
        final colors = switch (settings.themeMode) {
          NoorThemeMode.light => NoorColors.light,
          NoorThemeMode.sepia => NoorColors.sepia,
          _ => NoorColors.dark,
        };
        return MaterialApp(
          locale: settings.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: NoorTheme.build(colors, isArabic: settings.isArabic),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: profile.size,
              padding: profile.padding,
              viewPadding: profile.padding,
              textScaler: TextScaler.linear(profile.textScale),
            ),
            child: child ?? const SizedBox.shrink(),
          ),
          home: home,
        );
      },
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final sampleAzkarJson =
      File('assets/data/azkar_hisn_almuslim.json').readAsStringSync();
  final sampleCategories = AzkarRepository.parseJson(sampleAzkarJson);
  final sampleSunnahJson =
      File('assets/data/sunnah_offline.json').readAsStringSync();
  final sampleSunnahLibrary = SunnahRepository.parseJson(sampleSunnahJson);
  late final List<Ayah> cachedAllAyahs;

  setUpAll(() async {
    cachedAllAyahs = await Quran.ayahs();
    await NoorCalligraphyAssets.load();
  });

  final phoneProfiles = <_PhoneProfile>[
    (
      name: 'Android Compact 360x640 [ar/dark/1.2x]',
      size: const Size(360, 640),
      padding: const EdgeInsets.only(top: 24, bottom: 48),
      platform: TargetPlatform.android,
      locale: 'ar',
      theme: NoorThemeMode.dark,
      textScale: 1.2,
    ),
    (
      name: 'Android Compact 360x640 [en/light/1.2x]',
      size: const Size(360, 640),
      padding: const EdgeInsets.only(top: 24, bottom: 48),
      platform: TargetPlatform.android,
      locale: 'en',
      theme: NoorThemeMode.light,
      textScale: 1.2,
    ),
    (
      name: 'Android Pixel 9 412x915 [ar/dark/1.0x]',
      size: const Size(412, 915),
      padding: const EdgeInsets.only(top: 32, bottom: 24),
      platform: TargetPlatform.android,
      locale: 'ar',
      theme: NoorThemeMode.dark,
      textScale: 1.0,
    ),
    (
      name: 'Android Pixel 9 412x915 [ar/sepia/1.0x]',
      size: const Size(412, 915),
      padding: const EdgeInsets.only(top: 32, bottom: 24),
      platform: TargetPlatform.android,
      locale: 'ar',
      theme: NoorThemeMode.sepia,
      textScale: 1.0,
    ),
    (
      name: 'iPhone SE 375x667 [ar/dark/1.2x]',
      size: const Size(375, 667),
      padding: const EdgeInsets.only(top: 20, bottom: 0),
      platform: TargetPlatform.iOS,
      locale: 'ar',
      theme: NoorThemeMode.dark,
      textScale: 1.2,
    ),
    (
      name: 'iPhone SE 375x667 [en/light/1.2x]',
      size: const Size(375, 667),
      padding: const EdgeInsets.only(top: 20, bottom: 0),
      platform: TargetPlatform.iOS,
      locale: 'en',
      theme: NoorThemeMode.light,
      textScale: 1.2,
    ),
    (
      name: 'iPhone 15/16 Pro 393x852 [ar/dark/1.15x]',
      size: const Size(393, 852),
      padding: const EdgeInsets.only(top: 59, bottom: 34),
      platform: TargetPlatform.iOS,
      locale: 'ar',
      theme: NoorThemeMode.dark,
      textScale: 1.15,
    ),
    (
      name: 'iPhone 15/16 Pro 393x852 [en/light/1.15x]',
      size: const Size(393, 852),
      padding: const EdgeInsets.only(top: 59, bottom: 34),
      platform: TargetPlatform.iOS,
      locale: 'en',
      theme: NoorThemeMode.light,
      textScale: 1.15,
    ),
    (
      name: 'iPhone 16 Pro Max 430x932 [en/sepia/1.0x]',
      size: const Size(430, 932),
      padding: const EdgeInsets.only(top: 59, bottom: 34),
      platform: TargetPlatform.iOS,
      locale: 'en',
      theme: NoorThemeMode.sepia,
      textScale: 1.0,
    ),
  ];

  group('Android & iOS phone shell tab sweeps', () {
    for (final profile in phoneProfiles) {
      testWidgets(profile.name, (tester) async {
        debugDefaultTargetPlatformOverride = profile.platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);

        SharedPreferences.setMockInitialValues({
          'noor.locale': profile.locale,
          'noor.theme': profile.theme.name,
        });
        final prefs = await SharedPreferences.getInstance();

        tester.view.physicalSize = profile.size;
        tester.view.devicePixelRatio = 1.0;
        tester.view.padding = FakeViewPadding(
          top: profile.padding.top,
          bottom: profile.padding.bottom,
        );
        tester.view.viewPadding = FakeViewPadding(
          top: profile.padding.top,
          bottom: profile.padding.bottom,
        );
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetPadding();
          tester.view.resetViewPadding();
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
                size: profile.size,
                padding: profile.padding,
                viewPadding: profile.padding,
                textScaler: TextScaler.linear(profile.textScale),
              ),
              child: const NoorApp(skipSplashForTests: true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final expectedDir =
            profile.locale == 'ar' ? TextDirection.rtl : TextDirection.ltr;
        expect(
          Directionality.of(tester.element(find.byType(Scaffold).first)),
          expectedDir,
        );

        final labels = profile.locale == 'ar'
            ? ['الرئيسية', 'القرآن', 'السنة', 'الأذكار', 'المزيد']
            : ['Home', 'Quran', 'Sunnah', 'Azkar', 'More'];
        for (final label in labels) {
          await tester.tap(find.text(label).last);
          await tester.pumpAndSettle();
        }

        expect(tester.takeException(), isNull);
        debugDefaultTargetPlatformOverride = null;
      });
    }
  });

  final journeyProfiles = <_PhoneProfile>[
    (
      name: 'Android Pixel 9 (412x915, insets 32/24)',
      size: const Size(412, 915),
      padding: const EdgeInsets.only(top: 32, bottom: 24),
      platform: TargetPlatform.android,
      locale: 'ar',
      theme: NoorThemeMode.dark,
      textScale: 1.0,
    ),
    (
      name: 'iPhone 15/16 Pro (393x852, Dynamic Island 59/34)',
      size: const Size(393, 852),
      padding: const EdgeInsets.only(top: 59, bottom: 34),
      platform: TargetPlatform.iOS,
      locale: 'ar',
      theme: NoorThemeMode.dark,
      textScale: 1.0,
    ),
  ];

  for (final profile in journeyProfiles) {
    group('End-to-end journeys on ${profile.name}', () {
      void configureView(WidgetTester tester) {
        debugDefaultTargetPlatformOverride = profile.platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        tester.view.physicalSize = profile.size;
        tester.view.devicePixelRatio = 1.0;
        tester.view.padding = FakeViewPadding(
          top: profile.padding.top,
          bottom: profile.padding.bottom,
        );
        tester.view.viewPadding = FakeViewPadding(
          top: profile.padding.top,
          bottom: profile.padding.bottom,
        );
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetPadding();
          tester.view.resetViewPadding();
        });
      }

      testWidgets('CalligraphicSplashScreen plays and finishes cleanly',
          (tester) async {
        configureView(tester);
        SharedPreferences.setMockInitialValues({'noor.locale': 'ar'});
        final prefs = await SharedPreferences.getInstance();
        var finished = false;

        await tester.pumpWidget(
          _themedPhoneApp(
            prefs: prefs,
            overrides: const [],
            profile: profile,
            home: CalligraphicSplashScreen(
              onFinished: () => finished = true,
              enableSound: false,
            ),
          ),
        );

        // Wait for real asset loading, then drive the 3.9s animation to completion.
        await tester.runAsync(() async {
          await NoorCalligraphyAssets.load();
          await Future<void>.delayed(const Duration(milliseconds: 150));
        });
        await tester.pump();
        await tester.pumpAndSettle(const Duration(milliseconds: 200));

        expect(finished, isTrue);
        expect(tester.takeException(), isNull);
        debugDefaultTargetPlatformOverride = null;
      });

      testWidgets('MushafReaderScreen respects SafeArea and never overlaps',
          (tester) async {
        configureView(tester);
        SharedPreferences.setMockInitialValues({
          'noor.locale': 'ar',
          'noor.theme': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          _themedPhoneApp(
            prefs: prefs,
            overrides: const [],
            profile: profile,
            home: const MushafReaderScreen(initialPage: 5),
          ),
        );
        await tester.pumpAndSettle();

        final contentRect =
            tester.getRect(find.byKey(MushafReaderScreen.contentAreaKey));
        expect(
          contentRect.top,
          greaterThanOrEqualTo(profile.padding.top - 0.5),
          reason: 'Content area must clear status bar / Dynamic Island',
        );
        expect(
          contentRect.bottom,
          lessThanOrEqualTo(profile.size.height - profile.padding.bottom + 0.5),
          reason: 'Content area must clear nav bar / Home Indicator',
        );
        // Starts in clean full-screen mode (bars hidden outside contentRect).
        expect(
          tester.getRect(find.byKey(MushafReaderScreen.topBarKey)).bottom,
          lessThanOrEqualTo(contentRect.top + 0.5),
        );
        expect(
          tester.getRect(find.byKey(MushafReaderScreen.bottomBarKey)).top,
          greaterThanOrEqualTo(contentRect.bottom - 0.5),
        );

        // Tap center to reveal overlay bars cleanly within SafeArea without shifting content.
        await tester.tapAt(contentRect.center);
        await tester.pumpAndSettle();

        final topBarRect =
            tester.getRect(find.byKey(MushafReaderScreen.topBarKey));
        final bottomBarRect =
            tester.getRect(find.byKey(MushafReaderScreen.bottomBarKey));
        expect(
          tester.getRect(find.byKey(MushafReaderScreen.contentAreaKey)),
          equals(contentRect),
        );
        expect(
          topBarRect.top,
          greaterThanOrEqualTo(profile.padding.top - 0.5),
          reason: 'Top bar must clear status bar / Dynamic Island',
        );
        expect(
          bottomBarRect.bottom,
          lessThanOrEqualTo(profile.size.height - profile.padding.bottom + 0.5),
          reason: 'Bottom bar must clear nav bar / Home Indicator',
        );
        expect(find.byType(InteractiveMushafPage), findsWidgets);
        expect(tester.takeException(), isNull);
        debugDefaultTargetPlatformOverride = null;
      });

      testWidgets('SurahReaderScreen and offline QuranSearchScreen work cleanly',
          (tester) async {
        configureView(tester);
        SharedPreferences.setMockInitialValues({
          'noor.locale': 'ar',
          'noor.theme': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          _themedPhoneApp(
            prefs: prefs,
            overrides: [
              azkarCategoriesProvider
                  .overrideWith((ref) async => sampleCategories),
              allAyahsProvider.overrideWith((ref) async => cachedAllAyahs),
              surahAyahsProvider.overrideWith(
                (ref, surah) async =>
                    cachedAllAyahs.where((a) => a.surah == surah).toList(),
              ),
            ],
            profile: profile,
            home: const SurahReaderScreen(surahNumber: 2),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('البقرة'), findsWidgets);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          _themedPhoneApp(
            prefs: prefs,
            overrides: [
              azkarCategoriesProvider
                  .overrideWith((ref) async => sampleCategories),
              allAyahsProvider.overrideWith((ref) async => cachedAllAyahs),
            ],
            profile: profile,
            home: const QuranSearchScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'الله');
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(find.byType(ListTile), findsWidgets);
        expect(tester.takeException(), isNull);
        debugDefaultTargetPlatformOverride = null;
      });

      testWidgets('Azkar counter, Tasbih, Khatmah & Settings journeys pass',
          (tester) async {
        configureView(tester);
        SharedPreferences.setMockInitialValues({
          'noor.locale': 'ar',
          'noor.theme': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();
        final morning = sampleCategories.first;

        // 1. Azkar Morning detail counter tap
        await tester.pumpWidget(
          _themedPhoneApp(
            prefs: prefs,
            overrides: [
              azkarCategoriesProvider
                  .overrideWith((ref) async => sampleCategories),
              sunnahLibraryProvider
                  .overrideWith((ref) async => sampleSunnahLibrary),
            ],
            profile: profile,
            home: ZikrDetailScreen(category: morning),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ'));
        await tester.pumpAndSettle();
        expect(find.textContaining('1 / ${morning.items.length}'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2. Tasbih counter tap + manual-only reset confirmation
        await tester.pumpWidget(
          _themedPhoneApp(
            prefs: prefs,
            overrides: const [],
            profile: profile,
            home: const TasbihScreen(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('/ ٣٣'));
        await tester.pumpAndSettle();
        expect(find.text('١'), findsWidgets);

        // Tap Reset -> dialog must appear even when count is 1
        await tester.tap(find.byKey(TasbihScreen.resetButtonKey));
        await tester.pumpAndSettle();
        expect(find.text('إعادة تعيين المسبحة'), findsOneWidget);

        // Cancel leaves count intact at ١
        await tester.tap(find.text('إلغاء'));
        await tester.pumpAndSettle();
        expect(find.text('١'), findsWidgets);

        // Explicit manual reset of current dhikr zeroes it to ٠
        await tester.tap(find.byKey(TasbihScreen.resetButtonKey));
        await tester.pumpAndSettle();
        await tester.tap(find.text('تصفير الذكر الحالي'));
        await tester.pumpAndSettle();
        expect(find.text('٠'), findsWidgets);
        expect(tester.takeException(), isNull);

        // 3. Khatmah mark portion complete
        await tester.pumpWidget(
          _themedPhoneApp(
            prefs: prefs,
            overrides: const [],
            profile: profile,
            home: const KhatmahScreen(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FilledButton).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 4. Settings live switch + verify auto-reset toggle & JSON export/import absent
        await tester.pumpWidget(
          _themedPhoneApp(
            prefs: prefs,
            overrides: [
              azkarCategoriesProvider
                  .overrideWith((ref) async => sampleCategories),
              sunnahLibraryProvider
                  .overrideWith((ref) async => sampleSunnahLibrary),
            ],
            profile: profile,
            home: const SettingsScreen(),
          ),
        );
        await tester.pumpAndSettle();
        final autoResetFinder =
            find.byKey(const ValueKey('settings_auto_reset_azkar_switch'));
        await tester.scrollUntilVisible(
          autoResetFinder,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(autoResetFinder, findsOneWidget);
        expect(tester.widget<SwitchListTile>(autoResetFinder).value, isTrue);

        // Scroll back to top so language/theme selectors are visible
        await tester.scrollUntilVisible(
          find.text('English'),
          -400,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        expect(find.text('Settings'), findsOneWidget);
        await tester.tap(find.text('Mushaf Cream'));
        await tester.pumpAndSettle();
        expect(find.text('Export Local JSON Backup'), findsNothing);
        expect(find.text('Restore Local JSON Backup'), findsNothing);
        expect(tester.takeException(), isNull);

        debugDefaultTargetPlatformOverride = null;
      });

      testWidgets('AyahOfTheWeek & bilingual Tafsir modal work cleanly',
          (tester) async {
        configureView(tester);
        SharedPreferences.setMockInitialValues({
          'noor.locale': 'ar',
          'noor.theme': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();
        TafsirRepository.seedForTests(
          ar: {
            '2:184': 'فرض الله عليكم صيام أيام معلومة العدد وهي أيام شهر رمضان.',
            '47:24':
                'أفلا يتدبر هؤلاء المنافقون مواعظ القرآن ويتفكرون في حججه؟',
          },
          en: {
            '2:184':
                'You are ordered to fast for a small number of days in the year.',
            '47:24':
                'Will these people who turn away not ponder over the Qur’ān?',
          },
        );

        await tester.pumpWidget(
          _themedPhoneApp(
            prefs: prefs,
            overrides: [
              allAyahsProvider.overrideWith((ref) async => cachedAllAyahs),
            ],
            profile: profile,
            home: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    DailyAyahCard(),
                    SizedBox(height: 24),
                    AyahOfTheWeekCard(),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('آية اليوم'), findsOneWidget);
        expect(find.byKey(DailyAyahCard.tafsirButtonKey), findsOneWidget);
        expect(find.text('آية الأسبوع'), findsOneWidget);
        expect(find.byKey(AyahOfTheWeekCard.tafsirButtonKey), findsOneWidget);
        expect(find.byIcon(Icons.shuffle_rounded), findsNothing);
        expect(find.text('عشوائي'), findsNothing);

        // Ensure Ayah of the Week Tafsir button is visible before tapping
        await tester.ensureVisible(find.byKey(AyahOfTheWeekCard.tafsirButtonKey));
        await tester.pumpAndSettle();

        // Open bilingual Tafsir modal and switch AR -> EN -> AR+EN
        await tester.tap(find.byKey(AyahOfTheWeekCard.tafsirButtonKey));
        await tester.pumpAndSettle();

        expect(find.text('التفسير الميسر'), findsOneWidget);
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('English Tafsir'),
          findsOneWidget,
        );
        await tester.tap(find.text('عربي + EN'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('مجمع الملك فهد'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        debugDefaultTargetPlatformOverride = null;
      });

      testWidgets('Tapping anywhere on Continue Reading card opens Quran',
          (tester) async {
        configureView(tester);
        SharedPreferences.setMockInitialValues({
          'noor.locale': 'ar',
          'noor.theme': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          _themedPhoneApp(
            prefs: prefs,
            overrides: [
              azkarCategoriesProvider
                  .overrideWith((ref) async => sampleCategories),
              sunnahLibraryProvider
                  .overrideWith((ref) async => sampleSunnahLibrary),
            ],
            profile: profile,
            home: const HomeScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(HomeScreen.continueReadingCardKey), findsOneWidget);
        // Tap the header label inside the card (outside the Continue button).
        await tester.tap(find.text('متابعة القراءة'));
        await tester.pumpAndSettle();

        expect(find.byType(MushafReaderScreen), findsOneWidget);
        expect(tester.takeException(), isNull);

        debugDefaultTargetPlatformOverride = null;
      });

      testWidgets(
          'Unified Azkar tab with Accountability, tap-to-read modal & Duas works cleanly',
          (tester) async {
        configureView(tester);
        SharedPreferences.setMockInitialValues({
          'noor.locale': 'ar',
          'noor.theme': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          _themedPhoneApp(
            prefs: prefs,
            overrides: [
              azkarCategoriesProvider
                  .overrideWith((ref) async => sampleCategories),
              sunnahLibraryProvider
                  .overrideWith((ref) async => sampleSunnahLibrary),
            ],
            profile: profile,
            home: const AzkarScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Single unified tab — NO segmented sub-tab split!
        expect(find.text('الأذكار'), findsOneWidget);
        expect(find.byType(SegmentedButton<int>), findsNothing);
        expect(find.text('إجمالي التقدم'), findsOneWidget);

        // Toggle Fajr Congregation (prayer card, 2 pts / 74 ≈ 3%)
        await tester.tap(find.byKey(const ValueKey('acc_card_fajr_jamaah')));
        await tester.pumpAndSettle();
        expect(find.text('٣%'), findsOneWidget);

        // Quick-check circle on Morning Azkar toggles WITHOUT opening modal
        await tester
            .tap(find.byKey(const ValueKey('acc_check_fajr_morning_azkar')));
        await tester.pumpAndSettle();
        expect(find.text('٥%'), findsOneWidget);
        expect(find.byKey(const ValueKey('acc_modal_toggle_done_btn')),
            findsNothing);

        // Scroll to Everyday Sunnah Azkar and tap Restroom CARD directly
        final cardFinder = find.byKey(const ValueKey('acc_card_misc_restroom'));
        await tester.scrollUntilVisible(
          cardFinder,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(cardFinder);
        await tester.pumpAndSettle();
        expect(find.textContaining('الْخُبْثِ وَالْخَبَائِثِ'), findsOneWidget);

        // Tap docked Mark Done button inside the modal -> marks card done (6/74 ≈ 8%)
        await tester.tap(find.byKey(const ValueKey('acc_modal_toggle_done_btn')));
        await tester.pumpAndSettle();

        // Scroll down to integrated Duas & Ruqyah section and open Quranic Duas
        final duaFinder = find.byKey(const ValueKey('azkar_extra_quranic_duas'));
        await tester.scrollUntilVisible(
          duaFinder,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(duaFinder);
        await tester.pumpAndSettle();
        expect(find.text('أدعية قرآنية'), findsWidgets);
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        // Scroll back to top and confirm ٨% overall progress
        await tester.scrollUntilVisible(
          find.text('٨%'),
          -400,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('٨%'), findsOneWidget);
        expect(tester.takeException(), isNull);

        debugDefaultTargetPlatformOverride = null;
      });
    });
  }
}
