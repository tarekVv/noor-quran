import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/arabic_normalizer.dart';
import '../../l10n/app_localizations.dart';
import '../settings/settings_controller.dart';
import '../shell/noor_app_shell.dart';
import 'sunnah_controller.dart';
import 'sunnah_models.dart';
import 'sunnah_repository.dart';

enum _HadithViewLang { arabic, english, both }

enum _GradeFilter { all, sahih, hasan, daif }

/// Dedicated **السنة النبوية / Sunnah** tab covering all 18 Sunnah.com books
/// organized in 3 canonical groups (**الكتب التسعة**, **كتب السنة المختارة**,
/// **الأربعينيات**) with full Hadith analysis, multi-scholar grading,
/// narrator highlighting, grade filtering, and in-book reference tables.
class SunnahScreen extends ConsumerStatefulWidget {
  const SunnahScreen({super.key});

  @override
  ConsumerState<SunnahScreen> createState() => _SunnahScreenState();
}

class _SunnahScreenState extends ConsumerState<SunnahScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openCollection(
    BuildContext context,
    SunnahCollectionMeta col,
  ) {
    if (col.source == 'local_azkar') {
      ref.read(activeTabProvider.notifier).setTab(3);
      return;
    }
    if (col.fullyBundled && col.sections.length == 1) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SunnahSectionReaderScreen(
            collection: col,
            section: col.sections.first,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SunnahCollectionScreen(collection: col),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final isArabic = settings.isArabic;
    final libAsync = ref.watch(sunnahLibraryProvider);
    final dailyHadith = ref.watch(sunnahHadithOfDayProvider);
    final bookmarks = ref.watch(sunnahBookmarksProvider);
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 900 ? 3 : 2;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final tileExtent = textScale >= 1.2 ? 172.0 : 148.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.sunnahTitle),
        actions: [
          IconButton(
            tooltip: l10n.sunnahSavedHadiths,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              final lib = libAsync.value;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _SavedHadithsScreen(library: lib),
                ),
              );
            },
            icon: Badge(
              isLabelVisible: bookmarks.isNotEmpty,
              label: Text('${bookmarks.length}'),
              backgroundColor: c.accent,
              textColor: c.isDark ? NoorColors.midnightNavy : Colors.white,
              child: Icon(Icons.bookmark_rounded, color: c.accent),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: c.divider),
        ),
      ),
      body: libAsync.when(
        loading: () =>
            Center(child: CircularProgressIndicator(color: c.accent)),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('$err', style: TextStyle(color: c.textSecondary)),
          ),
        ),
        data: (lib) {
          final searchHits = _query.trim().isNotEmpty
              ? SunnahRepository.searchLoaded(_query)
              : const <SunnahHadith>[];

          final groups = <(String, String, IconData, List<SunnahCollectionMeta>)>[
            (
              'nine_books',
              l10n.sunnahGroupNine,
              Icons.library_books_rounded,
              lib.byGroup('nine_books'),
            ),
            (
              'other_books',
              l10n.sunnahGroupOther,
              Icons.menu_book_rounded,
              lib.byGroup('other_books'),
            ),
            (
              'forties',
              l10n.sunnahGroupForties,
              Icons.auto_stories_rounded,
              lib.byGroup('forties'),
            ),
          ];

          // Fallback if a legacy mock library omits group fields.
          final hasGrouped = groups.any((g) => g.$4.isNotEmpty);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: CustomScrollView(
                cacheExtent: 500,
                slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: TextField(
                    controller: _searchCtrl,
                    inputFormatters: [LengthLimitingTextInputFormatter(120)],
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: l10n.sunnahSearchHint,
                      prefixIcon: Icon(Icons.search_rounded, color: c.accent),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: c.card,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: c.divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: c.divider),
                      ),
                    ),
                  ),
                ),
              ),
              if (_query.trim().isNotEmpty) ...[
                if (searchHits.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        l10n.searchNoResults,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.textSecondary),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    sliver: SliverList.separated(
                      itemCount: searchHits.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final h = searchHits[i];
                        final col = lib.collectionById(h.collectionId);
                        return _HadithCard(
                          hadith: h,
                          collectionName:
                              col?.nameFor(isArabic) ?? h.collectionId,
                          viewLang: _HadithViewLang.both,
                          fontScale: settings.fontScale,
                          arabicFontFamily: settings.arabicFont.fontFamily,
                        );
                      },
                    ),
                  ),
              ] else ...[
                if (dailyHadith != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                      child: _HadithOfDayCard(
                        hadith: dailyHadith,
                        collection:
                            lib.collectionById(dailyHadith.collectionId),
                        isArabic: isArabic,
                        arabicFontFamily: settings.arabicFont.fontFamily,
                        l10n: l10n,
                      ),
                    ),
                  ),
                if (hasGrouped)
                  for (final grp in groups)
                    if (grp.$4.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                          child: Row(
                            children: [
                              Icon(grp.$3, size: 18, color: c.accent),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  grp.$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: c.surfaceVariant,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${grp.$4.length}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: tileExtent,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, idx) {
                              final col = grp.$4[idx];
                              return _CollectionTile(
                                collection: col,
                                isArabic: isArabic,
                                l10n: l10n,
                                colors: c,
                                onTap: () => _openCollection(context, col),
                              );
                            },
                            childCount: grp.$4.length,
                          ),
                        ),
                      ),
                    ]
                else ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                      child: Row(
                        children: [
                          Icon(
                            Icons.library_books_rounded,
                            size: 18,
                            color: c.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.sunnahCollections,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: tileExtent,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, idx) {
                          final col = lib.collections[idx];
                          return _CollectionTile(
                            collection: col,
                            isArabic: isArabic,
                            l10n: l10n,
                            colors: c,
                            onTap: () => _openCollection(context, col),
                          );
                        },
                        childCount: lib.collections.length,
                      ),
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
              ],
            ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HadithOfDayCard extends StatelessWidget {
  const _HadithOfDayCard({
    required this.hadith,
    required this.collection,
    required this.isArabic,
    required this.arabicFontFamily,
    required this.l10n,
  });

  final SunnahHadith hadith;
  final SunnahCollectionMeta? collection;
  final bool isArabic;
  final String arabicFontFamily;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final c = context.noor;
    final colName = collection?.nameFor(isArabic) ?? hadith.collectionId;
    final body = isArabic || hadith.textEn.isEmpty
        ? hadith.textAr
        : hadith.textEn;
    final localizedGrade = SunnahGradeAnalyzer.localizeGrade(
      hadith.grade,
      isArabic: isArabic,
    );

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [Color(0xFF071A29), Color(0xFF0E2D45)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: NoorColors.warmPaleGold.withValues(alpha: 0.28),
          ),
        ),
        child: InkWell(
          onTap: collection == null || collection!.sections.isEmpty
              ? null
              : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SunnahSectionReaderScreen(
                        collection: collection!,
                        section: collection!.sections.firstWhere(
                          (s) => s.number == hadith.sectionNumber,
                          orElse: () => collection!.sections.first,
                        ),
                      ),
                    ),
                  ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: NoorColors.warmPaleGold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          l10n.hadithOfTheDay,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: NoorColors.warmPaleGold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: l10n.copy,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(
                            text:
                                '${hadith.textAr}\n— $colName (${hadith.hadithNumber})',
                          ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.copied)),
                        );
                      },
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: 18,
                        color: NoorColors.warmPaleGold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Directionality(
                  textDirection:
                      isArabic ? TextDirection.rtl : TextDirection.ltr,
                  child: Text(
                    body,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: isArabic ? arabicFontFamily : 'Inter',
                      fontSize: isArabic ? 15 : 13.5,
                      height: 1.75,
                      color: const Color(0xFFFAF6EE),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '$colName • ${l10n.hadithNumberLabel(hadith.hadithNumber)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: NoorColors.warmPaleGold.withValues(alpha: 0.9),
                  ),
                ),
                if (localizedGrade.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      localizedGrade,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: c.isDark
                            ? const Color(0xFFB8C2CC)
                            : const Color(0xFFD5DFE8),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CollectionTile extends StatelessWidget {
  const _CollectionTile({
    required this.collection,
    required this.isArabic,
    required this.l10n,
    required this.colors,
    required this.onTap,
  });

  final SunnahCollectionMeta collection;
  final bool isArabic;
  final AppLocalizations l10n;
  final NoorColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeText = collection.fullyBundled
        ? l10n.offlineReady
        : l10n.booksCount(collection.sections.length);
    final metaLine = collection.hadithCount > 0
        ? '${collection.authorFor(isArabic)} • ${l10n.hadithsCount(collection.hadithCount)}'
        : collection.authorFor(isArabic);

    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: colors.highlightChip,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      collection.source == 'local_azkar'
                          ? Icons.auto_awesome_rounded
                          : Icons.auto_stories_rounded,
                      size: 18,
                      color: colors.onHighlightChip,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: collection.fullyBundled
                              ? colors.success.withValues(alpha: 0.16)
                              : colors.surfaceVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badgeText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: collection.fullyBundled
                                ? colors.success
                                : colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    collection.nameFor(isArabic),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    metaLine,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: colors.textSecondary,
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

class SunnahCollectionScreen extends ConsumerStatefulWidget {
  const SunnahCollectionScreen({super.key, required this.collection});

  final SunnahCollectionMeta collection;

  @override
  ConsumerState<SunnahCollectionScreen> createState() =>
      _SunnahCollectionScreenState();
}

class _SunnahCollectionScreenState
    extends ConsumerState<SunnahCollectionScreen> {
  final TextEditingController _filterCtrl = TextEditingController();
  String _filter = '';

  @override
  void dispose() {
    _filterCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final isArabic = ref.watch(settingsProvider).isArabic;
    final col = widget.collection;

    final normQ = ArabicNormalizer.normalize(_filter);
    final lowerQ = _filter.trim().toLowerCase();
    final sections = col.sections.where((s) {
      if (lowerQ.isEmpty) return true;
      return ArabicNormalizer.normalize(s.titleAr).contains(normQ) ||
          s.titleEn.toLowerCase().contains(lowerQ) ||
          '${s.number}' == lowerQ;
    }).toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(col.nameFor(isArabic)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: c.divider),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          // Sunnah.com-style collection summary card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: c.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: c.highlightChip,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.library_books_rounded,
                            color: c.onHighlightChip,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                col.authorFor(isArabic),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${l10n.booksCount(col.sections.length)} • ${l10n.hadithsCount(col.hadithCount)}',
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
                      ],
                    ),
                    if (col.introFor(isArabic).isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        col.introFor(isArabic),
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.55,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          // Chapter filter search bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: TextField(
                controller: _filterCtrl,
                inputFormatters: [LengthLimitingTextInputFormatter(80)],
                onChanged: (v) => setState(() => _filter = v),
                decoration: InputDecoration(
                  hintText: l10n.filterChaptersHint,
                  prefixIcon: Icon(Icons.search_rounded, color: c.accent),
                  suffixIcon: _filter.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _filterCtrl.clear();
                            setState(() => _filter = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: c.card,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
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
          if (sections.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  l10n.searchNoResults,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.textSecondary),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              sliver: SliverList.separated(
                itemCount: sections.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final sec = sections[i];
                  return Material(
                    color: c.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: c.divider),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: c.highlightChip,
                        foregroundColor: c.onHighlightChip,
                        radius: 18,
                        child: Text(
                          '${sec.number}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      title: Text(
                        sec.titleFor(isArabic),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        [
                          if (isArabic &&
                              sec.titleEn.isNotEmpty &&
                              sec.titleEn != sec.titleAr)
                            sec.titleEn,
                          if (sec.firstHadith > 0 && sec.lastHadith > 0)
                            '${sec.firstHadith} – ${sec.lastHadith}',
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: c.textMuted),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (sec.isOffline)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: Icon(
                                Icons.offline_pin_rounded,
                                size: 18,
                                color: c.success,
                              ),
                            ),
                          Icon(Icons.chevron_right_rounded, color: c.textMuted),
                        ],
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SunnahSectionReaderScreen(
                            collection: col,
                            section: sec,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class SunnahSectionReaderScreen extends ConsumerStatefulWidget {
  const SunnahSectionReaderScreen({
    super.key,
    required this.collection,
    required this.section,
  });

  final SunnahCollectionMeta collection;
  final SunnahSectionMeta section;

  @override
  ConsumerState<SunnahSectionReaderScreen> createState() =>
      _SunnahSectionReaderScreenState();
}

class _SunnahSectionReaderScreenState
    extends ConsumerState<SunnahSectionReaderScreen> {
  final TextEditingController _filterCtrl = TextEditingController();
  _HadithViewLang _viewLang = _HadithViewLang.both;
  _GradeFilter _gradeFilter = _GradeFilter.all;
  String _query = '';
  Future<List<SunnahHadith>>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _filterCtrl.dispose();
    super.dispose();
  }

  void _load() {
    setState(() {
      _future = SunnahRepository.loadSection(
        collectionId: widget.collection.id,
        sectionNumber: widget.section.number,
        collection: widget.collection,
        section: widget.section,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final isArabic = settings.isArabic;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.section.titleFor(isArabic)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(54),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: SegmentedButton<_HadithViewLang>(
                  segments: [
                    ButtonSegment(
                      value: _HadithViewLang.arabic,
                      label: Text(l10n.langArabic),
                    ),
                    ButtonSegment(
                      value: _HadithViewLang.english,
                      label: const Text('English'),
                    ),
                    ButtonSegment(
                      value: _HadithViewLang.both,
                      label: Text(l10n.tafsirBoth),
                    ),
                  ],
                  selected: {_viewLang},
                  onSelectionChanged: (sel) =>
                      setState(() => _viewLang = sel.first),
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: c.highlightChip,
                    selectedForegroundColor: c.onHighlightChip,
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(0, 38),
                  ),
                ),
              ),
              Divider(height: 1, color: c.divider),
            ],
          ),
        ),
      ),
      body: FutureBuilder<List<SunnahHadith>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: c.accent),
            );
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.wifi_off_rounded, size: 48, color: c.textMuted),
                    const SizedBox(height: 12),
                    Text(
                      l10n.sunnahOfflineChapterError,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(l10n.retryBtn),
                    ),
                  ],
                ),
              ),
            );
          }
          final allHadiths = snap.data ?? const [];
          final sahihCount = allHadiths
              .where((h) => h.gradeCategory == SunnahGradeCategory.sahih)
              .length;
          final hasanCount = allHadiths
              .where((h) => h.gradeCategory == SunnahGradeCategory.hasan)
              .length;
          final daifCount = allHadiths
              .where((h) =>
                  h.gradeCategory == SunnahGradeCategory.daif ||
                  h.gradeCategory == SunnahGradeCategory.mawdu)
              .length;
          final showGradeFilter = sahihCount > 0 || hasanCount > 0 || daifCount > 0;

          final normQ = ArabicNormalizer.normalize(_query);
          final lowerQ = _query.trim().toLowerCase();
          final filtered = allHadiths.where((h) {
            final matchesGrade = switch (_gradeFilter) {
              _GradeFilter.all => true,
              _GradeFilter.sahih =>
                h.gradeCategory == SunnahGradeCategory.sahih,
              _GradeFilter.hasan =>
                h.gradeCategory == SunnahGradeCategory.hasan,
              _GradeFilter.daif =>
                h.gradeCategory == SunnahGradeCategory.daif ||
                    h.gradeCategory == SunnahGradeCategory.mawdu,
            };
            if (!matchesGrade) return false;
            if (lowerQ.isEmpty) return true;
            return '${h.hadithNumber}' == lowerQ ||
                '${h.effectiveInBookHadith}' == lowerQ ||
                ArabicNormalizer.normalize(h.textAr).contains(normQ) ||
                h.textEn.toLowerCase().contains(lowerQ) ||
                h.narratorEn.toLowerCase().contains(lowerQ);
          }).toList(growable: false);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: CustomScrollView(
                cacheExtent: 500,
                slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _filterCtrl,
                        inputFormatters: [LengthLimitingTextInputFormatter(80)],
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: l10n.filterHadithsHint,
                          prefixIcon:
                              Icon(Icons.search_rounded, color: c.accent),
                          suffixIcon: _query.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () {
                                    _filterCtrl.clear();
                                    setState(() => _query = '');
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: c.card,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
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
                      if (showGradeFilter) ...[
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterChip(
                                label: '${l10n.gradeAll} (${allHadiths.length})',
                                selected: _gradeFilter == _GradeFilter.all,
                                color: c.accent,
                                onSelected: () => setState(
                                  () => _gradeFilter = _GradeFilter.all,
                                ),
                              ),
                              if (sahihCount > 0) ...[
                                const SizedBox(width: 6),
                                _FilterChip(
                                  label: '${l10n.gradeSahih} ($sahihCount)',
                                  selected: _gradeFilter == _GradeFilter.sahih,
                                  color: c.success,
                                  onSelected: () => setState(
                                    () => _gradeFilter = _GradeFilter.sahih,
                                  ),
                                ),
                              ],
                              if (hasanCount > 0) ...[
                                const SizedBox(width: 6),
                                _FilterChip(
                                  label: '${l10n.gradeHasan} ($hasanCount)',
                                  selected: _gradeFilter == _GradeFilter.hasan,
                                  color: const Color(0xFF2B8A78),
                                  onSelected: () => setState(
                                    () => _gradeFilter = _GradeFilter.hasan,
                                  ),
                                ),
                              ],
                              if (daifCount > 0) ...[
                                const SizedBox(width: 6),
                                _FilterChip(
                                  label: '${l10n.gradeDaif} ($daifCount)',
                                  selected: _gradeFilter == _GradeFilter.daif,
                                  color: c.warning,
                                  onSelected: () => setState(
                                    () => _gradeFilter = _GradeFilter.daif,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (filtered.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      l10n.searchNoResults,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.textSecondary),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  sliver: SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => _HadithCard(
                      hadith: filtered[i],
                      collectionName: widget.collection.nameFor(isArabic),
                      viewLang: _viewLang,
                      fontScale: settings.fontScale,
                      arabicFontFamily: settings.arabicFont.fontFamily,
                    ),
                  ),
                ),
            ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.noor;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : c.textPrimary,
        ),
      ),
      selected: selected,
      selectedColor: color,
      backgroundColor: c.card,
      side: BorderSide(color: selected ? color : c.divider),
      visualDensity: VisualDensity.compact,
      onSelected: (_) => onSelected(),
    );
  }
}

