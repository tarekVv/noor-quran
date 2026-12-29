import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/arabic_normalizer.dart';
import '../../core/utils/number_formatter.dart';
import '../../core/widgets/surah_calligraphy_name.dart';
import '../../l10n/app_localizations.dart';
import '../quran/mushaf_reader_screen.dart';
import '../quran/quran_controller.dart';
import '../quran/surah_ayah_picker_sheet.dart';
import '../settings/settings_controller.dart';
import 'audio_catalog_defaults.dart';
import 'audio_controller.dart';
import 'audio_models.dart';
import 'reader_ayah_player_bar.dart';

/// Combined **الاستماع للقرآن (mp3quran.net)** & **إذاعة القرآن الكريم (Quran Radio)**
/// screen supporting 246 HTTPS reciters, all 114 Surahs, speed/loop/sleep timer,
/// and 178 live 24/7 Quran Radio stations (with curated `quran.com/ar/radio`-style
/// channels pinned at the top).
class QuranAudioScreen extends ConsumerStatefulWidget {
  const QuranAudioScreen({
    super.key,
    this.initialTab = 0,
    this.initialSurahNumber,
  });

  final int initialTab;
  final int? initialSurahNumber;

  @override
  ConsumerState<QuranAudioScreen> createState() => _QuranAudioScreenState();
}

