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

enum _TafsirLang { ar, en, both }

/// Opens a scrollable bilingual simplified tafsir sheet (*التفسير الميسر* in
/// Arabic + *Al-Mukhtasar* in English) for any Quran ayah — 100% offline.
Future<void> showAyahTafsirModal({
  required BuildContext context,
  required WidgetRef ref,
  required Ayah ayah,
  bool showOpenInMushaf = false,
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
    ),
  );
}

class _AyahTafsirSheetBody extends ConsumerStatefulWidget {
  const _AyahTafsirSheetBody({
    required this.ayah,
    required this.showOpenInMushaf,
    required this.parentContext,
  });

  final Ayah ayah;
  final bool showOpenInMushaf;
  final BuildContext parentContext;

  @override
  ConsumerState<_AyahTafsirSheetBody> createState() =>
      _AyahTafsirSheetBodyState();
}

class _AyahTafsirSheetBodyState extends ConsumerState<_AyahTafsirSheetBody> {
  late _TafsirLang _mode;

  @override
  void initState() {
    super.initState();
    final isArabic = ref.read(settingsProvider).isArabic;
    _mode = isArabic ? _TafsirLang.ar : _TafsirLang.en;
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final surahMeta = ref.watch(surahMetaProvider(widget.ayah.surah));
    final tafsirAsync = ref.watch(
      ayahTafsirProvider((surah: widget.ayah.surah, ayah: widget.ayah.number)),
    );
    final maxH = MediaQuery.sizeOf(context).height * 0.85;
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
                      // Uthmani Ayah card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: c.accent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Directionality(
                          textDirection: TextDirection.rtl,
                          child: Text(
                            '${widget.ayah.text} ﴿${toArabicNumerals(widget.ayah.number)}﴾',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: mushafFontFamily,
                              package: 'mushaf_text',
                              fontSize: 21 * settings.fontScale,
                              height: 1.95,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                      ),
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
                                child: Text(
                                  entry.ar,
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontFamily: settings.arabicFont.fontFamily,
                                    fontSize: 16.5 * settings.fontScale,
                                    height: settings.arabicFont.readingHeight,
                                    color: c.textPrimary,
                                  ),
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
                                  icon: const Icon(Icons.copy_rounded, size: 18),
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
