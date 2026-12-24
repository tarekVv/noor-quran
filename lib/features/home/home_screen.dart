import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mushaf_text/mushaf_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/number_formatter.dart';
import '../../core/utils/web_download_helper.dart';
import '../../core/widgets/surah_calligraphy_name.dart';
import '../../core/widgets/web_apk_download_card.dart';
import '../../l10n/app_localizations.dart';
import '../audio/quran_audio_screen.dart';
import '../azkar/azkar_controller.dart';
import '../azkar/azkar_screen.dart';
import '../khatmah/khatmah_controller.dart';
import '../khatmah/khatmah_screen.dart';
import '../quran/mushaf_reader_screen.dart';
import '../quran/quran_controller.dart';
import '../quran/quran_search_screen.dart';
import '../quran/surah_reader_screen.dart';
import '../quran/tafsir_repository.dart';
import '../quran/tafsir_sheet.dart';
import '../settings/settings_controller.dart';
import '../shell/noor_app_shell.dart';
import '../tasbih/tasbih_screen.dart';

/// Immediate offline fallback matching Quran.com's featured Ayah of the Week (2:184)
/// so the Home card renders instantaneously with zero spinner jitter.
const Ayah _fallbackSpotlightAyah = Ayah(
  id: 191,
  surah: 2,
  number: 184,
  juz: 2,
  page: 28,
  lineStart: 6,
  lineEnd: 9,
  text:
      'أَيَّامٗا مَّعۡدُودَٰتٖۚ فَمَن كَانَ مِنكُم مَّرِيضًا أَوۡ عَلَىٰ سَفَرٖ فَعِدَّةٞ مِّنۡ أَيَّامٍ أُخَرَۚ وَعَلَى ٱلَّذِينَ يُطِيقُونَهُۥ فِدۡيَةٞ طَعَامُ مِسۡكِينٖۖ فَمَن تَطَوَّعَ خَيۡرٗا فَهُوَ خَيۡرٞ لَّهُۥۚ وَأَن تَصُومُواْ خَيۡرٞ لَّكُمۡ إِن كُنتُمۡ تَعۡلَمُونَ',
);
const TafsirEntry _fallbackSpotlightTafsir = TafsirEntry(
  ar: 'فرض الله عليكم صيام أيام معلومة العدد وهي أيام شهر رمضان. فمن كان منكم مريضًا يشق عليه الصوم، أو مسافرًا فله أن يفطر، وعليه صيام عدد من أيام أُخَر بقدر التي أفطر فيها. وعلى الذين يتكلفون الصيام ويشقّ عليهم مشقة غير محتملة فدية عن كل يوم يفطره طعام مسكين.',
  en: 'You are ordered to fast for a small number of days in the year. Yet whoever of you is ill, with an illness that makes fasting difficult, or travelling, then they do not need to fast; but they can make up for these days by fasting the same number of other days.',
);

