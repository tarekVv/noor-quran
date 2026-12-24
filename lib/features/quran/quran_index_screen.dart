import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/number_formatter.dart';
import '../../core/widgets/surah_calligraphy_name.dart';
import '../../l10n/app_localizations.dart';
import '../audio/quran_audio_screen.dart';
import '../settings/settings_controller.dart';
import 'mushaf_reader_screen.dart';
import 'quran_controller.dart';
import 'quran_search_screen.dart';
import 'surah_reader_screen.dart';

class QuranIndexScreen extends ConsumerStatefulWidget {
  const QuranIndexScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  ConsumerState<QuranIndexScreen> createState() => _QuranIndexScreenState();
}

class _QuranIndexScreenState extends ConsumerState<QuranIndexScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  BookmarkTag? _tagFilter;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  void _openSurah(BuildContext context, SurahMetaLite surah, QuranViewMode mode) {
    if (mode == QuranViewMode.surahList) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SurahReaderScreen(surahNumber: surah.number),
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MushafReaderScreen(initialPage: surah.startPage),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final isArabic = settings.isArabic;
    final surahs = ref.watch(surahsProvider);
    final userState = ref.watch(quranUserStateProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.quranTitle),
        actions: [
          IconButton(
            tooltip: l10n.audioRecitersTab,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const QuranAudioScreen(initialTab: 0),
                ),
              );
            },
            icon: Icon(Icons.headphones_rounded, color: c.accent),
          ),
          IconButton(
            tooltip: l10n.audioRadioTab,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const QuranAudioScreen(initialTab: 1),
                ),
              );
            },
            icon: Icon(Icons.radio_rounded, color: c.accent),
          ),
          IconButton(
            tooltip: l10n.searchTitle,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const QuranSearchScreen(),
                ),
              );
            },
            icon: Icon(Icons.search_rounded, color: c.accent),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(98),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<QuranViewMode>(
                    segments: [
                      ButtonSegment(
                        value: QuranViewMode.mushaf,
                        label: Text(l10n.viewMushaf),
                        icon: const Icon(Icons.auto_stories_rounded, size: 16),
                      ),
                      ButtonSegment(
                        value: QuranViewMode.surahList,
                        label: Text(l10n.viewList),
                        icon: const Icon(Icons.view_agenda_outlined, size: 16),
                      ),
                    ],
                    selected: {settings.defaultQuranView},
                    onSelectionChanged: (sel) => ref
                        .read(settingsProvider.notifier)
                        .setDefaultQuranView(sel.first),
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: c.highlightChip,
                      selectedForegroundColor: c.onHighlightChip,
                      minimumSize: const Size(0, 40),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              TabBar(
                controller: _tabCtrl,
                indicatorColor: c.accent,
                labelColor: c.accent,
                unselectedLabelColor: c.textSecondary,
                dividerColor: c.divider,
                tabs: [
                  Tab(text: l10n.surahsTab),
                  Tab(text: l10n.juzTab),
                  Tab(text: l10n.hizbTab),
                  Tab(text: l10n.bookmarksTab),
                ],
              ),
            ],
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: TabBarView(
            controller: _tabCtrl,
            children: [
          // 1. Surahs (114) — Quran.com calligraphic grid on tablets/desktop,
          // sleek list on phones.
          LayoutBuilder(
            builder: (context, constraints) {
              Widget buildSurahCard(SurahMetaLite s) {
                final revLabel = s.isMeccan
                    ? l10n.revelationMeccan
                    : l10n.revelationMedinan;
                return Material(
                  color: c.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: c.divider),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () =>
                        _openSurah(context, s, settings.defaultQuranView),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          _DiamondBadge(
                            number: NoorNumberFormatter.format(
                              s.number,
                              useArabicIndic: isArabic,
                            ),
                            colors: c,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: AlignmentDirectional.centerStart,
                                  child: SurahCalligraphyName(
                                    surahNumber: s.number,
                                    semanticNameAr: s.nameAr,
                                    fontSize: 30,
                                    color: c.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isArabic
                                      ? '$revLabel • ${l10n.ayahsCount(s.ayahCount)}'
                                      : '${s.nameEn} • $revLabel • ${l10n.ayahsCount(s.ayahCount)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                l10n.pageLabel,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: c.textMuted,
                                ),
                              ),
                              Text(
                                NoorNumberFormatter.format(
                                  s.startPage,
                                  useArabicIndic: isArabic,
                                ),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.accent,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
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

              if (constraints.maxWidth >= 750) {
                final cols = constraints.maxWidth >= 1000 ? 3 : 2;
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                return GridView.builder(
                  cacheExtent: 500,
                  padding: const EdgeInsets.all(14),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: textScale >= 1.2 ? 112 : 90,
                  ),
                  itemCount: surahs.length,
                  itemBuilder: (context, index) =>
                      RepaintBoundary(child: buildSurahCard(surahs[index])),
                );
              }

              return ListView.separated(
                cacheExtent: 500,
                padding: const EdgeInsets.all(14),
                itemCount: surahs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) =>
                    RepaintBoundary(child: buildSurahCard(surahs[index])),
              );
            },
          ),
          // 2. Juz (30)
          ListView.separated(
            cacheExtent: 500,
            padding: const EdgeInsets.all(14),
            itemCount: juzStartPages.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final juzNum = index + 1;
              final startPage = juzStartPages[index];
              final endPage = index < juzStartPages.length - 1
                  ? juzStartPages[index + 1] - 1
                  : 604;
              return Material(
                color: c.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: c.divider),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: _DiamondBadge(
                    number: NoorNumberFormatter.format(
                      juzNum,
                      useArabicIndic: isArabic,
                    ),
                    colors: c,
                  ),
                  title: Text(
                    '${l10n.juzLabel} ${NoorNumberFormatter.format(juzNum, useArabicIndic: isArabic)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.pagesRange(startPage, endPage),
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: c.textMuted,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          MushafReaderScreen(initialPage: startPage),
                    ),
                  ),
                ),
              );
            },
          ),
          // 3. Hizb (60)
          ListView.separated(
            cacheExtent: 500,
            padding: const EdgeInsets.all(14),
            itemCount: hizbStartPages.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final hizbNum = index + 1;
              final startPage = hizbStartPages[index];
              final juzNum = (index ~/ 2) + 1;
              return Material(
                color: c.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: c.divider),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: _DiamondBadge(
                    number: NoorNumberFormatter.format(
                      hizbNum,
                      useArabicIndic: isArabic,
                    ),
                    colors: c,
                  ),
                  title: Text(
                    '${l10n.hizbLabel} ${NoorNumberFormatter.format(hizbNum, useArabicIndic: isArabic)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${l10n.juzLabel} ${NoorNumberFormatter.format(juzNum, useArabicIndic: isArabic)} • ${l10n.pageLabel} ${NoorNumberFormatter.format(startPage, useArabicIndic: isArabic)}',
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: c.textMuted,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          MushafReaderScreen(initialPage: startPage),
                    ),
                  ),
                ),
              );
            },
          ),
          // 4. Bookmarks
          Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                child: Row(
                  children: [
                    _tagChip(null, l10n.tagAll, c),
                    const SizedBox(width: 8),
                    _tagChip(BookmarkTag.gold, l10n.tagGold, c),
                    const SizedBox(width: 8),
                    _tagChip(BookmarkTag.emerald, l10n.tagEmerald, c),
                    const SizedBox(width: 8),
                    _tagChip(BookmarkTag.sapphire, l10n.tagSapphire, c),
                    const SizedBox(width: 8),
                    _tagChip(BookmarkTag.rose, l10n.tagRose, c),
                  ],
                ),
              ),
              Expanded(
                child: Builder(builder: (context) {
                  final filtered = _tagFilter == null
                      ? userState.bookmarks
                      : userState.bookmarks
                          .where((b) => b.tag == _tagFilter)
                          .toList();
                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bookmark_border_rounded,
                              size: 48,
                              color: c.textMuted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.noBookmarks,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.noBookmarksHint,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final bm = filtered[idx];
                      final meta = ref.read(surahMetaProvider(bm.surah));
                      return Dismissible(
                        key: ValueKey('bm_${bm.ayahId}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: AlignmentDirectional.centerEnd,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: c.error.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(Icons.delete_rounded, color: c.error),
                        ),
                        onDismissed: (_) {
                          final ctrl =
                              ref.read(quranUserStateProvider.notifier);
                          ctrl.removeBookmark(bm.ayahId);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l10n.bookmarkRemoved),
                              action: SnackBarAction(
                                label: l10n.undo,
                                onPressed: () => ctrl.restoreBookmark(bm),
                              ),
                            ),
                          );
                        },
                        child: Material(
                          color: c.card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: c.divider),
                          ),
                          child: ListTile(
                            leading: Icon(
                              Icons.bookmark_rounded,
                              color: bookmarkTagColor(bm.tag),
                            ),
                            title: Text(
                              '${isArabic ? meta?.nameAr : meta?.nameEn} • ${l10n.ayahLabel} ${bm.ayahNumber}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${l10n.pageLabel} ${bm.page}',
                              style: TextStyle(color: c.textSecondary),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: c.textMuted,
                            ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    MushafReaderScreen(initialPage: bm.page),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                }),
              ),
            ],
          ),
        ],
          ),
        ),
      ),
    );
  }

  Widget _tagChip(BookmarkTag? tag, String label, NoorColors c) {
    final selected = _tagFilter == tag;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: c.highlightChip,
      backgroundColor: c.surfaceVariant,
      avatar: tag != null
          ? Icon(Icons.circle, size: 10, color: bookmarkTagColor(tag))
          : null,
      labelStyle: TextStyle(
        fontSize: 12,
        color: selected ? c.onHighlightChip : c.textPrimary,
      ),
      onSelected: (_) => setState(() => _tagFilter = tag),
    );
  }
}

Color bookmarkTagColor(BookmarkTag tag) {
  switch (tag) {
    case BookmarkTag.gold:
      return const Color(0xFFD4AF37);
    case BookmarkTag.emerald:
      return const Color(0xFF2E9E6E);
    case BookmarkTag.sapphire:
      return const Color(0xFF3E8EE0);
    case BookmarkTag.rose:
      return const Color(0xFFD85C7A);
  }
}

class _DiamondBadge extends StatelessWidget {
  const _DiamondBadge({required this.number, required this.colors});

  final String number;
  final NoorColors colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Center(
        child: Transform.rotate(
          angle: math.pi / 4,
          child: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.highlightChip,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: colors.accent.withValues(alpha: 0.42),
              ),
            ),
            child: Transform.rotate(
              angle: -math.pi / 4,
              child: Text(
                number,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: colors.onHighlightChip,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