class _QuranAudioScreenState extends ConsumerState<QuranAudioScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final audio = ref.read(audioControllerProvider);
      final preferredId = ref.read(settingsProvider).listeningReciterId;
      final catalog = ref.read(recitersCatalogProvider).value ??
          defaultMp3QuranReciters;
      final preferredReciter = catalog.firstWhere(
        (r) => r.id == preferredId,
        orElse: () => defaultMp3QuranReciters.first,
      );
      if (audio.mode == AudioPlaybackMode.idle &&
          audio.reciter?.id != preferredReciter.id) {
        ref.read(audioControllerProvider.notifier).selectReciter(
              preferredReciter,
            );
      }
      if (widget.initialSurahNumber != null) {
        final rec = audio.mode == AudioPlaybackMode.idle
            ? preferredReciter
            : (audio.reciter ?? preferredReciter);
        final mos = rec.moshafs.first;
        ref.read(audioControllerProvider.notifier).playSurah(
              reciter: rec,
              moshaf: mos,
              surahNumber: widget.initialSurahNumber!,
            );
      }
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  void _showSleepTimerSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final ctrl = ref.read(audioControllerProvider.notifier);
    final options = <(String, Duration?)>[
      (l10n.sleepTimerOff, null),
      (l10n.sleepTimerMin(15), const Duration(minutes: 15)),
      (l10n.sleepTimerMin(30), const Duration(minutes: 30)),
      (l10n.sleepTimerMin(45), const Duration(minutes: 45)),
      (l10n.sleepTimerMin(60), const Duration(minutes: 60)),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.sleepTimerTitle,
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              ...options.map(
                (opt) => ListTile(
                  leading: Icon(
                    opt.$2 == null
                        ? Icons.timer_off_outlined
                        : Icons.bedtime_outlined,
                    color: c.accent,
                  ),
                  title: Text(opt.$1),
                  onTap: () {
                    ctrl.setSleepTimer(opt.$2);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final audio = ref.watch(audioControllerProvider);

    return Scaffold(
      bottomNavigationBar: const SafeArea(
        top: false,
        child: ReaderAyahPlayerBar(),
      ),
      appBar: AppBar(
        title: Text(l10n.audioTitle),
        actions: [
          IconButton(
            tooltip: l10n.sleepTimerTitle,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => _showSleepTimerSheet(context),
            icon: Icon(
              audio.sleepTimerEnd != null
                  ? Icons.bedtime_rounded
                  : Icons.timer_outlined,
              color: audio.sleepTimerEnd != null ? c.accent : c.textSecondary,
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Column(
            children: [
              TabBar(
                controller: _tabCtrl,
                indicatorColor: c.accent,
                labelColor: c.accent,
                unselectedLabelColor: c.textSecondary,
                dividerColor: c.divider,
                tabs: [
                  Tab(
                    icon: const Icon(Icons.headphones_rounded, size: 18),
                    iconMargin: const EdgeInsets.only(bottom: 2),
                    text: l10n.audioRecitersTab,
                  ),
                  Tab(
                    icon: const Icon(Icons.radio_rounded, size: 18),
                    iconMargin: const EdgeInsets.only(bottom: 2),
                    text: l10n.audioRadioTab,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: const [
          _RecitersTab(),
          _RadioTab(),
        ],
      ),
    );
  }
}

class _RecitersTab extends ConsumerStatefulWidget {
  const _RecitersTab();

  @override
  ConsumerState<_RecitersTab> createState() => _RecitersTabState();
}

class _RecitersTabState extends ConsumerState<_RecitersTab> {
  final TextEditingController _surahSearchCtrl = TextEditingController();
  String _surahQuery = '';

  @override
  void dispose() {
    _surahSearchCtrl.dispose();
    super.dispose();
  }

  void _showReciterPicker(
    BuildContext context,
    List<ReciterItem> reciters,
    ReciterItem selected,
  ) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final isArabic = ref.read(settingsProvider).isArabic;
    showModalBottomSheet<void>(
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
                        l10n.selectReciter,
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
                          final isSel = r.id == selected.id;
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
                                fontWeight: isSel
                                    ? FontWeight.w700
                                    : FontWeight.w500,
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

  String _fmt(Duration d) {
    final total = d.inSeconds;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final isArabic = ref.watch(settingsProvider).isArabic;
    final audio = ref.watch(audioControllerProvider);
    final ctrl = ref.read(audioControllerProvider.notifier);
    final reciters =
        ref.watch(recitersCatalogProvider).value ?? defaultMp3QuranReciters;
    final activeReciter = audio.reciter ?? reciters.first;
    final activeMoshaf = audio.moshaf ?? activeReciter.moshafs.first;
    final surahs = ref.watch(surahsProvider);

    final normQ = ArabicNormalizer.normalize(_surahQuery);
    final lowerQ = _surahQuery.trim().toLowerCase();
    final filteredSurahs = surahs.where((s) {
      if (!activeMoshaf.surahs.contains(s.number)) return false;
      if (lowerQ.isEmpty) return true;
      return ArabicNormalizer.normalize(s.nameAr).contains(normQ) ||
          s.nameEn.toLowerCase().contains(lowerQ) ||
          '${s.number}' == lowerQ;
    }).toList(growable: false);

    return CustomScrollView(
      slivers: [
        // Reciter selector card + Riwayah picker
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Material(
              color: c.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: c.divider),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _showReciterPicker(context, reciters, activeReciter),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: c.highlightChip,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.record_voice_over_rounded,
                          color: c.onHighlightChip,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeReciter.nameFor(isArabic),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                            Text(
                              activeMoshaf.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.expand_more_rounded, color: c.accent),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // Active Surah Player Card
        if (audio.mode == AudioPlaybackMode.surah)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF071A29), Color(0xFF0E2D45)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: NoorColors.warmPaleGold.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                audio.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: NoorColors.warmPaleGold,
                                ),
                              ),
                              Text(
                                audio.errorMessage ?? audio.subtitle,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: audio.errorMessage != null
                                      ? const Color(0xFFFFB4AB)
                                      : const Color(0xFFB8C2CC),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (audio.surahNumber != null) ...[
                          IconButton(
                            key: const ValueKey('active_surah_pick_ayah_btn'),
                            tooltip: l10n.pickAyahToPlay,
                            onPressed: () => showSurahAyahPickerSheet(
                              context: context,
                              ref: ref,
                              surahNumber: audio.surahNumber!,
                            ),
                            icon: const Icon(
                              Icons.playlist_play_rounded,
                              color: NoorColors.warmPaleGold,
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.readInMushaf,
                            onPressed: () {
                              final meta = ref
                                  .read(surahMetaProvider(audio.surahNumber!));
                              if (meta != null) {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => MushafReaderScreen(
                                      initialPage: meta.startPage,
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(
                              Icons.auto_stories_rounded,
                              color: NoorColors.warmPaleGold,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Slider(
                      value: audio.position.inMilliseconds
                          .clamp(0, audio.duration.inMilliseconds > 0
                              ? audio.duration.inMilliseconds
                              : 1)
                          .toDouble(),
                      min: 0,
                      max: (audio.duration.inMilliseconds > 0
                              ? audio.duration.inMilliseconds
                              : 1)
                          .toDouble(),
                      onChanged: (v) =>
                          ctrl.seek(Duration(milliseconds: v.round())),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _fmt(audio.position),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFFB8C2CC),
                          ),
                        ),
                        Text(
                          _fmt(audio.duration),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFFB8C2CC),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        TextButton(
                          onPressed: () {
                            const speeds = [0.75, 1.0, 1.25, 1.5];
                            final next = speeds[
                                (speeds.indexOf(audio.speed) + 1) %
                                    speeds.length];
                            ctrl.setSpeed(next);
                          },
                          child: Text(
                            '${audio.speed}x',
                            style: const TextStyle(
                              color: NoorColors.warmPaleGold,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: ctrl.previousSurah,
                          icon: const Icon(
                            Icons.skip_previous_rounded,
                            color: Colors.white,
                          ),
                        ),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: NoorColors.warmPaleGold,
                            foregroundColor: NoorColors.midnightNavy,
                            minimumSize: const Size(52, 52),
                          ),
                          onPressed: ctrl.togglePlayPause,
                          icon: audio.isBuffering
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: NoorColors.midnightNavy,
                                  ),
                                )
                              : Icon(
                                  audio.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 28,
                                ),
                        ),
                        IconButton(
                          onPressed: ctrl.nextSurah,
                          icon: const Icon(
                            Icons.skip_next_rounded,
                            color: Colors.white,
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.autoPlayNext,
                          key: const ValueKey('active_surah_autoplay_btn'),
                          onPressed: ctrl.toggleAutoPlayNext,
                          icon: Icon(
                            Icons.playlist_play_rounded,
                            color: audio.autoPlayNext && !audio.loopOne
                                ? NoorColors.warmPaleGold
                                : const Color(0xFFB8C2CC),
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.repeatAyah,
                          onPressed: ctrl.toggleLoopOne,
                          icon: Icon(
                            audio.loopOne
                                ? Icons.repeat_one_rounded
                                : Icons.repeat_rounded,
                            color: audio.loopOne
                                ? NoorColors.warmPaleGold
                                : const Color(0xFFB8C2CC),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: ctrl.toggleAutoPlayNext,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                audio.autoPlayNext && !audio.loopOne
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 14,
                                color: audio.autoPlayNext && !audio.loopOne
                                    ? NoorColors.warmPaleGold
                                    : const Color(0xFFB8C2CC),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  l10n.autoPlayNext,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: audio.autoPlayNext && !audio.loopOne
                                        ? NoorColors.warmPaleGold
                                        : const Color(0xFFB8C2CC),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        // Surah search
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              controller: _surahSearchCtrl,
              inputFormatters: [LengthLimitingTextInputFormatter(80)],
              onChanged: (v) => setState(() => _surahQuery = v),
              decoration: InputDecoration(
                hintText: l10n.searchScopeSurahs,
                prefixIcon: Icon(Icons.search_rounded, color: c.accent),
                filled: true,
                fillColor: c.card,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: c.divider),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: c.divider),
                ),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
          sliver: SliverList.separated(
            itemCount: filteredSurahs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final s = filteredSurahs[i];
              final isCurrent = audio.mode == AudioPlaybackMode.surah &&
                  audio.surahNumber == s.number &&
                  audio.reciter?.id == activeReciter.id;

              return Material(
                color: isCurrent ? c.highlightChip : c.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: isCurrent
                        ? c.accent.withValues(alpha: 0.6)
                        : c.divider,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: Text(
                    NoorNumberFormatter.format(
                      s.number,
                      useArabicIndic: isArabic,
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: isCurrent ? c.onHighlightChip : c.accent,
                    ),
                  ),
                  title: SurahCalligraphyName(
                    surahNumber: s.number,
                    semanticNameAr: s.nameAr,
                    fontSize: 24,
                    color: isCurrent ? c.onHighlightChip : c.textPrimary,
                  ),
                  subtitle: Text(
                    isArabic
                        ? l10n.ayahsCount(s.ayahCount)
                        : '${s.nameEn} • ${l10n.ayahsCount(s.ayahCount)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isCurrent
                          ? c.onHighlightChip.withValues(alpha: 0.8)
                          : c.textSecondary,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: ValueKey('audio_pick_ayah_${s.number}'),
                        tooltip: l10n.pickAyahToPlay,
                        constraints: const BoxConstraints(
                          minWidth: 38,
                          minHeight: 38,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => showSurahAyahPickerSheet(
                          context: context,
                          ref: ref,
                          surahNumber: s.number,
                        ),
                        icon: Icon(
                          Icons.playlist_play_rounded,
                          size: 26,
                          color: isCurrent
                              ? c.onHighlightChip
                              : c.textSecondary,
                        ),
                      ),
                      Icon(
                        isCurrent && audio.isPlaying
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_fill_rounded,
                        size: 32,
                        color: isCurrent ? c.onHighlightChip : c.accent,
                      ),
                    ],
                  ),
                  onTap: () {
                    if (isCurrent) {
                      ctrl.togglePlayPause();
                    } else {
                      ctrl.playSurah(
                        reciter: activeReciter,
                        moshaf: activeMoshaf,
                        surahNumber: s.number,
                      );
                    }
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RadioTab extends ConsumerStatefulWidget {
  const _RadioTab();

  @override
  ConsumerState<_RadioTab> createState() => _RadioTabState();
}

class _RadioTabState extends ConsumerState<_RadioTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final isArabic = ref.watch(settingsProvider).isArabic;
    final audio = ref.watch(audioControllerProvider);
    final ctrl = ref.read(audioControllerProvider.notifier);
    final stations =
        ref.watch(radiosCatalogProvider).value ?? defaultQuranRadioStations;

    final normQ = ArabicNormalizer.normalize(_query);
    final lowerQ = _query.trim().toLowerCase();
    final filtered = stations.where((st) {
      if (lowerQ.isEmpty) return true;
      return ArabicNormalizer.normalize(st.nameAr).contains(normQ) ||
          st.nameEn.toLowerCase().contains(lowerQ);
    }).toList(growable: false);

    final curated = filtered.where((s) => s.isCurated).toList(growable: false);
    final others = filtered.where((s) => !s.isCurated).toList(growable: false);

    return CustomScrollView(
      slivers: [
        if (audio.mode == AudioPlaybackMode.radio)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Container(
                key: const ValueKey('active_radio_player_card'),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF071A29), Color(0xFF0E2D45)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (audio.errorMessage != null
                            ? const Color(0xFFFFB4AB)
                            : NoorColors.warmPaleGold)
                        .withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: NoorColors.warmPaleGold
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.radio_rounded,
                            color: NoorColors.warmPaleGold,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.nowPlaying,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFB8C2CC),
                                ),
                              ),
                              Text(
                                audio.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: NoorColors.warmPaleGold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                audio.errorMessage ?? audio.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: audio.errorMessage != null
                                      ? const Color(0xFFFFB4AB)
                                      : const Color(0xFFB8C2CC),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          tooltip: l10n.previousStation,
                          onPressed: ctrl.previousRadio,
                          icon: const Icon(
                            Icons.skip_previous_rounded,
                            color: Colors.white,
                          ),
                        ),
                        IconButton.filled(
                          key: const ValueKey('active_radio_play_pause_btn'),
                          style: IconButton.styleFrom(
                            backgroundColor: NoorColors.warmPaleGold,
                            foregroundColor: NoorColors.midnightNavy,
                            minimumSize: const Size(52, 52),
                          ),
                          onPressed: ctrl.togglePlayPause,
                          icon: audio.isBuffering
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: NoorColors.midnightNavy,
                                  ),
                                )
                              : Icon(
                                  audio.isPlaying
                                      ? Icons.pause_rounded
                                      : (audio.errorMessage != null
                                          ? Icons.refresh_rounded
                                          : Icons.play_arrow_rounded),
                                  size: 28,
                                ),
                        ),
                        IconButton(
                          tooltip: l10n.nextStation,
                          onPressed: ctrl.nextRadio,
                          icon: const Icon(
                            Icons.skip_next_rounded,
                            color: Colors.white,
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.stopPlayback,
                          onPressed: ctrl.stop,
                          icon: const Icon(
                            Icons.stop_rounded,
                            color: Color(0xFFB8C2CC),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              inputFormatters: [LengthLimitingTextInputFormatter(80)],
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: l10n.searchRadioHint,
                prefixIcon: Icon(Icons.search_rounded, color: c.accent),
                filled: true,
                fillColor: c.card,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: c.divider),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: c.divider),
                ),
              ),
            ),
          ),
        ),
        if (curated.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  Icon(Icons.radio_rounded, size: 18, color: c.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.curatedRadiosTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            sliver: SliverList.separated(
              itemCount: curated.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) => _RadioTile(
                station: curated[i],
                isArabic: isArabic,
                isCurrent: audio.mode == AudioPlaybackMode.radio &&
                    audio.radioStation?.id == curated[i].id,
                isPlaying: audio.isPlaying,
                isBuffering: audio.isBuffering,
                errorMessage: audio.mode == AudioPlaybackMode.radio &&
                        audio.radioStation?.id == curated[i].id
                    ? audio.errorMessage
                    : null,
                onTap: () {
                  final isCur = audio.mode == AudioPlaybackMode.radio &&
                      audio.radioStation?.id == curated[i].id;
                  if (isCur) {
                    ctrl.togglePlayPause();
                  } else {
                    ctrl.playRadio(curated[i]);
                  }
                },
              ),
            ),
          ),
        ],
        if (others.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  Icon(Icons.podcasts_rounded, size: 18, color: c.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.reciterRadiosTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            sliver: SliverList.separated(
              itemCount: others.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) => _RadioTile(
                station: others[i],
                isArabic: isArabic,
                isCurrent: audio.mode == AudioPlaybackMode.radio &&
                    audio.radioStation?.id == others[i].id,
                isPlaying: audio.isPlaying,
                isBuffering: audio.isBuffering,
                errorMessage: audio.mode == AudioPlaybackMode.radio &&
                        audio.radioStation?.id == others[i].id
                    ? audio.errorMessage
                    : null,
                onTap: () {
                  final isCur = audio.mode == AudioPlaybackMode.radio &&
                      audio.radioStation?.id == others[i].id;
                  if (isCur) {
                    ctrl.togglePlayPause();
                  } else {
                    ctrl.playRadio(others[i]);
                  }
                },
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _RadioTile extends StatelessWidget {
  const _RadioTile({
    required this.station,
    required this.isArabic,
    required this.isCurrent,
    required this.isPlaying,
    required this.isBuffering,
    this.errorMessage,
    required this.onTap,
  });

  final RadioStationItem station;
  final bool isArabic;
  final bool isCurrent;
  final bool isPlaying;
  final bool isBuffering;
  final String? errorMessage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.noor;
    final l10n = AppLocalizations.of(context);

    return Material(
      color: isCurrent ? c.highlightChip : c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isCurrent ? c.accent.withValues(alpha: 0.6) : c.divider,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isCurrent ? c.accent : c.surfaceVariant,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.radio_rounded,
            size: 20,
            color: isCurrent
                ? (c.isDark ? NoorColors.midnightNavy : Colors.white)
                : c.accent,
          ),
        ),
        title: Text(
          station.nameFor(isArabic),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
            fontSize: 13.5,
            color: isCurrent ? c.onHighlightChip : c.textPrimary,
          ),
        ),
        subtitle: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: errorMessage != null
                    ? c.error
                    : (isCurrent ? c.onHighlightChip : c.success),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                errorMessage ?? l10n.liveBadge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: errorMessage != null
                      ? c.error
                      : (isCurrent ? c.onHighlightChip : c.success),
                ),
              ),
            ),
          ],
        ),
        trailing: isCurrent && isBuffering
            ? SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: c.onHighlightChip,
                ),
              )
            : Icon(
                errorMessage != null
                    ? Icons.error_outline_rounded
                    : (isCurrent && isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_fill_rounded),
                size: 32,
                color: errorMessage != null
                    ? c.error
                    : (isCurrent ? c.onHighlightChip : c.accent),
              ),
        onTap: onTap,
      ),
    );
  }
}
