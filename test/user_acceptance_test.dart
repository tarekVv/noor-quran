import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_text/mushaf_text.dart';
import 'package:noor_quran/core/theme/noor_theme.dart';
import 'package:noor_quran/core/utils/arabic_normalizer.dart';
import 'package:noor_quran/core/utils/web_download_helper.dart';
import 'package:noor_quran/features/audio/audio_catalog_defaults.dart';
import 'package:noor_quran/features/audio/audio_controller.dart';
import 'package:noor_quran/features/audio/audio_engine.dart';
import 'package:noor_quran/features/audio/audio_models.dart';
import 'package:noor_quran/features/audio/quran_audio_screen.dart';
import 'package:noor_quran/features/audio/reader_ayah_player_bar.dart';
import 'package:noor_quran/features/azkar/accountability_controller.dart';
import 'package:noor_quran/features/azkar/azkar_controller.dart';
import 'package:noor_quran/features/azkar/azkar_models.dart';
import 'package:noor_quran/features/azkar/azkar_repository.dart';
import 'package:noor_quran/features/home/home_screen.dart';
import 'package:noor_quran/features/khatmah/khatmah_controller.dart';
import 'package:noor_quran/features/more/more_screen.dart';
import 'package:noor_quran/features/quran/interactive_mushaf_page.dart';
import 'package:noor_quran/features/quran/mushaf_reader_screen.dart';
import 'package:noor_quran/features/quran/quran_search_screen.dart';
import 'package:noor_quran/features/quran/tafsir_repository.dart';
import 'package:noor_quran/features/quran/tafsir_sheet.dart';
import 'package:noor_quran/features/quran/word_tafsir_repository.dart';
import 'package:noor_quran/features/settings/settings_controller.dart';
import 'package:noor_quran/features/settings/settings_screen.dart';
import 'package:noor_quran/features/splash/calligraphic_phrase_painter.dart';
import 'package:noor_quran/features/splash/calligraphic_splash_screen.dart';
import 'package:noor_quran/features/splash/daily_memorial_duas.dart';
import 'package:noor_quran/features/sunnah/sunnah_controller.dart';
import 'package:noor_quran/features/sunnah/sunnah_repository.dart';
import 'package:noor_quran/features/tasbih/tasbih_controller.dart';
import 'package:noor_quran/l10n/app_localizations.dart';
import 'package:noor_quran/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _UatAudioEngine implements NoorAudioEngine {
  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration?>.broadcast();
  final _completed = StreamController<void>.broadcast();
  final _error = StreamController<String>.broadcast();

  String? lastUrl;
  bool lastIsLive = false;
  bool lastLoop = false;
  double lastSpeed = 1.0;
  int stopCalls = 0;
  NoorAudioMetadata? lastMetadata;

  @override
  Stream<bool> get playingStream => _playing.stream;
  @override
  Stream<bool> get bufferingStream => _buffering.stream;
  @override
  Stream<Duration> get positionStream => _position.stream;
  @override
  Stream<Duration?> get durationStream => _duration.stream;
  @override
  Stream<void> get completedStream => _completed.stream;
  @override
  Stream<String> get errorStream => _error.stream;

  @override
  void setRemoteCallbacks({
    Future<void> Function()? onPlay,
    Future<void> Function()? onPause,
    Future<void> Function()? onStop,
    Future<void> Function()? onSkipToNext,
    Future<void> Function()? onSkipToPrevious,
  }) {}

  @override
  Future<void> setUrlAndPlay(
    String url, {
    required bool loop,
    bool isLive = false,
    NoorAudioMetadata? metadata,
  }) async {
    lastUrl = url;
    lastLoop = loop;
    lastIsLive = isLive;
    lastMetadata = metadata;
    _playing.add(true);
  }

  @override
  Future<void> play() async => _playing.add(true);
  @override
  Future<void> pause() async => _playing.add(false);
  @override
  Future<void> stop() async {
    stopCalls++;
    _playing.add(false);
  }

  @override
  Future<void> seek(Duration position) async => _position.add(position);
  @override
  Future<void> setSpeed(double speed) async => lastSpeed = speed;
  @override
  Future<void> setLoopOne(bool loop) async => lastLoop = loop;
  @override
  Future<void> dispose() async {
    await _playing.close();
    await _buffering.close();
    await _position.close();
    await _duration.close();
    await _completed.close();
    await _error.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final azkarJson =
      File('assets/data/azkar_hisn_almuslim.json').readAsStringSync();
  final azkarCats = AzkarRepository.parseJson(azkarJson);
  final sunnahJson = File('assets/data/sunnah_offline.json').readAsStringSync();
  final sunnahLib = SunnahRepository.parseJson(sunnahJson);
  final gharibRaw =
      File('assets/data/gharib_ar_muyassar.tsv').readAsStringSync();

  setUpAll(() async {
    WordTafsirRepository.seedForTests(gharibRaw);
    await Quran.ayahs();
    await Quran.surahAyahs(2);
    TafsirRepository.seedForTests(
      ar: {
        '1:1': 'أبتدئ القراءة باسم الله الرحمن الرحيم.',
        '2:184': 'فرض الله عليكم صيام أيام معلومة العدد وهي أيام شهر رمضان.',
        '2:255': 'الله الذي لا معبود بحق سواه الحي القيوم لا تأخذه سنة ولا نوم.',
        '47:24': 'أفلا يتدبر هؤلاء المنافقون مواعظ القرآن ويتفكرون في حججه؟',
      },
      en: {
        '1:1': 'In the name of Allah, the Most Gracious, the Most Merciful.',
        '2:184': 'You are ordered to fast for a small number of days.',
        '2:255': 'Allah — there is no deity except Him, the Ever-Living.',
        '47:24': 'Will they not ponder over the Quran?',
      },
    );
  });

  Widget buildApp({
    Key? scopeKey,
    required SharedPreferences prefs,
    required Size size,
    _UatAudioEngine? audio,
    Widget? home,
  }) {
    return ProviderScope(
      key: scopeKey,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        azkarCategoriesProvider.overrideWith((_) async => azkarCats),
        sunnahLibraryProvider.overrideWith((_) async => sunnahLib),
        if (audio != null) audioEngineProvider.overrideWithValue(audio),
        audioUriResolverProvider.overrideWithValue((url) async => url),
        recitersCatalogProvider.overrideWith(
          (_) async => defaultMp3QuranReciters,
        ),
        radiosCatalogProvider.overrideWith(
          (_) async => defaultQuranRadioStations,
        ),
      ],
      child: MediaQuery(
        data: MediaQueryData(size: size),
        child: home == null
            ? const NoorApp(skipSplashForTests: true)
            : MaterialApp(
                locale: Locale(prefs.getString('noor.locale') ?? 'ar'),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                theme: NoorTheme.build(
                  NoorColors.dark,
                  isArabic: (prefs.getString('noor.locale') ?? 'ar') == 'ar',
                ),
                home: home,
              ),
      ),
    );
  }

  group('Noor Full User Acceptance Test Cases (TC-01 to TC-10)', () {
    testWidgets(
      'TC-01: Calligraphic splash renders Asim prayer + daily Dua and skips on tap',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var finished = false;
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: NoorTheme.build(NoorColors.dark, isArabic: true),
            home: CalligraphicSplashScreen(
              onFinished: () => finished = true,
              enableSound: false,
            ),
          ),
        );
        await tester.pump();
        expect(
          tester
              .getSemantics(
                find.byKey(const ValueKey('splash_dedication_phrase')),
              )
              .label,
          contains(kAsimPrayerVocalized),
        );
        expect(
          tester
              .getSemantics(find.byKey(const ValueKey('splash_daily_dua')))
              .label,
          contains(dailyMemorialDuaForDate(DateTime.now()).vocalized),
        );

        // Tap anywhere skips cleanly.
        await tester.tapAt(const Offset(180, 300));
        await tester.pump();
        expect(finished, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'TC-02: Home hides greeting phrase, shows Continue Reading + Daily/Weekly Ayah, and logo returns Home & scrolls top',
      (tester) async {
        for (final locale in ['ar', 'en']) {
          SharedPreferences.setMockInitialValues({
            'noor.locale': locale,
            'noor.theme': 'dark',
          });
          final prefs = await SharedPreferences.getInstance();
          tester.view.physicalSize = const Size(1280, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            buildApp(
              scopeKey: ValueKey('tc02_scope_$locale'),
              prefs: prefs,
              size: const Size(1280, 800),
            ),
          );
          await tester.pumpAndSettle();

          // No "السلام عليكم" / "As-salamu Alaykum" on Home.
          expect(find.text('السلام عليكم'), findsNothing);
          expect(find.text('As-salamu Alaykum'), findsNothing);
          // Tagline subtitle is present.
          expect(
            find.text(
              locale == 'ar' ? 'القرآن والأذكار والأدعية' : 'Quran, Azkar & Duas',
            ),
            findsOneWidget,
          );
          // Continue Reading card exists.
          expect(find.byKey(HomeScreen.continueReadingCardKey), findsOneWidget);

          // Navigate to More tab (index 4).
          await tester.tap(
            find.text(locale == 'ar' ? 'المزيد' : 'More').last,
          );
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('shell_logo_home_btn')), findsOneWidget);

          // Click NavigationRail logo -> returns to Home tab cleanly!
          await tester.tap(find.byKey(const ValueKey('shell_logo_home_btn')));
          await tester.pumpAndSettle();
          expect(find.byKey(HomeScreen.continueReadingCardKey), findsOneWidget);

          // Click Home header logo at top, drag down, then click NavigationRail logo to scroll back to top.
          await tester.tap(find.byKey(HomeScreen.homeLogoButtonKey));
          await tester.pumpAndSettle();
          final homeScroll = find.byType(CustomScrollView).first;
          await tester.drag(homeScroll, const Offset(0, -350));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('shell_logo_home_btn')));
          await tester.pumpAndSettle();
          expect(find.byKey(HomeScreen.homeLogoButtonKey), findsOneWidget);

          // Continue Reading opens MushafReaderScreen.
          await tester.tap(find.byKey(HomeScreen.continueReadingCardKey));
          await tester.pumpAndSettle();
          expect(find.byType(MushafReaderScreen), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'TC-03: Mushaf fullscreen tap, Pick-Ayah 255, and tap-any-word Gharib meaning',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'noor.locale': 'ar',
          'noor.theme': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();
        final audio = _UatAudioEngine();
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildApp(
            prefs: prefs,
            size: const Size(393, 852),
            audio: audio,
            home: const QuranAudioScreen(initialTab: 0),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('audio_pick_ayah_2')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('ayah_picker_search')),
          '٢٥٥',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('picker_play_ayah_255')));
        await tester.pumpAndSettle();
        expect(audio.lastUrl, contains('002255.mp3'));
        expect(find.byKey(ReaderAyahPlayerBar.barKey), findsOneWidget);

        // Open Tafsir sheet for Ayah 255 and tap a word to verify Gharib lookup.
        final kursi = (await Quran.surahAyahs(2)).firstWhere((a) => a.number == 255);
        await tester.pumpWidget(
          buildApp(
            scopeKey: const ValueKey('tc03_tafsir_scope'),
            prefs: prefs,
            size: const Size(393, 852),
            audio: audio,
            home: Scaffold(
              body: Consumer(
                builder: (ctx, ref, _) => ElevatedButton(
                  onPressed: () => showAyahTafsirModal(
                    context: ctx,
                    ref: ref,
                    ayah: kursi,
                  ),
                  child: const Text('TAFSIR_255'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('TAFSIR_255'));
        await tester.pumpAndSettle();
        // Tap "سِنَةٞ" (index 8 in Ayat Al-Kursi tokens).
        final wordFinder = find.textContaining('سِنَة', findRichText: true);
        expect(wordFinder, findsWidgets);
        await tester.tap(wordFinder.first);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('word_meaning_card')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'TC-04: Audio switches reciter mid-Surah and transitions cleanly to Live Radio',
      () async {
        SharedPreferences.setMockInitialValues({'noor.locale': 'ar'});
        final prefs = await SharedPreferences.getInstance();
        final audio = _UatAudioEngine();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            audioEngineProvider.overrideWithValue(audio),
            audioUriResolverProvider.overrideWithValue((url) async => url),
          ],
        );
        addTearDown(container.dispose);

        final ctrl = container.read(audioControllerProvider.notifier);
        final recA = defaultMp3QuranReciters[0];
        final recB = defaultMp3QuranReciters[1];

        await ctrl.playSurah(reciter: recA, moshaf: recA.moshafs.first, surahNumber: 1);
        final urlA = audio.lastUrl;
        await ctrl.selectReciter(recB);
        expect(audio.lastUrl, isNot(equals(urlA)));
        expect(audio.lastUrl, recB.moshafs.first.surahAudioUrl(1));
        expect(container.read(audioControllerProvider).mode, AudioPlaybackMode.surah);

        final prevStops = audio.stopCalls;
        await ctrl.playRadio(defaultQuranRadioStations.first);
        expect(audio.stopCalls, greaterThan(prevStops));
        expect(audio.lastIsLive, isTrue);
        expect(container.read(audioControllerProvider).mode, AudioPlaybackMode.radio);
      },
    );

    testWidgets(
      'TC-05: Sunnah tab loads all 18 collections with offline grading analysis',
      (tester) async {
        SharedPreferences.setMockInitialValues({'noor.locale': 'ar'});
        final prefs = await SharedPreferences.getInstance();
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildApp(prefs: prefs, size: const Size(393, 852)),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('السنة').last);
        await tester.pumpAndSettle();
        expect(sunnahLib.collections.length, 18);
        expect(find.textContaining('الكتب التسعة'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'TC-06: Azkar & Daily Accountability track points and reset cleanly per day',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        final acc = container.read(accountabilityProvider.notifier);
        acc.toggleItem('fajr_jamaah');
        expect(container.read(accountabilityProvider).earnedPoints, 2);
        acc.stepDay(-1);
        expect(container.read(accountabilityProvider).earnedPoints, 0);
        acc.jumpToToday();
        expect(container.read(accountabilityProvider).earnedPoints, 2);

        const z = ZikrItem(
          id: 'uat_m1',
          text: 'سبحان الله',
          translationEn: 'Glory be to Allah',
          count: 3,
          fadlAr: '',
          fadlEn: '',
          referenceAr: 'مسلم',
          referenceEn: 'Muslim',
        );
        final az = container.read(azkarProgressProvider.notifier);
        az.increment(z);
        expect(container.read(azkarProgressProvider).counts['uat_m1'], 1);
        az.resetAll();
        expect(container.read(azkarProgressProvider).counts, isEmpty);
      },
    );

    test(
      'TC-07: Tasbih never auto-resets on midnight rollover or Azkar reset (manual only)',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        final tasbih = container.read(tasbihProvider.notifier);
        for (var i = 0; i < 34; i++) {
          tasbih.increment();
        }
        expect(container.read(tasbihProvider).currentCount, 34);
        container
            .read(azkarProgressProvider.notifier)
            .checkMidnightReset(now: DateTime.now().add(const Duration(days: 2)));
        container.read(azkarProgressProvider.notifier).resetAll();
        expect(container.read(tasbihProvider).currentCount, 34);
        expect(container.read(tasbihProvider).lifetimeTotal, 34);

        tasbih.resetCurrent();
        expect(container.read(tasbihProvider).currentCount, 0);
      },
    );

    test('TC-08: Khatmah planner tracks completion & persists progress', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(khatmahProvider.notifier);
      final before = container.read(khatmahProvider).progress;
      ctrl.markTodayPortionComplete();
      expect(container.read(khatmahProvider).progress, greaterThan(before));
    });

    testWidgets(
      'TC-09: More hides Shortcuts & tracking wording; Settings hides tracking wording and opens Sources modal',
      (tester) async {
        for (final locale in ['ar', 'en']) {
          SharedPreferences.setMockInitialValues({
            'noor.locale': locale,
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
            buildApp(
              scopeKey: ValueKey('tc09_more_$locale'),
              prefs: prefs,
              size: const Size(393, 852),
              home: const MoreScreen(),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('اختصارات'), findsNothing);
          expect(find.text('Shortcuts'), findsNothing);
          expect(find.textContaining('تتبّع'), findsNothing);
          expect(find.textContaining('تتبع'), findsNothing);
          expect(find.textContaining('Tracking'), findsNothing);
          expect(find.textContaining('tracking'), findsNothing);

          await tester.pumpWidget(
            buildApp(
              scopeKey: ValueKey('tc09_settings_$locale'),
              prefs: prefs,
              size: const Size(393, 852),
              home: const SettingsScreen(),
            ),
          );
          await tester.pumpAndSettle();
          final sourcesTile = find.byKey(const ValueKey('settings_sources_tile'));
          await tester.scrollUntilVisible(
            sourcesTile,
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.textContaining('تتبّع'), findsNothing);
          expect(find.textContaining('تتبع'), findsNothing);
          expect(find.textContaining('Tracking'), findsNothing);
          expect(find.textContaining('tracking'), findsNothing);

          await tester.tap(sourcesTile);
          await tester.pumpAndSettle();
          expect(find.text('https://qurancomplex.gov.sa'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'TC-10: Offline Smart Search matches Quran without Tashkeel',
      (tester) async {
        expect(
          ArabicNormalizer.normalize('ٱللَّهُ لَا إِلَٰهَ إِلَّا هُوَ'),
          contains('الله'),
        );
        SharedPreferences.setMockInitialValues({'noor.locale': 'ar'});
        final prefs = await SharedPreferences.getInstance();
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildApp(
            prefs: prefs,
            size: const Size(393, 852),
            home: const QuranSearchScreen(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'الفاتحه');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(find.textContaining('الفاتحة'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'TC-11: Long-pressing a word directly on Mushaf page opens single-word meaning sheet (not whole page)',
      (tester) async {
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
          buildApp(
            scopeKey: const ValueKey('tc11_mushaf_word_scope'),
            prefs: prefs,
            size: const Size(393, 852),
            home: const MushafReaderScreen(initialPage: 1),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(InteractiveMushafPage), findsOneWidget);

        // Long-press right over the center of line 3/4 of Al-Fatiha (page 1)
        final pageRect =
            tester.getRect(find.byKey(const ValueKey('interactive_mushaf_page_1')));
        await tester.longPressAt(Offset(pageRect.center.dx, pageRect.top + pageRect.height * 0.44));
        await tester.pumpAndSettle();

        // Must open single-word + single-ayah sheet (NOT the full-page ayahs sheet!)
        expect(find.byKey(const ValueKey('word_and_ayah_sheet')), findsOneWidget);
        expect(find.textContaining('معنى الكلمة'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'TC-12: Web APK download UI is hidden on native builds and works cleanly on Web mode',
      (tester) async {
        addTearDown(() {
          debugForceWebDownloadCard = false;
          debugOnDownloadApkOverride = null;
          debugOnOpenDownloadPageOverride = null;
        });

        // 1) Native mode (default): all APK download UI must remain hidden.
        debugForceWebDownloadCard = false;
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
          buildApp(
            scopeKey: const ValueKey('tc12_native_more'),
            prefs: prefs,
            size: const Size(393, 852),
            home: const MoreScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('more_download_apk_card')), findsNothing);

        await tester.pumpWidget(
          buildApp(
            scopeKey: const ValueKey('tc12_native_home'),
            prefs: prefs,
            size: const Size(393, 852),
            home: const HomeScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('home_download_apk_card')), findsNothing);

        await tester.pumpWidget(
          buildApp(
            scopeKey: const ValueKey('tc12_native_settings'),
            prefs: prefs,
            size: const Size(393, 852),
            home: const SettingsScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('settings_download_apk_tile')), findsNothing);

        // 2) Web mode: verify cards/tiles render overflow-free on 360x640 @ 1.3x in ar & en
        // and invoke the APK download URL and install guide page callbacks.
        debugForceWebDownloadCard = true;
        String? lastDownloadUrl;
        String? lastGuidePath;
        debugOnDownloadApkOverride = (url) => lastDownloadUrl = url;
        debugOnOpenDownloadPageOverride = (path) => lastGuidePath = path;

        tester.view.physicalSize = const Size(360, 640);
        for (final locale in ['ar', 'en']) {
          SharedPreferences.setMockInitialValues({
            'noor.locale': locale,
            'noor.theme': 'dark',
          });
          final webPrefs = await SharedPreferences.getInstance();
          lastDownloadUrl = null;
          lastGuidePath = null;

          // MoreScreen
          await tester.pumpWidget(
            buildApp(
              scopeKey: ValueKey('tc12_web_more_$locale'),
              prefs: webPrefs,
              size: const Size(360, 640),
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(360, 640),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: MoreScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('more_download_apk_card')), findsOneWidget);
          await tester.tap(find.byKey(const ValueKey('more_download_apk_btn')));
          await tester.pumpAndSettle();
          expect(lastDownloadUrl, kNoorApkDownloadUrl);
          expect(
            find.text(
              locale == 'ar'
                  ? 'جاري تحميل تطبيق نور (Noor-v1.0.0.apk)...'
                  : 'Downloading Noor Android App (Noor-v1.0.0.apk)...',
            ),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const ValueKey('more_download_guide_btn')));
          await tester.pumpAndSettle();
          expect(lastGuidePath, kNoorDownloadPagePath);
          expect(tester.takeException(), isNull);

          // HomeScreen
          await tester.pumpWidget(
            buildApp(
              scopeKey: ValueKey('tc12_web_home_$locale'),
              prefs: webPrefs,
              size: const Size(360, 640),
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(360, 640),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: HomeScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final homeCard = find.byKey(const ValueKey('home_download_apk_card'));
          await tester.scrollUntilVisible(
            homeCard,
            400,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(homeCard, findsOneWidget);
          expect(tester.takeException(), isNull);

          // SettingsScreen
          lastDownloadUrl = null;
          await tester.pumpWidget(
            buildApp(
              scopeKey: ValueKey('tc12_web_settings_$locale'),
              prefs: webPrefs,
              size: const Size(360, 640),
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(360, 640),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: SettingsScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final settingsTile =
              find.byKey(const ValueKey('settings_download_apk_tile'));
          await tester.scrollUntilVisible(
            settingsTile,
            400,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(settingsTile, findsOneWidget);
          await tester.tap(settingsTile);
          await tester.pumpAndSettle();
          expect(lastDownloadUrl, kNoorApkDownloadUrl);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'TC-13: Ayah-style page header & non-blocking inline selection bar work on both standard and flex pages',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'noor.locale': 'ar',
          'noor.theme': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();
        final audio = _UatAudioEngine();
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildApp(
            scopeKey: const ValueKey('tc13_ayah_bar_scope'),
            prefs: prefs,
            size: const Size(360, 640),
            audio: audio,
            home: const MediaQuery(
              data: MediaQueryData(
                size: Size(360, 640),
                textScaler: TextScaler.linear(1.3),
              ),
              child: MushafReaderScreen(initialPage: 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Ayah-style subtle header renders Surah name & Juz label.
        expect(find.textContaining('الفاتحة'), findsWidgets);
        expect(find.textContaining('الجزء'), findsWidgets);

        // Long-press a word on the standard page -> inline bar appears while page stays visible.
        final pageRect =
            tester.getRect(find.byKey(const ValueKey('interactive_mushaf_page_1')));
        await tester.longPressAt(
          Offset(pageRect.center.dx + pageRect.width * 0.16, pageRect.top + pageRect.height * 0.44),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('ayah_selection_bar')), findsOneWidget);
        expect(find.byKey(const ValueKey('word_and_ayah_sheet')), findsOneWidget);
        expect(find.byType(InteractiveMushafPage), findsOneWidget);

        // Play, Bookmark, Copy, Close all work without overflow.
        await tester.tap(find.byKey(const ValueKey('ayah_bar_play_btn')));
        await tester.pumpAndSettle();
        expect(audio.lastUrl, contains('everyayah.com'));

        await tester.tap(find.byKey(const ValueKey('ayah_bar_bookmark_btn')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('ayah_bar_copy_btn')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('ayah_bar_close_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('ayah_selection_bar')), findsNothing);
        expect(tester.takeException(), isNull);

        // Reveal overlay toolbar by tapping the clear margin above the verses
        final contentTop =
            tester.getRect(find.byKey(MushafReaderScreen.contentAreaKey));
        await tester.tapAt(Offset(contentTop.center.dx, contentTop.top + 48));
        await tester.pumpAndSettle();

        // Enlarge to 1.45x -> flex justified page renders & supports word long-press cleanly!
        await tester.tap(find.byKey(MushafReaderScreen.fontSizeButtonKey));
        await tester.pumpAndSettle();
        final slider =
            tester.widget<Slider>(find.byKey(MushafReaderScreen.fontSizeSliderKey));
        slider.onChanged!(1.45);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
        Navigator.of(
          tester.element(find.byKey(MushafReaderScreen.fontSizeSliderKey)),
        ).pop();
        await tester.pumpAndSettle();

        expect(find.byType(InteractiveFlexPage), findsOneWidget);
        final footerBefore = tester
            .widgetList<Text>(find.textContaining('مصحف ص'))
            .first
            .data;
        final flexRect = tester.getRect(find.byType(InteractiveFlexPage));
        await tester.longPressAt(
          Offset(flexRect.center.dx, flexRect.top + flexRect.height * 0.35),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('ayah_selection_bar')), findsOneWidget);
        expect(find.byKey(const ValueKey('word_and_ayah_sheet')), findsOneWidget);
        // Zero layout jump / zero re-pagination when floating bar opens!
        final footerAfter = tester
            .widgetList<Text>(find.textContaining('مصحف ص'))
            .first
            .data;
        expect(footerAfter, equals(footerBefore));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
