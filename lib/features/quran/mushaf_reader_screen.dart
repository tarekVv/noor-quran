import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mushaf_text/mushaf_text.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/number_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../audio/audio_catalog_defaults.dart';
import '../audio/audio_controller.dart';
import '../audio/audio_models.dart';
import '../audio/quran_audio_screen.dart';
import '../audio/reader_ayah_player_bar.dart';
import '../settings/settings_controller.dart';
import 'flex_mushaf_paginator.dart';
import 'interactive_mushaf_page.dart';
import 'quran_controller.dart';
import 'quran_index_screen.dart';
import 'surah_reader_screen.dart';
import 'tafsir_repository.dart';
import 'tafsir_sheet.dart';

/// Authentic 604-page Madinah Mushaf reader backed by `mushaf_text`.
///
/// Uses a docked top bar and bottom bar (`SafeArea` -> `Column`) so Quran
/// lines are never obscured by floating overlays, and constrains wide
/// viewports to balanced Madinah Mushaf book proportions.
class _MushafScrollBehavior extends MaterialScrollBehavior {
  const _MushafScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

class MushafReaderScreen extends ConsumerStatefulWidget {
  const MushafReaderScreen({super.key, this.initialPage = 1});

  static const topBarKey = ValueKey('mushaf_top_bar');
  static const bottomBarKey = ValueKey('mushaf_bottom_bar');
  static const contentAreaKey = ValueKey('mushaf_content_area');
  static const scrollDirectionButtonKey = ValueKey('mushaf_scroll_dir_btn');
  static const fontSizeButtonKey = ValueKey('mushaf_font_size_btn');
  static const fontSizeSliderKey = ValueKey('quran_font_size_slider');
  static const playAyahButtonKey = ValueKey('mushaf_play_ayah_btn');

  final int initialPage;

  @override
  ConsumerState<MushafReaderScreen> createState() => _MushafReaderScreenState();
}

class _MushafReaderScreenState extends ConsumerState<MushafReaderScreen> {
  late PageController _singlePageCtrl;
  late PageController _spreadPageCtrl;
  late PageController _flexSingleCtrl;
  late PageController _flexSpreadCtrl;
  late int _currentPage;
  int _currentFlexIndex = 0;
  int? _anchorAyahId;
  bool _showChrome = true;
  int? _selectedAyahId;
  int? _selectedWordAyahId;
  int? _selectedWordCharStart;
  FlexPaginationResult? _flexResult;
  String? _lastFlexKey;
  bool _flexLoading = false;
  int _flexSeq = 0;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(1, Quran.pageCount);
    _singlePageCtrl = PageController(initialPage: _currentPage - 1);
    _spreadPageCtrl = PageController(initialPage: (_currentPage - 1) ~/ 2);
    _flexSingleCtrl = PageController();
    _flexSpreadCtrl = PageController();
    // Seed anchor ayah from initial page so enlarging font keeps the reader on the same verse.
    Quran.page(_currentPage).then((ayahs) {
      if (!mounted || ayahs.isEmpty || _anchorAyahId != null) return;
      _anchorAyahId = ayahs.first.id;
    });
    // Warm up full Quran cache in the background for instant flex pagination.
    FlexMushafPaginator.ensureLoaded();
  }

  @override
  void dispose() {
    _singlePageCtrl.dispose();
    _spreadPageCtrl.dispose();
    _flexSingleCtrl.dispose();
    _flexSpreadCtrl.dispose();
    super.dispose();
  }

  static Surah _surahForPage(int page) {
    for (final s in Quran.surahs) {
      if (page >= s.startPage && page <= s.endPage) return s;
    }
    return Quran.surahs.first;
  }

  static int _juzForPage(int page) {
    for (var i = juzStartPages.length - 1; i >= 0; i--) {
      if (page >= juzStartPages[i]) return i + 1;
    }
    return 1;
  }

  static int? _parsePageInput(String raw, {int maxPage = Quran.pageCount}) {
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    const easternArabic = '۰۱۲۳۴۵۶۷۸۹';
    final buf = StringBuffer();
    for (final ch in raw.trim().split('')) {
      final idxA = arabicIndic.indexOf(ch);
      final idxE = easternArabic.indexOf(ch);
      if (idxA >= 0) {
        buf.write(idxA);
      } else if (idxE >= 0) {
        buf.write(idxE);
      } else {
        buf.write(ch);
      }
    }
    final parsed = int.tryParse(buf.toString());
    if (parsed == null || parsed < 1 || parsed > maxPage) return null;
    return parsed;
  }

  MushafColors _mushafColors(NoorColors c) {
    if (c.isDark) {
      return MushafColors.dark.copyWith(
        paper: c.background,
        ink: c.textPrimary,
        accent: NoorColors.warmPaleGold,
        banner: Colors.transparent,
        gold: Colors.transparent,
        highlight: NoorColors.warmPaleGold.withValues(alpha: 0.22),
      );
    }
    return MushafColors.light.copyWith(
      paper: c.background,
      ink: c.textPrimary,
      accent: c.accent,
      banner: Colors.transparent,
      gold: Colors.transparent,
      highlight: NoorColors.warmPaleGold.withValues(alpha: 0.65),
    );
  }

  void _updateLastReadForPage(int page) {
    Quran.page(page).then((ayahs) {
      if (!mounted || ayahs.isEmpty) return;
      final first = ayahs.first;
      _anchorAyahId = first.id;
      ref.read(quranUserStateProvider.notifier).setLastRead(
            surah: first.surah,
            ayah: first.number,
            page: page,
          );
    });
  }

  void _updateLastReadForFlex(FlexPageSlice slice) {
    _anchorAyahId = slice.firstAyah.id;
    _currentPage = slice.madinahPage;
    ref.read(quranUserStateProvider.notifier).setLastRead(
          surah: slice.firstAyah.surah,
          ayah: slice.firstAyah.number,
          page: slice.madinahPage,
        );
  }

  void _scheduleFlexPagination({
    required double usableWidth,
    required double usableHeight,
    required double fontScale,
  }) {
    final key =
        '${usableWidth.round()}x${usableHeight.round()}@${(fontScale * 100).round()}';
    if (_lastFlexKey == key && _flexResult != null) return;
    if (_lastFlexKey == key && _flexLoading) return;
    _lastFlexKey = key;
    final seq = ++_flexSeq;
    _flexLoading = true;
    FlexMushafPaginator.paginate(
      usableWidth: usableWidth,
      usableHeight: usableHeight,
      fontScale: fontScale,
    ).then((res) {
      if (!mounted || seq != _flexSeq) return;
      final targetIdx = _anchorAyahId != null
          ? res.pageIndexForAyahId(_anchorAyahId!)
          : res.pageIndexForMadinahPage(_currentPage);
      _flexSingleCtrl.dispose();
      _flexSpreadCtrl.dispose();
      _flexSingleCtrl = PageController(initialPage: targetIdx);
      _flexSpreadCtrl = PageController(initialPage: targetIdx ~/ 2);
      setState(() {
        _flexResult = res;
        _currentFlexIndex = targetIdx;
        _flexLoading = false;
        if (targetIdx < res.pages.length) {
          _currentPage = res.pages[targetIdx].madinahPage;
        }
      });
    });
  }