/// Immediate offline fallback for **آية اليوم / Ayah of the Day** (Surah Muhammad 47:24)
/// so the Home card renders instantaneously with zero spinner jitter.
const Ayah _fallbackDailyAyah = Ayah(
  id: 4569,
  surah: 47,
  number: 24,
  juz: 26,
  page: 509,
  lineStart: 6,
  lineEnd: 7,
  text: 'أَفَلَا يَتَدَبَّرُونَ ٱلۡقُرۡءَانَ أَمۡ عَلَىٰ قُلُوبٍ أَقۡفَالُهَآ',
);
const TafsirEntry _fallbackDailyTafsir = TafsirEntry(
  ar: 'أفلا يتدبر هؤلاء المنافقون مواعظ القرآن ويتفكرون في حججه؟ بل هذه القلوب مغلَقة لا يصل إليها شيء من هذا القرآن، فلا تتدبر مواعظ الله وعبره',
  en: 'Will these people who turn away not ponder over the Qur’ān and reflect over what is in it? If they pondered over it, it will guide them to every good and will distance them from every evil. Or are there locks on the hearts of these people that are tightly closed, so that no advice reaches them and no reminder benefits them?',
);

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  static const continueReadingCardKey =
      ValueKey('home_continue_reading_card');
  static const homeLogoButtonKey = ValueKey('home_logo_btn');

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollCtrl.hasClients && _scrollCtrl.offset > 0) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(homeScrollToTopTriggerProvider, (prev, next) {
      if (prev != next) _scrollToTop();
    });
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final isArabic = settings.isArabic;
    final userState = ref.watch(quranUserStateProvider);
    final khatmah = ref.watch(khatmahProvider);
    final azkarCatsAsync = ref.watch(azkarCategoriesProvider);
    final azkarProgress = ref.watch(azkarProgressProvider);

    final now = DateTime.now();
    final hour = now.hour;
    final greeting = hour < 12
        ? l10n.greetingMorning
        : hour < 16
            ? l10n.greetingAfternoon
            : hour < 21
                ? l10n.greetingEvening
                : l10n.greetingNight;

    // Context-aware Azkar category based strictly on local device clock.
    final recommendedCatId = hour >= 4 && hour < 12
        ? 'morning'
        : hour >= 12 && hour < 15.5
            ? 'after_prayer'
            : hour >= 15 && hour < 21
                ? 'evening'
                : 'sleep';

    final isFriday = now.weekday == DateTime.friday;
    final width = MediaQuery.sizeOf(context).width;
    final hPad = width < 380 ? 12.0 : (width >= 750 ? 24.0 : 16.0);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final stackTwoCards = width < 370 && textScale >= 1.25;

    final lastPage = userState.lastReadPage;
    final lastSurah = userState.lastReadSurah;
    final surahMeta = ref.watch(surahMetaProvider(lastSurah));
    final progressPct = (lastPage / 604.0).clamp(0.0, 1.0);

    void openContinueReading() {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => settings.defaultQuranView == QuranViewMode.surahList
              ? SurahReaderScreen(surahNumber: lastSurah)
              : MushafReaderScreen(initialPage: lastPage),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: CustomScrollView(
              cacheExtent: 600,
              controller: _scrollCtrl,
              slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(hPad, 16, hPad, 12),
                child: Row(
                  children: [
                    Tooltip(
                      message: l10n.navHome,
                      child: Semantics(
                        button: true,
                        label: l10n.navHome,
                        child: InkWell(
                          key: HomeScreen.homeLogoButtonKey,
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            ref.read(activeTabProvider.notifier).state = 0;
                            _scrollToTop();
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Image.asset(
                              'assets/branding/splash_logo.png',
                              width: 44,
                              height: 44,
                              color: c.isDark
                                  ? NoorColors.warmPaleGold
                                  : NoorColors.midnightNavy,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            greeting,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: isArabic
                                  ? settings.arabicFont.fontFamily
                                  : 'Inter',
                              fontSize: isArabic ? 20 : 18,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                          Text(
                            l10n.appTagline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.searchTitle,
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const QuranSearchScreen(),
                          ),
                        );
                      },
                      icon: Icon(Icons.search_rounded, color: c.accent),
                    ),
                  ],
                ),
              ),
            ),
            if (isFriday)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(hPad, 0, hPad, 12),
                  child: ActionChip(
                    avatar: Icon(Icons.star_rounded, size: 18, color: c.onHighlightChip),
                    label: Text(l10n.fridaySurahKahf),
                    backgroundColor: c.highlightChip,
                    labelStyle: TextStyle(
                      color: c.onHighlightChip,
                      fontWeight: FontWeight.w600,
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => settings.defaultQuranView ==
                                  QuranViewMode.surahList
                              ? const SurahReaderScreen(surahNumber: 18)
                              : const MushafReaderScreen(initialPage: 293),
                        ),
                      );
                    },
                  ),
                ),
              ),
            // Continue Reading Hero Card (entire card tappable)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                  clipBehavior: Clip.antiAlias,
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                        colors: [Color(0xFF071A29), Color(0xFF0D2D46)],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: NoorColors.warmPaleGold.withValues(alpha: 0.28),
                      ),
                    ),
                    child: InkWell(
                      key: HomeScreen.continueReadingCardKey,
                      onTap: openContinueReading,
                      borderRadius: BorderRadius.circular(24),
                      splashColor:
                          NoorColors.warmPaleGold.withValues(alpha: 0.14),
                      highlightColor:
                          NoorColors.warmPaleGold.withValues(alpha: 0.08),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.continueReading,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: NoorColors.warmPaleGold
                                          .withValues(alpha: 0.9),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: NoorColors.warmPaleGold
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    l10n.pageOfTotal(lastPage),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: NoorColors.warmPaleGold,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: isArabic
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: SurahCalligraphyName(
                                surahNumber: userState.lastReadSurah,
                                semanticNameAr: surahMeta?.nameAr ?? 'الفاتحة',
                                fontSize: 38,
                                color: NoorColors.warmPaleGold,
                              ),
                            ),
                            if (!isArabic && surahMeta != null)
                              Text(
                                'Surah ${surahMeta.nameEn} • ${l10n.ayahLabel} ${userState.lastReadAyah}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFFB8C2CC),
                                ),
                              )
                            else
                              Text(
                                '${l10n.ayahLabel} ${NoorNumberFormatter.format(userState.lastReadAyah, useArabicIndic: isArabic)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFFB8C2CC),
                                ),
                              ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: progressPct,
                                      minHeight: 6,
                                      backgroundColor:
                                          Colors.white.withValues(alpha: 0.15),
                                      valueColor: const AlwaysStoppedAnimation(
                                        NoorColors.warmPaleGold,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                FilledButton.icon(
                                  onPressed: openContinueReading,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: NoorColors.warmPaleGold,
                                    foregroundColor: NoorColors.midnightNavy,
                                    minimumSize: const Size(0, 48),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.menu_book_rounded,
                                    size: 18,
                                  ),
                                  label: Text(l10n.resumeBtn),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            // Daily Wird + Context-Aware Azkar Row
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Builder(builder: (context) {
                  final wirdCard = _DailyWirdCard(
                    khatmah: khatmah,
                    isArabic: isArabic,
                    l10n: l10n,
                    colors: c,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const KhatmahScreen(),
                      ),
                    ),
                  );
                  final azkarCard = azkarCatsAsync.when(
                    loading: () => _PlaceholderCard(colors: c),
                    error: (_, _) => _PlaceholderCard(colors: c),
                    data: (cats) {
                      final cat = cats.firstWhere(
                        (x) => x.id == recommendedCatId,
                        orElse: () => cats.first,
                      );
                      final done = cat.items
                          .where(
                            (i) => (azkarProgress.counts[i.id] ?? 0) >= i.count,
                          )
                          .length;
                      return _RecommendedAzkarCard(
                        categoryTitle: cat.titleFor(isArabic),
                        iconKey: cat.iconKey,
                        done: done,
                        total: cat.items.length,
                        l10n: l10n,
                        colors: c,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ZikrDetailScreen(category: cat),
                          ),
                        ),
                      );
                    },
                  );
                  if (stackTwoCards) {
                    return Column(
                      children: [
                        wirdCard,
                        const SizedBox(height: 12),
                        azkarCard,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: wirdCard),
                      const SizedBox(width: 12),
                      Expanded(child: azkarCard),
                    ],
                  );
                }),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 22)),
            // Quick Access Row
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.quickAccess,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _QuickTile(
                            icon: Icons.format_list_bulleted_rounded,
                            label: l10n.surahsTab,
                            colors: c,
                            onTap: () =>
                                ref.read(activeTabProvider.notifier).state = 1,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickTile(
                            icon: Icons.wb_sunny_outlined,
                            label: l10n.morningShort,
                            colors: c,
                            onTap: () =>
                                ref.read(activeTabProvider.notifier).state = 3,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickTile(
                            icon: Icons.radio_button_checked_rounded,
                            label: l10n.tasbihTitle.split(' ').last,
                            colors: c,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const TasbihScreen(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickTile(
                            icon: Icons.track_changes_rounded,
                            label: l10n.khatmahTitle.split(' ').first,
                            colors: c,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const KhatmahScreen(),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            // Listen to Quran (mp3quran.net) & Live Quran Radio card
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Material(
                  color: c.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: c.divider),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: c.highlightChip,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.headphones_rounded,
                                color: c.onHighlightChip,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.listenCardTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    l10n.listenCardSub,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: c.highlightChip,
                                  foregroundColor: c.onHighlightChip,
                                  minimumSize: const Size(0, 44),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const QuranAudioScreen(initialTab: 0),
                                  ),
                                ),
                                icon: const Icon(Icons.headphones_rounded,
                                    size: 18),
                                label: Text(
                                  l10n.audioRecitersTab,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: c.textPrimary,
                                  side: BorderSide(
                                    color: c.accent.withValues(alpha: 0.45),
                                  ),
                                  minimumSize: const Size(0, 44),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const QuranAudioScreen(initialTab: 1),
                                  ),
                                ),
                                icon: Icon(
                                  Icons.radio_rounded,
                                  size: 18,
                                  color: c.accent,
                                ),
                                label: Text(
                                  l10n.audioRadioTab,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 22)),
            // Daily deterministic Ayah of the Day card
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: const RepaintBoundary(child: DailyAyahCard()),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            // Quran.com-inspired Randomized Ayah of the Week card
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(hPad, 0, hPad, 28),
                child: const RepaintBoundary(child: AyahOfTheWeekCard()),
              ),
            ),
            if (isWebDownloadSupported)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(hPad, 0, hPad, 28),
                  child: const WebApkDownloadCard(
                    key: ValueKey('home_download_apk_card'),
                    downloadButtonKey: ValueKey('home_download_apk_btn'),
                    guideButtonKey: ValueKey('home_download_guide_btn'),
                  ),
                ),
              ),
          ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Deterministic **آية اليوم / Ayah of the Day** card displaying one verse
