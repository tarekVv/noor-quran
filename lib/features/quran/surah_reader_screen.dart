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
    final audio = ref.watch(audioControllerProvider);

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
          return Directionality(
            textDirection: TextDirection.rtl,
            child: ListView.builder(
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
                    audio.surahNumber == ayah.surah &&
                    audio.ayahNumber == ayah.number;
                final isAudioPlaying = isAudioCurrent && audio.isPlaying;
                final isHighlighted =
                    userState.highlightedAyahIds.contains(ayah.id) ||
                        isAudioCurrent;
                final isBookmarked = userState.isBookmarked(ayah.id);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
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
                    child: InkWell(
                      onLongPress: () => showAyahActionSheet(
                        context: context,
                        ref: ref,
                        ayah: ayah,
                      ),
                      onTap: () => showAyahActionSheet(
                        context: context,
                        ref: ref,
                        ayah: ayah,
                      ),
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
                                    borderRadius: BorderRadius.circular(999),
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
                                  key: ValueKey('surah_tafsir_ayah_${ayah.number}'),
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
                                  key: ValueKey('surah_play_ayah_${ayah.number}'),
                                  tooltip: l10n.listenToAyah,
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 36,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: () {
                                    final ctrl = ref
                                        .read(audioControllerProvider.notifier);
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
                            Builder(
                              builder: (ctx) {
                                final tokens = WordTafsirRepository
                                    .tokenizeAyahWords(ayah.text);
                                return Wrap(
                                  alignment: WrapAlignment.start,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  textDirection: TextDirection.rtl,
                                  spacing: 3,
                                  runSpacing: 4,
                                  children: [
                                    for (var wi = 0; wi < tokens.length; wi++)
                                      InkWell(
                                        borderRadius: BorderRadius.circular(8),
                                        onTap: () => showAyahActionSheet(
                                          context: context,
                                          ref: ref,
                                          ayah: ayah,
                                        ),
                                        onLongPress: () => _openWordSheet(
                                          ayah,
                                          tokens[wi],
                                          wi,
                                        ),
                                        onSecondaryTap: () => _openWordSheet(
                                          ayah,
                                          tokens[wi],
                                          wi,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 3,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (_selectedWordAyahId ==
                                                        ayah.id &&
                                                    _selectedWordIndex == wi)
                                                ? c.accent
                                                    .withValues(alpha: 0.25)
                                                : Colors.transparent,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: (_selectedWordAyahId ==
                                                        ayah.id &&
                                                    _selectedWordIndex == wi)
                                                ? Border.all(color: c.accent)
                                                : null,
                                          ),
                                          child: Text(
                                            tokens[wi],
                                            style: TextStyle(
                                              fontFamily: mushafFontFamily,
                                              package: 'mushaf_text',
                                              fontSize: 24 *
                                                  settings.quranFontScale,
                                              height: 1.9,
                                              color: isHighlighted
                                                  ? c.onHighlightChip
                                                  : c.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    Text(
                                      '﴿${toArabicNumerals(ayah.number)}﴾',
                                      style: TextStyle(
                                        fontFamily: mushafFontFamily,
                                        package: 'mushaf_text',
                                        fontSize: 21 * settings.quranFontScale,
                                        height: 1.9,
                                        color: c.accent,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
