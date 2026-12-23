import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mushaf_text/mushaf_text.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/arabic_normalizer.dart';
import '../../core/utils/number_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../audio/audio_controller.dart';
import '../audio/audio_models.dart';
import '../settings/settings_controller.dart';
import 'quran_controller.dart';
import 'tafsir_sheet.dart';

/// Opens a searchable bottom sheet listing all Ayahs of [surahNumber] so users
/// can jump straight to playing any specific Ayah or inspecting word meanings /
/// Tafsir offline.
Future<void> showSurahAyahPickerSheet({
  required BuildContext context,
  required WidgetRef ref,
  required int surahNumber,
}) {
  final c = context.noor;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _SurahAyahPickerBody(
      surahNumber: surahNumber,
      parentContext: context,
    ),
  );
}

class _SurahAyahPickerBody extends ConsumerStatefulWidget {
  const _SurahAyahPickerBody({
    required this.surahNumber,
    required this.parentContext,
  });

  final int surahNumber;
  final BuildContext parentContext;

  @override
  ConsumerState<_SurahAyahPickerBody> createState() =>
      _SurahAyahPickerBodyState();
}

class _SurahAyahPickerBodyState extends ConsumerState<_SurahAyahPickerBody> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  static String _normalizeDigits(String raw) {
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    const easternArabic = '۰۱۲۳۴۵۶۷۸۹';
    final buf = StringBuffer();
    for (final ch in raw.trim().split('')) {
      final a = arabicIndic.indexOf(ch);
      final e = easternArabic.indexOf(ch);
      if (a >= 0) {
        buf.write(a);
      } else if (e >= 0) {
        buf.write(e);
      } else {
        buf.write(ch);
      }
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final meta = ref.watch(surahMetaProvider(widget.surahNumber));
    final ayahsAsync = ref.watch(surahAyahsProvider(widget.surahNumber));
    final audio = ref.watch(audioControllerProvider);
    final maxH = MediaQuery.sizeOf(context).height * 0.84;

    return SafeArea(
      child: SizedBox(
        height: maxH,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.divider,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.playlist_play_rounded, color: c.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          settings.isArabic
                              ? '${l10n.pickAyahToPlay} — سورة ${meta?.nameAr ?? '${widget.surahNumber}'}'
                              : '${l10n.pickAyahToPlay} — Surah ${meta?.nameEn ?? '${widget.surahNumber}'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.close,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded, color: c.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    key: const ValueKey('ayah_picker_search'),
                    controller: _searchCtrl,
                    inputFormatters: [LengthLimitingTextInputFormatter(80)],
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: l10n.searchAyahHint,
                      prefixIcon: Icon(Icons.search_rounded, color: c.accent),
                      filled: true,
                      fillColor: c.surfaceVariant,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: c.divider),
            Expanded(
              child: ayahsAsync.when(
                loading: () => Center(
                  child: CircularProgressIndicator(color: c.accent),
                ),
                error: (err, _) => Center(child: Text(err.toString())),
                data: (ayahs) {
                  final digits = _normalizeDigits(_query);
                  final exactNum = int.tryParse(digits);
                  final normQ = ArabicNormalizer.normalize(_query);
                  final filtered = ayahs.where((a) {
                    if (_query.trim().isEmpty) return true;
                    if (exactNum != null && a.number == exactNum) return true;
                    return ArabicNormalizer.normalize(a.text).contains(normQ) ||
                        '${a.number}'.contains(digits);
                  }).toList(growable: false);

                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          l10n.searchNoResults,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: c.textSecondary),
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) {
                      final a = filtered[i];
                      final isThisAyah =
                          audio.mode == AudioPlaybackMode.ayah &&
                              audio.surahNumber == a.surah &&
                              audio.ayahNumber == a.number;
                      final isPlaying = isThisAyah && audio.isPlaying;
                      final numFmt = NoorNumberFormatter.format(
                        a.number,
                        useArabicIndic: settings.isArabic,
                      );

                      return Material(
                        color: isThisAyah ? c.highlightChip : c.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: isThisAyah
                                ? c.accent
                                : c.divider.withValues(alpha: 0.7),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            final ctrl =
                                ref.read(audioControllerProvider.notifier);
                            if (isThisAyah) {
                              ctrl.togglePlayPause();
                            } else {
                              ctrl.playAyah(
                                surahNumber: a.surah,
                                ayahNumber: a.number,
                                ayahId: a.id,
                                page: a.page,
                              );
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isThisAyah
                                        ? c.accent
                                        : c.surfaceVariant,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    numFmt,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: isThisAyah
                                          ? (c.isDark
                                              ? NoorColors.midnightNavy
                                              : Colors.white)
                                          : c.accent,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Directionality(
                                    textDirection: TextDirection.rtl,
                                    child: Text(
                                      a.text,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontFamily: mushafFontFamily,
                                        package: 'mushaf_text',
                                        fontSize: 17.5,
                                        height: 1.65,
                                        color: isThisAyah
                                            ? c.onHighlightChip
                                            : c.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  key: ValueKey('picker_tafsir_ayah_${a.number}'),
                                  tooltip: l10n.tafsirMuyassar,
                                  constraints: const BoxConstraints(
                                    minWidth: 38,
                                    minHeight: 38,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    showAyahTafsirModal(
                                      context: widget.parentContext,
                                      ref: ref,
                                      ayah: a,
                                      showOpenInMushaf: true,
                                    );
                                  },
                                  icon: Icon(
                                    Icons.menu_book_outlined,
                                    size: 20,
                                    color: isThisAyah
                                        ? c.onHighlightChip
                                        : c.textSecondary,
                                  ),
                                ),
                                IconButton(
                                  key: ValueKey('picker_play_ayah_${a.number}'),
                                  tooltip: l10n.listenToAyah,
                                  constraints: const BoxConstraints(
                                    minWidth: 40,
                                    minHeight: 40,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: () {
                                    final ctrl = ref
                                        .read(audioControllerProvider.notifier);
                                    if (isThisAyah) {
                                      ctrl.togglePlayPause();
                                    } else {
                                      ctrl.playAyah(
                                        surahNumber: a.surah,
                                        ayahNumber: a.number,
                                        ayahId: a.id,
                                        page: a.page,
                                      );
                                    }
                                  },
                                  icon: Icon(
                                    isPlaying
                                        ? Icons.pause_circle_filled_rounded
                                        : Icons.play_circle_fill_rounded,
                                    size: 30,
                                    color: isThisAyah
                                        ? c.onHighlightChip
                                        : c.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
