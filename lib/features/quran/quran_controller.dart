import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mushaf_text/mushaf_text.dart';

import '../../core/utils/arabic_normalizer.dart';
import '../settings/settings_controller.dart';

/// Color tag options for bookmarks.
enum BookmarkTag { gold, emerald, sapphire, rose }

@immutable
class QuranBookmark {
  const QuranBookmark({
    required this.ayahId,
    required this.surah,
    required this.ayahNumber,
    required this.page,
    this.tag = BookmarkTag.gold,
    this.note = '',
    required this.createdAtIso,
  });

  final int ayahId;
  final int surah;
  final int ayahNumber;
  final int page;
  final BookmarkTag tag;
  final String note;
  final String createdAtIso;

  Map<String, dynamic> toJson() => {
        'ayahId': ayahId,
        'surah': surah,
        'ayahNumber': ayahNumber,
        'page': page,
        'tag': tag.name,
        'note': note,
        'createdAtIso': createdAtIso,
      };

  static QuranBookmark fromJson(Map<String, dynamic> json) => QuranBookmark(
        ayahId: (json['ayahId'] as num).toInt(),
        surah: (json['surah'] as num).toInt(),
        ayahNumber: (json['ayahNumber'] as num).toInt(),
        page: (json['page'] as num).toInt(),
        tag: BookmarkTag.values.firstWhere(
          (t) => t.name == json['tag'],
          orElse: () => BookmarkTag.gold,
        ),
        note: json['note'] as String? ?? '',
        createdAtIso: json['createdAtIso'] as String? ?? '',
      );
}

@immutable
class SurahMetaLite {
  const SurahMetaLite({
    required this.number,
    required this.nameAr,
    required this.nameEn,
    required this.ayahCount,
    required this.startPage,
    required this.isMeccan,
  });

  final int number;
  final String nameAr;
  final String nameEn;
  final int ayahCount;
  final int startPage;
  final bool isMeccan;
}

/// Medinan surah numbers (traditional Hafs classification).
const Set<int> medinanSurahs = {
  2, 3, 4, 5, 8, 9, 13, 22, 24, 33, 47, 48, 49, 55, 57, 58, 59, 60, 61, 62,
  63, 64, 65, 66, 76, 98, 99, 110,
};

final surahsProvider = Provider<List<SurahMetaLite>>((ref) {
  return Quran.surahs
      .map(
        (s) => SurahMetaLite(
          number: s.number,
          nameAr: s.nameArabic,
          nameEn: s.nameEnglish,
          ayahCount: s.ayahCount,
          startPage: s.startPage,
          isMeccan: !medinanSurahs.contains(s.number),
        ),
      )
      .toList(growable: false);
});

final surahMetaProvider = Provider.family<SurahMetaLite?, int>((ref, number) {
  final list = ref.watch(surahsProvider);
  if (number < 1 || number > list.length) return null;
  return list[number - 1];
});

final allAyahsProvider = FutureProvider<List<Ayah>>((ref) => Quran.ayahs());

final surahAyahsProvider =
    FutureProvider.family<List<Ayah>, int>((ref, surah) {
  return Quran.surahAyahs(surah);
});

/// Pre-normalized in-memory search index across all 6,236 ayahs.
class NormalizedAyahEntry {
  const NormalizedAyahEntry({
    required this.ayah,
    required this.normalizedText,
  });

  final Ayah ayah;
  final String normalizedText;
}

final normalizedAyahIndexProvider =
    FutureProvider<List<NormalizedAyahEntry>>((ref) async {
  final ayahs = await ref.watch(allAyahsProvider.future);
  return ayahs
      .map(
        (a) => NormalizedAyahEntry(
          ayah: a,
          normalizedText: ArabicNormalizer.normalize(a.text),
        ),
      )
      .toList(growable: false);
});

@immutable
class QuranUserState {
  const QuranUserState({
    this.lastReadSurah = 1,
    this.lastReadAyah = 1,
    this.lastReadPage = 1,
    this.bookmarks = const [],
    this.highlightedAyahIds = const {},
    this.recentSearches = const [],
  });

  final int lastReadSurah;
  final int lastReadAyah;
  final int lastReadPage;
  final List<QuranBookmark> bookmarks;
  final Set<int> highlightedAyahIds;
  final List<String> recentSearches;

  bool isBookmarked(int ayahId) => bookmarks.any((b) => b.ayahId == ayahId);

  QuranUserState copyWith({
    int? lastReadSurah,
    int? lastReadAyah,
    int? lastReadPage,
    List<QuranBookmark>? bookmarks,
    Set<int>? highlightedAyahIds,
    List<String>? recentSearches,
  }) {
    return QuranUserState(
      lastReadSurah: lastReadSurah ?? this.lastReadSurah,
      lastReadAyah: lastReadAyah ?? this.lastReadAyah,
      lastReadPage: lastReadPage ?? this.lastReadPage,
      bookmarks: bookmarks ?? this.bookmarks,
      highlightedAyahIds: highlightedAyahIds ?? this.highlightedAyahIds,
      recentSearches: recentSearches ?? this.recentSearches,
    );
  }
}

final quranUserStateProvider =
    NotifierProvider<QuranUserStateController, QuranUserState>(
  QuranUserStateController.new,
);

class QuranUserStateController extends Notifier<QuranUserState> {
  static const _kLastSurah = 'noor.quran.lastSurah';
  static const _kLastAyah = 'noor.quran.lastAyah';
  static const _kLastPage = 'noor.quran.lastPage';
  static const _kBookmarks = 'noor.quran.bookmarks';
  static const _kHighlights = 'noor.quran.highlights';
  static const _kRecent = 'noor.quran.recentSearches';