Color _gradeColor(SunnahGradeCategory category, NoorColors c) {
  return switch (category) {
    SunnahGradeCategory.sahih => c.success,
    SunnahGradeCategory.hasan => const Color(0xFF2B8A78),
    SunnahGradeCategory.daif => c.warning,
    SunnahGradeCategory.mawdu => const Color(0xFFD14343),
    SunnahGradeCategory.unknown => c.textSecondary,
  };
}

class _HadithCard extends ConsumerWidget {
  const _HadithCard({
    required this.hadith,
    required this.collectionName,
    required this.viewLang,
    required this.fontScale,
    required this.arabicFontFamily,
  });

  final SunnahHadith hadith;
  final String collectionName;
  final _HadithViewLang viewLang;
  final double fontScale;
  final String arabicFontFamily;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.noor;
    final l10n = AppLocalizations.of(context);
    final isArabic = ref.watch(settingsProvider).isArabic;
    final bookmarks = ref.watch(sunnahBookmarksProvider);
    final saved = bookmarks.any((h) => h.uniqueKey == hadith.uniqueKey);
    final gradeTint = _gradeColor(hadith.gradeCategory, c);
    final primaryGradeText = SunnahGradeAnalyzer.localizeGrade(
      hadith.grade,
      isArabic: isArabic,
    );

