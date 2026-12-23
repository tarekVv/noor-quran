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
const double _kWordSpaceFactor = 0.62;
const double _kCenteredLineSpacing = 1.9;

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
              // Actions strictly scoped to this single Ayah.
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant InteractiveMushafPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page) {
      _load();
    }
  }

  Future<void> _load() async {
    final ayahs = await Quran.page(widget.page);
    final layout = await _MushafLineIndex.forPage(widget.page);
    if (!mounted) return;
    setState(() {
      _ayahs = ayahs;
      _layout = layout;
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

  bool _digitsReversed(TextStyle style) {
    const probe = '٢٥٣';
    final forward = _measure(
      TextSpan(text: probe, style: style),
      dir: TextDirection.ltr,
    ).width;
    final backward = _measure(
      TextSpan(text: probe.split('').reversed.join(), style: style),
      dir: TextDirection.ltr,
    ).width;
    return backward < forward;
  }

  _DrawnPage _buildDrawing(List<Ayah> ayahs, _MushafPageLines? reference, Size size) {
    if (ayahs.isEmpty || size.isEmpty) {
      return const _DrawnPage([], [], []);
    }
    final byId = {for (final a in ayahs) a.id: a};
    final refStyle = _style(_kRefFontSize, widget.colors.ink);
    final reversed = _digitsReversed(refStyle);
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
          () => _measure(
            TextSpan(text: t.text, style: refStyle),
            dir: t.isEndMark ? TextDirection.ltr : TextDirection.rtl,
          ).width,
        );

    final spaceRef =
        _measure(TextSpan(text: ' ', style: refStyle)).width * _kWordSpaceFactor;
    final lineBoxRef = _measure(TextSpan(text: 'ا', style: refStyle)).height;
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
    final fromHeight = (size.height / totalLines) * _kRefFontSize / lineBoxRef;
    final fontSize = math.max(
      _kMinFontSize,
      math.min(math.min(fromWidth, fromHeight), 34.0),
    );

    final centreAll = widget.page <= 2;
    final style = _style(fontSize, widget.colors.ink);
    final markerStyle = _style(fontSize, widget.colors.accent);
    final lineBox = _measure(TextSpan(text: 'ا', style: style)).height;
    final pitch = centreAll
        ? math.min(size.height / totalLines, lineBox * _kCenteredLineSpacing)
        : size.height / totalLines;
    final offsetY = centreAll ? (size.height - pitch * totalLines) / 2 : 0.0;
    final spaceWidth =
        _measure(TextSpan(text: ' ', style: style)).width * _kWordSpaceFactor;

    final drawnLines = <_DrawnLine>[];
    final banners = <_DrawnText>[];
    final basmalas = <_DrawnText>[];

    for (var lineNo = 1; lineNo <= totalLines; lineNo++) {
      final bandTop = offsetY + pitch * (lineNo - 1);
      final words = lines[lineNo];
      if (words == null) {
        final role = reference?.reservedRoles[lineNo];
        if (role is _BannerRole) {
          final name = Quran.surah(role.surah).nameArabic;
          final tp = _measure(
            TextSpan(
              text: 'سُورَةُ $name',
              style: _style(fontSize * 0.84, widget.colors.accent),
            ),
          );
          banners.add(
            _DrawnText(
              painter: tp,
              left: (size.width - tp.width) / 2,
              top: bandTop + (pitch - tp.height) / 2,
            ),
          );
        } else if (role is _BasmalaRole) {
          final tp = _measure(
            TextSpan(
              text: _kBasmalaText,
              style: _style(fontSize * 1.04, widget.colors.ink),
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

      var natural = spaceWidth * math.max(0, words.length - 1);
      for (final p in painters) {
        natural += p.width;
      }
      final slack = size.width - natural;
      final gaps = math.max(1, words.length - 1);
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
              scaleX: 1.0,
            ),
          );
        }
        x -= spaceWidth + extra;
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
        final drawing = _buildDrawing(
          ayahs,
          _layout,
          Size(constraints.maxWidth, constraints.maxHeight),
        );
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
          child: CustomPaint(
            size: Size(constraints.maxWidth, constraints.maxHeight),
            painter: _InteractivePagePainter(
              drawing: drawing,
              colors: widget.colors,
              highlightedAyahIds: widget.highlightedAyahIds,
              selectedWordAyahId: widget.selectedWordAyahId,
              selectedWordCharStart: widget.selectedWordCharStart,
            ),
          ),
        );
      },
    );
  }
}

