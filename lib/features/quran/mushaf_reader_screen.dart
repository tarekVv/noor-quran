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
  late int _currentPage;
  bool _showChrome = true;
  int? _selectedAyahId;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(1, Quran.pageCount);
    _singlePageCtrl = PageController(initialPage: _currentPage - 1);
    _spreadPageCtrl = PageController(initialPage: (_currentPage - 1) ~/ 2);
  }

  @override
  void dispose() {
    _singlePageCtrl.dispose();
    _spreadPageCtrl.dispose();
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

  static int? _parsePageInput(String raw) {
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
    if (parsed == null || parsed < 1 || parsed > Quran.pageCount) return null;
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
      ref.read(quranUserStateProvider.notifier).setLastRead(
            surah: first.surah,
            ayah: first.number,
            page: page,
          );
    });
  }

  void _toggleTwoPageSpread(bool currentTwoPage) {
    final nextTwoPage = !currentTwoPage;
    if (nextTwoPage) {
      _spreadPageCtrl.dispose();
      _spreadPageCtrl = PageController(initialPage: (_currentPage - 1) ~/ 2);
    } else {
      _singlePageCtrl.dispose();
      _singlePageCtrl = PageController(initialPage: _currentPage - 1);
    }
    ref.read(settingsProvider.notifier).setTwoPageSpread(nextTwoPage);
  }

  void _toggleScrollDirection(MushafScrollDirection current) {
    final next = current == MushafScrollDirection.horizontal
        ? MushafScrollDirection.vertical
        : MushafScrollDirection.horizontal;
    _singlePageCtrl.dispose();
    _spreadPageCtrl.dispose();
    _singlePageCtrl = PageController(initialPage: _currentPage - 1);
    _spreadPageCtrl = PageController(initialPage: (_currentPage - 1) ~/ 2);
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
    setState(() => _selectedAyahId = target.id);
    if (!mounted) return;
    await showAyahActionSheet(context: context, ref: ref, ayah: target);
    if (mounted) setState(() => _selectedAyahId = null);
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

  Future<void> _showJumpToPageDialog() async {
    final l10n = AppLocalizations.of(context);
    final settings = ref.read(settingsProvider);
    final c = context.noor;
    final ctrl = TextEditingController(text: '$_currentPage');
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
              hintText: settings.isArabic ? '١ – ٦٠٤' : '1 – 604',
              errorText: errorText,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (val) {
              final p = _parsePageInput(val);
              if (p == null) {
                setDialogState(() {
                  errorText = settings.isArabic
                      ? 'أدخل رقم صفحة بين ١ و ٦٠٤'
                      : 'Enter a page between 1 and 604';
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
                final p = _parsePageInput(ctrl.text);
                if (p == null) {
                  setDialogState(() {
                    errorText = settings.isArabic
                        ? 'أدخل رقم صفحة بين ١ و ٦٠٤'
                        : 'Enter a page between 1 and 604';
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
      _jumpToPage(result);
    }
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
    final rightPage = ((_currentPage - 1) ~/ 2) * 2 + 1;
    final leftPage = (rightPage + 1).clamp(1, Quran.pageCount);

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
        Quran.pageCount,
        useArabicIndic: settings.isArabic,
      );
      pageText = settings.isArabic
          ? 'ص $rStr–$lStr / $totalStr'
          : 'Pages $rightPage–$leftPage / 604';
    } else {
      final pStr = NoorNumberFormatter.format(
        _currentPage,
        useArabicIndic: settings.isArabic,
      );
      final totalStr = NoorNumberFormatter.format(
        Quran.pageCount,
        useArabicIndic: settings.isArabic,
      );
      pageText = settings.isArabic
          ? 'صفحة $pStr / $totalStr'
          : 'Page $_currentPage / 604';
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
    final canPrev = _currentPage > 1;
    final canNext = _currentPage < Quran.pageCount;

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
                        canPrev ? () => _jumpToPage(_currentPage - step) : null,
                    icon: Icon(
                      isVertical
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.chevron_right_rounded,
                      color: canPrev ? c.textPrimary : c.textMuted,
                    ),
                  ),
                  Text(
                    NoorNumberFormatter.format(
                      _currentPage,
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
                      value: _currentPage
                          .clamp(1, Quran.pageCount)
                          .toDouble(),
                      min: 1,
                      max: Quran.pageCount.toDouble(),
                      onChanged: (v) => _jumpToPage(v.round()),
                    ),
                  ),
                  Text(
                    NoorNumberFormatter.format(
                      Quran.pageCount,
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
                        canNext ? () => _jumpToPage(_currentPage + step) : null,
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
    final highlighted = <int>{
      ...userState.highlightedAyahIds,
      ?_selectedAyahId,
      if (audio.mode == AudioPlaybackMode.ayah) ?audio.ayahId,
    };

    ref.listen<int?>(
      audioControllerProvider.select(
        (s) => s.mode == AudioPlaybackMode.ayah ? s.ayahPage : null,
      ),
      (prev, next) {
        if (next != null && next != _currentPage) {
          _jumpToPage(next);
        }
      },
    );

    final activeSurah = _surahForPage(_currentPage);
    final activeJuz = _juzForPage(_currentPage);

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
                  child: useTwoPage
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
                            final hairlineColor =
                                c.divider.withValues(alpha: 0.45);

                            return LayoutBuilder(
                              builder: (context, box) {
                                final maxW = math.min(
                                  box.maxWidth,
                                  (box.maxHeight * 1.44).clamp(720.0, 1200.0),
                                );
                                return GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onTap: _toggleChrome,
                                  child: Center(
                                    child: SizedBox(
                                      width: maxW,
                                      height: box.maxHeight,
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
                                                quranFontScale:
                                                    settings.quranFontScale,
                                                enableZoom: !isVertical,
                                                highlighted: highlighted,
                                                onPageLongPress: () =>
                                                    _showPageAyahsSheet(
                                                  rightPage,
                                                ),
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
                                                quranFontScale:
                                                    settings.quranFontScale,
                                                enableZoom: !isVertical,
                                                highlighted: highlighted,
                                                onPageLongPress: () =>
                                                    _showPageAyahsSheet(
                                                  leftPage,
                                                ),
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
                            final hairlineColor =
                                c.divider.withValues(alpha: 0.45);

                            return LayoutBuilder(
                              builder: (context, box) {
                                final maxW = math.min(
                                  box.maxWidth,
                                  math
                                      .max(360.0, box.maxHeight * 0.72)
                                      .clamp(360.0, 620.0),
                                );
                                return GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onTap: _toggleChrome,
                                  child: Center(
                                    child: SizedBox(
                                      width: maxW,
                                      height: box.maxHeight,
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
                                          quranFontScale:
                                              settings.quranFontScale,
                                          enableZoom: !isVertical,
                                          highlighted: highlighted,
                                          onPageLongPress: () =>
                                              _showPageAyahsSheet(page),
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
/// finished with a minimal centered page numeral and subtle hairline below.
class _MushafPageCanvas extends StatelessWidget {
  const _MushafPageCanvas({
    super.key,
    required this.page,
    required this.colors,
    required this.dividerColor,
    required this.mutedColor,
    required this.tajweed,
    required this.quranFontScale,
    required this.enableZoom,
    required this.highlighted,
    required this.onPageLongPress,
    required this.onToggleChrome,
  });

  final int page;
  final MushafColors colors;
  final Color dividerColor;
  final Color mutedColor;
  final bool tajweed;
  final double quranFontScale;
  final bool enableZoom;
  final Set<int> highlighted;
  final VoidCallback onPageLongPress;
  final VoidCallback onToggleChrome;

  @override
  Widget build(BuildContext context) {
    final isStandardScale = (quranFontScale - 1.0).abs() < 0.01;
    final Widget pageContent = isStandardScale
        ? GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onToggleChrome,
            onLongPress: onPageLongPress,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: IgnorePointer(
                child: MushafPage(
                  page: page,
                  colors: colors,
                  tajweed: tajweed,
                  highlightedAyahs: highlighted,
                ),
              ),
            ),
          )
        : _ReflowableMushafPage(
            page: page,
            colors: colors,
            tajweed: tajweed,
            fontScale: quranFontScale,
            highlighted: highlighted,
            onTap: onToggleChrome,
            onLongPress: onPageLongPress,
          );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(
          children: [
            Expanded(
              child: enableZoom && isStandardScale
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

/// Reflowable Uthmanic page renderer used when the user selects a custom
/// Quran font scale (`!= 100%`) so verses stay crystal-clear in `KFGQPC Hafs`
/// without clipping or shrinking.
class _ReflowableMushafPage extends StatefulWidget {
  const _ReflowableMushafPage({
    required this.page,
    required this.colors,
    required this.tajweed,
    required this.fontScale,
    required this.highlighted,
    required this.onTap,
    required this.onLongPress,
  });

  final int page;
  final MushafColors colors;
  final bool tajweed;
  final double fontScale;
  final Set<int> highlighted;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  State<_ReflowableMushafPage> createState() => _ReflowableMushafPageState();
}

class _ReflowableMushafPageState extends State<_ReflowableMushafPage> {
  List<Ayah>? _ayahs;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _ReflowableMushafPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page) {
      _load();
    }
  }

  Future<void> _load() async {
    final ayahs = await Quran.page(widget.page);
    if (!mounted) return;
    setState(() => _ayahs = ayahs);
  }

  List<InlineSpan> _buildAyahTextSpans(Ayah ayah, TextStyle baseStyle) {
    final isHighlighted = widget.highlighted.contains(ayah.id);
    final bgColor = isHighlighted ? widget.colors.highlight : null;
    final out = <InlineSpan>[];

    if (widget.tajweed) {
      final spans = TajweedAnnotator.annotate(ayah.text);
      var at = 0;
      for (final s in spans) {
        if (s.start > at) {
          out.add(
            TextSpan(
              text: ayah.text.substring(at, s.start),
              style: baseStyle.copyWith(backgroundColor: bgColor),
            ),
          );
        }
        out.add(
          TextSpan(
            text: ayah.text.substring(s.start, s.end),
            style: baseStyle.copyWith(
              color: s.rule.color,
              backgroundColor: bgColor,
            ),
          ),
        );
        at = s.end;
      }
      if (at < ayah.text.length) {
        out.add(
          TextSpan(
            text: ayah.text.substring(at),
            style: baseStyle.copyWith(backgroundColor: bgColor),
          ),
        );
      }
    } else {
      out.add(
        TextSpan(
          text: ayah.text,
          style: baseStyle.copyWith(backgroundColor: bgColor),
        ),
      );
    }

    out.add(
      TextSpan(
        text: ' ﴿${toArabicNumerals(ayah.number)}﴾ ',
        style: baseStyle.copyWith(
          color: widget.colors.accent,
          backgroundColor: bgColor,
        ),
      ),
    );
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final ayahs = _ayahs;
    if (ayahs == null) {
      return ColoredBox(
        key: ValueKey('reflowable_mushaf_page_${widget.page}'),
        color: widget.colors.paper,
      );
    }

    final fontSize = 24.0 * widget.fontScale;
    final baseStyle = TextStyle(
      fontFamily: mushafFontFamily,
      package: 'mushaf_text',
      fontSize: fontSize,
      height: 1.95,
      color: widget.colors.ink,
    );

    final blocks = <Widget>[];
    var run = <InlineSpan>[];

    void flushRun() {
      if (run.isEmpty) return;
      blocks.add(
        Text.rich(
          TextSpan(children: run),
          textAlign: widget.page <= 2 ? TextAlign.center : TextAlign.justify,
          textDirection: TextDirection.rtl,
        ),
      );
      run = <InlineSpan>[];
    }

    for (final ayah in ayahs) {
      if (ayah.number == 1) {
        flushRun();
        final surahName = Quran.surah(ayah.surah).nameArabic;
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 6),
            child: Text(
              'سُورَةُ $surahName',
              textAlign: TextAlign.center,
              style: baseStyle.copyWith(
                fontSize: fontSize * 0.9,
                height: 1.45,
                color: widget.colors.accent,
              ),
            ),
          ),
        );
        if (ayah.surah != 1 && ayah.surah != 9) {
          blocks.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
                textAlign: TextAlign.center,
                style: baseStyle.copyWith(
                  fontSize: fontSize * 0.95,
                  height: 1.65,
                ),
              ),
            ),
          );
        }
      }
      run.addAll(_buildAyahTextSpans(ayah, baseStyle));
    }
    flushRun();

    return GestureDetector(
      key: ValueKey('reflowable_mushaf_page_${widget.page}'),
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: blocks,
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
