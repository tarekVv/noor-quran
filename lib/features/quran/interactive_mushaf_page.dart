import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mushaf_text/mushaf_text.dart';

import '../../core/theme/noor_theme.dart';
import '../../l10n/app_localizations.dart';
import '../audio/audio_controller.dart';
import '../audio/audio_models.dart';
import '../settings/settings_controller.dart';
import 'flex_mushaf_paginator.dart';
import 'mushaf_reader_screen.dart';
import 'quran_controller.dart';
import 'tafsir_sheet.dart';
import 'word_tafsir_repository.dart';

const String _kBasmalaText = 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';
const double _kRefFontSize = 100.0;
const double _kMinFontSize = 9.0;
const double _kWordSpaceFactor = 0.28;

/// Cached once per app run so we never spin up extra TextPainters per frame.
bool? _cachedDigitsReversed;

bool _resolveDigitsReversed(TextStyle baseStyle) {
  final cached = _cachedDigitsReversed;
  if (cached != null) return cached;
  const probe = '٢٥٣';
  final pF = TextPainter(
    text: TextSpan(text: probe, style: baseStyle),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: double.infinity);
  final pB = TextPainter(
    text: TextSpan(text: probe.split('').reversed.join(), style: baseStyle),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: double.infinity);
  final reversed = pB.width < pF.width;
  pF.dispose();
  pB.dispose();
  _cachedDigitsReversed = reversed;
  return reversed;
}

/// Opens a focused bottom sheet for a single long-pressed word right on the
/// reading page, showing its offline meaning from *الميسر في غريب القرآن* plus
/// actions strictly for that single [ayah].
Future<void> showWordAndAyahSheet({
  required BuildContext context,
  required WidgetRef ref,
  required Ayah ayah,
  required String word,
}) {
  final c = context.noor;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _WordAndAyahSheetBody(
      ayah: ayah,
      word: word,
      parentContext: context,
    ),
  );
}

class _WordAndAyahSheetBody extends ConsumerWidget {
  const _WordAndAyahSheetBody({
    required this.ayah,
    required this.word,
    required this.parentContext,
  });

  final Ayah ayah;
  final String word;
  final BuildContext parentContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.noor;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final surahMeta = ref.watch(surahMetaProvider(ayah.surah));
    final lookupAsync = ref.watch(
      wordLookupProvider((surah: ayah.surah, ayah: ayah.number, word: word)),
    );
    final maxH = MediaQuery.sizeOf(context).height * 0.72;

