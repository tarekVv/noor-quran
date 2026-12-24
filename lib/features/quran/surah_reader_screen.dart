import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mushaf_text/mushaf_text.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/widgets/surah_calligraphy_name.dart';
import '../../l10n/app_localizations.dart';
import '../audio/audio_controller.dart';
import '../audio/audio_models.dart';
import '../audio/quran_audio_screen.dart';
import '../audio/reader_ayah_player_bar.dart';
import '../settings/settings_controller.dart';
import 'interactive_mushaf_page.dart';
import 'mushaf_reader_screen.dart';
import 'quran_controller.dart';
import 'surah_ayah_picker_sheet.dart';
import 'tafsir_sheet.dart';
import 'word_tafsir_repository.dart';

/// Scrollable Surah/Ayah reader supporting adjustable font scaling (`0.75x–1.70x`)
/// and direct long-press word meaning lookup while keeping Quran verses strictly RTL.
///
/// Uses one cached native RTL [TextPainter] per Ayah instead of hundreds of
/// nested `InkWell`/`Container`/`Text` widgets so long Surahs scroll at 60/120 FPS.
class SurahReaderScreen extends ConsumerStatefulWidget {
  const SurahReaderScreen({super.key, required this.surahNumber});

  final int surahNumber;

  @override
  ConsumerState<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends ConsumerState<SurahReaderScreen> {
  int? _selectedWordAyahId;
  int? _selectedWordIndex;

  Future<void> _openWordSheet(Ayah ayah, String word, int idx) async {
    setState(() {
      _selectedWordAyahId = ayah.id;
      _selectedWordIndex = idx;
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
        _selectedWordIndex = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final surahNumber = widget.surahNumber;
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final meta = ref.watch(surahMetaProvider(surahNumber));
    final ayahsAsync = ref.watch(surahAyahsProvider(surahNumber));
    final userState = ref.watch(quranUserStateProvider);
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

    return Scaffold(
      bottomNavigationBar: const SafeArea(
        top: false,
        child: ReaderAyahPlayerBar(),
      ),
      appBar: AppBar(
        title: Text(
          settings.isArabic
              ? 'سورة ${meta?.nameAr ?? ''}'
              : (meta?.nameEn ?? ''),
        ),
        actions: [
          IconButton(
            key: const ValueKey('surah_reader_pick_ayah_btn'),
            tooltip: l10n.pickAyahToPlay,
            constraints: const BoxConstraints(minWidth: 42, minHeight: 48),
            onPressed: () => showSurahAyahPickerSheet(
              context: context,
              ref: ref,
              surahNumber: surahNumber,
            ),
            icon: Icon(Icons.playlist_play_rounded, color: c.accent),
          ),
          IconButton(
            tooltip: l10n.listenToSurah,
            constraints: const BoxConstraints(minWidth: 42, minHeight: 48),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => QuranAudioScreen(
                  initialTab: 0,
                  initialSurahNumber: surahNumber,
                ),
              ),
            ),
            icon: Icon(Icons.headphones_rounded, color: c.accent),
          ),
          IconButton(
            tooltip: l10n.fontSizeTooltip,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
            onPressed: () => showQuranFontSizeSheet(context, ref),
            icon: Icon(Icons.format_size_rounded, color: c.accent),
          ),
          if (meta != null)
            IconButton(
              tooltip: l10n.viewMushaf,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        MushafReaderScreen(initialPage: meta.startPage),
                  ),
                );
              },
              icon: Icon(Icons.auto_stories_rounded, color: c.accent),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: c.divider),
        ),
      ),
      body: ayahsAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: c.accent),
        ),
        error: (err, _) => Center(child: Text(err.toString())),
        data: (ayahs) {
          final showBasmalah = surahNumber != 1 && surahNumber != 9;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: ListView.builder(
                  cacheExtent: 600,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  itemCount: ayahs.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 18),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: c.accent.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Column(
                          children: [
                            SurahCalligraphyName(
                              surahNumber: surahNumber,
                              semanticNameAr: meta?.nameAr ?? '',
                              fontSize: 44,
                              color: c.accent,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${meta?.isMeccan == true ? l10n.revelationMeccan : l10n.revelationMedinan} • ${l10n.ayahsCount(meta?.ayahCount ?? ayahs.length)}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: c.textSecondary,
                              ),
                            ),
                            if (showBasmalah) ...[
                              const SizedBox(height: 16),
                              Text(
                                'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: mushafFontFamily,
                                  package: 'mushaf_text',
                                  fontSize: 24 * settings.quranFontScale,
                                  height: 1.9,
                                  color: c.textPrimary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }

                    final ayah = ayahs[index - 1];
                    final isAudioCurrent = audio.mode == AudioPlaybackMode.ayah &&
                        audio.surah == ayah.surah &&
                        audio.ayah == ayah.number;
                    final isAudioPlaying = isAudioCurrent && audio.isPlaying;
                    final isHighlighted =
                        userState.highlightedAyahIds.contains(ayah.id) ||
                            isAudioCurrent;
                    final isBookmarked = userState.isBookmarked(ayah.id);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: RepaintBoundary(
                        child: Material(
                          color: isHighlighted ? c.highlightChip : c.card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: isAudioCurrent
                                  ? c.accent
                                  : (isBookmarked
                                      ? c.accent.withValues(alpha: 0.65)
                                      : c.divider),
                              width: isAudioCurrent ? 1.6 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c.surfaceVariant,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        toArabicNumerals(ayah.number),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: c.accent,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${l10n.pageLabel} ${ayah.page}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: c.textMuted,
                                      ),
                                    ),
                                    const Spacer(),
                                    if (isBookmarked)
                                      Icon(
                                        Icons.bookmark_rounded,
                                        size: 18,
                                        color: c.accent,
                                      ),
                                    IconButton(
                                      key: ValueKey(
                                        'surah_tafsir_ayah_${ayah.number}',
                                      ),
                                      tooltip: l10n.tafsirMuyassar,
                                      constraints: const BoxConstraints(
                                        minWidth: 36,
                                        minHeight: 36,
                                      ),
                                      padding: EdgeInsets.zero,
                                      onPressed: () => showAyahTafsirModal(
                                        context: context,
                                        ref: ref,
                                        ayah: ayah,
                                      ),
                                      icon: Icon(
                                        Icons.menu_book_outlined,
                                        size: 20,
                                        color: isAudioCurrent
                                            ? c.onHighlightChip
                                            : c.textSecondary,
                                      ),
                                    ),
                                    IconButton(
                                      key: ValueKey(
                                        'surah_play_ayah_${ayah.number}',
                                      ),
                                      tooltip: l10n.listenToAyah,
                                      constraints: const BoxConstraints(
                                        minWidth: 36,
                                        minHeight: 36,
                                      ),
                                      padding: EdgeInsets.zero,
                                      onPressed: () {
                                        final ctrl = ref.read(
                                          audioControllerProvider.notifier,
                                        );
                                        if (isAudioCurrent) {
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
                                      icon: Icon(
                                        isAudioPlaying
                                            ? Icons.pause_circle_filled_rounded
                                            : Icons.play_circle_outline_rounded,
                                        size: 24,
                                        color: isAudioCurrent
                                            ? c.onHighlightChip
                                            : c.accent,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                _SelectableAyahParagraph(
                                  ayah: ayah,
                                  fontSize: 24 * settings.quranFontScale,
                                  inkColor: isHighlighted
                                      ? c.onHighlightChip
                                      : c.textPrimary,
                                  accentColor: c.accent,
                                  selectedWordIndex:
                                      _selectedWordAyahId == ayah.id
                                          ? _selectedWordIndex
                                          : null,
                                  onTap: () => showAyahActionSheet(
                                    context: context,
                                    ref: ref,
                                    ayah: ayah,
                                  ),
                                  onWordLongPress: (word, idx) =>
                                      _openWordSheet(ayah, word, idx),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AyahWordSpan {
  const _AyahWordSpan({
    required this.start,
    required this.end,
    required this.word,
    required this.index,
  });

  final int start;
  final int end;
  final String word;
  final int index;
}

class _SelectableAyahParagraph extends StatefulWidget {
  const _SelectableAyahParagraph({
    required this.ayah,
    required this.fontSize,
    required this.inkColor,
    required this.accentColor,
    required this.selectedWordIndex,
    required this.onTap,
    required this.onWordLongPress,
  });

  final Ayah ayah;
  final double fontSize;
  final Color inkColor;
  final Color accentColor;
  final int? selectedWordIndex;
  final VoidCallback onTap;
  final void Function(String word, int index) onWordLongPress;

  @override
  State<_SelectableAyahParagraph> createState() =>
      _SelectableAyahParagraphState();
}

class _SelectableAyahParagraphState extends State<_SelectableAyahParagraph> {
  TextPainter? _painter;
  List<_AyahWordSpan> _spans = const [];
  String? _cacheKey;

  @override
  void dispose() {
    _painter?.dispose();
    _painter = null;
    super.dispose();
  }

  TextPainter _getOrLayout(double maxWidth) {
    final key =
        '${widget.ayah.id}:${maxWidth.round()}:${widget.fontSize.toStringAsFixed(1)}:${widget.inkColor.toARGB32()}:${widget.accentColor.toARGB32()}';
    final existing = _painter;
    if (existing != null && _cacheKey == key) return existing;

    final tokens = WordTafsirRepository.tokenizeAyahWords(widget.ayah.text);
    final baseStyle = TextStyle(
      fontFamily: mushafFontFamily,
      package: 'mushaf_text',
      fontSize: widget.fontSize,
      height: 1.9,
      color: widget.inkColor,
    );
    final markerStyle = TextStyle(
      fontFamily: mushafFontFamily,
      package: 'mushaf_text',
      fontSize: widget.fontSize * 0.88,
      height: 1.9,
      color: widget.accentColor,
    );

    final children = <InlineSpan>[];
    final spans = <_AyahWordSpan>[];
    var cursor = 0;

    for (var i = 0; i < tokens.length; i++) {
      if (i > 0) {
        children.add(TextSpan(text: ' ', style: baseStyle));
        cursor += 1;
      }
      final w = tokens[i];
      final start = cursor;
      final end = start + w.length;
      children.add(TextSpan(text: w, style: baseStyle));
      spans.add(_AyahWordSpan(start: start, end: end, word: w, index: i));
      cursor = end;
    }

    final marker = ' ﴿${toArabicNumerals(widget.ayah.number)}﴾';
    children.add(TextSpan(text: marker, style: markerStyle));

    final tp = TextPainter(
      text: TextSpan(style: baseStyle, children: children),
      textDirection: TextDirection.rtl,
      textAlign: tokens.length >= 10 ? TextAlign.justify : TextAlign.right,
    )..layout(minWidth: maxWidth, maxWidth: maxWidth);

    _painter?.dispose();
    _painter = tp;
    _spans = spans;
    _cacheKey = key;
    return tp;
  }

  _AyahWordSpan? _hitTestWord(TextPainter painter, Offset localPos) {
    if (_spans.isEmpty) return null;
    final offset = painter.getPositionForOffset(localPos).offset;
    var lo = 0;
    var hi = _spans.length - 1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      final s = _spans[mid];
      if (offset < s.start) {
        hi = mid - 1;
      } else if (offset > s.end) {
        lo = mid + 1;
      } else {
        return s;
      }
    }
    if (offset > _spans.last.end) return null; // tapped end rosette
    final candA = lo.clamp(0, _spans.length - 1);
    final candB = hi.clamp(0, _spans.length - 1);
    return (offset - _spans[candA].start).abs() <=
            (offset - _spans[candB].end).abs()
        ? _spans[candA]
        : _spans[candB];
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = math.max(100.0, constraints.maxWidth);
        final painter = _getOrLayout(maxW);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onLongPressStart: (details) {
            final hit = _hitTestWord(painter, details.localPosition);
            if (hit != null) {
              widget.onWordLongPress(hit.word, hit.index);
            }
          },
          onSecondaryTapUp: (details) {
            final hit = _hitTestWord(painter, details.localPosition);
            if (hit != null) {
              widget.onWordLongPress(hit.word, hit.index);
            }
          },
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size(maxW, painter.height),
              painter: _AyahParagraphPainter(
                painter: painter,
                spans: _spans,
                selectedWordIndex: widget.selectedWordIndex,
                accentColor: widget.accentColor,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AyahParagraphPainter extends CustomPainter {
  const _AyahParagraphPainter({
    required this.painter,
    required this.spans,
    required this.selectedWordIndex,
    required this.accentColor,
  });

  final TextPainter painter;
  final List<_AyahWordSpan> spans;
  final int? selectedWordIndex;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final selIdx = selectedWordIndex;
    if (selIdx != null && selIdx >= 0 && selIdx < spans.length) {
      final s = spans[selIdx];
      final boxes = painter.getBoxesForSelection(
        TextSelection(baseOffset: s.start, extentOffset: s.end),
      );
      final fillPaint = Paint()..color = accentColor.withValues(alpha: 0.25);
      final borderPaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      for (final box in boxes) {
        final rr = RRect.fromRectAndRadius(
          box.toRect().inflate(3),
          const Radius.circular(8),
        );
        canvas
          ..drawRRect(rr, fillPaint)
          ..drawRRect(rr, borderPaint);
      }
    }
    painter.paint(canvas, Offset.zero);
  }

  @override
  bool shouldRepaint(covariant _AyahParagraphPainter old) {
    return old.painter != painter ||
        old.selectedWordIndex != selectedWordIndex ||
        old.accentColor != accentColor;
  }
}