/// Interactive single-word & single-ayah Flex-Reflowed page used when
/// `quranFontScale != 1.0`. Overflowing lines automatically flow onto the
/// next page instead of scrolling vertically inside one page.
class InteractiveFlexPage extends StatelessWidget {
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

  TextStyle _style(double size, Color color) => TextStyle(
        fontFamily: mushafFontFamily,
        package: 'mushaf_text',
        fontSize: size,
        color: color,
      );

  TextPainter _measure(InlineSpan span, {TextDirection dir = TextDirection.rtl}) =>
      TextPainter(text: span, textDirection: dir)..layout(maxWidth: double.infinity);

  bool _digitsReversed(TextStyle style) {
    const probe = '٢٥٣';
    final forward = _measure(
      TextSpan(text: probe, style: style),
      dir: TextDirection.ltr,
    ).width;
    final backward = _measure(
      TextSpan(text: probe.split('').reversed.join(), style: style),
      dir: TextDirection.ltr,
    ).width;
    return backward < forward;
  }

  _DrawnPage _buildDrawing(Size size) {
    if (slice.lines.isEmpty || size.isEmpty) {
      return const _DrawnPage([], [], []);
    }
    final style = _style(fontSize, colors.ink);
    final markerStyle = _style(fontSize, colors.accent);
    final reversed = _digitsReversed(style);
    final lineBox = _measure(TextSpan(text: 'ا', style: style)).height;
    final spaceWidth =
        _measure(TextSpan(text: ' ', style: style)).width * _kWordSpaceFactor;

    final tajweedMap = <int, List<TajweedSpan>>{};
    if (tajweed) {
      for (final line in slice.lines) {
        for (final tok in line.tokens) {
          tajweedMap.putIfAbsent(
            tok.ayah.id,
            () => TajweedAnnotator.annotate(tok.ayah.text),
          );
        }
      }
    }

    final drawnLines = <_DrawnLine>[];
    final banners = <_DrawnText>[];
    final basmalas = <_DrawnText>[];

    final actualPitch = math.min(linePitch, size.height / slice.lines.length);
    for (var i = 0; i < slice.lines.length; i++) {
      final line = slice.lines[i];
      final bandTop = i * actualPitch;

      if (line.kind == FlexLineKind.surahBanner && line.surahNumber != null) {
        final name = Quran.surah(line.surahNumber!).nameArabic;
        final tp = _measure(
          TextSpan(
            text: 'سُورَةُ $name',
            style: _style(fontSize * 0.86, colors.accent),
          ),
        );
        banners.add(
          _DrawnText(
            painter: tp,
            left: (size.width - tp.width) / 2,
            top: bandTop + (actualPitch - tp.height) / 2,
          ),
        );
        continue;
      }

      if (line.kind == FlexLineKind.basmalah) {
        final tp = _measure(
          TextSpan(
            text: _kBasmalaText,
            style: _style(fontSize * 1.0, colors.ink),
          ),
        );
        basmalas.add(
          _DrawnText(
            painter: tp,
            left: (size.width - tp.width) / 2,
            top: bandTop + (actualPitch - tp.height) / 2,
          ),
        );
        continue;
      }

      final tokens = line.tokens;
      if (tokens.isEmpty) continue;

      final painters = <TextPainter>[];
      for (final t in tokens) {
        final drawText = t.isEndMark
            ? (reversed ? t.text.split('').reversed.join() : t.text)
            : t.text;
        final span = _buildTokenSpan(
          text: drawText,
          charStart: t.charStart,
          isEndMark: t.isEndMark,
          ayahSpans: tajweedMap[t.ayah.id],
          style: t.isEndMark ? markerStyle : style,
        );
        painters.add(
          _measure(
            span,
            dir: t.isEndMark ? TextDirection.ltr : TextDirection.rtl,
          ),
        );
      }

      var natural = spaceWidth * math.max(0, tokens.length - 1);
      for (final p in painters) {
        natural += p.width;
      }
      // If real Arabic shaping ever makes a single line slightly wider than the
      // viewport, gently shrink horizontally on that line only so overflow is impossible.
      final fitScale = natural > size.width && natural > 0
          ? size.width / natural
          : 1.0;
      final scaledSpace = spaceWidth * fitScale;
      final scaledNatural = natural * fitScale;
      final slack = math.max(0.0, size.width - scaledNatural);
      final gaps = math.max(1, tokens.length - 1);
      final extra =
          (!line.centered && tokens.length > 1 && slack > 0 && slack < size.width * 0.32)
              ? slack / gaps
              : 0.0;

      var x = (line.centered && slack > 0)
          ? size.width - slack / 2
          : size.width;

      final placed = <_PlacedWord>[];
      for (var j = 0; j < tokens.length; j++) {
        final t = tokens[j];
        final w = painters[j].width * fitScale;
        x -= w;
        placed.add(
          _PlacedWord(
            ayah: t.ayah,
            text: t.text,
            charStart: t.charStart,
            isEndMark: t.isEndMark,
            painter: painters[j],
            left: x,
            width: w,
            scaleX: fitScale,
          ),
        );
        x -= scaledSpace + extra;
      }

      drawnLines.add(
        _DrawnLine(
          bandTop: bandTop,
          bandBottom: bandTop + actualPitch,
          textTop: bandTop + (actualPitch - lineBox) / 2,
          words: placed,
        ),
      );
    }

    return _DrawnPage(drawnLines, banners, basmalas);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      key: ValueKey('interactive_flex_page_${slice.pageNumber}'),
      builder: (context, constraints) {
        final drawing = _buildDrawing(
          Size(constraints.maxWidth, constraints.maxHeight),
        );
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final hit = drawing.hitTest(details.localPosition);
            if (hit != null && hit.isEndMark) {
              onAyahTap(hit.ayah);
            } else {
              onToggleChrome();
            }
          },
          onLongPressStart: (details) {
            final hit = drawing.hitTest(details.localPosition);
            if (hit == null) return;
            if (hit.isEndMark) {
              onAyahTap(hit.ayah);
            } else {
              onWordLongPress(hit.ayah, hit.text, hit.charStart);
            }
          },
          onSecondaryTapUp: (details) {
            final hit = drawing.hitTest(details.localPosition);
            if (hit == null) return;
            if (hit.isEndMark) {
              onAyahTap(hit.ayah);
            } else {
              onWordLongPress(hit.ayah, hit.text, hit.charStart);
            }
          },
          child: CustomPaint(
            size: Size(constraints.maxWidth, constraints.maxHeight),
            painter: _InteractivePagePainter(
              drawing: drawing,
              colors: colors,
              highlightedAyahIds: highlightedAyahIds,
              selectedWordAyahId: selectedWordAyahId,
              selectedWordCharStart: selectedWordCharStart,
            ),
          ),
        );
      },
    );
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
    required this.scaleX,
  });

  final Ayah ayah;
  final String text;
  final int charStart;
  final bool isEndMark;
  final TextPainter painter;
  final double left;
  final double width;
  final double scaleX;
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
  });

  final TextPainter painter;
  final double left;
  final double top;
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
                Rect.fromLTRB(from! - 2, line.bandTop + 2, to! + 2, line.bandBottom - 2),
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
      final fillPaint = Paint()..color = colors.accent.withValues(alpha: 0.24);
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

    // 3. Draw Surah banners and Basmalahs (frameless).
    for (final b in drawing.banners) {
      b.painter.paint(canvas, Offset(b.left, b.top));
    }
    for (final m in drawing.basmalas) {
      m.painter.paint(canvas, Offset(m.left, m.top));
    }

    // 4. Draw words and Ayah rosettes.
    for (final line in drawing.lines) {
      for (final w in line.words) {
        if ((w.scaleX - 1.0).abs() > 0.005) {
          canvas.save();
          canvas.translate(w.left, line.textTop);
          canvas.scale(w.scaleX, 1.0);
          w.painter.paint(canvas, Offset.zero);
          canvas.restore();
        } else {
          w.painter.paint(canvas, Offset(w.left, line.textTop));
        }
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
      if (text[at] == ' ') {
        at++;
        continue;
      }
      var end = at;
      while (end < text.length && text[end] != ' ') {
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
