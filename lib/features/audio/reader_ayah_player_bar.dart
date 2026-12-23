import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/arabic_normalizer.dart';
import '../../l10n/app_localizations.dart';
import '../quran/surah_ayah_picker_sheet.dart';
import '../settings/settings_controller.dart';
import 'audio_catalog_defaults.dart';
import 'audio_controller.dart';
import 'audio_models.dart';

/// Opens a searchable bottom sheet to choose the default **Reading Page**
/// (Ayah-by-Ayah) reciter. Persists immediately in Settings and restarts the
/// current Ayah with the new reciter if one is active.
Future<void> showReadingReciterPickerSheet(
  BuildContext context,
  WidgetRef ref,
) {
  final c = context.noor;
  final l10n = AppLocalizations.of(context);
  final isArabic = ref.read(settingsProvider).isArabic;
  final activeId = ref.read(settingsProvider).readingReciterId;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      String filter = '';
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final normQ = ArabicNormalizer.normalize(filter);
          final lowerQ = filter.trim().toLowerCase();
          final list = defaultAyahReciters.where((r) {
            if (lowerQ.isEmpty) return true;
            return ArabicNormalizer.normalize(r.nameAr).contains(normQ) ||
                ArabicNormalizer.normalize(r.styleAr).contains(normQ) ||
                r.nameEn.toLowerCase().contains(lowerQ) ||
                r.styleEn.toLowerCase().contains(lowerQ);
          }).toList(growable: false);

          return SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(ctx).height * 0.72,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      l10n.readingReciterLabel,
                      style: Theme.of(ctx).textTheme.titleMedium,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      inputFormatters: [LengthLimitingTextInputFormatter(80)],
                      onChanged: (v) => setModalState(() => filter = v),
                      decoration: InputDecoration(
                        hintText: l10n.searchReciterHint,
                        prefixIcon:
                            Icon(Icons.search_rounded, color: c.accent),
                        filled: true,
                        fillColor: c.surfaceVariant,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (ctx, i) {
                        final r = list[i];
                        final isSel = r.id == activeId;
                        return ListTile(
                          leading: Icon(
                            isSel
                                ? Icons.check_circle_rounded
                                : Icons.person_outline_rounded,
                            color: isSel ? c.accent : c.textMuted,
                          ),
                          title: Text(
                            r.nameFor(isArabic),
                            style: TextStyle(
                              fontWeight:
                                  isSel ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            r.styleFor(isArabic),
                            style: TextStyle(
                              fontSize: 12,
                              color: c.textSecondary,
                            ),
                          ),
                          onTap: () {
                            ref
                                .read(audioControllerProvider.notifier)
                                .switchReadingReciter(r);
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

/// Opens a searchable bottom sheet to choose the default **Listening Mode**
/// (Surah recitation) reciter and persists it in Settings.
Future<void> showListeningReciterPickerSheet(
  BuildContext context,
  WidgetRef ref,
) {
  final c = context.noor;
  final l10n = AppLocalizations.of(context);
  final isArabic = ref.read(settingsProvider).isArabic;
  final activeId = ref.read(settingsProvider).listeningReciterId;
  final reciters =
      ref.read(recitersCatalogProvider).valueOrNull ?? defaultMp3QuranReciters;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      String filter = '';
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final normQ = ArabicNormalizer.normalize(filter);
          final lowerQ = filter.trim().toLowerCase();
          final list = reciters.where((r) {
            if (lowerQ.isEmpty) return true;
            return ArabicNormalizer.normalize(r.nameAr).contains(normQ) ||
                r.nameEn.toLowerCase().contains(lowerQ);
          }).toList(growable: false);

          return SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(ctx).height * 0.78,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      l10n.listeningReciterLabel,
                      style: Theme.of(ctx).textTheme.titleMedium,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      inputFormatters: [LengthLimitingTextInputFormatter(80)],
                      onChanged: (v) => setModalState(() => filter = v),
                      decoration: InputDecoration(
                        hintText: l10n.searchReciterHint,
                        prefixIcon:
                            Icon(Icons.search_rounded, color: c.accent),
                        filled: true,
                        fillColor: c.surfaceVariant,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (ctx, i) {
                        final r = list[i];
                        final isSel = r.id == activeId;
                        return ListTile(
                          leading: Icon(
                            isSel
                                ? Icons.check_circle_rounded
                                : Icons.person_outline_rounded,
                            color: isSel ? c.accent : c.textMuted,
                          ),
                          title: Text(
                            r.nameFor(isArabic),
                            style: TextStyle(
                              fontWeight:
                                  isSel ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            r.moshafs.first.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: c.textSecondary,
                            ),
                          ),
                          onTap: () {
                            ref
                                .read(audioControllerProvider.notifier)
                                .selectReciter(r);
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

/// Compact docked player bar rendered inside [MushafReaderScreen] and
/// [SurahReaderScreen] when Ayah-by-Ayah recitation is active.
class ReaderAyahPlayerBar extends ConsumerWidget {
  const ReaderAyahPlayerBar({super.key = barKey});

  static const barKey = ValueKey('reader_ayah_player_bar');

  static const _speeds = [0.75, 1.0, 1.25, 1.5];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(audioControllerProvider);
    if (audio.mode != AudioPlaybackMode.ayah) return const SizedBox.shrink();

    final c = context.noor;
    final l10n = AppLocalizations.of(context);
    final isArabic = ref.watch(settingsProvider).isArabic;
    final ctrl = ref.read(audioControllerProvider.notifier);
    final reciter =
        audio.ayahReciter ?? ayahReciterById(ref.watch(settingsProvider).readingReciterId);

    final speedIdx = _speeds.indexWhere((s) => (s - audio.speed).abs() < 0.05);
    final nextSpeed = _speeds[(speedIdx + 1) % _speeds.length];
    final speedLabel = audio.speed == 1.0 ? '1x' : '${audio.speed}x';

    return Material(
      color: c.surface,
      elevation: 6,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(
            top: BorderSide(color: c.accent.withValues(alpha: 0.45), width: 1.2),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        audio.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      if (audio.errorMessage != null)
                        Text(
                          audio.errorMessage!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.5, color: c.error),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => showReadingReciterPickerSheet(context, ref),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: c.highlightChip,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.record_voice_over_rounded,
                            size: 13,
                            color: c.onHighlightChip,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              reciter.nameFor(isArabic),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: c.onHighlightChip,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.close,
                  constraints:
                      const BoxConstraints(minWidth: 34, minHeight: 34),
                  padding: EdgeInsets.zero,
                  onPressed: ctrl.stop,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(40, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => ctrl.setSpeed(nextSpeed),
                  child: Text(
                    speedLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.textSecondary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.repeatAyah,
                  constraints:
                      const BoxConstraints(minWidth: 38, minHeight: 36),
                  padding: EdgeInsets.zero,
                  onPressed: ctrl.toggleLoopOne,
                  icon: Icon(
                    Icons.repeat_one_rounded,
                    size: 20,
                    color: audio.loopOne ? c.accent : c.textMuted,
                  ),
                ),
                IconButton(
                  tooltip: l10n.previousAyah,
                  constraints:
                      const BoxConstraints(minWidth: 38, minHeight: 36),
                  padding: EdgeInsets.zero,
                  onPressed: ctrl.previousAyah,
                  icon: Icon(
                    Icons.skip_previous_rounded,
                    color: c.textPrimary,
                  ),
                ),
                if (audio.isBuffering)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: c.accent,
                      ),
                    ),
                  )
                else
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: c.accent,
                      foregroundColor:
                          c.isDark ? NoorColors.midnightNavy : Colors.white,
                      minimumSize: const Size(40, 40),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: ctrl.togglePlayPause,
                    icon: Icon(
                      audio.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  ),
                IconButton(
                  tooltip: l10n.nextAyah,
                  constraints:
                      const BoxConstraints(minWidth: 38, minHeight: 36),
                  padding: EdgeInsets.zero,
                  onPressed: ctrl.nextAyah,
                  icon: Icon(
                    Icons.skip_next_rounded,
                    color: c.textPrimary,
                  ),
                ),
                if (audio.surahNumber != null)
                  IconButton(
                    key: const ValueKey('reader_bar_pick_ayah_btn'),
                    tooltip: l10n.pickAyahToPlay,
                    constraints:
                        const BoxConstraints(minWidth: 38, minHeight: 36),
                    padding: EdgeInsets.zero,
                    onPressed: () => showSurahAyahPickerSheet(
                      context: context,
                      ref: ref,
                      surahNumber: audio.surahNumber!,
                    ),
                    icon: Icon(
                      Icons.playlist_play_rounded,
                      color: c.accent,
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