  void _toggleTwoPageSpread(bool currentTwoPage) {
    final nextTwoPage = !currentTwoPage;
    if (nextTwoPage) {
      _spreadPageCtrl.dispose();
      _spreadPageCtrl = PageController(initialPage: (_currentPage - 1) ~/ 2);
      _flexSpreadCtrl.dispose();
      _flexSpreadCtrl = PageController(initialPage: _currentFlexIndex ~/ 2);
    } else {
      _singlePageCtrl.dispose();
      _singlePageCtrl = PageController(initialPage: _currentPage - 1);
      _flexSingleCtrl.dispose();
      _flexSingleCtrl = PageController(initialPage: _currentFlexIndex);
    }
    ref.read(settingsProvider.notifier).setTwoPageSpread(nextTwoPage);
  }

  void _toggleScrollDirection(MushafScrollDirection current) {
    final next = current == MushafScrollDirection.horizontal
        ? MushafScrollDirection.vertical
        : MushafScrollDirection.horizontal;
    _singlePageCtrl.dispose();
    _spreadPageCtrl.dispose();
    _flexSingleCtrl.dispose();
    _flexSpreadCtrl.dispose();
    _singlePageCtrl = PageController(initialPage: _currentPage - 1);
    _spreadPageCtrl = PageController(initialPage: (_currentPage - 1) ~/ 2);
    _flexSingleCtrl = PageController(initialPage: _currentFlexIndex);
    _flexSpreadCtrl = PageController(initialPage: _currentFlexIndex ~/ 2);
    ref.read(settingsProvider.notifier).setMushafScrollDirection(next);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(
          next == MushafScrollDirection.vertical
              ? l10n.switchedToVertical
              : l10n.switchedToHorizontal,
        ),
      ),
    );
  }

  Future<void> _openAyahActions(Ayah target) async {
    setState(() {
      _selectedAyahId = target.id;
      _anchorAyahId = target.id;
    });
    if (!mounted) return;
    await showAyahActionSheet(context: context, ref: ref, ayah: target);
    if (mounted) setState(() => _selectedAyahId = null);
  }

  Future<void> _openWordLookup(Ayah ayah, String word, int charStart) async {
    setState(() {
      _selectedWordAyahId = ayah.id;
      _selectedWordCharStart = charStart;
      _anchorAyahId = ayah.id;
    });
    if (!mounted) return;
    await showWordAndAyahSheet(
      context: context,
      ref: ref,
      ayah: ayah,
      word: word,
    );
    if (mounted) {
      setState(() {
        _selectedWordAyahId = null;
        _selectedWordCharStart = null;
      });
    }
  }

  Future<void> _togglePlayCurrentPageAyahs() async {
    final audio = ref.read(audioControllerProvider);
    if (audio.mode == AudioPlaybackMode.ayah &&
        audio.ayahPage == _currentPage) {
      await ref.read(audioControllerProvider.notifier).togglePlayPause();
      return;
    }
    final ayahs = await Quran.page(_currentPage);
    if (!mounted || ayahs.isEmpty) return;
    final first = ayahs.first;
    await ref.read(audioControllerProvider.notifier).playAyah(
          surahNumber: first.surah,
          ayahNumber: first.number,
          ayahId: first.id,
          page: first.page,
        );
  }

  Future<void> _showPageAyahsSheet(int page) async {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.read(settingsProvider);
    final ayahs = await Quran.page(page);
    if (!mounted || ayahs.isEmpty) return;

    final selected = await showModalBottomSheet<Ayah>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    Icon(Icons.menu_book_rounded, color: c.accent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${l10n.tafsirMuyassar} — ${l10n.pageLabel} ${NoorNumberFormatter.format(page, useArabicIndic: settings.isArabic)}',
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: c.textSecondary),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: c.divider),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: ayahs.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: c.divider.withValues(alpha: 0.6),
                  ),
                  itemBuilder: (ctx, i) {
                    final a = ayahs[i];
                    final meta = ref.read(surahMetaProvider(a.surah));
                    final title =
                        '${settings.isArabic ? (meta?.nameAr ?? '') : (meta?.nameEn ?? '')} : ${NoorNumberFormatter.format(a.number, useArabicIndic: settings.isArabic)}';
                    return ListTile(
                      onTap: () => Navigator.pop(ctx, a),
                      title: Text(
                        title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: c.accent,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Directionality(
                          textDirection: TextDirection.rtl,
                          child: Text(
                            a.text,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: mushafFontFamily,
                              package: 'mushaf_text',
                              fontSize: 17,
                              height: 1.6,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      trailing: Consumer(
                        builder: (ctx, cRef, _) {
                          final audio = cRef.watch(audioControllerProvider);
                          final isThisPlaying =
                              audio.mode == AudioPlaybackMode.ayah &&
                                  audio.surahNumber == a.surah &&
                                  audio.ayahNumber == a.number &&
                                  audio.isPlaying;
                          return IconButton(
                            tooltip: l10n.listenToAyah,
                            constraints: const BoxConstraints(
                              minWidth: 40,
                              minHeight: 40,
                            ),
                            onPressed: () {
                              if (isThisPlaying) {
                                cRef
                                    .read(audioControllerProvider.notifier)
                                    .togglePlayPause();
                              } else {
                                cRef
                                    .read(audioControllerProvider.notifier)
                                    .playAyah(
                                      surahNumber: a.surah,
                                      ayahNumber: a.number,
                                      ayahId: a.id,
                                      page: a.page,
                                    );
                              }
                            },
                            icon: Icon(
                              isThisPlaying
                                  ? Icons.pause_circle_filled_rounded
                                  : Icons.play_circle_fill_rounded,
                              color: c.accent,
                              size: 28,
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && mounted) {
      await _openAyahActions(selected);
    }
  }

  void _showTajweedLegend() {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final items = [
      (c.tajweedGhunnah, l10n.tajweedGhunnah),
      (c.tajweedQalqalah, l10n.tajweedQalqalah),
      (c.tajweedSilent, l10n.tajweedSilent),
      (c.tajweedMaddLazim, l10n.tajweedMaddLazim),
      (c.tajweedMaddArid, l10n.tajweedMaddArid),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.tajweedLegend,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 14),
              ...items.map(
                (it) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: it.$1,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(it.$2, style: TextStyle(color: c.textPrimary)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _isFlexMode =>
      (ref.read(settingsProvider).quranFontScale - 1.0).abs() >= 0.01 &&
      _flexResult != null;

  int get _activeDisplayPage =>
      _isFlexMode ? _currentFlexIndex + 1 : _currentPage;

  int get _activeTotalPages =>
      _isFlexMode ? _flexResult!.pageCount : Quran.pageCount;

  Future<void> _showJumpToPageDialog() async {
    final l10n = AppLocalizations.of(context);
    final settings = ref.read(settingsProvider);
    final c = context.noor;
    final maxP = _activeTotalPages;
    final curP = _activeDisplayPage;
    final ctrl = TextEditingController(text: '$curP');
    String? errorText;

    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: c.card,
          title: Text(
            l10n.jumpToPage,
            style: TextStyle(color: c.textPrimary),
          ),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            style: TextStyle(color: c.textPrimary),
            decoration: InputDecoration(
              hintText: settings.isArabic
                  ? '${toArabicNumerals(1)} – ${toArabicNumerals(maxP)}'
                  : '1 – $maxP',
              errorText: errorText,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (val) {
              final p = _parsePageInput(val, maxPage: maxP);
              if (p == null) {
                setDialogState(() {
                  errorText = settings.isArabic
                      ? 'أدخل رقم صفحة بين ١ و ${toArabicNumerals(maxP)}'
                      : 'Enter a page between 1 and $maxP';
                });
              } else {
                Navigator.of(ctx).pop(p);
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () {
                final p = _parsePageInput(ctrl.text, maxPage: maxP);
                if (p == null) {
                  setDialogState(() {
                    errorText = settings.isArabic
                        ? 'أدخل رقم صفحة بين ١ و ${toArabicNumerals(maxP)}'
                        : 'Enter a page between 1 and $maxP';
                  });
                } else {
                  Navigator.of(ctx).pop(p);
                }
              },
              child: Text(l10n.confirm),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (result != null && mounted) {
      _jumpToDisplayPage(result);
    }
  }

  void _jumpToDisplayPage(int page) {
    if (_isFlexMode) {
      final res = _flexResult!;
      final idx = (page - 1).clamp(0, res.pageCount - 1);
      final slice = res.pages[idx];
      setState(() {
        _currentFlexIndex = idx;
        _currentPage = slice.madinahPage;
      });
      if (_flexSingleCtrl.hasClients) {
        _flexSingleCtrl.jumpToPage(idx);
      }
      if (_flexSpreadCtrl.hasClients) {
        _flexSpreadCtrl.jumpToPage(idx ~/ 2);
      }
      _updateLastReadForFlex(slice);
      return;
    }
    _jumpToPage(page);
  }

  void _jumpToPage(int page) {
    final clamped = page.clamp(1, Quran.pageCount);
    setState(() => _currentPage = clamped);
    if (_singlePageCtrl.hasClients) {
      _singlePageCtrl.jumpToPage(clamped - 1);
    }
    if (_spreadPageCtrl.hasClients) {
      _spreadPageCtrl.jumpToPage((clamped - 1) ~/ 2);
    }
    _updateLastReadForPage(clamped);
  }

  void _toggleChrome() {
    setState(() => _showChrome = !_showChrome);
  }

  Widget _buildTopBar({
    required BuildContext context,
    required AppLocalizations l10n,
    required NoorColors c,
    required NoorSettings settings,
    required Surah activeSurah,
    required int activeJuz,
    required bool isTablet,
    required bool useTwoPage,
  }) {
    final isCompact = MediaQuery.sizeOf(context).width < 430;
    final isVertical =
        settings.mushafScrollDirection == MushafScrollDirection.vertical;
    final displayPage = _activeDisplayPage;
    final totalPages = _activeTotalPages;
    final rightPage = ((displayPage - 1) ~/ 2) * 2 + 1;
    final leftPage = (rightPage + 1).clamp(1, totalPages);

    final String pageText;
    if (useTwoPage) {
      final rStr = NoorNumberFormatter.format(
        rightPage,
        useArabicIndic: settings.isArabic,
      );
      final lStr = NoorNumberFormatter.format(
        leftPage,
        useArabicIndic: settings.isArabic,
      );
      final totalStr = NoorNumberFormatter.format(
        totalPages,
        useArabicIndic: settings.isArabic,
      );
      pageText = settings.isArabic
          ? 'ص $rStr–$lStr / $totalStr'
          : 'Pages $rightPage–$leftPage / $totalPages';
    } else {
      final pStr = NoorNumberFormatter.format(
        displayPage,
        useArabicIndic: settings.isArabic,
      );
      final totalStr = NoorNumberFormatter.format(
        totalPages,
        useArabicIndic: settings.isArabic,
      );
      pageText = settings.isArabic
          ? 'صفحة $pStr / $totalStr'
          : 'Page $displayPage / $totalPages';
    }

    final juzText =
        '${l10n.juzLabel} ${NoorNumberFormatter.format(activeJuz, useArabicIndic: settings.isArabic)}';

    return ClipRect(
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.bottomCenter,
        heightFactor: _showChrome ? 1.0 : 0.0,
        child: Material(
          key: MushafReaderScreen.topBarKey,
          color: c.surface,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(
                bottom: BorderSide(color: c.divider, width: 1),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: l10n.back,
                  constraints:
                      const BoxConstraints(minWidth: 44, minHeight: 44),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.arrow_back_rounded, color: c.textPrimary),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        settings.isArabic
                            ? 'سورة ${activeSurah.nameArabic}'
                            : 'Surah ${activeSurah.nameEnglish}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: settings.isArabic
                              ? settings.arabicFont.fontFamily
                              : null,
                          fontSize: settings.isArabic ? 19 : 16.5,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: _showJumpToPageDialog,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: c.highlightChip,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: c.accent.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Text(
                                pageText,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: c.onHighlightChip,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: c.surfaceVariant,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: c.divider),
                            ),
                            child: Text(
                              juzText,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isCompact) ...[
                  Builder(
                    builder: (_) {
                      final audio = ref.watch(audioControllerProvider);
                      final isPagePlaying =
                          audio.mode == AudioPlaybackMode.ayah &&
                              audio.ayahPage == _currentPage &&
                              audio.isPlaying;
                      return IconButton(
                        key: MushafReaderScreen.playAyahButtonKey,
                        tooltip: l10n.listenToPageAyahs,
                        constraints:
                            const BoxConstraints(minWidth: 34, minHeight: 40),
                        padding: EdgeInsets.zero,
                        onPressed: _togglePlayCurrentPageAyahs,
                        icon: Icon(
                          isPagePlaying
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_outline_rounded,
                          size: 22,
                          color: isPagePlaying ? c.accent : c.textSecondary,
                        ),
                      );
                    },
                  ),
                  IconButton(
                    key: MushafReaderScreen.fontSizeButtonKey,
                    tooltip: l10n.fontSizeTooltip,
                    constraints:
                        const BoxConstraints(minWidth: 34, minHeight: 40),
                    padding: EdgeInsets.zero,
                    onPressed: () => showQuranFontSizeSheet(context, ref),
                    icon: Icon(
                      Icons.format_size_rounded,
                      size: 21,
                      color: (settings.quranFontScale - 1.0).abs() >= 0.01
                          ? c.accent
                          : c.textSecondary,
                    ),
                  ),
                  IconButton(
                    key: MushafReaderScreen.scrollDirectionButtonKey,
                    tooltip: isVertical
                        ? l10n.switchedToHorizontal
                        : l10n.switchedToVertical,
                    constraints:
                        const BoxConstraints(minWidth: 34, minHeight: 40),
                    padding: EdgeInsets.zero,
                    onPressed: () =>
                        _toggleScrollDirection(settings.mushafScrollDirection),
                    icon: Icon(
                      isVertical
                          ? Icons.swap_vert_rounded
                          : Icons.swap_horiz_rounded,
                      color: isVertical ? c.accent : c.textSecondary,
                    ),
                  ),
                  PopupMenuButton<String>(
                    color: c.card,
                    icon: Icon(Icons.more_vert_rounded, color: c.textPrimary),
                    onSelected: (value) {
                      switch (value) {
                        case 'list':
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute<void>(
                              builder: (_) => SurahReaderScreen(
                                surahNumber: activeSurah.number,
                              ),
                            ),
                          );
                          break;
                        case 'tajweed':
                          ref
                              .read(settingsProvider.notifier)
                              .setTajweedEnabled(!settings.tajweedEnabled);
                          break;
                        case 'jump':
                          _showJumpToPageDialog();
                          break;
                        case 'legend':
                          _showTajweedLegend();
                          break;
                        case 'tafsir':
                          _showPageAyahsSheet(_currentPage);
                          break;
                        case 'listen':
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => QuranAudioScreen(
                                initialTab: 0,
                                initialSurahNumber: activeSurah.number,
                              ),
                            ),
                          );
                          break;
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: 'tajweed',
                        child: Row(
                          children: [
                            Icon(
                              Icons.color_lens_outlined,
                              size: 18,
                              color: settings.tajweedEnabled
                                  ? c.accent
                                  : c.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Text(l10n.tajweed),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'list',
                        child: Row(
                          children: [
                            Icon(
                              Icons.view_agenda_outlined,
                              size: 18,
                              color: c.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Text(l10n.viewList),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'jump',
                        child: Row(
                          children: [
                            Icon(
                              Icons.find_in_page_outlined,
                              size: 18,
                              color: c.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Text(l10n.jumpToPage),
                          ],
                        ),
                      ),
                      if (settings.tajweedEnabled)
                        PopupMenuItem(
                          value: 'legend',
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: c.accent,
                              ),
                              const SizedBox(width: 10),
                              Text(l10n.tajweedLegend),
                            ],
                          ),
                        ),
                      PopupMenuItem(
                        value: 'tafsir',
                        child: Row(
                          children: [
                            Icon(
                              Icons.menu_book_outlined,
                              size: 18,
                              color: c.accent,
                            ),
                            const SizedBox(width: 10),
                            Text(l10n.tafsirMuyassar),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'listen',
                        child: Row(
                          children: [
                            Icon(
                              Icons.headphones_rounded,
                              size: 18,
                              color: c.accent,
                            ),
                            const SizedBox(width: 10),
                            Text(l10n.listenToSurah),
                          ],
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  if (isTablet)
                    IconButton(
                      tooltip: useTwoPage
                          ? l10n.spreadSinglePage
                          : l10n.spreadTwoPage,
                      constraints:
                          const BoxConstraints(minWidth: 44, minHeight: 44),
                      onPressed: () =>
                          _toggleTwoPageSpread(settings.twoPageSpread),
                      icon: Icon(
                        useTwoPage
                            ? Icons.crop_portrait_rounded
                            : Icons.auto_stories_rounded,
                        color: c.accent,
                      ),
                    ),
                  Builder(
                    builder: (_) {
                      final audio = ref.watch(audioControllerProvider);
                      final isPagePlaying =
                          audio.mode == AudioPlaybackMode.ayah &&
                              audio.ayahPage == _currentPage &&
                              audio.isPlaying;
                      return IconButton(
                        key: MushafReaderScreen.playAyahButtonKey,
                        tooltip: l10n.listenToPageAyahs,
                        constraints:
                            const BoxConstraints(minWidth: 44, minHeight: 44),
                        onPressed: _togglePlayCurrentPageAyahs,
                        icon: Icon(
                          isPagePlaying
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_outline_rounded,
                          color: isPagePlaying ? c.accent : c.textSecondary,
                        ),
                      );
                    },
                  ),
                  IconButton(
                    key: MushafReaderScreen.fontSizeButtonKey,
                    tooltip: l10n.fontSizeTooltip,
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 44),
                    onPressed: () => showQuranFontSizeSheet(context, ref),
                    icon: Icon(
                      Icons.format_size_rounded,
                      color: (settings.quranFontScale - 1.0).abs() >= 0.01
                          ? c.accent
                          : c.textSecondary,
                    ),
                  ),
                  IconButton(
                    key: MushafReaderScreen.scrollDirectionButtonKey,
                    tooltip: isVertical
                        ? l10n.switchedToHorizontal
                        : l10n.switchedToVertical,
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 44),
                    onPressed: () =>
                        _toggleScrollDirection(settings.mushafScrollDirection),
                    icon: Icon(
                      isVertical
                          ? Icons.swap_vert_rounded
                          : Icons.swap_horiz_rounded,
                      color: isVertical ? c.accent : c.textSecondary,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.tajweed,
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 44),
                    onPressed: () => ref
                        .read(settingsProvider.notifier)
                        .setTajweedEnabled(!settings.tajweedEnabled),
                    icon: Icon(
                      Icons.color_lens_outlined,
                      color: settings.tajweedEnabled
                          ? c.accent
                          : c.textSecondary,
                    ),
                  ),
                  if (settings.tajweedEnabled)
                    IconButton(
                      tooltip: l10n.tajweedLegend,
                      constraints:
                          const BoxConstraints(minWidth: 44, minHeight: 44),
                      onPressed: _showTajweedLegend,
                      icon: Icon(
                        Icons.info_outline_rounded,
                        color: c.accent,
                        size: 20,
                      ),
                    ),
                  IconButton(
                    tooltip: l10n.viewList,
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 44),
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => SurahReaderScreen(
                            surahNumber: activeSurah.number,
                          ),
                        ),
                      );
                    },
                    icon: Icon(
                      Icons.view_agenda_outlined,
                      color: c.textSecondary,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.tafsirMuyassar,
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 44),
                    onPressed: () => _showPageAyahsSheet(_currentPage),
                    icon: Icon(
                      Icons.menu_book_outlined,
                      color: c.accent,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.listenToSurah,
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 44),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => QuranAudioScreen(
                          initialTab: 0,
                          initialSurahNumber: activeSurah.number,
                        ),
                      ),
                    ),
                    icon: Icon(
                      Icons.headphones_rounded,
                      color: c.accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar({
    required AppLocalizations l10n,
    required NoorColors c,
    required NoorSettings settings,
    required bool useTwoPage,
    required bool isVertical,
  }) {
    final step = useTwoPage ? 2 : 1;
    final displayPage = _activeDisplayPage;
    final totalPages = _activeTotalPages;
    final canPrev = displayPage > 1;
    final canNext = displayPage < totalPages;

    return ClipRect(
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        heightFactor: _showChrome ? 1.0 : 0.0,
        child: Material(
          key: MushafReaderScreen.bottomBarKey,
          color: c.surface,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(
                top: BorderSide(color: c.divider, width: 1),
              ),
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.previous,
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 40),
                    padding: EdgeInsets.zero,
                    onPressed:
                        canPrev ? () => _jumpToDisplayPage(displayPage - step) : null,
                    icon: Icon(
                      isVertical
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.chevron_right_rounded,
                      color: canPrev ? c.textPrimary : c.textMuted,
                    ),
                  ),
                  Text(
                    NoorNumberFormatter.format(
                      displayPage,
                      useArabicIndic: settings.isArabic,
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      value: displayPage.clamp(1, totalPages).toDouble(),
                      min: 1,
                      max: totalPages.toDouble(),
                      onChanged: (v) => _jumpToDisplayPage(v.round()),
                    ),
                  ),
                  Text(
                    NoorNumberFormatter.format(
                      totalPages,
                      useArabicIndic: settings.isArabic,
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: c.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.next,
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 40),
                    padding: EdgeInsets.zero,
                    onPressed:
                        canNext ? () => _jumpToDisplayPage(displayPage + step) : null,
                    icon: Icon(
                      isVertical
                          ? Icons.keyboard_arrow_down_rounded
                          : Icons.chevron_left_rounded,
                      color: canNext ? c.textPrimary : c.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final userState = ref.watch(quranUserStateProvider);
    final audio = ref.watch(audioControllerProvider);
    final isTablet = MediaQuery.sizeOf(context).width >= 750;
    final useTwoPage = isTablet && settings.twoPageSpread;
    final isVertical =
        settings.mushafScrollDirection == MushafScrollDirection.vertical;
    final mushafColors = _mushafColors(c);
    final isStandardScale = (settings.quranFontScale - 1.0).abs() < 0.01;
    final highlighted = <int>{
      ...userState.highlightedAyahIds,
      ?_selectedAyahId,
      if (audio.mode == AudioPlaybackMode.ayah) ?audio.ayahId,
    };

    // When switching back from flex mode to standard 100%, return to the
    // authentic Madinah page of the current anchor verse.
    ref.listen<double>(
      settingsProvider.select((s) => s.quranFontScale),
      (prev, next) {
        final prevStd = prev == null || (prev - 1.0).abs() < 0.01;
        final nextStd = (next - 1.0).abs() < 0.01;
        if (!prevStd && nextStd) {
          final targetMadinah = _flexResult != null &&
                  _currentFlexIndex < _flexResult!.pages.length
              ? _flexResult!.pages[_currentFlexIndex].madinahPage
              : _currentPage;
          _singlePageCtrl.dispose();
          _spreadPageCtrl.dispose();
          _singlePageCtrl = PageController(initialPage: targetMadinah - 1);
          _spreadPageCtrl =
              PageController(initialPage: (targetMadinah - 1) ~/ 2);
          setState(() {
            _currentPage = targetMadinah;
            _lastFlexKey = null;
          });
        }
      },
    );

    ref.listen<({int? page, int? id})>(
      audioControllerProvider.select(
        (s) => s.mode == AudioPlaybackMode.ayah
            ? (page: s.ayahPage, id: s.ayahId)
            : (page: null, id: null),
      ),
      (prev, next) {
        if (next.page == null) return;
        if (!isStandardScale && _flexResult != null && next.id != null) {
          final idx = _flexResult!.pageIndexForAyahId(next.id!);
          if (idx != _currentFlexIndex) {
            _jumpToDisplayPage(idx + 1);
          }
        } else if (next.page != _currentPage) {
          _jumpToPage(next.page!);
        }
      },
    );

    final activeSurah = !isStandardScale &&
            _flexResult != null &&
            _currentFlexIndex < _flexResult!.pages.length
        ? Quran.surah(_flexResult!.pages[_currentFlexIndex].surahNumber)
        : _surahForPage(_currentPage);
    final activeJuz = !isStandardScale &&
            _flexResult != null &&
            _currentFlexIndex < _flexResult!.pages.length
        ? _flexResult!.pages[_currentFlexIndex].juzNumber
        : _juzForPage(_currentPage);

    return Scaffold(
      backgroundColor: mushafColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(
              context: context,
              l10n: l10n,
              c: c,
              settings: settings,
              activeSurah: activeSurah,
              activeJuz: activeJuz,
              isTablet: isTablet,
              useTwoPage: useTwoPage,
            ),
            Expanded(
              key: MushafReaderScreen.contentAreaKey,
              child: ScrollConfiguration(
                behavior: const _MushafScrollBehavior(),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: LayoutBuilder(
                    builder: (context, outerBox) {
                      final hairlineColor = c.divider.withValues(alpha: 0.45);
                      final double singleMaxW = math.min(
                        outerBox.maxWidth,
                        math
                            .max(360.0, outerBox.maxHeight * 0.72)
                            .clamp(360.0, 620.0),
                      );
                      final double spreadMaxW = math.min(
                        outerBox.maxWidth,
                        (outerBox.maxHeight * 1.44).clamp(720.0, 1200.0),
                      );
                      final double colW = useTwoPage
                          ? ((spreadMaxW - 45.0) / 2.0) - 28.0
                          : (singleMaxW - 16.0) - 28.0;
                      final double colH = math.max(260.0, outerBox.maxHeight - 52.0);

                      if (!isStandardScale) {
                        final syncKey =
                            '${colW.round()}x${colH.round()}@${(settings.quranFontScale * 100).round()}';
                        final readyRes = FlexMushafPaginator.paginateIfReady(
                          usableWidth: colW,
                          usableHeight: colH,
                          fontScale: settings.quranFontScale,
                        );
                        final flexRes = readyRes ?? _flexResult;
                        if (readyRes != null && _lastFlexKey != syncKey) {
                          _lastFlexKey = syncKey;
                          final targetIdx = _anchorAyahId != null
                              ? readyRes.pageIndexForAyahId(_anchorAyahId!)
                              : readyRes.pageIndexForMadinahPage(_currentPage);
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted) return;
                            _flexSingleCtrl.dispose();
                            _flexSpreadCtrl.dispose();
                            _flexSingleCtrl =
                                PageController(initialPage: targetIdx);
                            _flexSpreadCtrl =
                                PageController(initialPage: targetIdx ~/ 2);
                            setState(() {
                              _flexResult = readyRes;
                              _currentFlexIndex = targetIdx;
                              _flexLoading = false;
                              if (targetIdx < readyRes.pages.length) {
                                _currentPage =
                                    readyRes.pages[targetIdx].madinahPage;
                              }
                            });
                          });
                        } else if (readyRes == null) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted) return;
                            _scheduleFlexPagination(
                              usableWidth: colW,
                              usableHeight: colH,
                              fontScale: settings.quranFontScale,
                            );
                          });
                        }
                        if (flexRes == null || flexRes.pages.isEmpty) {
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _toggleChrome,
                            child: ColoredBox(color: mushafColors.paper),
                          );
                        }
                        if (useTwoPage) {
                          final spreadCount = (flexRes.pageCount + 1) ~/ 2;
                          return PageView.builder(
                            key: ValueKey(
                              'mushaf_flex_spread_${settings.mushafScrollDirection.name}_${(settings.quranFontScale * 100).round()}',
                            ),
                            controller: _flexSpreadCtrl,
                            scrollDirection: isVertical
                                ? Axis.vertical
                                : Axis.horizontal,
                            pageSnapping: !isVertical,
                            itemCount: spreadCount,
                            onPageChanged: (spreadIdx) {
                              final rightIdx = spreadIdx * 2;
                              setState(() => _currentFlexIndex = rightIdx);
                              _updateLastReadForFlex(flexRes.pages[rightIdx]);
                            },
                            itemBuilder: (context, spreadIdx) {
                              final rightIdx = spreadIdx * 2;
                              final leftIdx = rightIdx + 1;
                              final rightSlice = flexRes.pages[rightIdx];
                              final leftSlice = leftIdx < flexRes.pageCount
                                  ? flexRes.pages[leftIdx]
                                  : null;
                              return GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onTap: _toggleChrome,
                                child: Center(
                                  child: SizedBox(
                                    width: spreadMaxW,
                                    height: outerBox.maxHeight,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: _FlexPageFrame(
                                              slice: rightSlice,
                                              flexRes: flexRes,
                                              colors: mushafColors,
                                              dividerColor: hairlineColor,
                                              mutedColor: c.textMuted,
                                              tajweed: settings.tajweedEnabled,
                                              highlighted: highlighted,
                                              selectedWordAyahId:
                                                  _selectedWordAyahId,
                                              selectedWordCharStart:
                                                  _selectedWordCharStart,
                                              onToggleChrome: _toggleChrome,
                                              onAyahTap: _openAyahActions,
                                              onWordLongPress: _openWordLookup,
                                            ),
                                          ),
                                          Container(
                                            width: 1,
                                            margin: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 16,
                                            ),
                                            color: hairlineColor,
                                          ),
                                          Expanded(
                                            child: leftSlice == null
                                                ? const SizedBox.shrink()
                                                : _FlexPageFrame(
                                                    slice: leftSlice,
                                                    flexRes: flexRes,
                                                    colors: mushafColors,
                                                    dividerColor: hairlineColor,
                                                    mutedColor: c.textMuted,
                                                    tajweed:
                                                        settings.tajweedEnabled,
                                                    highlighted: highlighted,
                                                    selectedWordAyahId:
                                                        _selectedWordAyahId,
                                                    selectedWordCharStart:
                                                        _selectedWordCharStart,
                                                    onToggleChrome:
                                                        _toggleChrome,
                                                    onAyahTap: _openAyahActions,
                                                    onWordLongPress:
                                                        _openWordLookup,
                                                  ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        }
                        return PageView.builder(
                          key: ValueKey(
                            'mushaf_flex_single_${settings.mushafScrollDirection.name}_${(settings.quranFontScale * 100).round()}',
                          ),
                          controller: _flexSingleCtrl,
                          scrollDirection: isVertical
                              ? Axis.vertical
                              : Axis.horizontal,
                          pageSnapping: !isVertical,
                          itemCount: flexRes.pageCount,
                          onPageChanged: (idx) {
                            setState(() => _currentFlexIndex = idx);
                            _updateLastReadForFlex(flexRes.pages[idx]);
                          },
                          itemBuilder: (context, idx) {
                            final slice = flexRes.pages[idx];
                            return GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onTap: _toggleChrome,
                              child: Center(
                                child: SizedBox(
                                  width: singleMaxW,
                                  height: outerBox.maxHeight,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                    child: _FlexPageFrame(
                                      slice: slice,
                                      flexRes: flexRes,
                                      colors: mushafColors,
                                      dividerColor: hairlineColor,
                                      mutedColor: c.textMuted,
                                      tajweed: settings.tajweedEnabled,
                                      highlighted: highlighted,
                                      selectedWordAyahId: _selectedWordAyahId,
                                      selectedWordCharStart:
                                          _selectedWordCharStart,
                                      onToggleChrome: _toggleChrome,
                                      onAyahTap: _openAyahActions,
                                      onWordLongPress: _openWordLookup,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }

                      // Standard 100% authentic 604-page Madinah layout
                      return useTwoPage
                          ? PageView.builder(
                              key: ValueKey(
                                'mushaf_spread_${settings.mushafScrollDirection.name}',
                              ),
                              controller: _spreadPageCtrl,
                              scrollDirection: isVertical
                                  ? Axis.vertical
                                  : Axis.horizontal,
                              pageSnapping: !isVertical,
                              itemCount: 302,
                              onPageChanged: (spreadIdx) {
                                final rightPage = spreadIdx * 2 + 1;
                                setState(() => _currentPage = rightPage);
                                _updateLastReadForPage(rightPage);
                              },
                              itemBuilder: (context, spreadIdx) {
                                final rightPage = spreadIdx * 2 + 1;
                                final leftPage =
                                    (rightPage + 1).clamp(1, Quran.pageCount);
                                return GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onTap: _toggleChrome,
                                  child: Center(
                                    child: SizedBox(
                                      width: spreadMaxW,
                                      height: outerBox.maxHeight,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: _MushafPageCanvas(
                                                key: ValueKey(
                                                  'mushaf_page_canvas_$rightPage',
                                                ),
                                                page: rightPage,
                                                colors: mushafColors,
                                                dividerColor: hairlineColor,
                                                mutedColor: c.textMuted,
                                                tajweed:
                                                    settings.tajweedEnabled,
                                                enableZoom: !isVertical,
                                                highlighted: highlighted,
                                                selectedWordAyahId:
                                                    _selectedWordAyahId,
                                                selectedWordCharStart:
                                                    _selectedWordCharStart,
                                                onAyahTap: _openAyahActions,
                                                onWordLongPress:
                                                    _openWordLookup,
                                                onToggleChrome: _toggleChrome,
                                              ),
                                            ),
                                            Container(
                                              width: 1,
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 16,
                                              ),
                                              color: hairlineColor,
                                            ),
                                            Expanded(
                                              child: _MushafPageCanvas(
                                                key: ValueKey(
                                                  'mushaf_page_canvas_$leftPage',
                                                ),
                                                page: leftPage,
                                                colors: mushafColors,
                                                dividerColor: hairlineColor,
                                                mutedColor: c.textMuted,
                                                tajweed:
                                                    settings.tajweedEnabled,
                                                enableZoom: !isVertical,
                                                highlighted: highlighted,
                                                selectedWordAyahId:
                                                    _selectedWordAyahId,
                                                selectedWordCharStart:
                                                    _selectedWordCharStart,
                                                onAyahTap: _openAyahActions,
                                                onWordLongPress:
                                                    _openWordLookup,
                                                onToggleChrome: _toggleChrome,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            )
                          : PageView.builder(
                              key: ValueKey(
                                'mushaf_single_${settings.mushafScrollDirection.name}',
                              ),
                              controller: _singlePageCtrl,
                              scrollDirection: isVertical
                                  ? Axis.vertical
                                  : Axis.horizontal,
                              pageSnapping: !isVertical,
                              itemCount: Quran.pageCount,
                              onPageChanged: (index) {
                                final page = index + 1;
                                setState(() => _currentPage = page);
                                _updateLastReadForPage(page);
                              },
                              itemBuilder: (context, index) {
                                final page = index + 1;
                                return GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onTap: _toggleChrome,
                                  child: Center(
                                    child: SizedBox(
                                      width: singleMaxW,
                                      height: outerBox.maxHeight,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 6,
                                        ),
                                        child: _MushafPageCanvas(
                                          key: ValueKey(
                                            'mushaf_page_canvas_$page',
                                          ),
                                          page: page,
                                          colors: mushafColors,
                                          dividerColor: hairlineColor,
                                          mutedColor: c.textMuted,
                                          tajweed: settings.tajweedEnabled,
                                          enableZoom: !isVertical,
                                          highlighted: highlighted,
                                          selectedWordAyahId:
                                              _selectedWordAyahId,
                                          selectedWordCharStart:
                                              _selectedWordCharStart,
                                          onAyahTap: _openAyahActions,
                                          onWordLongPress: _openWordLookup,
                                          onToggleChrome: _toggleChrome,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                    },
                  ),
                ),
              ),
            ),
            const ReaderAyahPlayerBar(),
            _buildBottomBar(
              l10n: l10n,
              c: c,
              settings: settings,
              useTwoPage: useTwoPage,
              isVertical: isVertical,
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal bottom sheet allowing live resizing of Quran verses (`0.75x–1.70x`)
/// shared across both the 604-page Mushaf and Surah list readers.
Future<void> showQuranFontSizeSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.noor.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Consumer(
        builder: (ctx, cRef, _) {
          final l10n = AppLocalizations.of(ctx);
          final c = ctx.noor;
          final settings = cRef.watch(settingsProvider);
          final ctrl = cRef.read(settingsProvider.notifier);
          final scale = settings.quranFontScale;
          final isStandard = (scale - 1.0).abs() < 0.01;
          final pct = (scale * 100).round();

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.format_size_rounded, color: c.accent, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.quranFontSizeLabel,
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: c.highlightChip,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$pct%',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: c.onHighlightChip,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: c.surfaceVariant,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ﴿١﴾',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: mushafFontFamily,
                        package: 'mushaf_text',
                        fontSize: 22 * scale,
                        height: 1.85,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: '-',
                      onPressed: scale > 0.751
                          ? () => ctrl.setQuranFontScale(scale - 0.05)
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Expanded(
                      child: Slider(
                        key: MushafReaderScreen.fontSizeSliderKey,
                        value: scale,
                        min: 0.75,
                        max: 1.70,
                        divisions: 19,
                        onChanged: ctrl.setQuranFontScale,
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: '+',
                      onPressed: scale < 1.699
                          ? () => ctrl.setQuranFontScale(scale + 0.05)
                          : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                if (!isStandard) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.center,
                    child: TextButton.icon(
                      onPressed: () => ctrl.setQuranFontScale(1.0),
                      icon: Icon(Icons.restart_alt_rounded,
                          size: 18, color: c.accent),
                      label: Text(
                        l10n.standardMushafSize,
                        style: TextStyle(color: c.accent),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    ),
  );
}

/// Clean frameless Mushaf page canvas inspired by Quran.com — verses float
/// directly on the page background with zero outer frame or Surah banner box,
/// supporting direct word-level long-press meanings and single-Ayah rosette taps.
class _MushafPageCanvas extends StatelessWidget {
  const _MushafPageCanvas({
    super.key,
    required this.page,
    required this.colors,
    required this.dividerColor,
    required this.mutedColor,
    required this.tajweed,
    required this.enableZoom,
    required this.highlighted,
    this.selectedWordAyahId,
    this.selectedWordCharStart,
    required this.onAyahTap,
    required this.onWordLongPress,
    required this.onToggleChrome,
  });

  final int page;
  final MushafColors colors;
  final Color dividerColor;
  final Color mutedColor;
  final bool tajweed;
  final bool enableZoom;
  final Set<int> highlighted;
  final int? selectedWordAyahId;
  final int? selectedWordCharStart;
  final ValueChanged<Ayah> onAyahTap;
  final void Function(Ayah ayah, String word, int charStart) onWordLongPress;
  final VoidCallback onToggleChrome;

  @override
  Widget build(BuildContext context) {
    final Widget pageContent = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: InteractiveMushafPage(
        page: page,
        colors: colors,
        tajweed: tajweed,
        highlightedAyahIds: highlighted,
        selectedWordAyahId: selectedWordAyahId,
        selectedWordCharStart: selectedWordCharStart,
        onToggleChrome: onToggleChrome,
        onAyahTap: onAyahTap,
        onWordLongPress: onWordLongPress,
      ),
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(
          children: [
            Expanded(
              child: enableZoom
                  ? InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 2.2,
                      child: pageContent,
                    )
                  : pageContent,
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onToggleChrome,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    toArabicNumerals(page),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: mutedColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Container(
                    height: 1,
                    margin: const EdgeInsets.only(top: 6),
                    color: dividerColor,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Frame around a single flex-reflowed Mushaf page (`quranFontScale != 1.0`)
/// with subtle flex-page & Madinah-reference footer and zero inner scrolling.
class _FlexPageFrame extends StatelessWidget {
  const _FlexPageFrame({
    required this.slice,
    required this.flexRes,
    required this.colors,
    required this.dividerColor,
    required this.mutedColor,
    required this.tajweed,
    required this.highlighted,
    this.selectedWordAyahId,
    this.selectedWordCharStart,
    required this.onToggleChrome,
    required this.onAyahTap,
    required this.onWordLongPress,
  });

  final FlexPageSlice slice;
  final FlexPaginationResult flexRes;
  final MushafColors colors;
  final Color dividerColor;
  final Color mutedColor;
  final bool tajweed;
  final Set<int> highlighted;
  final int? selectedWordAyahId;
  final int? selectedWordCharStart;
  final VoidCallback onToggleChrome;
  final ValueChanged<Ayah> onAyahTap;
  final void Function(Ayah ayah, String word, int charStart) onWordLongPress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final pageNumText = isArabic
        ? '${toArabicNumerals(slice.pageNumber)} / ${toArabicNumerals(flexRes.pageCount)} • مصحف ص ${toArabicNumerals(slice.madinahPage)}'
        : '${slice.pageNumber} / ${flexRes.pageCount} • ${l10n.flexPagesBadge} (p.${slice.madinahPage})';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: InteractiveFlexPage(
                  slice: slice,
                  fontSize: flexRes.fontSize,
                  linePitch: flexRes.linePitch,
                  colors: colors,
                  tajweed: tajweed,
                  highlightedAyahIds: highlighted,
                  selectedWordAyahId: selectedWordAyahId,
                  selectedWordCharStart: selectedWordCharStart,
                  onToggleChrome: onToggleChrome,
                  onAyahTap: onAyahTap,
                  onWordLongPress: onWordLongPress,
                ),
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onToggleChrome,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    pageNumText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: mutedColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Container(
                    height: 1,
                    margin: const EdgeInsets.only(top: 6),
                    color: dividerColor,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared bottom sheet for bookmarking, reading simplified tafsir (AR/EN),
/// highlighting, copying, sharing, or marking an Ayah as Last Read.
Future<void> showAyahActionSheet({
  required BuildContext context,
  required WidgetRef ref,
  required Ayah ayah,
}) {
  final l10n = AppLocalizations.of(context);
  final c = context.noor;
  final settings = ref.read(settingsProvider);
  final surahMeta = ref.read(surahMetaProvider(ayah.surah));
  final userState = ref.read(quranUserStateProvider);
  final isHighlighted = userState.highlightedAyahIds.contains(ayah.id);
  final maxH = MediaQuery.sizeOf(context).height * 0.85;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${settings.isArabic ? surahMeta?.nameAr : surahMeta?.nameEn} : ${ayah.number} • ${l10n.pageLabel} ${ayah.page}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: c.accent,
                ),
              ),
              const SizedBox(height: 10),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Text(
                  ayah.text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: mushafFontFamily,
                    package: 'mushaf_text',
                    fontSize: 19,
                    height: 1.8,
                    color: c.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Inline Tafsir Muyassar preview card (Arabic / English, offline)
              Consumer(
                builder: (ctx, cRef, _) {
                  final tAsync = cRef.watch(
                    ayahTafsirProvider(
                      (surah: ayah.surah, ayah: ayah.number),
                    ),
                  );
                  final preview = tAsync.valueOrNull == null
                      ? l10n.viewTafsirSub
                      : (settings.isArabic
                          ? tAsync.valueOrNull!.ar
                          : tAsync.valueOrNull!.en);
                  return Material(
                    color: c.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: c.accent.withValues(alpha: 0.4)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(ctx);
                        showAyahTafsirModal(
                          context: context,
                          ref: ref,
                          ayah: ayah,
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.menu_book_rounded,
                              color: c.accent,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          l10n.tafsirMuyassar,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: c.accent,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: c.highlightChip,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          l10n.tafsirBoth,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: c.onHighlightChip,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    preview,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.45,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    l10n.tapWordForMeaning,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: c.accent.withValues(alpha: 0.9),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              // Listen to Ayah (verse-by-verse with default reading reciter)
              Consumer(
                builder: (ctx, cRef, _) {
                  final readingRec = ayahReciterById(
                    cRef.watch(settingsProvider).readingReciterId,
                  );
                  return FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: c.highlightChip,
                      foregroundColor: c.onHighlightChip,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      ref.read(audioControllerProvider.notifier).playAyah(
                            surahNumber: ayah.surah,
                            ayahNumber: ayah.number,
                            ayahId: ayah.id,
                            page: ayah.page,
                          );
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      '${l10n.listenToAyah} • ${readingRec.nameFor(settings.isArabic)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: BookmarkTag.values.map((tag) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: IconButton.filledTonal(
                      tooltip: tag.name,
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      onPressed: () {
                        ref
                            .read(quranUserStateProvider.notifier)
                            .saveBookmarkWithTag(ayah: ayah, tag: tag);
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.bookmarked)),
                        );
                      },
                      icon: Icon(
                        Icons.bookmark_rounded,
                        color: bookmarkTagColor(tag),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(
                  Icons.highlight_rounded,
                  color: isHighlighted ? c.accent : c.textSecondary,
                ),
                title: Text(l10n.highlight),
                onTap: () {
                  ref
                      .read(quranUserStateProvider.notifier)
                      .toggleHighlight(ayah.id);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.highlighted)),
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.copy_rounded, color: c.textSecondary),
                title: Text(l10n.copy),
                onTap: () {
                  Clipboard.setData(
                    ClipboardData(
                      text:
                          '${ayah.text} (${surahMeta?.nameArabic ?? ''} : ${ayah.number})',
                    ),
                  );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.copied)),
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.share_rounded, color: c.textSecondary),
                title: Text(l10n.share),
                onTap: () {
                  Navigator.pop(ctx);
                  Share.share(
                    '${ayah.text}\n— ${surahMeta?.nameAr ?? ''} : ${ayah.number}',
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.bookmark_added_rounded, color: c.accent),
                title: Text(l10n.setLastRead),
                onTap: () {
                  ref.read(quranUserStateProvider.notifier).setLastRead(
                        surah: ayah.surah,
                        ayah: ayah.number,
                        page: ayah.page,
                      );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.lastReadUpdated)),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

extension on SurahMetaLite? {
  String? get nameArabic => this?.nameAr;
}
