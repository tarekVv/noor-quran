import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mushaf_text/mushaf_text.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/number_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../audio/audio_controller.dart';
import '../audio/audio_models.dart';
import '../settings/settings_controller.dart';
import 'mushaf_reader_screen.dart';
import 'quran_controller.dart';
import 'tafsir_repository.dart';
import 'word_tafsir_repository.dart';

enum _TafsirLang { ar, en, both }

/// Opens a scrollable bilingual simplified tafsir sheet (*التفسير الميسر* in
/// Arabic + *Al-Mukhtasar* in English) with interactive **tap-any-word**
/// meanings from *الميسر في غريب القرآن* — 100% offline.
Future<void> showAyahTafsirModal({
  required BuildContext context,
  required WidgetRef ref,
  required Ayah ayah,
  bool showOpenInMushaf = false,
  String? initialSelectedWord,
}) {
  final c = context.noor;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _AyahTafsirSheetBody(
      ayah: ayah,
      showOpenInMushaf: showOpenInMushaf,
      parentContext: context,
      initialSelectedWord: initialSelectedWord,
    ),
  );
}

class _AyahTafsirSheetBody extends ConsumerStatefulWidget {
  const _AyahTafsirSheetBody({
    required this.ayah,
    required this.showOpenInMushaf,
    required this.parentContext,
    this.initialSelectedWord,
  });

  final Ayah ayah;
  final bool showOpenInMushaf;
  final BuildContext parentContext;
  final String? initialSelectedWord;

  @override
  ConsumerState<_AyahTafsirSheetBody> createState() =>
      _AyahTafsirSheetBodyState();
}

class _AyahTafsirSheetBodyState extends ConsumerState<_AyahTafsirSheetBody> {
  late _TafsirLang _mode;
  String? _selectedWord;
  int? _selectedWordIndex;

  @override
  void initState() {
    super.initState();
    final isArabic = ref.read(settingsProvider).isArabic;
    _mode = isArabic ? _TafsirLang.ar : _TafsirLang.en;
    if (widget.initialSelectedWord != null &&
        widget.initialSelectedWord!.trim().isNotEmpty) {
      _selectedWord = widget.initialSelectedWord!.trim();
    }
  }

  String _formatCopyText({
    required TafsirEntry entry,
    required SurahMetaLite? surahMeta,
    required bool isArabic,
  }) {
    final buf = StringBuffer()
      ..writeln(widget.ayah.text)
      ..writeln(
        '(${isArabic ? surahMeta?.nameAr : surahMeta?.nameEn} : ${widget.ayah.number})',
      )
      ..writeln();
    if (_mode == _TafsirLang.ar || _mode == _TafsirLang.both) {
      buf.writeln('التفسير الميسر:');
      buf.writeln(entry.ar);
      if (_mode == _TafsirLang.both) buf.writeln();
    }
    if (_mode == _TafsirLang.en || _mode == _TafsirLang.both) {
      buf.writeln('English Tafsir (Al-Mukhtasar):');
      buf.writeln(entry.en);
    }
    return buf.toString().trim();
  }

