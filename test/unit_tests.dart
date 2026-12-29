import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_text/mushaf_text.dart';
import 'package:noor_quran/core/services/backup_service.dart';
import 'package:noor_quran/core/theme/noor_theme.dart';
import 'package:noor_quran/core/utils/arabic_normalizer.dart';
import 'package:noor_quran/core/widgets/surah_calligraphy_name.dart';
import 'package:noor_quran/features/azkar/accountability_controller.dart';
import 'package:noor_quran/features/azkar/azkar_controller.dart';
import 'package:noor_quran/features/azkar/azkar_models.dart';
import 'package:noor_quran/features/azkar/azkar_repository.dart';
import 'package:noor_quran/features/home/home_screen.dart';
import 'package:noor_quran/features/khatmah/khatmah_controller.dart';
import 'package:noor_quran/features/quran/flex_mushaf_paginator.dart';
import 'package:noor_quran/features/quran/quran_controller.dart';
import 'package:noor_quran/features/quran/tafsir_repository.dart';
import 'package:noor_quran/features/quran/word_tafsir_repository.dart';
import 'package:noor_quran/features/settings/settings_controller.dart';
import 'package:noor_quran/features/splash/daily_memorial_duas.dart';
import 'package:noor_quran/features/splash/noor_calligraphy_painter.dart';
import 'package:noor_quran/features/tasbih/tasbih_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ArabicNormalizer', () {
    test('strips Tashkeel and unifies Alif, Taa Marbuta, and Alif Maqsura', () {
      expect(
        ArabicNormalizer.normalize('إِذَا جَاءَ نَصْرُ اللَّهِ وَالْفَتْحُ'),
        'اذا جاء نصر الله والفتح',
      );
      expect(ArabicNormalizer.normalize('صَلَاةُ الْفَجْرِ'), 'صلاه الفجر');
      expect(ArabicNormalizer.normalize('مُوسَى'), 'موسي');
    });
  });

  group('Quran offline dataset integrity', () {
    test('has 114 surahs, 6236 ayahs, and 604 pages', () async {
      expect(Quran.surahs.length, 114);
      expect(Quran.pageCount, 604);
      final ayahs = await Quran.ayahs();
      expect(ayahs.length, 6236);
      final pages = ayahs.map((a) => a.page).toSet();
      expect(pages.length, 604);
      expect(pages.contains(1), isTrue);
      expect(pages.contains(604), isTrue);
    });
  });

  group('Azkar offline dataset & counter persistence', () {
    test('loads all 19 Hisn al-Muslim categories with valid UTF-8 and counts',
        () async {
      final raw =
          await File('assets/data/azkar_hisn_almuslim.json').readAsString();
      final cats = AzkarRepository.parseJson(raw);
      expect(cats.length, 19);
      final byId = {for (final c in cats) c.id: c};
      expect(byId['morning']!.items.length, 24);
      expect(byId['evening']!.items.length, 22);
      expect(byId['after_prayer']!.items.length, 15);
      expect(byId['sleep']!.items.length, 16);
      expect(byId['waking']!.items.length, 4);
      for (final id in [
        'restroom',
        'clothing',
        'wudu',
        'home_entry',
        'mosque_entry',
        'walking_mosque',
        'food_drink',
        'riding',
        'witr_qunut',
        'fasting_duas',
      ]) {
        expect(byId[id], isNotNull, reason: 'Missing category: $id');
      }
      for (final c in cats) {
        expect(c.titleAr.trim(), isNotEmpty);
        expect(c.titleEn.trim(), isNotEmpty);
        expect(c.items, isNotEmpty);
        for (final item in c.items) {
          expect(item.text.trim(), isNotEmpty);
          expect(item.count, greaterThanOrEqualTo(1));
          expect(item.referenceAr.trim(), isNotEmpty);
        }
      }
    });

    test('increments counters and resets automatically on next local day',
        () async {
      SharedPreferences.setMockInitialValues({
        'noor.azkar.lastResetDate': '2025-01-01',
        'noor.azkar.counts': '{"m1": 1}',
      });
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      // Should have auto-reset stale date to today.
      expect(container.read(azkarProgressProvider).counts, isEmpty);
      expect(
        container.read(azkarProgressProvider).lastResetDate,
        todayLocalKey(),
      );
    });

    test('checkMidnightReset respects autoResetDailyAzkar toggle', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      const sampleItem = ZikrItem(
        id: 'm1',
        text: 'سبحان الله',
        translationEn: 'Glory be to Allah',
        count: 3,
        fadlAr: '',
        fadlEn: '',
        referenceAr: 'مسلم',
        referenceEn: 'Muslim',
      );
      final nextDay = DateTime.now().add(const Duration(days: 1));
      final azkarCtrl = container.read(azkarProgressProvider.notifier);

      azkarCtrl.increment(sampleItem);
      expect(container.read(azkarProgressProvider).counts['m1'], 1);

      // With autoResetDailyAzkar == false, midnight rollover preserves counts.
      container.read(settingsProvider.notifier).setAutoResetDailyAzkar(false);
      expect(azkarCtrl.checkMidnightReset(now: nextDay), isFalse);
      expect(container.read(azkarProgressProvider).counts['m1'], 1);

      // With autoResetDailyAzkar == true, midnight rollover resets all Azkar.
      container.read(settingsProvider.notifier).setAutoResetDailyAzkar(true);
      expect(azkarCtrl.checkMidnightReset(now: nextDay), isTrue);
      expect(container.read(azkarProgressProvider).counts, isEmpty);
    });
  });

  group('Tasbih manual-only reset guarantees', () {
    test('never auto-resets on cycle, phrase switch, target change, or midnight',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final tasbih = container.read(tasbihProvider.notifier);

      // 33 taps hit milestone, increment cycle to 1, keep currentCount == 33!
      bool lastMilestone = false;
      for (var i = 0; i < 33; i++) {
        lastMilestone = tasbih.increment();
      }
      expect(lastMilestone, isTrue);
      expect(container.read(tasbihProvider).cycles, 1);
      expect(container.read(tasbihProvider).currentCount, 33);

      // 34th tap continues smoothly without resetting to 0.
      tasbih.increment();
      expect(container.read(tasbihProvider).currentCount, 34);
      expect(container.read(tasbihProvider).lifetimeTotal, 34);

      // Switching phrases and coming back preserves BOTH phrases' counts.
      tasbih.selectPhrase('alhamdulillah');
      for (var i = 0; i < 5; i++) {
        tasbih.increment();
      }
      expect(container.read(tasbihProvider).currentCount, 5);
      tasbih.selectPhrase('subhanallah');
      expect(container.read(tasbihProvider).currentCount, 34);
      expect(container.read(tasbihProvider).cycles, 1);
      expect(container.read(tasbihProvider).lifetimeTotal, 39);

      // Changing target keeps currentCount intact.
      tasbih.setTarget(99);
      expect(container.read(tasbihProvider).currentCount, 34);
      expect(container.read(tasbihProvider).lifetimeTotal, 39);

      // Azkar resetAll and midnight rollover MUST leave Tasbih untouched.
      container.read(azkarProgressProvider.notifier).resetAll();
      container
          .read(azkarProgressProvider.notifier)
          .checkMidnightReset(now: DateTime.now().add(const Duration(days: 1)));
      expect(container.read(tasbihProvider).currentCount, 34);
      expect(container.read(tasbihProvider).lifetimeTotal, 39);

      // Manual resetCurrent zeroes ONLY the active phrase.
      tasbih.resetCurrent();
      expect(container.read(tasbihProvider).currentCount, 0);
      expect(container.read(tasbihProvider).cycles, 0);
      expect(container.read(tasbihProvider).lifetimeTotal, 39);
      tasbih.selectPhrase('alhamdulillah');
      expect(container.read(tasbihProvider).currentCount, 5);

      // Manual resetAll zeroes every phrase count, cycle, and lifetimeTotal.
      tasbih.resetAll();
      expect(container.read(tasbihProvider).currentCount, 0);
      expect(container.read(tasbihProvider).cycles, 0);
      expect(container.read(tasbihProvider).lifetimeTotal, 0);
      expect(container.read(tasbihProvider).phraseCounts, isEmpty);
    });
  });

  group('Daily Accountability (جدول المحاسبة) controller', () {
    test('has 8 sections, 34 items, 74 pts, 19 Azkar links, and isolates dates',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(kAccountabilitySections.length, 8);
      final allItems = kAccountabilitySections.expand((s) => s.items).toList();
      expect(allItems.length, 34);
      expect(kAccountabilityTotalPoints, 74);
      expect(allItems.where((i) => i.hasAzkar).length, 19);

      // Seed Tasbih to confirm accountability reset never touches it.
      final tasbih = container.read(tasbihProvider.notifier);
      tasbih.increment();
      tasbih.increment();
      expect(container.read(tasbihProvider).currentCount, 2);

      final ctrl = container.read(accountabilityProvider.notifier);
      expect(container.read(accountabilityProvider).earnedPoints, 0);
      expect(container.read(accountabilityProvider).percentage, 0);

      ctrl.toggleItem('fajr_jamaah');
      expect(container.read(accountabilityProvider).earnedPoints, 2);
      expect(container.read(accountabilityProvider).percentage, 3);

      // Switching to yesterday isolates progress cleanly.
      ctrl.stepDay(-1);
      expect(container.read(accountabilityProvider).earnedPoints, 0);
      ctrl.toggleItem('fasting_mon_thu');
      expect(container.read(accountabilityProvider).earnedPoints, 5);

      // Switching back to today preserves today's 2 pts.
      ctrl.jumpToToday();
      expect(container.read(accountabilityProvider).earnedPoints, 2);

      // Resetting today clears today's checks without affecting yesterday or Tasbih.
      ctrl.resetSelectedDate();
      expect(container.read(accountabilityProvider).earnedPoints, 0);
      expect(container.read(tasbihProvider).currentCount, 2);
      ctrl.stepDay(-1);
      expect(container.read(accountabilityProvider).earnedPoints, 5);
    });
  });

  group('Settings persistence & JSON backup/restore', () {
    test('persists locale, theme, fontScale, and round-trips backup JSON',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(settingsProvider.notifier);
      ctrl.setLocale('en');
      ctrl.setThemeMode(NoorThemeMode.sepia);
      ctrl.setArabicFont(NoorArabicFont.arefRuqaa);
      ctrl.setFontScale(1.25);
      ctrl.setQuranFontScale(1.40);
      ctrl.setTajweedEnabled(true);
      ctrl.setHapticsEnabled(false);
      ctrl.setMushafScrollDirection(MushafScrollDirection.vertical);

      final json = BackupService.encode(
        settings: container.read(settingsProvider).toJson(),
        bookmarks: const [],
        khatmah: container.read(khatmahProvider).toJson(),
        tasbih: const {'lifetimeTotal': 99},
      );
      final decoded = BackupService.decode(json);
      expect(decoded['schema'], BackupService.schemaVersion);

      final settingsMap = decoded['settings'] as Map<String, dynamic>;
      expect(settingsMap['localeCode'], 'en');
      expect(settingsMap['themeMode'], 'sepia');
      expect(settingsMap['arabicFont'], 'arefRuqaa');
      expect(settingsMap['fontScale'], 1.25);
      expect(settingsMap['quranFontScale'], 1.40);
      expect(settingsMap['tajweedEnabled'], true);
      expect(settingsMap['hapticsEnabled'], false);
      expect(settingsMap['mushafScrollDirection'], 'vertical');
      expect(
        NoorSettings.fromJson(settingsMap).mushafScrollDirection,
        MushafScrollDirection.vertical,
      );
      expect(NoorSettings.fromJson(settingsMap).quranFontScale, 1.40);

      // Clamp bounds check (0.75..2.50)
      ctrl.setQuranFontScale(5.0);
      expect(container.read(settingsProvider).quranFontScale, 2.50);
      ctrl.setQuranFontScale(0.1);
      expect(container.read(settingsProvider).quranFontScale, 0.75);
      expect(prefs.getDouble('noor.quranFontScale'), 0.75);

      // Persists across container reload
      final container2 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container2.dispose);
      expect(container2.read(settingsProvider).quranFontScale, 0.75);

      // Reject bad schema
      expect(
        () => BackupService.decode('{"schema":"bad"}'),
        throwsFormatException,
      );
    });

    test('bookmark toggle and khatmah completion persist cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final firstAyah = (await Quran.ayahs()).first;
      container
          .read(quranUserStateProvider.notifier)
          .toggleBookmark(ayah: firstAyah, tag: BookmarkTag.emerald);
      expect(container.read(quranUserStateProvider).bookmarks.length, 1);

      container.read(khatmahProvider.notifier).setTargetDays(30);
      expect(container.read(khatmahProvider).dailyGoalPages, 21);
      container.read(khatmahProvider.notifier).markTodayPortionComplete();
      expect(container.read(khatmahProvider).completedPages, 21);
      expect(container.read(khatmahProvider).streakDays, 1);
    });

    test(
        'WeeklyAyahSelector persists same random ayah within week and rotates next week',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final pool = (await Quran.ayahs())
          .where((a) => a.text.length >= 35)
          .take(50)
          .toList(growable: false);

      final week1Day1 = DateTime(2026, 12, 21);
      final week1Day5 = week1Day1.add(const Duration(days: 4));
      final week2Day1 = week1Day1.add(const Duration(days: 7));

      final firstPick = WeeklyAyahSelector.resolve(
        pool: pool,
        now: week1Day1,
        prefs: prefs,
        random: math.Random(42),
      );
      // Same week returns exact same persisted ayah regardless of new Random seed
      final secondPickSameWeek = WeeklyAyahSelector.resolve(
        pool: pool,
        now: week1Day5,
        prefs: prefs,
        random: math.Random(999),
      );
      expect(secondPickSameWeek.id, firstPick.id);

      // Next week automatically picks a new random ayah avoiding the previous week
      final nextWeekPick = WeeklyAyahSelector.resolve(
        pool: pool,
        now: week2Day1,
        prefs: prefs,
        random: math.Random(123),
      );
      expect(nextWeekPick.id, isNot(firstPick.id));
    });
  });

  group('Offline bilingual Tafsir dataset integrity', () {
    test('loads all 6236 Arabic Muyassar and English Al-Mukhtasar entries',
        () async {
      final arRaw =
          await File('assets/data/tafsir_ar_muyassar.tsv').readAsString();
      final enRaw =
          await File('assets/data/tafsir_en_muyassar.tsv').readAsString();
      final arMap = TafsirRepository.parseTsv(arRaw);
      final enMap = TafsirRepository.parseTsv(enRaw);

      expect(arMap.length, 6236);
      expect(enMap.length, 6236);

      for (final key in ['1:1', '2:184', '2:255', '114:6']) {
        expect(arMap[key], isNotNull);
        expect(arMap[key]!.trim(), isNotEmpty);
        expect(enMap[key], isNotNull);
        expect(enMap[key]!.trim(), isNotEmpty);
      }
      expect(arMap['2:184'], contains('فرض الله عليكم صيام أيام معلومة العدد'));
    });
  });

  group('Calligraphy SVG & strokes bundle', () {
    test('surahCalligraphyGlyph maps all 114 surahs to unique PUA codepoints',
        () {
      final glyphs = {
        for (var n = 1; n <= 114; n++) surahCalligraphyGlyph(n),
      };
      expect(glyphs.length, 114);
      expect(surahCalligraphyGlyph(1).codeUnitAt(0), 0xE001);
      expect(surahCalligraphyGlyph(114).codeUnitAt(0), 0xE114);
    });

    test('parses all 11 contours and 9 handwriting strokes', () async {
      final svg = await File('assets/branding/noor_emblem.svg').readAsString();
      final json =
          await File('assets/branding/noor_handwriting_strokes.json')
              .readAsString();
      final assets = NoorCalligraphyAssets.parse(svgText: svg, jsonText: json);
      expect(assets.strokes.length, 9);
      expect(assets.durationMs, 3200);
      expect(assets.emblemPath.computeMetrics().length, 11);
      expect(assets.wordBodyPath.computeMetrics().length, 4);
      expect(assets.tashkeelPath.computeMetrics().length, 7);
      expect(assets.wordEnd, lessThanOrEqualTo(assets.firstTashkeelStart));
    });

    test('bundled CC0 calligraphy writing MP3 is valid MPEG-1 L3 under 200 KB',
        () {
      final file = File('assets/audio/calligraphy_write.mp3');
      expect(file.existsSync(), isTrue);
      final bytes = file.readAsBytesSync();
      expect(bytes.length, lessThan(200 * 1024));
      const bitrates = [
        0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 0,
      ];
      const srates = [44100, 48000, 32000, 0];
      var pos = 0;
      var frames = 0;
      var durationSec = 0.0;
      while (pos + 4 <= bytes.length) {
        if (bytes[pos] == 0xFF && (bytes[pos + 1] & 0xE0) == 0xE0) {
          final b1 = bytes[pos + 1];
          final b2 = bytes[pos + 2];
          final ver = (b1 >> 3) & 3;
          final layer = (b1 >> 1) & 3;
          final brI = (b2 >> 4) & 0xF;
          final srI = (b2 >> 2) & 3;
          final pad = (b2 >> 1) & 1;
          if (ver == 3 && layer == 1 && brI >= 1 && brI <= 14 && srI < 3) {
            final br = bitrates[brI] * 1000;
            final sr = srates[srI];
            final flen = (144 * br) ~/ sr + pad;
            if (pos + flen <= bytes.length) {
              frames++;
              durationSec += 1152.0 / sr;
              pos += flen;
              continue;
            }
          }
        }
        pos++;
      }
      expect(frames, greaterThan(150));
      expect(durationSec, inInclusiveRange(6.0, 7.0));
    });
  });

  group('WordTafsirRepository (الميسر في غريب القرآن)', () {
    test('parses full 114-surah TSV asset and supports normalized lookup',
        () async {
      final raw =
          await File('assets/data/gharib_ar_muyassar.tsv').readAsString();
      final lines = raw.split('\n').where((l) => l.trim().isNotEmpty).toList();
      expect(lines.length, greaterThan(10000));

      WordTafsirRepository.seedForTests(raw);
      TafsirRepository.seedForTests(
        ar: {'1:1': 'أبتدئ القراءة باسم الله الرحمن الرحيم'},
        en: {'1:1': 'In the name of Allah'},
      );

      final tokens =
          WordTafsirRepository.tokenizeAyahWords('بِسۡمِ ٱللَّهِ ٱلرَّحۡمَـٰنِ ٱلرَّحِيمِ ۖ');
      expect(tokens.length, 4);

      final exact = await WordTafsirRepository.lookupWord(
        surah: 1,
        ayah: 1,
        word: 'ٱلرَّحۡمَـٰنِ',
      );
      expect(exact.hasDirectMeaning, isTrue);
      expect(
        ArabicNormalizer.normalize(exact.exactMatches.first.meaning),
        contains('الرحمه'),
      );

      // Stripped/non-Uthmani spelling also resolves to exact same-ayah meaning
      final stripped = await WordTafsirRepository.lookupWord(
        surah: 1,
        ayah: 1,
        word: 'الرحيم',
      );
      expect(stripped.hasDirectMeaning, isTrue);
    });
  });

  group('Daily memorial Dua 6-day rotation', () {
    test('cycles fairly across all 6 corrected vocalized Duas with zero gaps',
        () {
      expect(kMemorialDuas.length, 6);
      final tashkeelRe = RegExp(r'[\u064B-\u0652]');
      for (final d in kMemorialDuas) {
        expect(d.bare.trim(), isNotEmpty);
        expect(d.vocalized.trim(), isNotEmpty);
        expect(tashkeelRe.hasMatch(d.vocalized), isTrue);
        expect(d.bare, isNot(contains('عنم')));
        expect(d.bare, isNot(contains('سيائهم')));
        expect(d.bare, isNot(contains('آلف')));
        expect(d.bare, isNot(contains('أجعل')));
      }

      final start = DateTime(2026, 12, 23);
      final seen = <int>{};
      for (var i = 0; i < 6; i++) {
        seen.add(dailyMemorialDuaIndex(start.add(Duration(days: i))));
      }
      expect(seen, {0, 1, 2, 3, 4, 5});
      expect(
        dailyMemorialDuaIndex(start.add(const Duration(days: 6))),
        dailyMemorialDuaIndex(start),
      );
    });
  });

  group('FlexMushafPaginator (dynamic font reflow)', () {
    test('preserves all 6236 ayahs in order and scales page count monotonically',
        () async {
      FlexMushafPaginator.clearCache();
      final ayahs = await Quran.ayahs();
      expect(ayahs.length, 6236);

      final small = FlexMushafPaginator.paginateSync(
        ayahs: ayahs,
        usableWidth: 349,
        usableHeight: 680,
        fontScale: 0.75,
      );
      final large = FlexMushafPaginator.paginateSync(
        ayahs: ayahs,
        usableWidth: 349,
        usableHeight: 680,
        fontScale: 1.45,
      );
      expect(small.pageCount, lessThan(604));
      expect(large.pageCount, greaterThan(604));
      expect(large.pageCount, greaterThan(small.pageCount));

      // Verify every single ayah ID is mapped in monotonic order.
      final seenAyahIds = <int>{};
      var prevPageIdx = 0;
      for (final p in large.pages) {
        for (final line in p.lines) {
          for (final tok in line.tokens) {
            seenAyahIds.add(tok.ayah.id);
          }
        }
      }
      expect(seenAyahIds.length, 6236);
      for (final a in ayahs) {
        final idx = large.pageIndexForAyahId(a.id);
        expect(idx, greaterThanOrEqualTo(prevPageIdx));
        prevPageIdx = idx;
      }

      // Benchmark fresh re-pagination (zero-RegExp pre-tokenized fast path)
      FlexMushafPaginator.clearCache();
      final sw = Stopwatch()..start();
      final bench = FlexMushafPaginator.paginateSync(
        ayahs: ayahs,
        usableWidth: 349,
        usableHeight: 680,
        fontScale: 1.35,
      );
      sw.stop();
      expect(bench.pageCount, greaterThan(604));
      expect(
        sw.elapsedMilliseconds,
        lessThan(150),
        reason: 'Full 6,236-ayah re-pagination took ${sw.elapsedMilliseconds}ms',
      );

      // Verify max reading scale (2.50x) preserves all 6,236 ayahs monotonically.
      final maxScale = FlexMushafPaginator.paginateSync(
        ayahs: ayahs,
        usableWidth: 349,
        usableHeight: 680,
        fontScale: 2.50,
      );
      expect(maxScale.pageCount, greaterThan(large.pageCount));
      final maxSeenIds = <int>{};
      for (final p in maxScale.pages) {
        for (final line in p.lines) {
          for (final tok in line.tokens) {
            maxSeenIds.add(tok.ayah.id);
          }
        }
      }
      expect(maxSeenIds.length, 6236);
      var prevMaxIdx = 0;
      for (final a in ayahs) {
        final idx = maxScale.pageIndexForAyahId(a.id);
        expect(idx, greaterThanOrEqualTo(prevMaxIdx));
        prevMaxIdx = idx;
      }
    });
  });
}
