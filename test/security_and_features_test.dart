import 'dart:async';
import 'dart:convert';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mushaf_text/mushaf_text.dart';
import 'package:noor_quran/core/security/secure_network.dart';
import 'package:noor_quran/core/services/backup_service.dart';
import 'package:noor_quran/core/theme/noor_theme.dart';
import 'package:noor_quran/core/utils/svg_path_parser.dart';
import 'package:noor_quran/features/audio/audio_catalog_defaults.dart';
import 'package:noor_quran/features/audio/audio_controller.dart';
import 'package:noor_quran/features/audio/audio_engine.dart';
import 'package:noor_quran/features/audio/audio_models.dart';
import 'package:noor_quran/features/audio/quran_audio_screen.dart';
import 'package:noor_quran/features/audio/reader_ayah_player_bar.dart';
import 'package:noor_quran/features/quran/mushaf_reader_screen.dart';
import 'package:noor_quran/features/quran/surah_reader_screen.dart';
import 'package:noor_quran/features/quran/tafsir_repository.dart';
import 'package:noor_quran/features/quran/tafsir_sheet.dart';
import 'package:noor_quran/features/quran/word_tafsir_repository.dart';
import 'package:noor_quran/features/settings/settings_controller.dart';
import 'package:noor_quran/features/settings/settings_screen.dart';
import 'package:noor_quran/features/sunnah/sunnah_models.dart';
import 'package:noor_quran/features/sunnah/sunnah_repository.dart';
import 'package:noor_quran/features/sunnah/sunnah_screen.dart';
import 'package:noor_quran/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAudioEngine implements NoorAudioEngine {
  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration?>.broadcast();
  final _completed = StreamController<void>.broadcast();
  final _error = StreamController<String>.broadcast();

  String? lastUrl;
  bool lastLoop = false;
  bool lastIsLive = false;
  double lastSpeed = 1.0;
  bool isPlaying = false;
  bool stopped = false;
  int stopCalls = 0;
  NoorAudioMetadata? lastMetadata;
  final List<String> callHistory = [];
  final List<bool> isLiveCalls = [];

  Future<void> Function()? remoteOnPlay;
  Future<void> Function()? remoteOnPause;
  Future<void> Function()? remoteOnStop;
  Future<void> Function()? remoteOnSkipToNext;
  Future<void> Function()? remoteOnSkipToPrevious;

  void emitCompleted() => _completed.add(null);
  void emitError(String message) => _error.add(message);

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
  }) {
    remoteOnPlay = onPlay;
    remoteOnPause = onPause;
    remoteOnStop = onStop;
    remoteOnSkipToNext = onSkipToNext;
    remoteOnSkipToPrevious = onSkipToPrevious;
  }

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
    isPlaying = true;
    stopped = false;
    isLiveCalls.add(isLive);
    callHistory.add('play:$url:live=$isLive');
    _playing.add(true);
  }

  @override
  Future<void> play() async {
    isPlaying = true;
    callHistory.add('resume');
    _playing.add(true);
  }

  @override
  Future<void> pause() async {
    isPlaying = false;
    callHistory.add('pause');
    _playing.add(false);
  }

  @override
  Future<void> stop() async {
    isPlaying = false;
    stopped = true;
    stopCalls++;
    callHistory.add('stop');
    _playing.add(false);
  }

  @override
  Future<void> seek(Duration position) async {
    _position.add(position);
  }

  @override
  Future<void> setSpeed(double speed) async {
    lastSpeed = speed;
  }

  @override
  Future<void> setLoopOne(bool loop) async {
    lastLoop = loop;
  }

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

  group('SecureNetwork hardening', () {
    test('allows only allowlisted HTTPS API hosts', () {
      expect(
        SecureNetwork.validateApiUri(
          'https://www.mp3quran.net/api/v3/reciters?language=ar',
        ).host,
        'www.mp3quran.net',
      );
      expect(
        SecureNetwork.validateApiUri(
          'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/info.json',
        ).host,
        'cdn.jsdelivr.net',
      );

      for (final bad in [
        'http://www.mp3quran.net/api/v3/reciters', // cleartext
        'https://evil.example.com/api', // untrusted host
        'https://127.0.0.1/api', // loopback SSRF
        'https://192.168.1.1/admin', // private LAN SSRF
        'https://169.254.169.254/latest/meta-data', // cloud metadata SSRF
        'https://localhost/test', // localhost SSRF
        'https://user:pass@www.mp3quran.net/api', // embedded credentials
        'https://www.mp3quran.net:8443/api', // non-standard port
        'https://[::1]/api', // IPv6 loopback
        'ftp://www.mp3quran.net/file', // bad scheme
        'https://www.mp3quran.net/bad\nheader', // control char
      ]) {
        expect(
          () => SecureNetwork.validateApiUri(bad),
          throwsA(isA<SecureNetworkException>()),
          reason: 'Expected block for: $bad',
        );
      }
    });

    test('validates audio CDNs and upgrades trusted http:// to https://', () {
      expect(
        SecureNetwork.validateAudioUri(
          'http://cdn.mp3quran.net/audio/mishary-alafasy/r1/001.mp3',
        ).scheme,
        'https',
      );
      expect(
        SecureNetwork.validateAudioUri(
          'https://backup.qurango.net/radio/mix',
        ).host,
        'backup.qurango.net',
      );
      expect(
        () => SecureNetwork.validateAudioUri('https://attacker.com/stream.mp3'),
        throwsA(isA<SecureNetworkException>()),
      );
      expect(
        () => SecureNetwork.validateAudioUri('http://10.0.0.1/audio.mp3'),
        throwsA(isA<SecureNetworkException>()),
      );
      expect(
        SecureNetwork.validateAudioUri(
          'https://stream.radiojar.com/8s5u5tpdtwzuv',
        ).scheme,
        'https',
      );
      expect(
        SecureNetwork.validateAudioUri(
          'https://stream.radiojar.com/0tpy1h0kxtzuv',
        ).scheme,
        'https',
      );
      expect(defaultQuranRadioStations.first.id, 99001); // Cairo
      expect(defaultQuranRadioStations[1].id, 109082); // Saudi
      for (final station in defaultQuranRadioStations) {
        final validated = SecureNetwork.validateAudioUri(station.url);
        expect(
          validated.scheme,
          'https',
          reason: 'Expected HTTPS for radio station ${station.id}',
        );
      }
    });

    test('resolvePlayableAudioUri upgrades radiojar 302 to HTTPS and blocks SSRF',
        () async {
      final upgradeClient = MockClient.streaming((req, _) async {
        return http.StreamedResponse(
          const Stream<List<int>>.empty(),
          302,
          headers: {
            'location':
                'http://n12.radiojar.com/8s5u5tpdtwzuv?rj-ttl=5&rj-tok=abc',
          },
        );
      });
      final upgraded = await SecureNetwork.resolvePlayableAudioUri(
        'https://stream.radiojar.com/8s5u5tpdtwzuv',
        client: upgradeClient,
        forceProbe: true,
      );
      expect(
        upgraded.toString(),
        'https://n12.radiojar.com/8s5u5tpdtwzuv?rj-ttl=5&rj-tok=abc',
      );

      for (final evilLoc in [
        'https://evil.example.com/steal.mp3',
        'http://127.0.0.1/ssrf',
      ]) {
        final badClient = MockClient.streaming((req, _) async {
          return http.StreamedResponse(
            const Stream<List<int>>.empty(),
            302,
            headers: {'location': evilLoc},
          );
        });
        expect(
          () => SecureNetwork.resolvePlayableAudioUri(
            'https://stream.radiojar.com/8s5u5tpdtwzuv',
            client: badClient,
            forceProbe: true,
          ),
          throwsA(isA<SecureNetworkException>()),
          reason: 'Expected SSRF/untrusted redirect block for $evilLoc',
        );
      }
    });

    test('enforces hard payload size cap in getJson', () async {
      final bigBody = '{"data":"${'a' * 1024}"}';
      final mockClient = MockClient(
        (_) async => http.Response(bigBody, 200),
      );
      expect(
        () => SecureNetwork.getJson(
          'https://www.mp3quran.net/api/v3/radios',
          client: mockClient,
          maxBytes: 256,
        ),
        throwsA(
          predicate<SecureNetworkException>(
            (e) => e.kind == SecureNetworkErrorKind.payloadTooLarge,
          ),
        ),
      );

      final validClient = MockClient(
        (_) async => http.Response(jsonEncode({'ok': true}), 200),
      );
      final parsed = await SecureNetwork.getJson(
        'https://www.mp3quran.net/api/v3/radios',
        client: validClient,
      );
      expect(parsed['ok'], isTrue);
    });
  });

  group('Hardened parsers & DoS resilience', () {
    test('SvgPathParser survives malformed, truncated, and oversized inputs', () {
      expect(() => SvgPathParser.parse('M 10'), returnsNormally);
      expect(() => SvgPathParser.parse('C 1 2 3'), returnsNormally);
      expect(() => SvgPathParser.parse('L NaN Infinity'), returnsNormally);
      expect(() => SvgPathParser.parse('Q ZZZ @@@'), returnsNormally);
      expect(
        () => SvgPathParser.parse('M 0 0 ' * 40000),
        returnsNormally,
      );
    });

    test('BackupService rejects oversized and malformed nested payloads', () {
      final oversized = '{"schema":"noor_backup_v1","pad":"${'x' * (600 * 1024)}"}';
      expect(() => BackupService.decode(oversized), throwsFormatException);
      expect(
        () => BackupService.decode('{"schema":"noor_backup_v1","settings":"bad"}'),
        throwsFormatException,
      );
      expect(
        () => BackupService.decode('{"schema":"noor_backup_v1","bookmarks":{}}'),
        throwsFormatException,
      );
    });
  });

  group('Offline Sunnah dataset, analyzer & path safety', () {
    test('loads all 18 Sunnah.com collections, 8 offline chapters & grades',
        () async {
      final lib = await SunnahRepository.loadLibrary();
      expect(lib.collections.length, 18);
      expect(lib.byGroup('nine_books').length, 9);
      expect(lib.byGroup('other_books').length, 6);
      expect(lib.byGroup('forties').length, 3);

      expect(lib.offlineSections['nawawi_1']?.length, 42);
      expect(lib.offlineSections['qudsi_1']?.length, 40);
      expect(lib.offlineSections['dehlawi_1']?.length, 40);
      expect(lib.offlineSections['bukhari_1']?.length, 7);
      expect(lib.offlineSections['muslim_1']?.length, 25);
      expect(lib.offlineSections['abudawud_1']?.length, 15);
      expect(lib.offlineSections['riyad_assalihin_1']?.length, 15);
      expect(lib.offlineSections['shamail_muhammadiyah_1']?.length, 10);

      // Multi-scholar grading preserved on Abu Dawud Book 1
      final abudawudFirst = lib.offlineSections['abudawud_1']!.first;
      expect(abudawudFirst.grades.length, greaterThanOrEqualTo(3));
      expect(abudawudFirst.inBookHadith, isNotNull);

      // SunnahGradeAnalyzer classifies & localizes accurately
      expect(
        SunnahGradeAnalyzer.classify('Agreed Upon (Sahih)'),
        SunnahGradeCategory.sahih,
      );
      expect(
        SunnahGradeAnalyzer.classify('Hasan Sahih'),
        SunnahGradeCategory.sahih,
      );
      expect(
        SunnahGradeAnalyzer.classify('Isnaad Hasan'),
        SunnahGradeCategory.hasan,
      );
      expect(
        SunnahGradeAnalyzer.classify('Daif Jiddan'),
        SunnahGradeCategory.daif,
      );
      expect(
        SunnahGradeAnalyzer.classify('Mawdu'),
        SunnahGradeCategory.mawdu,
      );
      expect(
        SunnahGradeAnalyzer.localizeGrade('Agreed Upon (Sahih)', isArabic: true),
        'متفق عليه (صحيح)',
      );
      expect(
        SunnahGradeAnalyzer.localizeScholar('Al-Albani', isArabic: true),
        'الألباني',
      );
      expect(
        SunnahGradeAnalyzer.localizeScholar('Shuaib Al Arnaut', isArabic: true),
        'شعيب الأرنؤوط',
      );

      // Search works with Arabic normalization & English
      expect(SunnahRepository.searchLoaded('الاعمال بالنيات'), isNotEmpty);
      expect(SunnahRepository.searchLoaded('intentions'), isNotEmpty);

      // Blocks path traversal attempts on both fawaz & ahmedbaset sources
      expect(
        () => SunnahRepository.loadSection(
          collectionId: '../secret',
          sectionNumber: 1,
        ),
        throwsA(isA<SecureNetworkException>()),
      );
      expect(
        () => SunnahRepository.loadSection(
          collectionId: 'bukhari',
          sectionNumber: 999,
        ),
        throwsA(isA<SecureNetworkException>()),
      );
      expect(
        () => SunnahRepository.loadSection(
          collectionId: 'ahmed',
          sectionNumber: 2,
          collection: const SunnahCollectionMeta(
            id: 'ahmed',
            group: 'nine_books',
            source: 'ahmedbaset',
            sourcePath: '../../etc/passwd',
            nameAr: 'اختبار',
            nameEn: 'Test',
            authorAr: '',
            authorEn: '',
            fullyBundled: false,
            hadithCount: 1,
            sections: [],
          ),
        ),
        throwsA(isA<SecureNetworkException>()),
      );
    });
  });

  group('NoorAudioController with fake engine', () {
    test('plays reciter surah, radio, speed, loop, next/prev, and blocks bad URL',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fake = _FakeAudioEngine();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          audioEngineProvider.overrideWithValue(fake),
          audioUriResolverProvider.overrideWithValue((url) async => url),
        ],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(audioControllerProvider.notifier);
      final reciter = defaultMp3QuranReciters.first;
      final moshaf = reciter.moshafs.first;

      await ctrl.playSurah(reciter: reciter, moshaf: moshaf, surahNumber: 1);
      expect(container.read(audioControllerProvider).isPlaying, isTrue);
      expect(fake.lastUrl, endsWith('/001.mp3'));
      expect(fake.lastUrl, startsWith('https://'));

      await ctrl.nextSurah();
      expect(container.read(audioControllerProvider).surahNumber, 2);
      expect(fake.lastUrl, endsWith('/002.mp3'));

      await ctrl.previousSurah();
      expect(container.read(audioControllerProvider).surahNumber, 1);

      await ctrl.setSpeed(1.25);
      expect(fake.lastSpeed, 1.25);

      await ctrl.toggleLoopOne();
      expect(fake.lastLoop, isTrue);

      await ctrl.playRadio(defaultQuranRadioStations.first);
      expect(
        container.read(audioControllerProvider).mode,
        AudioPlaybackMode.radio,
      );
      expect(fake.lastUrl, startsWith('https://'));

      // Untrusted radio URL is rejected
      await ctrl.playRadio(
        const RadioStationItem(
          id: 999,
          nameAr: 'خبيث',
          nameEn: 'Bad',
          url: 'https://evil.example.com/hack.mp3',
        ),
      );
      expect(container.read(audioControllerProvider).errorMessage, isNotNull);

      await ctrl.stop();
      expect(
        container.read(audioControllerProvider).mode,
        AudioPlaybackMode.idle,
      );
      expect(fake.stopped, isTrue);
    });
  });

  group('SunnahScreen & QuranAudioScreen responsive widgets', () {
    for (final cfg in [
      (size: const Size(360, 640), locale: const Locale('ar'), scale: 1.3),
      (size: const Size(393, 852), locale: const Locale('en'), scale: 1.0),
    ]) {
      testWidgets(
        'SunnahScreen & QuranAudioScreen render cleanly on ${cfg.size.width} ${cfg.locale.languageCode}',
        (tester) async {
          SharedPreferences.setMockInitialValues({
            'noor.locale': cfg.locale.languageCode,
            'noor.theme': 'dark',
          });
          final prefs = await SharedPreferences.getInstance();
          final fake = _FakeAudioEngine();
          tester.view.physicalSize = cfg.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                audioEngineProvider.overrideWithValue(fake),
                recitersCatalogProvider.overrideWith(
                  (_) async => defaultMp3QuranReciters,
                ),
                radiosCatalogProvider.overrideWith(
                  (_) async => defaultQuranRadioStations,
                ),
              ],
              child: MaterialApp(
                locale: cfg.locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                theme: NoorTheme.build(
                  NoorColors.dark,
                  isArabic: cfg.locale.languageCode == 'ar',
                ),
                home: MediaQuery(
                  data: MediaQueryData(
                    size: cfg.size,
                    textScaler: TextScaler.linear(cfg.scale),
                  ),
                  child: const SunnahScreen(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.textContaining('Sunnah.com'), findsNothing);
          if (cfg.locale.languageCode == 'ar') {
            expect(find.text('الكتب التسعة'), findsOneWidget);
          }

          // Render SunnahCollectionScreen & SunnahSectionReaderScreen (Abu Dawud Book 1 analysis)
          final lib = await SunnahRepository.loadLibrary();
          final abudawud = lib.collectionById('abudawud')!;
          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey('abudawud_scope_${cfg.size.width}_${cfg.locale}'),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
              ],
              child: MaterialApp(
                locale: cfg.locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                theme: NoorTheme.build(
                  NoorColors.dark,
                  isArabic: cfg.locale.languageCode == 'ar',
                ),
                home: MediaQuery(
                  data: MediaQueryData(
                    size: cfg.size,
                    textScaler: TextScaler.linear(cfg.scale),
                  ),
                  child: SunnahSectionReaderScreen(
                    collection: abudawud,
                    section: abudawud.sections.first,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (cfg.locale.languageCode == 'ar') {
            expect(find.text('التخريج والحكم على الحديث'), findsWidgets);
          } else {
            expect(find.text('Hadith Analysis & Grading'), findsWidgets);
          }

          // Render QuranAudioScreen (Reciters + Radio)
          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey('audio_scope_${cfg.size.width}_${cfg.locale}'),
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                audioEngineProvider.overrideWithValue(fake),
                audioUriResolverProvider.overrideWithValue((url) async => url),
                recitersCatalogProvider.overrideWith(
                  (_) async => defaultMp3QuranReciters,
                ),
                radiosCatalogProvider.overrideWith(
                  (_) async => defaultQuranRadioStations,
                ),
              ],
              child: MaterialApp(
                locale: cfg.locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                theme: NoorTheme.build(
                  NoorColors.dark,
                  isArabic: cfg.locale.languageCode == 'ar',
                ),
                home: MediaQuery(
                  data: MediaQueryData(
                    size: cfg.size,
                    textScaler: TextScaler.linear(cfg.scale),
                  ),
                  child: const QuranAudioScreen(initialTab: 1),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.textContaining('mp3quran.net'), findsNothing);
          if (cfg.locale.languageCode == 'ar') {
            expect(
              find.text('إذاعة القرآن الكريم — القاهرة (مصر)'),
              findsOneWidget,
            );
            expect(
              find.text('إذاعة القرآن الكريم — السعودية'),
              findsOneWidget,
            );
          }

          // Switch to Reciters tab and confirm mp3quran.net is not shown next to Sheikh name
          await tester.tap(find.byIcon(Icons.headphones_rounded).first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.textContaining('mp3quran.net'), findsNothing);
        },
      );
    }
  });

  group('Ayah-by-Ayah playback & Minshawi default reciter settings', () {
    test('defaults to Al-Minshawi for both Reading & Listening and validates all 15 EveryAyah URLs',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fake = _FakeAudioEngine();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          audioEngineProvider.overrideWithValue(fake),
          audioUriResolverProvider.overrideWithValue((url) async => url),
        ],
      );
      addTearDown(container.dispose);

      // Defaults to Mohammed Siddiq Al-Minshawi for BOTH modes
      final settings = container.read(settingsProvider);
      expect(settings.readingReciterId, 'minshawi_murattal');
      expect(settings.listeningReciterId, 112);
      expect(defaultMp3QuranReciters.first.id, 112);
      expect(defaultAyahReciters.first.id, 'minshawi_murattal');
      expect(defaultAyahReciters.length, 15);

      for (final r in defaultAyahReciters) {
        final u = r.ayahAudioUrl(1, 1);
        expect(u, isNotNull, reason: 'Expected valid URL for ${r.id}');
        expect(u, startsWith('https://everyayah.com/data/'));
        expect(SecureNetwork.validateAudioUri(u!).scheme, 'https');
      }

      // Ayah playback lifecycle
      final ctrl = container.read(audioControllerProvider.notifier);
      await ctrl.playAyah(surahNumber: 1, ayahNumber: 1, ayahId: 1, page: 1);
      expect(
        container.read(audioControllerProvider).mode,
        AudioPlaybackMode.ayah,
      );
      expect(
        fake.lastUrl,
        'https://everyayah.com/data/Minshawy_Murattal_128kbps/001001.mp3',
      );
      expect(fake.isPlaying, isTrue);

      await ctrl.nextAyah();
      expect(container.read(audioControllerProvider).ayahNumber, 2);
      expect(
        fake.lastUrl,
        'https://everyayah.com/data/Minshawy_Murattal_128kbps/001002.mp3',
      );

      await ctrl.previousAyah();
      expect(container.read(audioControllerProvider).ayahNumber, 1);

      // Switching Reading reciter persists & immediately restarts current Ayah
      final husary = ayahReciterById('husary');
      await ctrl.switchReadingReciter(husary);
      expect(container.read(settingsProvider).readingReciterId, 'husary');
      expect(
        fake.lastUrl,
        'https://everyayah.com/data/Husary_128kbps/001001.mp3',
      );

      // Listening Mode default persists independently
      container.read(settingsProvider.notifier).setListeningReciterId(118);
      expect(container.read(settingsProvider).listeningReciterId, 118);
      expect(container.read(settingsProvider).readingReciterId, 'husary');

      // Stop clears active Ayah state
      await ctrl.stop();
      expect(container.read(audioControllerProvider).mode, AudioPlaybackMode.idle);
      expect(container.read(audioControllerProvider).ayahNumber, isNull);
    });

    testWidgets(
      'SurahReaderScreen & MushafReaderScreen play Ayah with ReaderAyahPlayerBar and Settings exposes both reciter pickers',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'noor.locale': 'ar',
          'noor.theme': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();
        final fake = _FakeAudioEngine();
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              audioEngineProvider.overrideWithValue(fake),
              audioUriResolverProvider.overrideWithValue((url) async => url),
              recitersCatalogProvider.overrideWith(
                (_) async => defaultMp3QuranReciters,
              ),
            ],
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: NoorTheme.build(NoorColors.dark, isArabic: true),
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(360, 640),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: SurahReaderScreen(surahNumber: 1),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('surah_play_ayah_1')));
        await tester.pumpAndSettle();
        expect(find.byKey(ReaderAyahPlayerBar.barKey), findsOneWidget);
        expect(find.textContaining('محمد صديق المنشاوي'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Verify Mushaf compact top bar Play button renders without overflow
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('mushaf_ayah_scope'),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              audioEngineProvider.overrideWithValue(fake),
              audioUriResolverProvider.overrideWithValue((url) async => url),
            ],
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: NoorTheme.build(NoorColors.dark, isArabic: true),
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(360, 640),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: MushafReaderScreen(initialPage: 1),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(MushafReaderScreen.playAyahButtonKey), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Verify SettingsScreen displays both Reading & Listening default reciter tiles
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('settings_reciters_scope'),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              audioEngineProvider.overrideWithValue(fake),
              recitersCatalogProvider.overrideWith(
                (_) async => defaultMp3QuranReciters,
              ),
            ],
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: NoorTheme.build(NoorColors.dark, isArabic: true),
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(360, 640),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: SettingsScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final readTile = find.byKey(const ValueKey('settings_reading_reciter_tile'));
        await tester.scrollUntilVisible(
          readTile,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(readTile, findsOneWidget);
        final listenTile =
            find.byKey(const ValueKey('settings_listening_reciter_tile'));
        await tester.scrollUntilVisible(
          listenTile,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(listenTile, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'switching Recitation -> Radio stops old stream and passes isLive: true',
      () async {
        SharedPreferences.setMockInitialValues({'noor.locale': 'ar'});
        final prefs = await SharedPreferences.getInstance();
        final fake = _FakeAudioEngine();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            audioEngineProvider.overrideWithValue(fake),
            audioUriResolverProvider.overrideWithValue((url) async => url),
          ],
        );
        addTearDown(container.dispose);

        final ctrl = container.read(audioControllerProvider.notifier);
        final rec = defaultMp3QuranReciters.first;
        await ctrl.playSurah(
          reciter: rec,
          moshaf: rec.moshafs.first,
          surahNumber: 1,
        );
        expect(container.read(audioControllerProvider).mode, AudioPlaybackMode.surah);
        expect(fake.lastIsLive, isFalse);

        final prevStops = fake.stopCalls;
        await ctrl.playRadio(defaultQuranRadioStations.first);
        expect(fake.stopCalls, greaterThan(prevStops));
        expect(fake.lastIsLive, isTrue);
        expect(container.read(audioControllerProvider).mode, AudioPlaybackMode.radio);
        expect(container.read(audioControllerProvider).isPlaying, isTrue);
        expect(fake.lastUrl, defaultQuranRadioStations.first.validatedUrl);
      },
    );

    test(
      'selectReciter while Surah is playing immediately reloads new reciter URL',
      () async {
        SharedPreferences.setMockInitialValues({'noor.locale': 'ar'});
        final prefs = await SharedPreferences.getInstance();
        final fake = _FakeAudioEngine();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            audioEngineProvider.overrideWithValue(fake),
            audioUriResolverProvider.overrideWithValue((url) async => url),
          ],
        );
        addTearDown(container.dispose);

        final ctrl = container.read(audioControllerProvider.notifier);
        final recA = defaultMp3QuranReciters[0];
        final recB = defaultMp3QuranReciters[1];
        await ctrl.playSurah(
          reciter: recA,
          moshaf: recA.moshafs.first,
          surahNumber: 2,
        );
        final urlA = fake.lastUrl;

        await ctrl.selectReciter(recB);
        expect(fake.lastUrl, isNot(equals(urlA)));
        expect(fake.lastUrl, recB.moshafs.first.surahAudioUrl(2));
        expect(container.read(audioControllerProvider).reciter?.id, recB.id);
        expect(container.read(audioControllerProvider).surahNumber, 2);
        expect(container.read(audioControllerProvider).isPlaying, isTrue);
      },
    );

    testWidgets(
      'QuranAudioScreen pick-ayah sheet plays Ayah 255 and tafsir sheet shows tapped word meaning',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'noor.locale': 'ar',
          'noor.theme': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();
        final fake = _FakeAudioEngine();
        final gharibRaw =
            File('assets/data/gharib_ar_muyassar.tsv').readAsStringSync();
        WordTafsirRepository.seedForTests(gharibRaw);
        TafsirRepository.seedForTests(
          ar: {'1:1': 'أبتدئ القراءة باسم الله الرحمن الرحيم.'},
          en: {'1:1': 'In the name of Allah, the Most Gracious.'},
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              audioEngineProvider.overrideWithValue(fake),
              audioUriResolverProvider.overrideWithValue((url) async => url),
              recitersCatalogProvider.overrideWith(
                (_) async => defaultMp3QuranReciters,
              ),
              radiosCatalogProvider.overrideWith(
                (_) async => defaultQuranRadioStations,
              ),
            ],
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: NoorTheme.build(NoorColors.dark, isArabic: true),
              home: const QuranAudioScreen(initialTab: 0),
            ),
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

        expect(fake.lastUrl, contains('002255.mp3'));
        expect(find.byKey(ReaderAyahPlayerBar.barKey), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Close picker and open tappable-word Tafsir modal for 1:1
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        final fatihaAyah1 = (await Quran.surahAyahs(1)).first;
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('word_tafsir_scope'),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              audioEngineProvider.overrideWithValue(fake),
            ],
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: NoorTheme.build(NoorColors.dark, isArabic: true),
              home: Scaffold(
                body: Consumer(
                  builder: (ctx, ref, _) => Center(
                    child: ElevatedButton(
                      onPressed: () => showAyahTafsirModal(
                        context: ctx,
                        ref: ref,
                        ayah: fatihaAyah1,
                      ),
                      child: const Text('OPEN_TAFSIR'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('OPEN_TAFSIR'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('tafsir_word_2')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('word_meaning_card')), findsOneWidget);
        expect(
          find.textContaining('ذي', findRichText: true),
          findsWidgets,
        );
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'auto-play next advances Surahs & Ayahs, respects toggle & loopOne, sends metadata & remote callbacks',
      () async {
        SharedPreferences.setMockInitialValues({'noor.locale': 'ar'});
        final prefs = await SharedPreferences.getInstance();
        final fake = _FakeAudioEngine();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            audioEngineProvider.overrideWithValue(fake),
            audioUriResolverProvider.overrideWithValue((url) async => url),
          ],
        );
        addTearDown(container.dispose);

        final ctrl = container.read(audioControllerProvider.notifier);
        final rec = defaultMp3QuranReciters.first;
        final mos = rec.moshafs.first;

        // 1. Surah auto-play next defaults to true
        expect(container.read(audioControllerProvider).autoPlayNext, isTrue);
        await ctrl.playSurah(reciter: rec, moshaf: mos, surahNumber: 1);
        expect(fake.lastMetadata?.isLive, isFalse);
        expect(fake.lastMetadata?.title, contains('الفاتحة'));
        expect(fake.lastMetadata?.subtitle, rec.nameAr);

        // Emit track completed -> auto-advances to Surah 2
        fake.emitCompleted();
        await Future<void>.delayed(Duration.zero);
        expect(container.read(audioControllerProvider).surahNumber, 2);
        expect(fake.lastUrl, endsWith('/002.mp3'));
        expect(fake.lastMetadata?.title, contains('البقرة'));

        // Remote notification Next/Previous callbacks
        await fake.remoteOnSkipToNext?.call();
        expect(container.read(audioControllerProvider).surahNumber, 3);
        await fake.remoteOnSkipToPrevious?.call();
        expect(container.read(audioControllerProvider).surahNumber, 2);

        // Turning autoPlayNext off persists & blocks auto-advance
        ctrl.toggleAutoPlayNext();
        expect(container.read(audioControllerProvider).autoPlayNext, isFalse);
        expect(prefs.getBool('noor.audio.autoPlayNext'), isFalse);
        fake.emitCompleted();
        await Future<void>.delayed(Duration.zero);
        expect(container.read(audioControllerProvider).surahNumber, 2);

        // Re-enable autoPlayNext and verify loopOne still suppresses advance
        ctrl.toggleAutoPlayNext();
        await ctrl.toggleLoopOne();
        fake.emitCompleted();
        await Future<void>.delayed(Duration.zero);
        expect(container.read(audioControllerProvider).surahNumber, 2);
        await ctrl.toggleLoopOne();

        // 2. Ayah auto-play next
        await ctrl.playAyah(surahNumber: 1, ayahNumber: 1, ayahId: 1, page: 1);
        expect(fake.lastMetadata?.isLive, isFalse);
        expect(fake.lastMetadata?.title, contains('آية 1'));
        fake.emitCompleted();
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(container.read(audioControllerProvider).ayahNumber, 2);
        expect(fake.lastUrl, endsWith('001002.mp3'));

        // Remote stop callback stops playback cleanly
        await fake.remoteOnStop?.call();
        expect(
          container.read(audioControllerProvider).mode,
          AudioPlaybackMode.idle,
        );
      },
    );

    test(
      'radio pause->resume re-resolves RadioJar URL, next/previous navigate stations, and errorStream surfaces error',
      () async {
        SharedPreferences.setMockInitialValues({'noor.locale': 'en'});
        final prefs = await SharedPreferences.getInstance();
        final fake = _FakeAudioEngine();
        var resolveCount = 0;
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            audioEngineProvider.overrideWithValue(fake),
            audioUriResolverProvider.overrideWithValue((url) async {
              resolveCount++;
              return 'https://n12.radiojar.com/resolved-$resolveCount';
            }),
            radiosCatalogProvider.overrideWith(
              (_) async => defaultQuranRadioStations,
            ),
          ],
        );
        addTearDown(container.dispose);

        final ctrl = container.read(audioControllerProvider.notifier);
        await ctrl.playRadio(defaultQuranRadioStations.first);
        expect(resolveCount, 1);
        expect(fake.lastMetadata?.isLive, isTrue);
        expect(fake.lastUrl, 'https://n12.radiojar.com/resolved-1');

        // Pause -> Resume MUST re-resolve fresh RadioJar token URL
        await ctrl.togglePlayPause();
        expect(container.read(audioControllerProvider).isPlaying, isFalse);
        await ctrl.togglePlayPause();
        expect(resolveCount, 2);
        expect(fake.lastUrl, 'https://n12.radiojar.com/resolved-2');
        expect(container.read(audioControllerProvider).isPlaying, isTrue);

        // Next/Previous station navigation (and via remote callbacks)
        await fake.remoteOnSkipToNext?.call();
        expect(
          container.read(audioControllerProvider).radioStation?.id,
          defaultQuranRadioStations[1].id,
        );
        await fake.remoteOnSkipToPrevious?.call();
        expect(
          container.read(audioControllerProvider).radioStation?.id,
          defaultQuranRadioStations.first.id,
        );

        // Async ExoPlayer/stream error surfaces localized message
        fake.emitError('SocketException: connection reset');
        await Future<void>.delayed(Duration.zero);
        expect(container.read(audioControllerProvider).isPlaying, isFalse);
        expect(
          container.read(audioControllerProvider).errorMessage,
          contains('live radio'),
        );
      },
    );

    for (final locale in ['ar', 'en']) {
      testWidgets(
        'Active Radio Player Card renders cleanly without overflow on 360x640 @ 1.3x ($locale)',
        (tester) async {
          SharedPreferences.setMockInitialValues({
            'noor.locale': locale,
            'noor.theme': 'dark',
          });
          final prefs = await SharedPreferences.getInstance();
          final fake = _FakeAudioEngine();
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                audioEngineProvider.overrideWithValue(fake),
                audioUriResolverProvider.overrideWithValue((url) async => url),
                recitersCatalogProvider.overrideWith(
                  (_) async => defaultMp3QuranReciters,
                ),
                radiosCatalogProvider.overrideWith(
                  (_) async => defaultQuranRadioStations,
                ),
              ],
              child: MaterialApp(
                locale: Locale(locale),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                theme: NoorTheme.build(
                  NoorColors.dark,
                  isArabic: locale == 'ar',
                ),
                home: const MediaQuery(
                  data: MediaQueryData(
                    size: Size(360, 640),
                    textScaler: TextScaler.linear(1.3),
                  ),
                  child: QuranAudioScreen(initialTab: 1),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Tap Cairo Radio station
          final firstRadio = locale == 'ar'
              ? defaultQuranRadioStations.first.nameAr
              : defaultQuranRadioStations.first.nameEn;
          await tester.tap(find.text(firstRadio).first);
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('active_radio_player_card')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('active_radio_play_pause_btn')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // Simulate stream error and confirm card shows it cleanly without overflow
          fake.emitError('Connection lost');
          await tester.pumpAndSettle();
          expect(
            find.textContaining(
              locale == 'ar' ? 'تعذّر الاتصال' : 'Unable to connect',
            ),
            findsWidgets,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
