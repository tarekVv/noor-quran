import 'dart:async';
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
import 'word_tafsir_repository.dart';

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
  const MushafReaderScreen({
    super.key,
    this.initialPage = 1,
    this.initialShowChrome = false,
  });

  static const topBarKey = ValueKey('mushaf_top_bar');
  static const bottomBarKey = ValueKey('mushaf_bottom_bar');
  static const contentAreaKey = ValueKey('mushaf_content_area');
  static const scrollDirectionButtonKey = ValueKey('mushaf_scroll_dir_btn');
  static const fontSizeButtonKey = ValueKey('mushaf_font_size_btn');
  static const fontSizeSliderKey = ValueKey('quran_font_size_slider');
  static const playAyahButtonKey = ValueKey('mushaf_play_ayah_btn');

  final int initialPage;
  final bool initialShowChrome;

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
  late bool _showChrome;
  Ayah? _selectedAyah;
  String? _selectedWord;
  int? _selectedWordCharStart;
  FlexPaginationResult? _flexResult;
  String? _lastFlexKey;
  bool _flexLoading = false;
  int _flexSeq = 0;

  @override
  void initState() {
    super.initState();
    _showChrome = widget.initialShowChrome;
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

  void _jumpFlexControllers(int targetIdx) {
    if (_flexSingleCtrl.hasClients) {
      _flexSingleCtrl.jumpToPage(targetIdx);
    } else {
      _flexSingleCtrl.dispose();
      _flexSingleCtrl = PageController(initialPage: targetIdx);
    }
    final spreadIdx = targetIdx ~/ 2;
    if (_flexSpreadCtrl.hasClients) {
      _flexSpreadCtrl.jumpToPage(spreadIdx);
    } else {
      _flexSpreadCtrl.dispose();
      _flexSpreadCtrl = PageController(initialPage: spreadIdx);
    }
  }

  void _scheduleFlexPagination({
    required double usableWidth,
    required double usableHeight,
    required double fontScale,
  }) {
    final key =
        '${(usableWidth / 8).round() * 8}x${(usableHeight / 8).round() * 8}@${(fontScale * 100).round()}';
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
      _jumpFlexControllers(targetIdx);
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

  void _selectAyah(Ayah target) {
    setState(() {
      _selectedAyah = target;
      _selectedWord = null;
      _selectedWordCharStart = null;
      _anchorAyahId = target.id;
    });
  }

  void _selectWord(Ayah ayah, String word, int charStart) {
    setState(() {
      _selectedAyah = ayah;
      _selectedWord = word;
      _selectedWordCharStart = charStart;
      _anchorAyahId = ayah.id;
    });
  }

  void _clearSelection() {
    if (_selectedAyah == null && _selectedWord == null) return;
    setState(() {
      _selectedAyah = null;
      _selectedWord = null;
      _selectedWordCharStart = null;
    });
  }

  Future<void> _openAyahActions(Ayah target) async {
    _selectAyah(target);
    if (!mounted) return;
    await showAyahActionSheet(context: context, ref: ref, ayah: target);
    if (mounted) _clearSelection();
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
    if (_selectedAyah != null) {
      _clearSelection();
      return;
    }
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

    return IgnorePointer(
      ignoring: !_showChrome,
      child: RepaintBoundary(
        child: AnimatedSlide(
          offset: _showChrome ? Offset.zero : const Offset(0, -1.05),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: _showChrome ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: Material(
              key: MushafReaderScreen.topBarKey,
          color: c.surface.withValues(alpha: 0.96),
          elevation: 6,
          shadowColor: Colors.black.withValues(alpha: 0.35),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.transparent,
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
                      final isPagePlaying = ref.watch(
                        audioControllerProvider.select(
                          (a) =>
                              a.mode == AudioPlaybackMode.ayah &&
                              a.ayahPage == _currentPage &&
                              a.isPlaying,
                        ),
                      );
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
                      final isPagePlaying = ref.watch(
                        audioControllerProvider.select(
                          (a) =>
                              a.mode == AudioPlaybackMode.ayah &&
                              a.ayahPage == _currentPage &&
                              a.isPlaying,
                        ),
                      );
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

    return IgnorePointer(
      ignoring: !_showChrome,
      child: RepaintBoundary(
        child: AnimatedSlide(
          offset: _showChrome ? Offset.zero : const Offset(0, 1.05),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: _showChrome ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: Material(
              key: MushafReaderScreen.bottomBarKey,
          color: c.surface.withValues(alpha: 0.96),
          elevation: 6,
          shadowColor: Colors.black.withValues(alpha: 0.35),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.transparent,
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
    final audio = ref.watch(
      audioControllerProvider.select(
        (a) => (
          mode: a.mode,
          ayahId: a.ayahId,
          ayahPage: a.ayahPage,
          isPlaying: a.isPlaying,
        ),
      ),
    );
    final isTablet = MediaQuery.sizeOf(context).width >= 750;
    final useTwoPage = isTablet && settings.twoPageSpread;
    final isVertical =
        settings.mushafScrollDirection == MushafScrollDirection.vertical;
    final mushafColors = _mushafColors(c);
    final isStandardScale = (settings.quranFontScale - 1.0).abs() < 0.01;
    final highlighted = <int>{
      ...userState.highlightedAyahIds,
      if (_selectedAyah != null) _selectedAyah!.id,
      if (audio.mode == AudioPlaybackMode.ayah) ?audio.ayahId,
    };
    final selectedWordAyahId = _selectedWord != null ? _selectedAyah?.id : null;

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
        child: ClipRect(
          child: Stack(
            children: [
              // Full-screen paper tap-catcher so tapping revealed top/bottom
              // margins in fullscreen smoothly restores the upper and lower bars.
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _toggleChrome,
                  child: ColoredBox(color: mushafColors.paper),
                ),
              ),
              CustomMultiChildLayout(
                delegate: _MushafChromeLayoutDelegate(),
                children: [
                  LayoutId(
                    id: _MushafLayoutSlot.content,
                    child: KeyedSubtree(
                      key: MushafReaderScreen.contentAreaKey,
                      child: Stack(
                        children: [
                          ScrollConfiguration(
                behavior: const _MushafScrollBehavior(),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: LayoutBuilder(
                    builder: (context, outerBox) {
                      final hairlineColor = c.divider.withValues(alpha: 0.45);
                      final double singleMaxW = outerBox.maxWidth < 750
                          ? outerBox.maxWidth
                          : math.min(
                              outerBox.maxWidth,
                              math
                                  .max(420.0, outerBox.maxHeight * 0.72)
                                  .clamp(420.0, 680.0),
                            );
                      final double spreadMaxW = math.min(
                        outerBox.maxWidth,
                        (outerBox.maxHeight * 1.44).clamp(720.0, 1200.0),
                      );
                      final double colW = useTwoPage
                          ? ((spreadMaxW - 25.0) / 2.0) - 20.0
                          : singleMaxW - 20.0;
                      final double colH =
                          math.max(260.0, outerBox.maxHeight - 58.0);

                      if (!isStandardScale) {
                        final syncKey =
                            '${(colW / 8).round() * 8}x${(colH / 8).round() * 8}@${(settings.quranFontScale * 100).round()}';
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
                            _jumpFlexControllers(targetIdx);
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
                              'mushaf_flex_spread_${settings.mushafScrollDirection.name}',
                            ),
                            controller: _flexSpreadCtrl,
                            allowImplicitScrolling: true,
                            physics: isVertical
                                ? const BouncingScrollPhysics()
                                : const PageScrollPhysics(
                                    parent: BouncingScrollPhysics(),
                                  ),
                            scrollDirection: isVertical
                                ? Axis.vertical
                                : Axis.horizontal,
                            pageSnapping: !isVertical,
                            itemCount: spreadCount,
                            onPageChanged: (spreadIdx) {
                              final rightIdx = spreadIdx * 2;
                              _clearSelection();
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
                                                  selectedWordAyahId,
                                              selectedWordCharStart:
                                                  _selectedWordCharStart,
                                              onToggleChrome: _toggleChrome,
                                              onAyahTap: _selectAyah,
                                              onWordLongPress: _selectWord,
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
                                                        selectedWordAyahId,
                                                    selectedWordCharStart:
                                                        _selectedWordCharStart,
                                                    onToggleChrome:
                                                        _toggleChrome,
                                                    onAyahTap: _selectAyah,
                                                    onWordLongPress:
                                                        _selectWord,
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
                            'mushaf_flex_single_${settings.mushafScrollDirection.name}',
                          ),
                          controller: _flexSingleCtrl,
                          allowImplicitScrolling: true,
                          physics: isVertical
                              ? const BouncingScrollPhysics()
                              : const PageScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                          scrollDirection: isVertical
                              ? Axis.vertical
                              : Axis.horizontal,
                          pageSnapping: !isVertical,
                          itemCount: flexRes.pageCount,
                          onPageChanged: (idx) {
                            _clearSelection();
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
                                    horizontal: 0,
                                    vertical: 2,
                                  ),
                                  child: _FlexPageFrame(
                                      slice: slice,
                                      flexRes: flexRes,
                                      colors: mushafColors,
                                      dividerColor: hairlineColor,
                                      mutedColor: c.textMuted,
                                      tajweed: settings.tajweedEnabled,
                                      highlighted: highlighted,
                                      selectedWordAyahId: selectedWordAyahId,
                                      selectedWordCharStart:
                                          _selectedWordCharStart,
                                      onToggleChrome: _toggleChrome,
                                      onAyahTap: _selectAyah,
                                      onWordLongPress: _selectWord,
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
                              allowImplicitScrolling: true,
                              physics: isVertical
                                  ? const BouncingScrollPhysics()
                                  : const PageScrollPhysics(
                                      parent: BouncingScrollPhysics(),
                                    ),
                              scrollDirection: isVertical
                                  ? Axis.vertical
                                  : Axis.horizontal,
                              pageSnapping: !isVertical,
                              itemCount: 302,
                              onPageChanged: (spreadIdx) {
                                final rightPage = spreadIdx * 2 + 1;
                                _clearSelection();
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
                                                surahName: settings.isArabic
                                                    ? 'سورة ${_surahForPage(rightPage).nameArabic}'
                                                    : _surahForPage(rightPage).nameEnglish,
                                                juzLabel:
                                                    '${l10n.juzLabel} ${NoorNumberFormatter.format(_juzForPage(rightPage), useArabicIndic: settings.isArabic)}',
                                                colors: mushafColors,
                                                dividerColor: hairlineColor,
                                                mutedColor: c.textMuted,
                                                tajweed:
                                                    settings.tajweedEnabled,
                                                highlighted: highlighted,
                                                selectedWordAyahId:
                                                    selectedWordAyahId,
                                                selectedWordCharStart:
                                                    _selectedWordCharStart,
                                                onAyahTap: _selectAyah,
                                                onWordLongPress: _selectWord,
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
                                                surahName: settings.isArabic
                                                    ? 'سورة ${_surahForPage(leftPage).nameArabic}'
                                                    : _surahForPage(leftPage).nameEnglish,
                                                juzLabel:
                                                    '${l10n.juzLabel} ${NoorNumberFormatter.format(_juzForPage(leftPage), useArabicIndic: settings.isArabic)}',
                                                colors: mushafColors,
                                                dividerColor: hairlineColor,
                                                mutedColor: c.textMuted,
                                                tajweed:
                                                    settings.tajweedEnabled,
                                                highlighted: highlighted,
                                                selectedWordAyahId:
                                                    selectedWordAyahId,
                                                selectedWordCharStart:
                                                    _selectedWordCharStart,
                                                onAyahTap: _selectAyah,
                                                onWordLongPress: _selectWord,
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
                              allowImplicitScrolling: true,
                              physics: isVertical
                                  ? const BouncingScrollPhysics()
                                  : const PageScrollPhysics(
                                      parent: BouncingScrollPhysics(),
                                    ),
                              scrollDirection: isVertical
                                  ? Axis.vertical
                                  : Axis.horizontal,
                              pageSnapping: !isVertical,
                              itemCount: Quran.pageCount,
                              onPageChanged: (index) {
                                final page = index + 1;
                                _clearSelection();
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
                                          horizontal: 0,
                                          vertical: 2,
                                        ),
                                        child: _MushafPageCanvas(
                                          key: ValueKey(
                                            'mushaf_page_canvas_$page',
                                          ),
                                          page: page,
                                          surahName: settings.isArabic
                                              ? 'سورة ${_surahForPage(page).nameArabic}'
                                              : _surahForPage(page).nameEnglish,
                                          juzLabel:
                                              '${l10n.juzLabel} ${NoorNumberFormatter.format(_juzForPage(page), useArabicIndic: settings.isArabic)}',
                                          colors: mushafColors,
                                          dividerColor: hairlineColor,
                                          mutedColor: c.textMuted,
                                          tajweed: settings.tajweedEnabled,
                                          highlighted: highlighted,
                                          selectedWordAyahId: selectedWordAyahId,
                                          selectedWordCharStart:
                                              _selectedWordCharStart,
                                          onAyahTap: _selectAyah,
                                          onWordLongPress: _selectWord,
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
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: IgnorePointer(
                      ignoring: _selectedAyah == null,
                      child: AnimatedSlide(
                        offset: _selectedAyah == null
                            ? const Offset(0, 0.25)
                            : Offset.zero,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        child: AnimatedOpacity(
                          opacity: _selectedAyah == null ? 0.0 : 1.0,
                          duration: const Duration(milliseconds: 150),
                          child: _selectedAyah == null
                              ? const SizedBox.shrink()
                              : Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 640,
                                    ),
                                    child: _AyahSelectionBar(
                                      ayah: _selectedAyah!,
                                      word: _selectedWord,
                                      onDismiss: _clearSelection,
                                      parentContext: context,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
                    ),
                  ),
                  LayoutId(
                    id: _MushafLayoutSlot.playerBar,
                    child: const ReaderAyahPlayerBar(),
                  ),
                  LayoutId(
                    id: _MushafLayoutSlot.topBar,
                    child: _buildTopBar(
                      context: context,
                      l10n: l10n,
                      c: c,
                      settings: settings,
                      activeSurah: activeSurah,
                      activeJuz: activeJuz,
                      isTablet: isTablet,
                      useTwoPage: useTwoPage,
                    ),
                  ),
                  LayoutId(
                    id: _MushafLayoutSlot.bottomBar,
                    child: _buildBottomBar(
                      l10n: l10n,
                      c: c,
                      settings: settings,
                      useTwoPage: useTwoPage,
                      isVertical: isVertical,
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

enum _MushafLayoutSlot { topBar, bottomBar, playerBar, content }

/// Positions the Mushaf top bar, bottom bar, optional player bar, and content
/// area without resizing the Quran text when the bars slide smoothly off-screen.
class _MushafChromeLayoutDelegate extends MultiChildLayoutDelegate {
  _MushafChromeLayoutDelegate();

  @override
  void performLayout(Size size) {
    final barConstraints = BoxConstraints(
      minWidth: size.width,
      maxWidth: size.width,
    );

    if (hasChild(_MushafLayoutSlot.topBar)) {
      layoutChild(_MushafLayoutSlot.topBar, barConstraints);
      positionChild(_MushafLayoutSlot.topBar, Offset.zero);
    }

    Size playerSize = Size.zero;
    if (hasChild(_MushafLayoutSlot.playerBar)) {
      playerSize = layoutChild(_MushafLayoutSlot.playerBar, barConstraints);
      positionChild(
        _MushafLayoutSlot.playerBar,
        Offset(0, size.height - playerSize.height),
      );
    }

    Size bottomSize = Size.zero;
    if (hasChild(_MushafLayoutSlot.bottomBar)) {
      bottomSize = layoutChild(_MushafLayoutSlot.bottomBar, barConstraints);
      positionChild(
        _MushafLayoutSlot.bottomBar,
        Offset(0, size.height - playerSize.height - bottomSize.height),
      );
    }

    if (hasChild(_MushafLayoutSlot.content)) {
      final contentHeight = math.max(0.0, size.height - playerSize.height);
      layoutChild(
        _MushafLayoutSlot.content,
        BoxConstraints.tight(Size(size.width, contentHeight)),
      );
      positionChild(_MushafLayoutSlot.content, Offset.zero);
    }
  }

  @override
  bool shouldRelayout(covariant _MushafChromeLayoutDelegate oldDelegate) =>
      false;
}

/// Modal bottom sheet allowing smooth debounced live resizing of Quran
/// verses (`0.75x–2.50x`) shared across Mushaf and Surah list readers.
Future<void> showQuranFontSizeSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.noor.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _QuranFontSizeSheetBody(),
  );
}

class _QuranFontSizeSheetBody extends ConsumerStatefulWidget {
  const _QuranFontSizeSheetBody();

  @override
  ConsumerState<_QuranFontSizeSheetBody> createState() =>
      _QuranFontSizeSheetBodyState();
}

class _QuranFontSizeSheetBodyState
    extends ConsumerState<_QuranFontSizeSheetBody> {
  late double _draftScale;
  Timer? _commitTimer;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _draftScale = ref.read(settingsProvider).quranFontScale;
  }

  @override
  void dispose() {
    _commitTimer?.cancel();
    if (_dirty) {
      ref.read(settingsProvider.notifier).setQuranFontScale(_draftScale);
    }
    super.dispose();
  }

  void _scheduleCommit(double value) {
    final clamped = value.clamp(
      NoorSettings.minQuranFontScale,
      NoorSettings.maxQuranFontScale,
    );
    setState(() {
      _draftScale = clamped;
      _dirty = true;
    });
    _commitTimer?.cancel();
    _commitTimer = Timer(const Duration(milliseconds: 120), () {
      if (!mounted) return;
      _dirty = false;
      ref.read(settingsProvider.notifier).setQuranFontScale(_draftScale);
    });
  }

  void _commitNow(double value) {
    final clamped = value.clamp(
      NoorSettings.minQuranFontScale,
      NoorSettings.maxQuranFontScale,
    );
    _commitTimer?.cancel();
    _dirty = false;
    setState(() => _draftScale = clamped);
    ref.read(settingsProvider.notifier).setQuranFontScale(clamped);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final scale = _draftScale;
    final isStandard = (scale - 1.0).abs() < 0.01;
    final pct = (scale * 100).round();

    return SafeArea(
      child: SingleChildScrollView(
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
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
                    fontSize: (22 * scale).clamp(16.0, 52.0),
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
                      ? () => _commitNow(scale - 0.05)
                      : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                Expanded(
                  child: Slider(
                    key: MushafReaderScreen.fontSizeSliderKey,
                    value: scale,
                    min: NoorSettings.minQuranFontScale,
                    max: NoorSettings.maxQuranFontScale,
                    divisions: 35,
                    onChanged: _scheduleCommit,
                    onChangeEnd: _commitNow,
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: '+',
                  onPressed: scale < NoorSettings.maxQuranFontScale - 0.001
                      ? () => _commitNow(scale + 0.05)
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
                  onPressed: () => _commitNow(1.0),
                  icon: Icon(
                    Icons.restart_alt_rounded,
                    size: 18,
                    color: c.accent,
                  ),
                  label: Text(
                    l10n.standardMushafSize,
                    style: TextStyle(color: c.accent),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Non-blocking inline Ayah (`com.ayah`)-style selection bar docked cleanly
/// below the reading page so the highlighted single Ayah & word stay visible.
class _AyahSelectionBar extends ConsumerWidget {
  const _AyahSelectionBar({
    required this.ayah,
    required this.word,
    required this.onDismiss,
    required this.parentContext,
  });

  final Ayah ayah;
  final String? word;
  final VoidCallback onDismiss;
  final BuildContext parentContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.noor;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final surahMeta = ref.watch(surahMetaProvider(ayah.surah));
    final audio = ref.watch(
      audioControllerProvider.select(
        (a) => (
          mode: a.mode,
          surah: a.surahNumber,
          ayah: a.ayahNumber,
          isPlaying: a.isPlaying,
        ),
      ),
    );
    final isBookmarked = ref
        .watch(quranUserStateProvider)
        .bookmarks
        .any((b) => b.ayahId == ayah.id);
    final isThisPlaying = audio.mode == AudioPlaybackMode.ayah &&
        audio.surah == ayah.surah &&
        audio.ayah == ayah.number &&
        audio.isPlaying;
    final titleText = settings.isArabic
        ? 'سورة ${surahMeta?.nameAr ?? ''} : آية ${toArabicNumerals(ayah.number)}'
        : 'Surah ${surahMeta?.nameEn ?? ''} : Ayah ${ayah.number}';

    return Material(
      key: const ValueKey('ayah_selection_bar'),
      color: c.surface,
      elevation: 10,
      shadowColor: Colors.black.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: c.accent.withValues(alpha: 0.45),
            width: 1.2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (word != null)
              _InlineWordMeaningStrip(
                ayah: ayah,
                word: word!,
                titleText: titleText,
                onDismiss: onDismiss,
                onExpand: () => showWordAndAyahSheet(
                  context: parentContext,
                  ref: ref,
                  ayah: ayah,
                  word: word!,
                ),
              )
            else
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 15, color: c.accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      titleText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: c.accent,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('ayah_bar_close_btn'),
                    tooltip: l10n.close,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: onDismiss,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _AyahBarAction(
                  buttonKey: const ValueKey('ayah_bar_play_btn'),
                  icon: isThisPlaying
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_filled_rounded,
                  label: settings.isArabic
                      ? (isThisPlaying ? 'إيقاف' : 'استماع')
                      : (isThisPlaying ? 'Pause' : 'Play'),
                  color: c.accent,
                  onTap: () {
                    final ctrl = ref.read(audioControllerProvider.notifier);
                    if (isThisPlaying) {
                      ctrl.togglePlayPause();
                    } else {
                      ctrl.playAyah(
                        surahNumber: ayah.surah,
                        ayahNumber: ayah.number,
                        ayahId: ayah.id,
                        page: ayah.page,
                      );
                    }
                  },
                ),
                _AyahBarAction(
                  buttonKey: const ValueKey('ayah_bar_tafsir_btn'),
                  icon: Icons.menu_book_outlined,
                  label: settings.isArabic ? 'التفسير' : 'Tafsir',
                  color: c.textPrimary,
                  onTap: () => showAyahTafsirModal(
                    context: parentContext,
                    ref: ref,
                    ayah: ayah,
                    initialSelectedWord: word,
                  ),
                ),
                _AyahBarAction(
                  buttonKey: const ValueKey('ayah_bar_bookmark_btn'),
                  icon: isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  label: settings.isArabic ? 'حفظ' : 'Save',
                  color: isBookmarked ? c.accent : c.textPrimary,
                  onTap: () {
                    ref
                        .read(quranUserStateProvider.notifier)
                        .saveBookmarkWithTag(ayah: ayah, tag: BookmarkTag.gold);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        duration: const Duration(seconds: 2),
                        content: Text(l10n.bookmarked),
                      ),
                    );
                  },
                ),
                _AyahBarAction(
                  buttonKey: const ValueKey('ayah_bar_copy_btn'),
                  icon: Icons.copy_rounded,
                  label: l10n.copy,
                  color: c.textPrimary,
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(
                        text:
                            '${ayah.text} (${surahMeta?.nameAr ?? ''} : ${ayah.number})',
                      ),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        duration: const Duration(seconds: 2),
                        content: Text(l10n.copied),
                      ),
                    );
                  },
                ),
                _AyahBarAction(
                  buttonKey: const ValueKey('ayah_bar_more_btn'),
                  icon: Icons.more_horiz_rounded,
                  label: settings.isArabic ? 'المزيد' : 'More',
                  color: c.textPrimary,
                  onTap: () => showAyahActionSheet(
                    context: parentContext,
                    ref: ref,
                    ayah: ayah,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineWordMeaningStrip extends ConsumerWidget {
  const _InlineWordMeaningStrip({
    required this.ayah,
    required this.word,
    required this.titleText,
    required this.onDismiss,
    required this.onExpand,
  });

  final Ayah ayah;
  final String word;
  final String titleText;
  final VoidCallback onDismiss;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.noor;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final lookupAsync = ref.watch(
      wordLookupProvider((surah: ayah.surah, ayah: ayah.number, word: word)),
    );

    return Container(
      key: const ValueKey('word_and_ayah_sheet'),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.accent.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onExpand,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: c.highlightChip,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        word,
                        style: TextStyle(
                          fontFamily: mushafFontFamily,
                          package: 'mushaf_text',
                          fontSize: 16.5,
                          color: c.onHighlightChip,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.wordMeaningTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: c.accent,
                          ),
                        ),
                        Text(
                          titleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: c.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('ayah_bar_close_btn'),
                    tooltip: l10n.close,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: onDismiss,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              lookupAsync.when(
                loading: () => LinearProgressIndicator(
                  minHeight: 2,
                  color: c.accent,
                  backgroundColor: c.surfaceVariant,
                ),
                error: (e, _) => Text(
                  e.toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: c.error, fontSize: 11.5),
                ),
                data: (res) {
                  final text = res.exactMatches.isNotEmpty
                      ? res.exactMatches.first.meaning
                      : (res.relatedMatches.isNotEmpty
                          ? res.relatedMatches.first.meaning
                          : l10n.wordCommonFallback);
                  return Directionality(
                    textDirection: settings.isArabic
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    child: Text(
                      text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: settings.isArabic
                            ? settings.arabicFont.fontFamily
                            : null,
                        fontSize: 12.5,
                        height: 1.4,
                        color: c.textPrimary,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AyahBarAction extends StatelessWidget {
  const _AyahBarAction({
    this.buttonKey,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final Key? buttonKey;
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Whisper-light Ayah (`com.ayah`)–style page header showing Surah & Juz.
class _MushafPageHeader extends StatelessWidget {
  const _MushafPageHeader({
    required this.surahName,
    required this.juzLabel,
    required this.mutedColor,
    required this.dividerColor,
    required this.onTap,
  });

  final String surahName;
  final String juzLabel;
  final Color mutedColor;
  final Color dividerColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 2),
        child: Row(
          children: [
            Expanded(
              child: Text(
                surahName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: mutedColor,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              juzLabel,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: mutedColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clean frameless Mushaf page canvas inspired by Ayah (`com.ayah`) — whisper
/// light Surah/Juz header, verses floating directly on the page background,
/// crisp page-number footer, direct word long-press meaning & single-Ayah taps.
class _MushafPageCanvas extends StatelessWidget {
  const _MushafPageCanvas({
    super.key,
    required this.page,
    required this.surahName,
    required this.juzLabel,
    required this.colors,
    required this.dividerColor,
    required this.mutedColor,
    required this.tajweed,
    required this.highlighted,
    this.selectedWordAyahId,
    this.selectedWordCharStart,
    required this.onAyahTap,
    required this.onWordLongPress,
    required this.onToggleChrome,
  });

  final int page;
  final String surahName;
  final String juzLabel;
  final MushafColors colors;
  final Color dividerColor;
  final Color mutedColor;
  final bool tajweed;
  final Set<int> highlighted;
  final int? selectedWordAyahId;
  final int? selectedWordCharStart;
  final ValueChanged<Ayah> onAyahTap;
  final void Function(Ayah ayah, String word, int charStart) onWordLongPress;
  final VoidCallback onToggleChrome;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Column(
          children: [
            _MushafPageHeader(
              surahName: surahName,
              juzLabel: juzLabel,
              mutedColor: mutedColor,
              dividerColor: dividerColor,
              onTap: onToggleChrome,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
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
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onToggleChrome,
              child: Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 2),
                child: Align(
                  alignment:
                      page.isEven ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: mutedColor.withValues(alpha: 0.45),
                        width: 0.9,
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: mutedColor.withValues(alpha: 0.35),
                          width: 0.7,
                        ),
                      ),
                      child: Text(
                        toArabicNumerals(page),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: mutedColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Frame around a single flex-reflowed Mushaf page (`quranFontScale != 1.0`)
/// with Ayah-style header, native justified Uthmani blocks, and page footer.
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
    final surah = Quran.surah(slice.surahNumber);
    final surahName = isArabic ? 'سورة ${surah.nameArabic}' : surah.nameEnglish;
    final juzLabel =
        '${l10n.juzLabel} ${NoorNumberFormatter.format(slice.juzNumber, useArabicIndic: isArabic)}';
    final pageNumText = isArabic
        ? '${toArabicNumerals(slice.pageNumber)} / ${toArabicNumerals(flexRes.pageCount)} • مصحف ص ${toArabicNumerals(slice.madinahPage)}'
        : '${slice.pageNumber} / ${flexRes.pageCount} • ${l10n.flexPagesBadge} (p.${slice.madinahPage})';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Column(
          children: [
            _MushafPageHeader(
              surahName: surahName,
              juzLabel: juzLabel,
              mutedColor: mutedColor,
              dividerColor: dividerColor,
              onTap: onToggleChrome,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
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
              child: Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 2),
                child: Text(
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
                  final preview = tAsync.value == null
                      ? l10n.viewTafsirSub
                      : (settings.isArabic
                          ? tAsync.value!.ar
                          : tAsync.value!.en);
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
                  SharePlus.instance.share(
                    ShareParams(
                      text:
                          '${ayah.text}\n— ${surahMeta?.nameAr ?? ''} : ${ayah.number}',
                    ),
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