    return SafeArea(
      key: const ValueKey('word_and_ayah_sheet'),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: c.highlightChip,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.accent.withValues(alpha: 0.7)),
                    ),
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        word,
                        style: TextStyle(
                          fontFamily: mushafFontFamily,
                          package: 'mushaf_text',
                          fontSize: 22,
                          color: c.onHighlightChip,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          settings.isArabic
                              ? 'سورة ${surahMeta?.nameAr ?? ''} : آية ${toArabicNumerals(ayah.number)}'
                              : 'Surah ${surahMeta?.nameEn ?? ''} : Ayah ${ayah.number}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: c.accent,
                          ),
                        ),
                        Text(
                          '${l10n.pageLabel} ${ayah.page}',
                          style: TextStyle(fontSize: 11.5, color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: c.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.accent.withValues(alpha: 0.45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.translate_rounded, size: 16, color: c.accent),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.wordMeaningTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: c.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    lookupAsync.when(
                      loading: () => LinearProgressIndicator(
                        color: c.accent,
                        backgroundColor: c.surfaceVariant,
                      ),
                      error: (e, _) => Text(
                        e.toString(),
                        style: TextStyle(color: c.error, fontSize: 12.5),
                      ),
                      data: (result) {
                        if (result.exactMatches.isNotEmpty) {
                          return Directionality(
                            textDirection: TextDirection.rtl,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0;
                                    i < result.exactMatches.length;
                                    i++) ...[
                                  if (i > 0)
                                    Divider(
                                      color: c.divider,
                                      height: 12,
                                    ),
                                  RichText(
                                    textAlign: TextAlign.right,
                                    text: TextSpan(
                                      style: TextStyle(
                                        fontFamily:
                                            settings.arabicFont.fontFamily,
                                        fontSize: 15.5,
                                        height: 1.65,
                                        color: c.textPrimary,
                                      ),
                                      children: [
                                        TextSpan(
                                          text:
                                              '﴿${result.exactMatches[i].phrase}﴾: ',
                                          style: TextStyle(
                                            fontFamily: mushafFontFamily,
                                            package: 'mushaf_text',
                                            fontSize: 17.5,
                                            color: c.accent,
                                          ),
                                        ),
                                        TextSpan(
                                          text: result.exactMatches[i].meaning,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }
                        if (result.relatedMatches.isNotEmpty) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                l10n.wordMeaningRelatedTitle,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: c.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Directionality(
                                textDirection: TextDirection.rtl,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (var i = 0;
                                        i < result.relatedMatches.length;
                                        i++) ...[
                                      if (i > 0) const SizedBox(height: 6),
                                      RichText(
                                        textAlign: TextAlign.right,
                                        text: TextSpan(
                                          style: TextStyle(
                                            fontFamily:
                                                settings.arabicFont.fontFamily,
                                            fontSize: 14.5,
                                            height: 1.6,
                                            color: c.textPrimary,
                                          ),
                                          children: [
                                            TextSpan(
                                              text:
                                                  '﴿${result.relatedMatches[i].phrase}﴾: ',
                                              style: TextStyle(
                                                fontFamily: mushafFontFamily,
                                                package: 'mushaf_text',
                                                fontSize: 16,
                                                color: c.accent,
                                              ),
                                            ),
                                            TextSpan(
                                              text: result
                                                  .relatedMatches[i].meaning,
                                            ),
                                            TextSpan(
                                              text:
                                                  ' (${result.relatedMatches[i].surah}:${result.relatedMatches[i].ayah})',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: c.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          );
                        }
                        return Directionality(
                          textDirection: settings.isArabic
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          child: Text(
                            l10n.wordCommonFallback,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.55,
                              color: c.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Consumer(
                builder: (ctx, cRef, _) {
                  final audio = cRef.watch(audioControllerProvider);
                  final isThisPlaying = audio.mode == AudioPlaybackMode.ayah &&
                      audio.surahNumber == ayah.surah &&
                      audio.ayahNumber == ayah.number &&
                      audio.isPlaying;
                  return FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: c.highlightChip,
                      foregroundColor: c.onHighlightChip,
                      minimumSize: const Size(double.infinity, 46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      final ctrl = cRef.read(audioControllerProvider.notifier);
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
                      Navigator.of(context).pop();
                    },
                    icon: Icon(
                      isThisPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(l10n.listenToAyah),
                  );
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        showAyahTafsirModal(
                          context: parentContext,
                          ref: ref,
                          ayah: ayah,
                          initialSelectedWord: word,
                        );
                      },
                      icon: const Icon(Icons.menu_book_outlined, size: 18),
                      label: Text(
                        l10n.fullTafsir,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        showAyahActionSheet(
                          context: parentContext,
                          ref: ref,
                          ayah: ayah,
                        );
                      },
                      icon: const Icon(Icons.more_horiz_rounded, size: 18),
                      label: Text(
                        l10n.ayahOptions,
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
    );
  }
}

/// Interactive single-word & single-ayah Madinah Mushaf page (`100%` scale).
///
/// Memoizes its laid-out [_DrawnPage] and disposes every [TextPainter] on
/// invalidation/unmount so selection, audio highlights, and chrome toggles
/// cost 0ms of relayout and leak zero Skia Paragraph memory.
class InteractiveMushafPage extends StatefulWidget {
  const InteractiveMushafPage({
    super.key,
    required this.page,
    required this.colors,
    required this.tajweed,
    required this.highlightedAyahIds,
    this.selectedWordAyahId,
    this.selectedWordCharStart,
    required this.onToggleChrome,
    required this.onAyahTap,
    required this.onWordLongPress,
  });

  final int page;
  final MushafColors colors;
  final bool tajweed;
  final Set<int> highlightedAyahIds;
  final int? selectedWordAyahId;
  final int? selectedWordCharStart;
  final VoidCallback onToggleChrome;
  final ValueChanged<Ayah> onAyahTap;
  final void Function(Ayah ayah, String word, int charStart) onWordLongPress;

  @override
  State<InteractiveMushafPage> createState() => _InteractiveMushafPageState();
}

class _InteractiveMushafPageState extends State<InteractiveMushafPage> {
  List<Ayah>? _ayahs;
  _MushafPageLines? _layout;
  _DrawnPage? _cachedDrawing;
  String? _cachedKey;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant InteractiveMushafPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page) {
      _clearDrawing();
      _load();
    }
  }

  @override
  void dispose() {
    _clearDrawing();
    super.dispose();
  }

  void _clearDrawing() {
    _cachedDrawing?.dispose();
    _cachedDrawing = null;
    _cachedKey = null;
  }

  Future<void> _load() async {
    final pageNo = widget.page;
    final ayahs = await Quran.page(pageNo);
    final layout = await _MushafLineIndex.forPage(pageNo);
    if (!mounted || widget.page != pageNo) return;
    setState(() {
      _ayahs = ayahs;
      _layout = layout;
      _clearDrawing();
    });
  }

  TextStyle _style(double size, Color color) => TextStyle(
        fontFamily: mushafFontFamily,
        package: 'mushaf_text',
        fontSize: size,
        color: color,
      );

  TextPainter _measure(InlineSpan span, {TextDirection dir = TextDirection.rtl}) =>
      TextPainter(text: span, textDirection: dir)..layout(maxWidth: double.infinity);

  _DrawnPage _getOrBuildDrawing(
    List<Ayah> ayahs,
    _MushafPageLines? reference,
    Size size,
  ) {
    final key =
        '${widget.page}:${size.width.round()}x${size.height.round()}:${widget.tajweed}:${widget.colors.ink.toARGB32()}:${widget.colors.accent.toARGB32()}';
    final existing = _cachedDrawing;
    if (existing != null && _cachedKey == key) return existing;

    final next = _buildDrawing(ayahs, reference, size);
    _cachedDrawing?.dispose();
    _cachedDrawing = next;
    _cachedKey = key;
    return next;
  }

  _DrawnPage _buildDrawing(
    List<Ayah> ayahs,
    _MushafPageLines? reference,
    Size size,
  ) {
    if (ayahs.isEmpty || size.isEmpty) {
      return const _DrawnPage([], [], []);
    }
    final byId = {for (final a in ayahs) a.id: a};
    final refStyle = _style(_kRefFontSize, widget.colors.ink);
    final reversed = _resolveDigitsReversed(refStyle);
    String marker(int n) {
      final d = toArabicNumerals(n);
      return reversed ? d.split('').reversed.join() : d;
    }

    final tokens = _buildPageTokens(ayahs, marker);
    final tajweedMap = <int, List<TajweedSpan>>{};
    if (widget.tajweed) {
      for (final a in ayahs) {
        tajweedMap[a.id] = TajweedAnnotator.annotate(a.text);
      }
    }

    final widthCache = <String, double>{};
    double refWidth(_MushafToken t) => widthCache.putIfAbsent(
          t.text,
          () {
            final p = _measure(
              TextSpan(text: t.text, style: refStyle),
              dir: t.isEndMark ? TextDirection.ltr : TextDirection.rtl,
            );
            final w = p.width;
            p.dispose();
            return w;
          },
        );

    final spRef = _measure(TextSpan(text: ' ', style: refStyle));
    final spaceRef = spRef.width * _kWordSpaceFactor;
    spRef.dispose();
    final lbRef = _measure(TextSpan(text: 'ا', style: refStyle));
    final lineBoxRef = lbRef.height;
    lbRef.dispose();

    final totalLines = reference?.lineCount ?? 15;
    final lines = reference?.sliceTokens(tokens) ??
        _fallbackLines(tokens, totalLines);

    var widest = 0.0;
    for (final line in lines.values) {
      var w = spaceRef * math.max(0, line.length - 1);
      for (final t in line) {
        w += refWidth(t);
      }
      widest = math.max(widest, w);
    }
    if (widest <= 0) return const _DrawnPage([], [], []);

    final fromWidth = size.width * _kRefFontSize / widest;
    final fromHeight =
        (size.height / totalLines) * _kRefFontSize / (lineBoxRef * 0.74);
    final fontSize = math.max(
      _kMinFontSize,
      math.min(math.min(fromWidth, fromHeight), 46.0),
    );

    final centreAll = widget.page <= 2;
    final style = _style(fontSize, widget.colors.ink);
    final markerStyle = _style(fontSize, widget.colors.accent);
    final lb = _measure(TextSpan(text: 'ا', style: style));
    final lineBox = lb.height;
    lb.dispose();
    final double pitch;
    final double bannerGap;
    final double offsetY;
    if (centreAll) {
      pitch = math.min(size.height / (totalLines + 1.4), fontSize * 1.92);
      bannerGap = pitch * 0.55;
      offsetY = (size.height - (pitch * totalLines + bannerGap)) / 2;
    } else {
      pitch = size.height / totalLines;
      bannerGap = 0.0;
      offsetY = 0.0;
    }
    final sp = _measure(TextSpan(text: ' ', style: style));
    final spaceWidth = sp.width * _kWordSpaceFactor;
    sp.dispose();

    final drawnLines = <_DrawnLine>[];
    final banners = <_DrawnText>[];
    final basmalas = <_DrawnText>[];

    for (var lineNo = 1; lineNo <= totalLines; lineNo++) {
      final bandTop =
          offsetY + pitch * (lineNo - 1) + (lineNo > 1 ? bannerGap : 0.0);
      final words = lines[lineNo];
      if (words == null) {
        final role = reference?.reservedRoles[lineNo];
        if (role is _BannerRole) {
          final name = Quran.surah(role.surah).nameArabic;
          final tp = _measure(
            TextSpan(
              text: 'سُورَةُ $name',
              style: _style(fontSize * 0.86, widget.colors.ink),
            ),
          );
          final bannerHeight = math.min(pitch * 0.96, fontSize * 1.62);
          final bannerTop = bandTop + (pitch - bannerHeight) / 2;
          banners.add(
            _DrawnText(
              painter: tp,
              left: (size.width - tp.width) / 2,
              top: bannerTop + (bannerHeight - tp.height) / 2,
              bannerRect: Rect.fromLTWH(0, bannerTop, size.width, bannerHeight),
            ),
          );
        } else if (role is _BasmalaRole) {
          final tp = _measure(
            TextSpan(
              text: _kBasmalaText,
              style: _style(fontSize * 0.96, widget.colors.ink),
            ),
          );
          basmalas.add(
            _DrawnText(
              painter: tp,
              left: (size.width - tp.width) / 2,
              top: bandTop + (pitch - tp.height) / 2,
            ),
          );
        }
        continue;
      }

      final isCentered = centreAll ||
          (reference != null && reference.centredLines.contains(lineNo));
      final painters = <TextPainter>[];
      for (final t in words) {
        final span = _buildTokenSpan(
          text: t.text,
          charStart: t.charStart,
          isEndMark: t.isEndMark,
          ayahSpans: tajweedMap[t.ayahId],
          style: t.isEndMark ? markerStyle : style,
        );
        painters.add(
          _measure(
            span,
            dir: t.isEndMark ? TextDirection.ltr : TextDirection.rtl,
          ),
        );
      }

      var wordsWidth = 0.0;
      for (final p in painters) {
        wordsWidth += p.width;
      }
      final gaps = math.max(1, words.length - 1);
      final double wordGap;
      if (isCentered && words.length > 1) {
        final maxFitGap = math.max(0.0, (size.width - wordsWidth) / gaps);
        wordGap = math.min(spaceWidth * 1.45, maxFitGap);
      } else {
        wordGap = spaceWidth;
      }
      final natural = wordsWidth + wordGap * math.max(0, words.length - 1);
      final slack = size.width - natural;
      final extra =
          (!isCentered && words.length > 1 && slack > 0) ? slack / gaps : 0.0;
      var x = (isCentered && slack > 0) ? size.width - slack / 2 : size.width;

      final placed = <_PlacedWord>[];
      for (var i = 0; i < words.length; i++) {
        final t = words[i];
        final w = painters[i].width;
        x -= w;
        final ayah = byId[t.ayahId];
        if (ayah != null) {
          placed.add(
            _PlacedWord(
              ayah: ayah,
              text: t.text,
              charStart: t.charStart,
              isEndMark: t.isEndMark,
              painter: painters[i],
              left: x,
              width: w,
            ),
          );
        } else {
          painters[i].dispose();
        }
        x -= wordGap + extra;
      }

      drawnLines.add(
        _DrawnLine(
          bandTop: bandTop,
          bandBottom: bandTop + pitch,
          textTop: bandTop + (pitch - lineBox) / 2,
          words: placed,
        ),
      );
    }

    return _DrawnPage(drawnLines, banners, basmalas);
  }

  Map<int, List<_MushafToken>> _fallbackLines(
    List<_MushafToken> tokens,
    int lineCount,
  ) {
    final out = <int, List<_MushafToken>>{};
    final perLine = (tokens.length / lineCount).ceil();
    for (var i = 0; i < lineCount; i++) {
      final from = i * perLine;
      if (from >= tokens.length) break;
      out[i + 1] = tokens.sublist(from, math.min(from + perLine, tokens.length));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final ayahs = _ayahs;
    if (ayahs == null) {
      return SizedBox.expand(
        child: GestureDetector(
          key: ValueKey('interactive_mushaf_page_${widget.page}'),
          behavior: HitTestBehavior.opaque,
          onTap: widget.onToggleChrome,
          child: ColoredBox(color: widget.colors.paper),
        ),
      );
    }
    return LayoutBuilder(
      key: ValueKey('interactive_mushaf_page_${widget.page}'),
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final drawing = _getOrBuildDrawing(ayahs, _layout, size);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final hit = drawing.hitTest(details.localPosition);
            if (hit != null && hit.isEndMark) {
              widget.onAyahTap(hit.ayah);
            } else {
              widget.onToggleChrome();
            }
          },
          onLongPressStart: (details) {
            final hit = drawing.hitTest(details.localPosition);
            if (hit == null) return;
            if (hit.isEndMark) {
              widget.onAyahTap(hit.ayah);
            } else {
              widget.onWordLongPress(hit.ayah, hit.text, hit.charStart);
            }
          },
          onSecondaryTapUp: (details) {
            final hit = drawing.hitTest(details.localPosition);
            if (hit == null) return;
            if (hit.isEndMark) {
              widget.onAyahTap(hit.ayah);
            } else {
              widget.onWordLongPress(hit.ayah, hit.text, hit.charStart);
            }
          },
          child: RepaintBoundary(
            child: CustomPaint(
              size: size,
              painter: _InteractivePagePainter(
                drawing: drawing,
                colors: widget.colors,
                highlightedAyahIds: widget.highlightedAyahIds,
                selectedWordAyahId: widget.selectedWordAyahId,
                selectedWordCharStart: widget.selectedWordCharStart,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Interactive single-word & single-ayah Flex-Reflowed page used when
/// `quranFontScale != 1.0`.
///
/// Uses **ONE native full-justified RTL [TextPainter] per contiguous verse
/// block** (`TextAlign.justify`, `scaleX = 1.0` always) for crisp natural
/// Uthmani typography, zero horizontal word squishing, ~100× fewer Paragraphs,
/// and instant `getPositionForOffset` / `getBoxesForSelection` hit-testing.
class InteractiveFlexPage extends StatefulWidget {
  const InteractiveFlexPage({
    super.key,
    required this.slice,
    required this.fontSize,
    required this.linePitch,
    required this.colors,
    required this.tajweed,
    required this.highlightedAyahIds,
    this.selectedWordAyahId,
    this.selectedWordCharStart,
    required this.onToggleChrome,
    required this.onAyahTap,
    required this.onWordLongPress,
  });

  final FlexPageSlice slice;
  final double fontSize;
  final double linePitch;
  final MushafColors colors;
  final bool tajweed;
  final Set<int> highlightedAyahIds;
  final int? selectedWordAyahId;
  final int? selectedWordCharStart;
  final VoidCallback onToggleChrome;
  final ValueChanged<Ayah> onAyahTap;
  final void Function(Ayah ayah, String word, int charStart) onWordLongPress;

  @override
  State<InteractiveFlexPage> createState() => _InteractiveFlexPageState();
}

class _InteractiveFlexPageState extends State<InteractiveFlexPage> {
  _DrawnFlexPage? _cachedDrawing;
  String? _cachedKey;

  @override
  void dispose() {
    _clearDrawing();
    super.dispose();
  }

  void _clearDrawing() {
    _cachedDrawing?.dispose();
    _cachedDrawing = null;
    _cachedKey = null;
  }

  TextStyle _style(double size, Color color, {double? height}) => TextStyle(
        fontFamily: mushafFontFamily,
        package: 'mushaf_text',
        fontSize: size,
        color: color,
        height: height,
      );

  _DrawnFlexPage _getOrBuildDrawing(Size size) {
    final key =
        '${widget.slice.pageNumber}:${widget.slice.lines.length}:${size.width.round()}x${size.height.round()}:${widget.fontSize.toStringAsFixed(1)}:${widget.tajweed}:${widget.colors.ink.toARGB32()}:${widget.colors.accent.toARGB32()}';
    final existing = _cachedDrawing;
    if (existing != null && _cachedKey == key) return existing;

    final next = _buildDrawing(size, widget.fontSize);
    _cachedDrawing?.dispose();
    _cachedDrawing = next;
    _cachedKey = key;
    return next;
  }

  _DrawnFlexPage _buildDrawing(Size size, double requestedFontSize) {
    final lines = widget.slice.lines;
    if (lines.isEmpty || size.isEmpty) {
      return const _DrawnFlexPage([], [], []);
    }

    // Group contiguous verse lines into native justified TextPainter blocks.
    final segments = <_FlexSegment>[];
    var i = 0;
    while (i < lines.length) {
      final line = lines[i];
      if (line.kind == FlexLineKind.surahBanner && line.surahNumber != null) {
        segments.add(_FlexBannerSegment(line.surahNumber!));
        i++;
      } else if (line.kind == FlexLineKind.basmalah) {
        segments.add(const _FlexBasmalahSegment());
        i++;
      } else {
        final tokens = <FlexToken>[];
        var anyCentered = true;
        while (i < lines.length && lines[i].kind == FlexLineKind.verse) {
          tokens.addAll(lines[i].tokens);
          if (!lines[i].centered) anyCentered = false;
          i++;
        }
        if (tokens.isNotEmpty) {
          segments.add(
            _FlexVerseSegment(
              tokens: tokens,
              centered: anyCentered && tokens.length <= 10,
            ),
          );
        }
      }
    }

    final tajweedMap = <int, List<TajweedSpan>>{};
    if (widget.tajweed) {
      for (final seg in segments) {
        if (seg is _FlexVerseSegment) {
          for (final tok in seg.tokens) {
            tajweedMap.putIfAbsent(
              tok.ayah.id,
              () => TajweedAnnotator.annotate(tok.ayah.text),
            );
          }
        }
      }
    }

    final reversed = _resolveDigitsReversed(
      _style(requestedFontSize, widget.colors.ink),
    );

    _DrawnFlexPage layoutWithFont(double fs) {
      final verseStyle = _style(fs, widget.colors.ink, height: 1.88);
      final markerStyle = _style(fs, widget.colors.accent, height: 1.88);
      final banners = <_DrawnText>[];
      final basmalas = <_DrawnText>[];
      final blocks = <_FlexTextBlock>[];
      var y = 0.0;

      for (final seg in segments) {
        if (seg is _FlexBannerSegment) {
          final name = Quran.surah(seg.surahNumber).nameArabic;
          final tp = TextPainter(
            text: TextSpan(
              text: 'سُورَةُ $name',
              style: _style(fs * 0.86, widget.colors.accent, height: 1.5),
            ),
            textDirection: TextDirection.rtl,
          )..layout(maxWidth: size.width);
          final topGap = blocks.isEmpty && banners.isEmpty ? 0.0 : fs * 0.25;
          y += topGap;
          banners.add(
            _DrawnText(
              painter: tp,
              left: (size.width - tp.width) / 2,
              top: y,
            ),
          );
          y += tp.height + fs * 0.14;
        } else if (seg is _FlexBasmalahSegment) {
          final tp = TextPainter(
            text: TextSpan(
              text: _kBasmalaText,
              style: _style(fs * 0.98, widget.colors.ink, height: 1.6),
            ),
            textDirection: TextDirection.rtl,
          )..layout(maxWidth: size.width);
          basmalas.add(
            _DrawnText(
              painter: tp,
              left: (size.width - tp.width) / 2,
              top: y,
            ),
          );
          y += tp.height + fs * 0.18;
        } else if (seg is _FlexVerseSegment) {
          final children = <InlineSpan>[];
          final entries = <_FlexSpanEntry>[];
          final ayahStarts = <int, int>{};
          final ayahEnds = <int, int>{};
          var cursor = 0;

          for (var tIdx = 0; tIdx < seg.tokens.length; tIdx++) {
            final t = seg.tokens[tIdx];
            if (tIdx > 0) {
              children.add(TextSpan(text: ' ', style: verseStyle));
              cursor += 1;
            }
            final drawText = t.isEndMark
                ? (reversed ? t.text.split('').reversed.join() : t.text)
                : t.text;
            final start = cursor;
            final end = start + drawText.length;

            if (t.isEndMark) {
              children.add(TextSpan(text: drawText, style: markerStyle));
            } else {
              children.add(
                _buildTokenSpan(
                  text: drawText,
                  charStart: t.charStart,
                  isEndMark: false,
                  ayahSpans: tajweedMap[t.ayah.id],
                  style: verseStyle,
                ),
              );
            }

            entries.add(
              _FlexSpanEntry(
                start: start,
                end: end,
                ayah: t.ayah,
                word: t.text,
                charStart: t.charStart,
                isEndMark: t.isEndMark,
              ),
            );
            ayahStarts.putIfAbsent(t.ayah.id, () => start);
            ayahEnds[t.ayah.id] = end;
            cursor = end;
          }

          final ayahRanges = <int, ({int start, int end})>{
            for (final id in ayahStarts.keys)
              id: (start: ayahStarts[id]!, end: ayahEnds[id]!),
          };

          final tp = TextPainter(
            text: TextSpan(style: verseStyle, children: children),
            textDirection: TextDirection.rtl,
            textAlign: seg.centered ? TextAlign.center : TextAlign.justify,
          )..layout(minWidth: size.width, maxWidth: size.width);

          blocks.add(
            _FlexTextBlock(
              painter: tp,
              offset: Offset(0, y),
              height: tp.height,
              entries: entries,
              ayahRanges: ayahRanges,
            ),
          );
          y += tp.height + fs * 0.20;
        }
      }

      return _DrawnFlexPage(blocks, banners, basmalas, totalHeight: y);
    }

    var drawn = layoutWithFont(requestedFontSize);
    // Single proportional fit pass ONLY if Uthmani shaping wrapped taller than the page.
    // Never squishes words horizontally (`scaleX` is always 1.0).
    if (drawn.totalHeight > size.height && drawn.totalHeight > 0) {
      final adjustedFs =
          (requestedFontSize * (size.height / drawn.totalHeight) * 0.985)
              .clamp(12.0, requestedFontSize);
      if ((adjustedFs - requestedFontSize).abs() > 0.25) {
        drawn.dispose();
        drawn = layoutWithFont(adjustedFs);
      }
    }
    return drawn;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      key: ValueKey('interactive_flex_page_${widget.slice.pageNumber}'),
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final drawing = _getOrBuildDrawing(size);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final hit = drawing.hitTest(details.localPosition);
            if (hit != null && hit.isEndMark) {
              widget.onAyahTap(hit.ayah);
            } else {
              widget.onToggleChrome();
            }
          },
          onLongPressStart: (details) {
            final hit = drawing.hitTest(details.localPosition);
            if (hit == null) return;
            if (hit.isEndMark) {
              widget.onAyahTap(hit.ayah);
            } else {
              widget.onWordLongPress(hit.ayah, hit.word, hit.charStart);
            }
          },
          onSecondaryTapUp: (details) {
            final hit = drawing.hitTest(details.localPosition);
            if (hit == null) return;
            if (hit.isEndMark) {
              widget.onAyahTap(hit.ayah);
            } else {
              widget.onWordLongPress(hit.ayah, hit.word, hit.charStart);
            }
          },
          child: RepaintBoundary(
            child: CustomPaint(
              size: size,
              painter: _FlexPagePainter(
                drawing: drawing,
                colors: widget.colors,
                highlightedAyahIds: widget.highlightedAyahIds,
                selectedWordAyahId: widget.selectedWordAyahId,
                selectedWordCharStart: widget.selectedWordCharStart,
              ),
            ),
          ),
        );
      },
    );
  }
}

sealed class _FlexSegment {
  const _FlexSegment();
}

class _FlexBannerSegment extends _FlexSegment {
  const _FlexBannerSegment(this.surahNumber);
  final int surahNumber;
}

class _FlexBasmalahSegment extends _FlexSegment {
  const _FlexBasmalahSegment();
}

class _FlexVerseSegment extends _FlexSegment {
  const _FlexVerseSegment({required this.tokens, required this.centered});
  final List<FlexToken> tokens;
  final bool centered;
}

class _FlexSpanEntry {
  const _FlexSpanEntry({
    required this.start,
    required this.end,
    required this.ayah,
    required this.word,
    required this.charStart,
    required this.isEndMark,
  });

  final int start;
  final int end;
  final Ayah ayah;
  final String word;
  final int charStart;
  final bool isEndMark;
}

class _FlexTextBlock {
  const _FlexTextBlock({
    required this.painter,
    required this.offset,
    required this.height,
    required this.entries,
    required this.ayahRanges,
  });

  final TextPainter painter;
  final Offset offset;
  final double height;
  final List<_FlexSpanEntry> entries;
  final Map<int, ({int start, int end})> ayahRanges;

  _FlexSpanEntry? hitTestOffset(int textOffset) {
    if (entries.isEmpty) return null;
    var lo = 0;
    var hi = entries.length - 1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      final e = entries[mid];
      if (textOffset < e.start) {
        hi = mid - 1;
      } else if (textOffset > e.end) {
        lo = mid + 1;
      } else {
        return e;
      }
    }
    // Nearest token if user tapped on a space gap between two words.
    final candA = lo.clamp(0, entries.length - 1);
    final candB = hi.clamp(0, entries.length - 1);
    final distA = (textOffset - entries[candA].start).abs();
    final distB = (textOffset - entries[candB].end).abs();
    return distA <= distB ? entries[candA] : entries[candB];
  }

  void dispose() => painter.dispose();
}

class _DrawnFlexPage {
  const _DrawnFlexPage(
    this.blocks,
    this.banners,
    this.basmalas, {
    this.totalHeight = 0,
  });

  final List<_FlexTextBlock> blocks;
  final List<_DrawnText> banners;
  final List<_DrawnText> basmalas;
  final double totalHeight;

  _FlexSpanEntry? hitTest(Offset pos) {
    for (final b in blocks) {
      if (pos.dy < b.offset.dy - 4 || pos.dy > b.offset.dy + b.height + 4) {
        continue;
      }
      final local = pos - b.offset;
      final textPos = b.painter.getPositionForOffset(local);
      return b.hitTestOffset(textPos.offset);
    }
    return null;
  }

  void dispose() {
    for (final b in blocks) {
      b.dispose();
    }
    for (final bn in banners) {
      bn.painter.dispose();
    }
    for (final m in basmalas) {
      m.painter.dispose();
    }
  }
}

class _FlexPagePainter extends CustomPainter {
  const _FlexPagePainter({
    required this.drawing,
    required this.colors,
    required this.highlightedAyahIds,
    required this.selectedWordAyahId,
    required this.selectedWordCharStart,
  });

  final _DrawnFlexPage drawing;
  final MushafColors colors;
  final Set<int> highlightedAyahIds;
  final int? selectedWordAyahId;
  final int? selectedWordCharStart;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Highlight ONLY selected/bookmarked/playing single Ayahs.
    if (highlightedAyahIds.isNotEmpty) {
      final ayahPaint = Paint()..color = colors.highlight;
      for (final block in drawing.blocks) {
        for (final id in highlightedAyahIds) {
          final range = block.ayahRanges[id];
          if (range == null) continue;
          final boxes = block.painter.getBoxesForSelection(
            TextSelection(baseOffset: range.start, extentOffset: range.end),
          );
          for (final box in boxes) {
            final rect = box.toRect().shift(block.offset);
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                rect.inflate(2),
                const Radius.circular(6),
              ),
              ayahPaint,
            );
          }
        }
      }
    }

    // 2. Highlight the SINGLE long-pressed word with a crisp golden pill.
    if (selectedWordAyahId != null && selectedWordCharStart != null) {
      final fillPaint = Paint()..color = colors.accent.withValues(alpha: 0.26);
      final borderPaint = Paint()
        ..color = colors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      for (final block in drawing.blocks) {
        for (final e in block.entries) {
          if (!e.isEndMark &&
              e.ayah.id == selectedWordAyahId &&
              e.charStart == selectedWordCharStart) {
            final boxes = block.painter.getBoxesForSelection(
              TextSelection(baseOffset: e.start, extentOffset: e.end),
            );
            for (final box in boxes) {
              final rr = RRect.fromRectAndRadius(
                box.toRect().shift(block.offset).inflate(3),
                const Radius.circular(8),
              );
              canvas
                ..drawRRect(rr, fillPaint)
                ..drawRRect(rr, borderPaint);
            }
          }
        }
      }
    }

    // 3. Draw Surah banners and Basmalahs (frameless).
    for (final bn in drawing.banners) {
      bn.painter.paint(canvas, Offset(bn.left, bn.top));
    }
    for (final m in drawing.basmalas) {
      m.painter.paint(canvas, Offset(m.left, m.top));
    }

    // 4. Draw justified native RTL verse blocks.
    for (final block in drawing.blocks) {
      block.painter.paint(canvas, block.offset);
    }
  }

  @override
  bool shouldRepaint(covariant _FlexPagePainter old) {
    return old.drawing != drawing ||
        old.colors != colors ||
        old.highlightedAyahIds != highlightedAyahIds ||
        old.selectedWordAyahId != selectedWordAyahId ||
        old.selectedWordCharStart != selectedWordCharStart;
  }
}

InlineSpan _buildTokenSpan({
  required String text,
  required int charStart,
  required bool isEndMark,
  required List<TajweedSpan>? ayahSpans,
  required TextStyle style,
}) {
  if (isEndMark || ayahSpans == null || ayahSpans.isEmpty || charStart < 0) {
    return TextSpan(text: text, style: style);
  }
  final from = charStart;
  final to = from + text.length;
  final children = <TextSpan>[];
  var at = 0;
  for (final s in ayahSpans) {
    final a = math.max(s.start, from);
    final b = math.min(s.end, to);
    if (a < b) {
      final relStart = a - from;
      final relEnd = b - from;
      if (relStart > at) {
        children.add(TextSpan(text: text.substring(at, relStart)));
      }
      children.add(
        TextSpan(
          text: text.substring(relStart, relEnd),
          style: TextStyle(color: s.rule.color),
        ),
      );
      at = relEnd;
    }
  }
  if (children.isEmpty) return TextSpan(text: text, style: style);
  if (at < text.length) {
    children.add(TextSpan(text: text.substring(at)));
  }
  return TextSpan(style: style, children: children);
}

class _PlacedWord {
  const _PlacedWord({
    required this.ayah,
    required this.text,
    required this.charStart,
    required this.isEndMark,
    required this.painter,
    required this.left,
    required this.width,
  });

  final Ayah ayah;
  final String text;
  final int charStart;
  final bool isEndMark;
  final TextPainter painter;
  final double left;
  final double width;
}

class _DrawnLine {
  const _DrawnLine({
    required this.bandTop,
    required this.bandBottom,
    required this.textTop,
    required this.words,
  });

  final double bandTop;
  final double bandBottom;
  final double textTop;
  final List<_PlacedWord> words;
}

class _DrawnText {
  const _DrawnText({
    required this.painter,
    required this.left,
    required this.top,
    this.bannerRect,
  });

  final TextPainter painter;
  final double left;
  final double top;
  final Rect? bannerRect;
}

void _drawOrnamentalBanner(
  Canvas canvas,
  Rect rect,
  MushafColors colors,
) {
  final outer = RRect.fromRectAndRadius(rect, const Radius.circular(6));
  final inner = RRect.fromRectAndRadius(
    rect.deflate(3.5),
    const Radius.circular(4),
  );
  final fillPaint = Paint()..color = colors.ink.withValues(alpha: 0.055);
  final outerBorder = Paint()
    ..color = colors.accent.withValues(alpha: 0.34)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;
  final innerBorder = Paint()
    ..color = colors.accent.withValues(alpha: 0.22)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.8;
  canvas
    ..drawRRect(outer, fillPaint)
    ..drawRRect(outer, outerBorder)
    ..drawRRect(inner, innerBorder);

  // Symmetrical subtle diamond / rosette accents flanking the Surah title.
  final cy = rect.center.dy;
  final accentFill = Paint()..color = colors.accent.withValues(alpha: 0.28);
  final accentStroke = Paint()
    ..color = colors.accent.withValues(alpha: 0.42)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.9;
  for (final cx in [rect.left + 22.0, rect.right - 22.0]) {
    if (cx <= rect.left + 10 || cx >= rect.right - 10) continue;
    final r = math.min(9.5, rect.height * 0.24);
    final diamond = Path()
      ..moveTo(cx, cy - r)
      ..lineTo(cx + r, cy)
      ..lineTo(cx, cy + r)
      ..lineTo(cx - r, cy)
      ..close();
    final innerR = r * 0.52;
    canvas
      ..drawCircle(Offset(cx, cy), r * 0.88, accentFill)
      ..drawPath(diamond, accentStroke)
      ..drawCircle(Offset(cx, cy), innerR, accentStroke);
  }
}

class _DrawnPage {
  const _DrawnPage(this.lines, this.banners, this.basmalas);

  final List<_DrawnLine> lines;
  final List<_DrawnText> banners;
  final List<_DrawnText> basmalas;

  _PlacedWord? hitTest(Offset pos) {
    for (final line in lines) {
      if (pos.dy < line.bandTop || pos.dy > line.bandBottom) continue;
      for (final w in line.words) {
        if (pos.dx >= w.left - 3 && pos.dx <= w.left + w.width + 3) {
          return w;
        }
      }
    }
    return null;
  }

  void dispose() {
    for (final line in lines) {
      for (final w in line.words) {
        w.painter.dispose();
      }
    }
    for (final b in banners) {
      b.painter.dispose();
    }
    for (final m in basmalas) {
      m.painter.dispose();
    }
  }
}

class _InteractivePagePainter extends CustomPainter {
  const _InteractivePagePainter({
    required this.drawing,
    required this.colors,
    required this.highlightedAyahIds,
    required this.selectedWordAyahId,
    required this.selectedWordCharStart,
  });

  final _DrawnPage drawing;
  final MushafColors colors;
  final Set<int> highlightedAyahIds;
  final int? selectedWordAyahId;
  final int? selectedWordCharStart;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Highlight ONLY selected/bookmarked/playing single Ayahs.
    if (highlightedAyahIds.isNotEmpty) {
      final ayahPaint = Paint()..color = colors.highlight;
      for (final line in drawing.lines) {
        double? from;
        double? to;
        void flush() {
          if (from != null && to != null) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTRB(
                  from! - 2,
                  line.bandTop + 2,
                  to! + 2,
                  line.bandBottom - 2,
                ),
                const Radius.circular(6),
              ),
              ayahPaint,
            );
          }
          from = null;
          to = null;
        }

        for (final w in line.words) {
          if (highlightedAyahIds.contains(w.ayah.id)) {
            from = math.min(from ?? w.left, w.left);
            to = math.max(to ?? w.left + w.width, w.left + w.width);
          } else {
            flush();
          }
        }
        flush();
      }
    }

    // 2. Highlight the SINGLE long-pressed word with a crisp golden pill.
    if (selectedWordAyahId != null && selectedWordCharStart != null) {
      final fillPaint = Paint()..color = colors.accent.withValues(alpha: 0.26);
      final borderPaint = Paint()
        ..color = colors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      for (final line in drawing.lines) {
        for (final w in line.words) {
          if (!w.isEndMark &&
              w.ayah.id == selectedWordAyahId &&
              w.charStart == selectedWordCharStart) {
            final rr = RRect.fromRectAndRadius(
              Rect.fromLTRB(
                w.left - 3,
                line.bandTop + 2,
                w.left + w.width + 3,
                line.bandBottom - 2,
              ),
              const Radius.circular(8),
            );
            canvas
              ..drawRRect(rr, fillPaint)
              ..drawRRect(rr, borderPaint);
          }
        }
      }
    }

    // 3. Draw ornamental Surah banners and Basmalahs.
    for (final b in drawing.banners) {
      if (b.bannerRect != null) {
        _drawOrnamentalBanner(canvas, b.bannerRect!, colors);
      }
      b.painter.paint(canvas, Offset(b.left, b.top));
    }
    for (final m in drawing.basmalas) {
      m.painter.paint(canvas, Offset(m.left, m.top));
    }

    // 4. Draw words and Ayah rosettes.
    for (final line in drawing.lines) {
      for (final w in line.words) {
        w.painter.paint(canvas, Offset(w.left, line.textTop));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _InteractivePagePainter old) {
    return old.drawing != drawing ||
        old.colors != colors ||
        old.highlightedAyahIds != highlightedAyahIds ||
        old.selectedWordAyahId != selectedWordAyahId ||
        old.selectedWordCharStart != selectedWordCharStart;
  }
}

class _MushafToken {
  const _MushafToken({
    required this.text,
    required this.ayahId,
    required this.isEndMark,
    this.charStart = -1,
  });

  final String text;
  final int ayahId;
  final bool isEndMark;
  final int charStart;
}

sealed class _ReservedRole {
  const _ReservedRole(this.surah);
  final int surah;
}

class _BannerRole extends _ReservedRole {
  const _BannerRole(super.surah);
}

class _BasmalaRole extends _ReservedRole {
  const _BasmalaRole(super.surah);
}

class _MushafPageLines {
  _MushafPageLines({
    required this.lineCount,
    required this.tokensPerLine,
    required this.reservedRoles,
    required this.centredLines,
  });

  final int lineCount;
  final List<int> tokensPerLine;
  final Map<int, _ReservedRole> reservedRoles;
  final Set<int> centredLines;

  int get totalTokens => tokensPerLine.fold(0, (a, b) => a + b);

  Map<int, List<_MushafToken>>? sliceTokens(List<_MushafToken> tokens) {
    if (tokens.length != totalTokens) return null;
    final out = <int, List<_MushafToken>>{};
    var at = 0;
    for (var i = 0; i < tokensPerLine.length; i++) {
      final n = tokensPerLine[i];
      if (n > 0) {
        out[i + 1] = tokens.sublist(at, at + n);
        at += n;
      }
    }
    return out;
  }
}

abstract final class _MushafLineIndex {
  static const String _asset = 'packages/mushaf_text/assets/mushaf/layout.txt';
  static Map<int, _MushafPageLines>? _cache;
  static Future<Map<int, _MushafPageLines>>? _loading;

  static Future<Map<int, _MushafPageLines>> _load() {
    final cached = _cache;
    if (cached != null) return Future.value(cached);
    return _loading ??= _read();
  }

  static Future<_MushafPageLines?> forPage(int page) async =>
      (await _load())[page];

  static Future<Map<int, _MushafPageLines>> _read() async {
    final raw = await rootBundle.loadString(_asset);
    final out = <int, _MushafPageLines>{};
    for (final rawLine in raw.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final parts = line.split(':');
      if (parts.length != 5) continue;
      final page = int.tryParse(parts[0]);
      final count = int.tryParse(parts[1]);
      if (page == null || count == null) continue;
      final counts =
          parts[2].split(',').map((c) => int.tryParse(c.trim()) ?? 0).toList();
      if (counts.length != count) continue;

      final roles = <int, _ReservedRole>{};
      for (final entry in parts[3].split(';')) {
        if (entry.trim().isEmpty) continue;
        final f = entry.split(',');
        if (f.length != 3) continue;
        final at = int.tryParse(f[0]);
        final surah = int.tryParse(f[2]);
        if (at == null || surah == null) continue;
        if (f[1] == 'b') {
          roles[at] = _BannerRole(surah);
        } else if (f[1] == 'm') {
          roles[at] = _BasmalaRole(surah);
        }
      }

      final centred = <int>{};
      for (var i = 0; i < parts[4].length; i++) {
        if (parts[4][i] == 'c') centred.add(i + 1);
      }

      out[page] = _MushafPageLines(
        lineCount: count,
        tokensPerLine: counts,
        reservedRoles: roles,
        centredLines: centred,
      );
    }
    _cache = out;
    _loading = null;
    return out;
  }
}

List<_MushafToken> _buildPageTokens(
  List<Ayah> ayahs,
  String Function(int ayahNumber) markerText,
) {
  final tokens = <_MushafToken>[];
  for (final ayah in ayahs) {
    final text = ayah.text;
    var at = 0;
    while (at < text.length) {
      if (text.codeUnitAt(at) == 0x20) {
        at++;
        continue;
      }
      var end = at;
      while (end < text.length && text.codeUnitAt(end) != 0x20) {
        end++;
      }
      tokens.add(
        _MushafToken(
          text: text.substring(at, end),
          ayahId: ayah.id,
          isEndMark: false,
          charStart: at,
        ),
      );
      at = end;
    }
    tokens.add(
      _MushafToken(
        text: markerText(ayah.number),
        ayahId: ayah.id,
        isEndMark: true,
      ),
    );
  }
  return tokens;
}