    return Material(
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: saved ? c.accent.withValues(alpha: 0.6) : c.divider,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: c.highlightChip,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$collectionName • ${hadith.hadithNumber}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: c.onHighlightChip,
                          ),
                        ),
                      ),
                      if (primaryGradeText.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: gradeTint.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            primaryGradeText,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: gradeTint,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.bookmark,
                  constraints:
                      const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                  onPressed: () => ref
                      .read(sunnahBookmarksProvider.notifier)
                      .toggleBookmark(hadith),
                  icon: Icon(
                    saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: saved ? c.accent : c.textMuted,
                  ),
                ),
              ],
            ),
            if (viewLang == _HadithViewLang.arabic ||
                viewLang == _HadithViewLang.both) ...[
              const SizedBox(height: 12),
              Directionality(
                textDirection: TextDirection.rtl,
                child: SelectableText(
                  hadith.textAr,
                  style: TextStyle(
                    fontFamily: arabicFontFamily,
                    fontSize: 16.5 * fontScale,
                    height: 1.9,
                    color: c.textPrimary,
                  ),
                ),
              ),
            ],
            if ((hadith.textEn.isNotEmpty || hadith.narratorEn.isNotEmpty) &&
                (viewLang == _HadithViewLang.english ||
                    viewLang == _HadithViewLang.both)) ...[
              if (viewLang == _HadithViewLang.both)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: c.divider),
                )
              else
                const SizedBox(height: 12),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hadith.narratorEn.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          hadith.narratorEn,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5 * fontScale,
                            fontWeight: FontWeight.w700,
                            color: c.accent,
                          ),
                        ),
                      ),
                    if (hadith.textEn.isNotEmpty)
                      SelectableText(
                        hadith.textEn,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14 * fontScale,
                          height: 1.65,
                          color: c.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            // Sunnah.com-style Hadith Analysis & Reference Table
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.surfaceVariant.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.verified_outlined, size: 15, color: c.accent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.hadithAnalysisTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _AnalysisRow(
                    label: l10n.hadithReferenceLabel,
                    value: '$collectionName ${hadith.hadithNumber}',
                    colors: c,
                  ),
                  const SizedBox(height: 4),
                  _AnalysisRow(
                    label: l10n.hadithInBookLabel,
                    value: l10n.hadithInBookRef(
                      hadith.bookRef,
                      hadith.effectiveInBookHadith,
                    ),
                    colors: c,
                  ),
                  if (hadith.grades.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Divider(height: 1, color: c.divider),
                    ),
                    Text(
                      l10n.hadithScholarsLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final sg in hadith.grades)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: _AnalysisRow(
                          label: SunnahGradeAnalyzer.localizeScholar(
                            sg.scholar,
                            isArabic: isArabic,
                          ),
                          value: SunnahGradeAnalyzer.localizeGrade(
                            sg.grade,
                            isArabic: isArabic,
                          ),
                          valueColor: _gradeColor(
                            SunnahGradeAnalyzer.classify(sg.grade),
                            c,
                          ),
                          colors: c,
                        ),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () {
                    final enFull = [
                      if (hadith.narratorEn.isNotEmpty) hadith.narratorEn,
                      if (hadith.textEn.isNotEmpty) hadith.textEn,
                    ].join('\n');
                    final fullText = enFull.isNotEmpty
                        ? '${hadith.textAr}\n\n$enFull\n— $collectionName #${hadith.hadithNumber}'
                        : '${hadith.textAr}\n— $collectionName #${hadith.hadithNumber}';
                    Clipboard.setData(ClipboardData(text: fullText));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.copied)),
                    );
                  },
                  icon: Icon(Icons.copy_rounded, size: 16, color: c.accent),
                  label: Text(l10n.copy),
                ),
                TextButton.icon(
                  onPressed: () {
                    final enFull = [
                      if (hadith.narratorEn.isNotEmpty) hadith.narratorEn,
                      if (hadith.textEn.isNotEmpty) hadith.textEn,
                    ].join('\n');
                    final fullText = enFull.isNotEmpty
                        ? '${hadith.textAr}\n\n$enFull\n— $collectionName #${hadith.hadithNumber}'
                        : '${hadith.textAr}\n— $collectionName #${hadith.hadithNumber}';
                    SharePlus.instance.share(ShareParams(text: fullText));
                  },
                  icon: Icon(Icons.share_rounded, size: 16, color: c.accent),
                  label: Text(l10n.share),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalysisRow extends StatelessWidget {
  const _AnalysisRow({
    required this.label,
    required this.value,
    required this.colors,
    this.valueColor,
  });

  final String label;
  final String value;
  final NoorColors colors;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: colors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 11,
              color: valueColor ?? colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _SavedHadithsScreen extends ConsumerWidget {
  const _SavedHadithsScreen({required this.library});

  final SunnahLibrary? library;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final saved = ref.watch(sunnahBookmarksProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.sunnahSavedHadiths),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: c.divider),
        ),
      ),
      body: saved.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.noBookmarks,
                  style: TextStyle(color: c.textSecondary),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: saved.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final h = saved[i];
                final col = library?.collectionById(h.collectionId);
                return _HadithCard(
                  hadith: h,
                  collectionName:
                      col?.nameFor(settings.isArabic) ?? h.collectionId,
                  viewLang: _HadithViewLang.both,
                  fontScale: settings.fontScale,
                  arabicFontFamily: settings.arabicFont.fontFamily,
                );
              },
            ),
    );
  }
}