  List<InlineSpan> _buildHighlightedTafsirSpans({
    required String text,
    required String? selectedWord,
    required TextStyle baseStyle,
    required Color highlightBg,
    required Color highlightFg,
  }) {
    if (selectedWord == null || selectedWord.trim().isEmpty) {
      return [TextSpan(text: text, style: baseStyle)];
    }
    final targetNorm = WordTafsirRepository.normalizeQuranWord(selectedWord);
    if (targetNorm.length < 2) {
      return [TextSpan(text: text, style: baseStyle)];
    }

    final spans = <InlineSpan>[];
    final wordRe = RegExp(r'\S+');
    var cursor = 0;
    for (final m in wordRe.allMatches(text)) {
      if (m.start > cursor) {
        spans.add(
          TextSpan(
            text: text.substring(cursor, m.start),
            style: baseStyle,
          ),
        );
      }
      final tok = m.group(0)!;
      final tokNorm = WordTafsirRepository.normalizeQuranWord(tok);
      final matches = tokNorm == targetNorm ||
          (targetNorm.length >= 3 &&
              tokNorm.length >= 3 &&
              (tokNorm.contains(targetNorm) || targetNorm.contains(tokNorm)));
      spans.add(
        TextSpan(
          text: tok,
          style: matches
              ? baseStyle.copyWith(
                  backgroundColor: highlightBg,
                  color: highlightFg,
                  fontWeight: FontWeight.w700,
                )
              : baseStyle,
        ),
      );
      cursor = m.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor), style: baseStyle));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final surahMeta = ref.watch(surahMetaProvider(widget.ayah.surah));
    final tafsirAsync = ref.watch(
      ayahTafsirProvider((surah: widget.ayah.surah, ayah: widget.ayah.number)),
    );
    final tokens = WordTafsirRepository.tokenizeAyahWords(widget.ayah.text);
    final maxH = MediaQuery.sizeOf(context).height * 0.88;
    final ayahNumFmt = NoorNumberFormatter.format(
      widget.ayah.number,
      useArabicIndic: settings.isArabic,
    );
    final pageNumFmt = NoorNumberFormatter.format(
      widget.ayah.page,
      useArabicIndic: settings.isArabic,
    );

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle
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
              const SizedBox(height: 10),
              // Header row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tafsirMuyassar,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                        Text(
                          settings.isArabic
                              ? 'سورة ${surahMeta?.nameAr ?? ''} : $ayahNumFmt • ${l10n.pageLabel} $pageNumFmt'
                              : 'Surah ${surahMeta?.nameEn ?? ''} : $ayahNumFmt • ${l10n.pageLabel} $pageNumFmt',
                          style: TextStyle(fontSize: 12, color: c.accent),
                        ),
                      ],
                    ),
                  ),
                  Consumer(
                    builder: (ctx, cRef, _) {
                      final audio = cRef.watch(audioControllerProvider);
                      final isThisAyah =
                          audio.mode == AudioPlaybackMode.ayah &&
                              audio.surahNumber == widget.ayah.surah &&
                              audio.ayahNumber == widget.ayah.number;
                      final isPlaying = isThisAyah && audio.isPlaying;
                      return IconButton(
                        tooltip: l10n.listenToAyah,
                        onPressed: () {
                          final ctrl =
                              cRef.read(audioControllerProvider.notifier);
                          if (isThisAyah) {
                            ctrl.togglePlayPause();
                          } else {
                            ctrl.playAyah(
                              surahNumber: widget.ayah.surah,
                              ayahNumber: widget.ayah.number,
                              ayahId: widget.ayah.id,
                              page: widget.ayah.page,
                            );
                          }
                        },
                        icon: Icon(
                          isPlaying
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_outline_rounded,
                          color: c.accent,
                        ),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: c.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // 3-segment language switcher
              SegmentedButton<_TafsirLang>(
                showSelectedIcon: false,
                segments: [
                  const ButtonSegment(
                    value: _TafsirLang.ar,
                    label: Text('العربية', maxLines: 1),
                  ),
                  const ButtonSegment(
                    value: _TafsirLang.en,
                    label: Text('English', maxLines: 1),
                  ),
                  ButtonSegment(
                    value: _TafsirLang.both,
                    label: Text(l10n.tafsirBoth, maxLines: 1),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (sel) =>
                    setState(() => _mode = sel.first),
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: c.highlightChip,
                  selectedForegroundColor: c.onHighlightChip,
                  minimumSize: const Size(0, 42),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Tappable Uthmani Ayah words card
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: c.accent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          children: [
                            Directionality(
                              textDirection: TextDirection.rtl,
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 4,
                                runSpacing: 6,
                                textDirection: TextDirection.rtl,
                                children: [
                                  for (var i = 0; i < tokens.length; i++)
                                    InkWell(
                                      key: ValueKey('tafsir_word_$i'),
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () {
                                        final same = _selectedWordIndex == i;
                                        setState(() {
                                          if (same) {
                                            _selectedWord = null;
                                            _selectedWordIndex = null;
                                          } else {
                                            _selectedWord = tokens[i];
                                            _selectedWordIndex = i;
                                          }
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: (_selectedWordIndex == i ||
                                                  (_selectedWordIndex == null &&
                                                      _selectedWord ==
                                                          tokens[i]))
                                              ? c.highlightChip
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: (_selectedWordIndex == i ||
                                                  (_selectedWordIndex == null &&
                                                      _selectedWord ==
                                                          tokens[i]))
                                              ? Border.all(color: c.accent)
                                              : Border.all(
                                                  color: Colors.transparent,
                                                ),
                                        ),
                                        child: Text(
                                          tokens[i],
                                          style: TextStyle(
                                            fontFamily: mushafFontFamily,
                                            package: 'mushaf_text',
                                            fontSize: 21 * settings.fontScale,
                                            height: 1.75,
                                            color: (_selectedWordIndex == i ||
                                                    (_selectedWordIndex ==
                                                            null &&
                                                        _selectedWord ==
                                                            tokens[i]))
                                                ? c.onHighlightChip
                                                : c.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  Text(
                                    '﴿${toArabicNumerals(widget.ayah.number)}﴾',
                                    style: TextStyle(
                                      fontFamily: mushafFontFamily,
                                      package: 'mushaf_text',
                                      fontSize: 19 * settings.fontScale,
                                      color: c.accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.touch_app_rounded,
                                  size: 14,
                                  color: c.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    l10n.tapWordForMeaning,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: c.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Inline Word Meaning Card (appears when a word is tapped)
                      if (_selectedWord != null) ...[
                        const SizedBox(height: 12),
                        _WordMeaningCard(
                          surah: widget.ayah.surah,
                          ayah: widget.ayah.number,
                          word: _selectedWord!,
                          onClear: () => setState(() {
                            _selectedWord = null;
                            _selectedWordIndex = null;
                          }),
                        ),
                      ],
                      const SizedBox(height: 14),
                      // Tafsir body
                      tafsirAsync.when(
                        loading: () => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: CircularProgressIndicator(color: c.accent),
                          ),
                        ),
                        error: (err, _) => Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            err.toString(),
                            style: TextStyle(color: c.error),
                          ),
                        ),
                        data: (entry) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_mode == _TafsirLang.ar ||
                                _mode == _TafsirLang.both) ...[
                              Text(
                                l10n.tafsirSourceAr,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.accent,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Directionality(
                                textDirection: TextDirection.rtl,
                                child: Text.rich(
                                  TextSpan(
                                    children: _buildHighlightedTafsirSpans(
                                      text: entry.ar,
                                      selectedWord: _selectedWord,
                                      baseStyle: TextStyle(
                                        fontFamily:
                                            settings.arabicFont.fontFamily,
                                        fontSize: 16.5 * settings.fontScale,
                                        height:
                                            settings.arabicFont.readingHeight,
                                        color: c.textPrimary,
                                      ),
                                      highlightBg: c.highlightChip,
                                      highlightFg: c.onHighlightChip,
                                    ),
                                  ),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ],
                            if (_mode == _TafsirLang.both) ...[
                              const SizedBox(height: 14),
                              Divider(color: c.divider),
                              const SizedBox(height: 14),
                            ],
                            if (_mode == _TafsirLang.en ||
                                _mode == _TafsirLang.both) ...[
                              Text(
                                l10n.tafsirSourceEn,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.accent,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  entry.en,
                                  textAlign: TextAlign.left,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 15 * settings.fontScale,
                                    height: 1.65,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            // Footer actions
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(
                                        text: _formatCopyText(
                                          entry: entry,
                                          surahMeta: surahMeta,
                                          isArabic: settings.isArabic,
                                        ),
                                      ),
                                    );
                                    ScaffoldMessenger.of(widget.parentContext)
                                        .showSnackBar(
                                      SnackBar(content: Text(l10n.copied)),
                                    );
                                  },
                                  icon:
                                      const Icon(Icons.copy_rounded, size: 18),
                                  label: Text(l10n.copyTafsir),
                                ),
                                if (widget.showOpenInMushaf)
                                  FilledButton.icon(
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      Navigator.of(widget.parentContext).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => MushafReaderScreen(
                                            initialPage: widget.ayah.page,
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.auto_stories_rounded,
                                      size: 18,
                                    ),
                                    label: Text(l10n.readInMushaf),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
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
}

class _WordMeaningCard extends ConsumerWidget {
  const _WordMeaningCard({
    required this.surah,
    required this.ayah,
    required this.word,
    required this.onClear,
  });

  final int surah;
  final int ayah;
  final String word;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.noor;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final lookupAsync = ref.watch(
      wordLookupProvider((surah: surah, ayah: ayah, word: word)),
    );

    return Container(
      key: const ValueKey('word_meaning_card'),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: c.highlightChip,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.accent.withValues(alpha: 0.65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.translate_rounded, size: 17, color: c.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.wordMeaningTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: c.onHighlightChip,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.close,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                onPressed: onClear,
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: c.onHighlightChip.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          lookupAsync.when(
            loading: () => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(
                color: c.accent,
                backgroundColor: c.surfaceVariant,
              ),
            ),
            error: (e, _) => Text(
              e.toString(),
              style: TextStyle(fontSize: 12, color: c.error),
            ),
            data: (result) {
              if (result.exactMatches.isNotEmpty) {
                return Directionality(
                  textDirection: TextDirection.rtl,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < result.exactMatches.length; i++) ...[
                        if (i > 0)
                          Divider(
                            color: c.accent.withValues(alpha: 0.25),
                            height: 12,
                          ),
                        RichText(
                          textAlign: TextAlign.right,
                          text: TextSpan(
                            style: TextStyle(
                              fontFamily: settings.arabicFont.fontFamily,
                              fontSize: 15,
                              height: 1.6,
                              color: c.onHighlightChip,
                            ),
                            children: [
                              TextSpan(
                                text: '﴿${result.exactMatches[i].phrase}﴾: ',
                                style: TextStyle(
                                  fontFamily: mushafFontFamily,
                                  package: 'mushaf_text',
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: c.accent,
                                ),
                              ),
                              TextSpan(text: result.exactMatches[i].meaning),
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
                        color: c.onHighlightChip.withValues(alpha: 0.78),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0;
                              i < result.relatedMatches.length;
                              i++) ...[
                            if (i > 0) const SizedBox(height: 6),
                            RichText(
                              textAlign: TextAlign.right,
                              text: TextSpan(
                                style: TextStyle(
                                  fontFamily: settings.arabicFont.fontFamily,
                                  fontSize: 14,
                                  height: 1.55,
                                  color: c.onHighlightChip,
                                ),
                                children: [
                                  TextSpan(
                                    text:
                                        '﴿${result.relatedMatches[i].phrase}﴾: ',
                                    style: TextStyle(
                                      fontFamily: mushafFontFamily,
                                      package: 'mushaf_text',
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: c.accent,
                                    ),
                                  ),
                                  TextSpan(
                                    text: result.relatedMatches[i].meaning,
                                  ),
                                  TextSpan(
                                    text:
                                        ' (${result.relatedMatches[i].surah}:${result.relatedMatches[i].ayah})',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: c.onHighlightChip
                                          .withValues(alpha: 0.72),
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
                textDirection:
                    settings.isArabic ? TextDirection.rtl : TextDirection.ltr,
                child: Text(
                  l10n.wordCommonFallback,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: c.onHighlightChip,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
