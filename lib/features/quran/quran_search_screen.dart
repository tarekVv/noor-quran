import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mushaf_text/mushaf_text.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/arabic_normalizer.dart';
import '../../l10n/app_localizations.dart';
import '../azkar/azkar_controller.dart';
import '../azkar/azkar_models.dart';
import '../azkar/azkar_screen.dart';
import '../settings/settings_controller.dart';
import 'mushaf_reader_screen.dart';
import 'quran_controller.dart';

enum _SearchScope { all, quran, azkar, surahs }

class QuranSearchScreen extends ConsumerStatefulWidget {
  const QuranSearchScreen({super.key});

  @override
  ConsumerState<QuranSearchScreen> createState() => _QuranSearchScreenState();
}

class _QuranSearchScreenState extends ConsumerState<QuranSearchScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  _SearchScope _scope = _SearchScope.all;
  String _query = '';

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  static const int maxQueryLength = 120;

  void _applyQuery(String value) {
    final trimmed = value.trim();
    final capped = trimmed.length > maxQueryLength
        ? trimmed.substring(0, maxQueryLength)
        : trimmed;
    setState(() => _query = capped);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final userState = ref.watch(quranUserStateProvider);
    final surahs = ref.watch(surahsProvider);
    final ayahIndexAsync = ref.watch(normalizedAyahIndexProvider);
    final azkarCatsAsync = ref.watch(azkarCategoriesProvider);

    final normQuery = ArabicNormalizer.normalize(_query);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          child: TextField(
            controller: _inputCtrl,
            autofocus: true,
            textInputAction: TextInputAction.search,
            inputFormatters: [
              LengthLimitingTextInputFormatter(maxQueryLength),
            ],
            decoration: InputDecoration(
              hintText: l10n.searchHint,
              border: InputBorder.none,
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _inputCtrl.clear();
                        _applyQuery('');
                      },
                      icon: const Icon(Icons.close_rounded, size: 20),
                    )
                  : null,
            ),
            onChanged: _applyQuery,
            onSubmitted: (v) {
              _applyQuery(v);
              ref.read(quranUserStateProvider.notifier).addRecentSearch(v);
            },
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Column(
            children: [
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  children: [
                    _scopeChip(_SearchScope.all, l10n.searchScopeAll, c),
                    const SizedBox(width: 8),
                    _scopeChip(_SearchScope.quran, l10n.searchScopeQuran, c),
                    const SizedBox(width: 8),
                    _scopeChip(_SearchScope.surahs, l10n.searchScopeSurahs, c),
                    const SizedBox(width: 8),
                    _scopeChip(_SearchScope.azkar, l10n.searchScopeAzkar, c),
                  ],
                ),
              ),
              Divider(color: c.divider),
            ],
          ),
        ),
      ),
      body: normQuery.isEmpty
          ? _buildRecent(context, userState, l10n, c)
          : _buildResults(
              context,
              normQuery: normQuery,
              isArabic: settings.isArabic,
              surahs: surahs,
              ayahIndexAsync: ayahIndexAsync,
              azkarCatsAsync: azkarCatsAsync,
              l10n: l10n,
              c: c,
            ),
    );
  }

  Widget _scopeChip(_SearchScope scope, String label, NoorColors c) {
    final sel = _scope == scope;
    return ChoiceChip(
      label: Text(label),
      selected: sel,
      selectedColor: c.highlightChip,
      backgroundColor: c.surfaceVariant,
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
        color: sel ? c.onHighlightChip : c.textPrimary,
      ),
      onSelected: (_) => setState(() => _scope = scope),
    );
  }

  Widget _buildRecent(
    BuildContext context,
    QuranUserState userState,
    AppLocalizations l10n,
    NoorColors c,
  ) {
    if (userState.recentSearches.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_rounded, size: 48, color: c.textMuted),
              const SizedBox(height: 10),
              Text(
                l10n.searchTitle,
                style: TextStyle(color: c.textSecondary),
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                l10n.recentSearches,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              TextButton(
                onPressed: () =>
                    ref.read(quranUserStateProvider.notifier).clearRecentSearches(),
                child: Text(l10n.clearHistory),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: userState.recentSearches
                .map(
                  (q) => ActionChip(
                    label: Text(q),
                    onPressed: () {
                      _inputCtrl.text = q;
                      _applyQuery(q);
                    },
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(
    BuildContext context, {
    required String normQuery,
    required bool isArabic,
    required List<SurahMetaLite> surahs,
    required AsyncValue<List<NormalizedAyahEntry>> ayahIndexAsync,
    required AsyncValue<List<AzkarCategory>> azkarCatsAsync,
    required AppLocalizations l10n,
    required NoorColors c,
  }) {
    final settings = ref.watch(settingsProvider);
    final surahHits = (_scope == _SearchScope.all || _scope == _SearchScope.surahs)
        ? surahs.where((s) {
            final nAr = ArabicNormalizer.normalize(s.nameAr);
            final nEn = s.nameEn.toLowerCase();
            return nAr.contains(normQuery) || nEn.contains(normQuery);
          }).toList()
        : const <SurahMetaLite>[];

    final ayahHits = (_scope == _SearchScope.all || _scope == _SearchScope.quran)
        ? (ayahIndexAsync.valueOrNull ?? const <NormalizedAyahEntry>[])
            .where((e) => e.normalizedText.contains(normQuery))
            .take(60)
            .toList()
        : const <NormalizedAyahEntry>[];

    final zikrHits = <({AzkarCategory cat, ZikrItem item})>[];
    if (_scope == _SearchScope.all || _scope == _SearchScope.azkar) {
      for (final cat in azkarCatsAsync.valueOrNull ?? const <AzkarCategory>[]) {
        for (final item in cat.items) {
          if (ArabicNormalizer.normalize(item.text).contains(normQuery) ||
              item.translationEn.toLowerCase().contains(normQuery)) {
            zikrHits.add((cat: cat, item: item));
          }
        }
      }
    }

    if (ayahIndexAsync.isLoading &&
        (_scope == _SearchScope.all || _scope == _SearchScope.quran)) {
      return Center(child: CircularProgressIndicator(color: c.accent));
    }

    final total = surahHits.length + ayahHits.length + zikrHits.length;
    if (total == 0) {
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

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (surahHits.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              l10n.searchScopeSurahs,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: c.accent,
              ),
            ),
          ),
          ...surahHits.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                tileColor: c.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: c.divider),
                ),
                leading: Icon(Icons.menu_book_rounded, color: c.accent),
                title: Text(isArabic ? s.nameAr : s.nameEn),
                subtitle: Text('${l10n.pageLabel} ${s.startPage}'),
                onTap: () {
                  ref
                      .read(quranUserStateProvider.notifier)
                      .addRecentSearch(_query);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          MushafReaderScreen(initialPage: s.startPage),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (ayahHits.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${l10n.searchScopeQuran} (${ayahHits.length})',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: c.accent,
              ),
            ),
          ),
          ...ayahHits.map((entry) {
            final a = entry.ayah;
            final meta = ref.read(surahMetaProvider(a.surah));
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: c.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: c.divider),
                ),
                child: ListTile(
                  title: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      a.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: mushafFontFamily,
                        package: 'mushaf_text',
                        fontSize: 18,
                        height: 1.7,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  subtitle: Text(
                    '${isArabic ? meta?.nameAr : meta?.nameEn} : ${a.number} • ${l10n.pageLabel} ${a.page}',
                    style: TextStyle(fontSize: 12, color: c.accent),
                  ),
                  onTap: () {
                    ref
                        .read(quranUserStateProvider.notifier)
                        .addRecentSearch(_query);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => MushafReaderScreen(initialPage: a.page),
                      ),
                    );
                  },
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
        ],
        if (zikrHits.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${l10n.searchScopeAzkar} (${zikrHits.length})',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: c.accent,
              ),
            ),
          ),
          ...zikrHits.take(30).map(
                (hit) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    tileColor: c.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: c.divider),
                    ),
                    title: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        hit.item.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: settings.arabicFont.fontFamily,
                          fontSize: 14,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    subtitle: Text(hit.cat.titleFor(isArabic)),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ZikrDetailScreen(category: hit.cat),
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ],
    );
  }
}