/// chosen for the current local calendar day across the bundled 6,236-ayah
/// offline Quran with its simplified Arabic/English tafsir excerpt and
/// 3-column footer actions (`التفسير` | `مصحف` | `مشاركة`).
class DailyAyahCard extends ConsumerStatefulWidget {
  const DailyAyahCard({super.key});

  static const tafsirButtonKey = ValueKey('daily_ayah_tafsir_btn');

  @override
  ConsumerState<DailyAyahCard> createState() => _DailyAyahCardState();
}

class _DailyAyahCardState extends ConsumerState<DailyAyahCard> {
  Ayah _current = _fallbackDailyAyah;
  TafsirEntry _tafsir = _fallbackDailyTafsir;

  @override
  void initState() {
    super.initState();
    _loadDailyAyah();
  }

  Future<void> _loadDailyAyah() async {
    try {
      final results = await Future.wait([
        Quran.ayahs(),
        TafsirRepository.ensureLoaded(),
      ]);
      final all = results[0] as List<Ayah>;
      final pool = all.where((a) => a.text.length >= 35).toList(growable: false);
      if (!mounted || pool.isEmpty) return;

      final now = DateTime.now();
      final daySeed =
          now.year * 1000 + now.difference(DateTime(now.year, 1, 1)).inDays;
      final idx = (daySeed * 2654435761) % pool.length;
      final chosen = pool[idx];
      final entry = TafsirRepository.cachedForAyah(chosen.surah, chosen.number);
      setState(() {
        _current = chosen;
        if (entry != null && !entry.isEmpty) {
          _tafsir = entry;
        }
      });
    } catch (_) {
      // Keep the authentic 47:24 fallback cleanly on any asset error.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final isArabic = settings.isArabic;
    final meta = ref.watch(surahMetaProvider(_current.surah));
    final refLabel = isArabic
        ? '${meta?.nameAr ?? 'محمد'} ${NoorNumberFormatter.format(_current.surah, useArabicIndic: true)}:${NoorNumberFormatter.format(_current.number, useArabicIndic: true)}'
        : '${meta?.nameEn ?? 'Muhammad'} ${_current.surah}:${_current.number}';
    final excerpt = isArabic ? _tafsir.ar : _tafsir.en;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.dailyReflection,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Material(
          color: c.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: c.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Upper verse + tafsir excerpt body
              InkWell(
                onTap: () => showAyahTafsirModal(
                  context: context,
                  ref: ref,
                  ayah: _current,
                  showOpenInMushaf: true,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          '${_current.text} ﴿${toArabicNumerals(_current.number)}﴾',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: mushafFontFamily,
                            package: 'mushaf_text',
                            fontSize: 22,
                            height: 1.95,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Directionality(
                        textDirection:
                            isArabic ? TextDirection.rtl : TextDirection.ltr,
                        child: Text(
                          '"$excerpt"',
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: isArabic
                                ? settings.arabicFont.fontFamily
                                : 'Inter',
                            fontSize: 13.5,
                            height: isArabic
                                ? settings.arabicFont.readingHeight * 0.85
                                : 1.6,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        refLabel,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: c.accent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Darker 3-column integrated footer strip
              Container(
                decoration: BoxDecoration(
                  color: c.surfaceVariant,
                  border: Border(top: BorderSide(color: c.divider)),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          key: DailyAyahCard.tafsirButtonKey,
                          onTap: () => showAyahTafsirModal(
                            context: context,
                            ref: ref,
                            ayah: _current,
                            showOpenInMushaf: true,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 6,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.menu_book_rounded,
                                  size: 16,
                                  color: c.accent,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    l10n.tafsirBtn,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      VerticalDivider(width: 1, color: c.divider),
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => MushafReaderScreen(
                                  initialPage: _current.page,
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 6,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.auto_stories_rounded,
                                  size: 16,
                                  color: c.accent,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    l10n.viewMushaf,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      VerticalDivider(width: 1, color: c.divider),
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(
                                text:
                                    '${_current.text}\n($refLabel)\n\n"$excerpt"',
                              ),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.copied)),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 6,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.share_rounded,
                                  size: 16,
                                  color: c.accent,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    l10n.share,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Deterministic helper for the daily ayah index so both `DailyAyahCard`
/// and `WeeklyAyahSelector` stay consistent without repeating the same verse.
int _dailyAyahIdFor(List<Ayah> pool, DateTime now) {
  if (pool.isEmpty) return -1;
  final daySeed =
      now.year * 1000 + now.difference(DateTime(now.year, 1, 1)).inDays;
  final idx = (daySeed * 2654435761) % pool.length;
  return pool[idx].id;
}

/// Internally picks one random ayah per 7-day calendar week and persists it
/// locally so the user sees a stable weekly spotlight that rotates
/// automatically every week without manual shuffling.
abstract final class WeeklyAyahSelector {
  static const kWeekKey = 'noor.weeklyAyah.weekKey';
  static const kAyahIdKey = 'noor.weeklyAyah.ayahId';

  static String weekKeyFor(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final weekNum = normalized.difference(DateTime(2024, 1, 1)).inDays ~/ 7;
    return 'w_$weekNum';
  }

  static Ayah resolve({
    required List<Ayah> pool,
    required DateTime now,
    SharedPreferences? prefs,
    int? avoidAyahId,
    math.Random? random,
  }) {
    assert(pool.isNotEmpty);
    final wk = weekKeyFor(now);
    final savedWeek = prefs?.getString(kWeekKey);
    final savedId = prefs?.getInt(kAyahIdKey);

    if (savedWeek == wk && savedId != null) {
      for (final a in pool) {
        if (a.id == savedId) return a;
      }
    }

    final rng = random ?? (prefs != null ? math.Random() : math.Random(wk.hashCode));
    Ayah chosen = pool[rng.nextInt(pool.length)];
    if (pool.length > 1) {
      for (var i = 0; i < 8; i++) {
        if (chosen.id != savedId && chosen.id != avoidAyahId) break;
        chosen = pool[rng.nextInt(pool.length)];
      }
    }

    if (prefs != null) {
      prefs.setString(kWeekKey, wk);
      prefs.setInt(kAyahIdKey, chosen.id);
    }
    return chosen;
  }
}

/// Quran.com-inspired **آية الأسبوع / Ayah of the Week** card displaying an
/// internally generated random ayah (auto-rotated every week, not editable by
/// the user) with its offline simplified Arabic/English tafsir excerpt,
/// 2-column read-only footer actions (`التفسير` | `مشاركة`), and a pill button
/// to open the verse directly inside the 604-page Mushaf.
class AyahOfTheWeekCard extends ConsumerStatefulWidget {
  const AyahOfTheWeekCard({super.key});

  static const tafsirButtonKey = ValueKey('ayah_of_week_tafsir_btn');

  @override
  ConsumerState<AyahOfTheWeekCard> createState() => _AyahOfTheWeekCardState();
}

class _AyahOfTheWeekCardState extends ConsumerState<AyahOfTheWeekCard> {
  Ayah _current = _fallbackSpotlightAyah;
  TafsirEntry _tafsir = _fallbackSpotlightTafsir;

  @override
  void initState() {
    super.initState();
    _loadWeeklyAyah();
  }

  Future<void> _loadWeeklyAyah() async {
    try {
      final results = await Future.wait([
        Quran.ayahs(),
        TafsirRepository.ensureLoaded(),
      ]);
      final all = results[0] as List<Ayah>;
      final pool = all.where((a) => a.text.length >= 35).toList(growable: false);
      if (!mounted || pool.isEmpty) return;

      final now = DateTime.now();
      final dailyId = _dailyAyahIdFor(pool, now);
      final chosen = WeeklyAyahSelector.resolve(
        pool: pool,
        now: now,
        prefs: ref.read(sharedPreferencesProvider),
        avoidAyahId: dailyId,
      );
      final entry = TafsirRepository.cachedForAyah(chosen.surah, chosen.number);
      setState(() {
        _current = chosen;
        if (entry != null && !entry.isEmpty) {
          _tafsir = entry;
        }
      });
    } catch (_) {
      // Keep the authentic 2:184 fallback cleanly on any asset error.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final isArabic = settings.isArabic;
    final meta = ref.watch(surahMetaProvider(_current.surah));
    final refLabel = isArabic
        ? '${meta?.nameAr ?? 'البقرة'} ${NoorNumberFormatter.format(_current.surah, useArabicIndic: true)}:${NoorNumberFormatter.format(_current.number, useArabicIndic: true)}'
        : '${meta?.nameEn ?? 'Al-Baqarah'} ${_current.surah}:${_current.number}';
    final excerpt = isArabic ? _tafsir.ar : _tafsir.en;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.ayahOfTheWeek,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Material(
          color: c.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: c.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Upper verse + tafsir excerpt body
              InkWell(
                onTap: () => showAyahTafsirModal(
                  context: context,
                  ref: ref,
                  ayah: _current,
                  showOpenInMushaf: true,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    child: Column(
                      key: ValueKey('aotw_${_current.id}'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Directionality(
                          textDirection: TextDirection.rtl,
                          child: Text(
                            '${_current.text} ﴿${toArabicNumerals(_current.number)}﴾',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: mushafFontFamily,
                              package: 'mushaf_text',
                              fontSize: 22,
                              height: 1.95,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Directionality(
                          textDirection:
                              isArabic ? TextDirection.rtl : TextDirection.ltr,
                          child: Text(
                            '"$excerpt"',
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: isArabic
                                  ? settings.arabicFont.fontFamily
                                  : 'Inter',
                              fontSize: 13.5,
                              height: isArabic
                                  ? settings.arabicFont.readingHeight * 0.85
                                  : 1.6,
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          refLabel,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: c.accent,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Darker 3-column integrated footer strip
              Container(
                decoration: BoxDecoration(
                  color: c.surfaceVariant,
                  border: Border(top: BorderSide(color: c.divider)),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          key: AyahOfTheWeekCard.tafsirButtonKey,
                          onTap: () => showAyahTafsirModal(
                            context: context,
                            ref: ref,
                            ayah: _current,
                            showOpenInMushaf: true,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 6,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.menu_book_rounded,
                                  size: 16,
                                  color: c.accent,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    l10n.tafsirBtn,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      VerticalDivider(width: 1, color: c.divider),
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(
                                text:
                                    '${_current.text}\n($refLabel)\n\n"$excerpt"',
                              ),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.copied)),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 6,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.share_rounded,
                                  size: 16,
                                  color: c.accent,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    l10n.share,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Full-width pill CTA button below card (matches Quran.com)
        SizedBox(
          height: 46,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              backgroundColor: c.surface,
              foregroundColor: c.textPrimary,
              side: BorderSide(color: c.divider),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      MushafReaderScreen(initialPage: _current.page),
                ),
              );
            },
            icon: Icon(
              Icons.auto_stories_rounded,
              size: 18,
              color: c.accent,
            ),
            label: Text(
              l10n.readInMushaf,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

class _DailyWirdCard extends StatelessWidget {
  const _DailyWirdCard({
    required this.khatmah,
    required this.isArabic,
    required this.l10n,
    required this.colors,
    required this.onTap,
  });

  final KhatmahState khatmah;
  final bool isArabic;
  final AppLocalizations l10n;
  final NoorColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pct = (khatmah.progress * 100).round();
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.dailyWird,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: khatmah.progress,
                          strokeWidth: 4.5,
                          backgroundColor: colors.surfaceVariant,
                          valueColor: AlwaysStoppedAnimation(colors.accent),
                        ),
                        Text(
                          '$pct%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: colors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.pagesPerDay(khatmah.dailyGoalPages),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.streakDays(khatmah.streakDays),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecommendedAzkarCard extends StatelessWidget {
  const _RecommendedAzkarCard({
    required this.categoryTitle,
    required this.iconKey,
    required this.done,
    required this.total,
    required this.l10n,
    required this.colors,
    required this.onTap,
  });

  final String categoryTitle;
  final String iconKey;
  final int done;
  final int total;
  final AppLocalizations l10n;
  final NoorColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(azkarIconForKey(iconKey), size: 16, color: colors.accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.recommendedNow,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                categoryTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.completedOf(done, total),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: colors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaceholderCard extends StatelessWidget {
  const _PlaceholderCard({required this.colors});
  final NoorColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 102,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.divider),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.colors,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final NoorColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: colors.accent, size: 22),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