  @override
  QuranUserState build() {
    final p = ref.read(sharedPreferencesProvider);
    if (p == null) return const QuranUserState();

    List<QuranBookmark> bookmarks = const [];
    final rawB = p.getString(_kBookmarks);
    if (rawB != null && rawB.isNotEmpty) {
      try {
        final list = jsonDecode(rawB) as List<dynamic>;
        bookmarks = list
            .map((e) => QuranBookmark.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    Set<int> highlights = const {};
    final rawH = p.getString(_kHighlights);
    if (rawH != null && rawH.isNotEmpty) {
      try {
        final list = jsonDecode(rawH) as List<dynamic>;
        highlights = list.map((e) => (e as num).toInt()).toSet();
      } catch (_) {}
    }

    final recent = p.getStringList(_kRecent) ?? const <String>[];

    return QuranUserState(
      lastReadSurah: (p.getInt(_kLastSurah) ?? 1).clamp(1, 114),
      lastReadAyah: (p.getInt(_kLastAyah) ?? 1).clamp(1, 286),
      lastReadPage: (p.getInt(_kLastPage) ?? 1).clamp(1, 604),
      bookmarks: bookmarks,
      highlightedAyahIds: highlights,
      recentSearches: recent,
    );
  }

  void setLastRead({
    required int surah,
    required int ayah,
    required int page,
  }) {
    final s = surah.clamp(1, 114);
    final pg = page.clamp(1, 604);
    state = state.copyWith(
      lastReadSurah: s,
      lastReadAyah: ayah,
      lastReadPage: pg,
    );
    final p = ref.read(sharedPreferencesProvider);
    if (p != null) {
      unawaited(p.setInt(_kLastSurah, s));
      unawaited(p.setInt(_kLastAyah, ayah));
      unawaited(p.setInt(_kLastPage, pg));
    }
  }

  void toggleBookmark({
    required Ayah ayah,
    BookmarkTag tag = BookmarkTag.gold,
  }) {
    final exists = state.bookmarks.any((b) => b.ayahId == ayah.id);
    final updated = exists
        ? state.bookmarks.where((b) => b.ayahId != ayah.id).toList()
        : [
            QuranBookmark(
              ayahId: ayah.id,
              surah: ayah.surah,
              ayahNumber: ayah.number,
              page: ayah.page,
              tag: tag,
              createdAtIso: DateTime.now().toIso8601String(),
            ),
            ...state.bookmarks,
          ];
    state = state.copyWith(bookmarks: updated);
    _persistBookmarks();
  }

  void saveBookmarkWithTag({
    required Ayah ayah,
    required BookmarkTag tag,
  }) {
    final filtered =
        state.bookmarks.where((b) => b.ayahId != ayah.id).toList();
    final updated = [
      QuranBookmark(
        ayahId: ayah.id,
        surah: ayah.surah,
        ayahNumber: ayah.number,
        page: ayah.page,
        tag: tag,
        createdAtIso: DateTime.now().toIso8601String(),
      ),
      ...filtered,
    ];
    state = state.copyWith(bookmarks: updated);
    _persistBookmarks();
  }

  void removeBookmark(int ayahId) {
    final updated = state.bookmarks.where((b) => b.ayahId != ayahId).toList();
    state = state.copyWith(bookmarks: updated);
    _persistBookmarks();
  }

  void restoreBookmark(QuranBookmark bm) {
    final updated = [bm, ...state.bookmarks.where((b) => b.ayahId != bm.ayahId)];
    state = state.copyWith(bookmarks: updated);
    _persistBookmarks();
  }

  void restoreBookmarksFromJson(List<dynamic> list) {
    final restored = list
        .map((e) => QuranBookmark.fromJson(e as Map<String, dynamic>))
        .toList();
    state = state.copyWith(bookmarks: restored);
    _persistBookmarks();
  }

  void toggleHighlight(int ayahId) {
    final next = Set<int>.from(state.highlightedAyahIds);
    if (next.contains(ayahId)) {
      next.remove(ayahId);
    } else {
      next.add(ayahId);
    }
    state = state.copyWith(highlightedAyahIds: next);
    unawaited(
      ref.read(sharedPreferencesProvider)?.setString(
            _kHighlights,
            jsonEncode(next.toList()),
          ),
    );
  }

  void addRecentSearch(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final next = [
      trimmed,
      ...state.recentSearches.where((q) => q != trimmed),
    ].take(8).toList();
    state = state.copyWith(recentSearches: next);
    unawaited(
      ref.read(sharedPreferencesProvider)?.setStringList(_kRecent, next),
    );
  }

  void clearRecentSearches() {
    state = state.copyWith(recentSearches: const []);
    unawaited(ref.read(sharedPreferencesProvider)?.remove(_kRecent));
  }

  void _persistBookmarks() {
    unawaited(
      ref.read(sharedPreferencesProvider)?.setString(
            _kBookmarks,
            jsonEncode(state.bookmarks.map((e) => e.toJson()).toList()),
          ),
    );
  }
}

/// First page of each of the 30 Juz (standard Madinah Mushaf).
const List<int> juzStartPages = [
  1, 22, 42, 62, 82, 102, 122, 142, 162, 182,
  202, 222, 242, 262, 282, 302, 322, 342, 362, 382,
  402, 422, 442, 462, 482, 502, 522, 542, 562, 582,
];

/// First page of each of the 60 Hizb.
List<int> get hizbStartPages {
  final pages = <int>[];
  for (var j = 0; j < juzStartPages.length; j++) {
    final start = juzStartPages[j];
    pages.add(start);
    pages.add((start + 10).clamp(1, 604));
  }
  return pages;
}
