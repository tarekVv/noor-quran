import 'dart:math' as math;

import 'package:mushaf_text/mushaf_text.dart';

/// Kind of line inside a flex-reflowed Mushaf page.
enum FlexLineKind { surahBanner, basmalah, verse }

/// A single word token (or end-of-ayah rosette) placed inside a [FlexLine].
class FlexToken {
  const FlexToken({
    required this.ayah,
    required this.text,
    required this.isEndMark,
    this.charStart = -1,
  });

  final Ayah ayah;
  final String text;
  final bool isEndMark;
  final int charStart;
}

/// One laid-out horizontal line on a flex-reflowed Mushaf page.
class FlexLine {
  const FlexLine({
    required this.kind,
    this.surahNumber,
    this.tokens = const [],
    this.centered = false,
  });

  final FlexLineKind kind;
  final int? surahNumber;
  final List<FlexToken> tokens;
  final bool centered;
}

/// One screen-fitting page produced by [FlexMushafPaginator].
class FlexPageSlice {
  const FlexPageSlice({
    required this.pageNumber,
    required this.lines,
    required this.firstAyah,
    required this.madinahPage,
    required this.surahNumber,
    required this.juzNumber,
  });

  final int pageNumber; // 1-indexed within flex pagination
  final List<FlexLine> lines;
  final Ayah firstAyah;
  final int madinahPage;
  final int surahNumber;
  final int juzNumber;
}

/// Result of paginating all 6,236 Quran ayahs for a specific viewport & font scale.
class FlexPaginationResult {
  FlexPaginationResult({
    required this.pages,
    required this.fontSize,
    required this.linePitch,
    required this.ayahToPageIndex,
    required this.madinahPageToFlexIndex,
  });

  final List<FlexPageSlice> pages;
  final double fontSize;
  final double linePitch;
  final Map<int, int> ayahToPageIndex;
  final Map<int, int> madinahPageToFlexIndex;

  int get pageCount => pages.length;

  int pageIndexForAyahId(int ayahId) {
    final idx = ayahToPageIndex[ayahId];
    if (idx != null) return idx.clamp(0, math.max(0, pages.length - 1));
    return 0;
  }

  int pageIndexForMadinahPage(int madinahPage) {
    final direct = madinahPageToFlexIndex[madinahPage];
    if (direct != null) return direct.clamp(0, math.max(0, pages.length - 1));
    for (var i = 0; i < pages.length; i++) {
      if (pages[i].madinahPage >= madinahPage) return i;
    }
    return math.max(0, pages.length - 1);
  }
}

typedef _WeightedToken = ({FlexToken token, double weight});
typedef _PretokenizedAyah = ({Ayah ayah, List<_WeightedToken> tokens});

/// Fast pure-Dart flex-reflow paginator for the entire 6,236-ayah Quran.
///
/// Pre-tokenizes all ayahs once with a zero-RegExp UTF-16 code-unit estimator
/// so switching font scales re-paginates all 6,236 ayahs in a few milliseconds
/// with zero garbage-collection jank.
abstract final class FlexMushafPaginator {
  static List<Ayah>? _allAyahsCache;
  static List<_PretokenizedAyah>? _pretokenizedCache;
  static String? _pretokenizedKey;
  static final Map<String, FlexPaginationResult> _resultCache = {};

  static bool _isCombiningOrTatweel(int cu) {
    return (cu >= 0x0610 && cu <= 0x061A) ||
        (cu >= 0x064B && cu <= 0x065F) ||
        cu == 0x0670 ||
        (cu >= 0x06D6 && cu <= 0x06ED) ||
        cu == 0x0640 ||
        (cu >= 0x08D4 && cu <= 0x08FF);
  }

  /// Zero-RegExp normalized glyph width ratio relative to `fontSize`.
  static double _normalizedTokenWeight(String text, bool isEndMark) {
    if (isEndMark) return 1.15;
    var baseWeight = 0.0;
    final units = text.codeUnits;
    for (var i = 0; i < units.length; i++) {
      final cu = units[i];
      if (_isCombiningOrTatweel(cu)) continue;
      // Narrow vertical glyphs: ا ٱ أ إ آ ل ر ز و
      if (cu == 0x0627 ||
          cu == 0x0671 ||
          cu == 0x0623 ||
          cu == 0x0625 ||
          cu == 0x0622 ||
          cu == 0x0644 ||
          cu == 0x0631 ||
          cu == 0x0632 ||
          cu == 0x0648) {
        baseWeight += 0.30;
      } else if (cu == 0x0633 ||
          cu == 0x0634 ||
          cu == 0x0635 ||
          cu == 0x0636 ||
          cu == 0x0637 ||
          cu == 0x0638) {
        // Wide glyphs: س ش ص ض ط ظ
        baseWeight += 0.62;
      } else if (cu == 0x0649 ||
          cu == 0x064A ||
          cu == 0x0626 ||
          cu == 0x0646 ||
          cu == 0x0628 ||
          cu == 0x062A ||
          cu == 0x062B) {
        // Medium-narrow glyphs: ى ي ئ ن ب ت ث
        baseWeight += 0.38;
      } else {
        baseWeight += 0.48;
      }
    }
    final scaled = baseWeight * 1.05;
    return scaled < 0.42 ? 0.42 : scaled;
  }

  static List<_PretokenizedAyah> _getPretokenized(List<Ayah> ayahs) {
    if (ayahs.isEmpty) return const [];
    final key = '${ayahs.length}:${ayahs.first.id}:${ayahs.last.id}';
    final cached = _pretokenizedCache;
    if (cached != null && _pretokenizedKey == key) return cached;

    final built = List<_PretokenizedAyah>.generate(
      ayahs.length,
      (idx) {
        final ayah = ayahs[idx];
        final tokens = <_WeightedToken>[];
        final text = ayah.text;
        final len = text.length;
        var at = 0;
        while (at < len) {
          if (text.codeUnitAt(at) == 0x20) {
            at++;
            continue;
          }
          var end = at;
          while (end < len && text.codeUnitAt(end) != 0x20) {
            end++;
          }
          final word = text.substring(at, end);
          tokens.add((
            token: FlexToken(
              ayah: ayah,
              text: word,
              isEndMark: false,
              charStart: at,
            ),
            weight: _normalizedTokenWeight(word, false),
          ));
          at = end;
        }
        final endText = toArabicNumerals(ayah.number);
        tokens.add((
          token: FlexToken(
            ayah: ayah,
            text: endText,
            isEndMark: true,
          ),
          weight: _normalizedTokenWeight(endText, true),
        ));
        return (ayah: ayah, tokens: tokens);
      },
      growable: false,
    );
    _pretokenizedCache = built;
    _pretokenizedKey = key;
    return built;
  }

  /// Ensures all 6,236 ayahs are loaded once, pre-tokenized, and cached.
  static Future<List<Ayah>> ensureLoaded() async {
    final cached = _allAyahsCache;
    if (cached != null && cached.isNotEmpty) return cached;
    final loaded = await Quran.ayahs();
    _allAyahsCache = loaded;
    _getPretokenized(loaded);
    return loaded;
  }

  /// Synchronous fast path returning paginated results immediately when the
  /// full 6,236-ayah cache is already warm, or `null` if still loading.
  static FlexPaginationResult? paginateIfReady({
    required double usableWidth,
    required double usableHeight,
    required double fontScale,
  }) {
    final cached = _allAyahsCache;
    if (cached == null || cached.isEmpty) return null;
    return paginateSync(
      ayahs: cached,
      usableWidth: usableWidth,
      usableHeight: usableHeight,
      fontScale: fontScale,
    );
  }

  /// Estimates the rendered advance width of a single Arabic Uthmani word at
  /// [fontSize] using base-glyph count (ignoring zero-width combining marks).
  static double estimateTokenWidth(String text, double fontSize, bool isEndMark) {
    return _normalizedTokenWeight(text, isEndMark) * fontSize;
  }

  /// Paginates all 6,236 ayahs to fit cleanly inside [usableWidth] × [usableHeight]
  /// at [fontScale], caching by quantized `(width, height, scale)`.
  static Future<FlexPaginationResult> paginate({
    required double usableWidth,
    required double usableHeight,
    required double fontScale,
  }) async {
    final ayahs = await ensureLoaded();
    return paginateSync(
      ayahs: ayahs,
      usableWidth: usableWidth,
      usableHeight: usableHeight,
      fontScale: fontScale,
    );
  }

  /// Synchronous variant used by tests and once [ensureLoaded] has completed.
  static FlexPaginationResult paginateSync({
    required List<Ayah> ayahs,
    required double usableWidth,
    required double usableHeight,
    required double fontScale,
  }) {
    final w = usableWidth.clamp(220.0, 900.0);
    final h = usableHeight.clamp(260.0, 1400.0);
    final s = fontScale.clamp(0.75, 2.50);
    final qW = (w / 8.0).round() * 8;
    final qH = (h / 8.0).round() * 8;
    final qS = (s * 100.0).round();
    final cacheKey = '${qW}x$qH@$qS#${ayahs.length}';
    final cached = _resultCache[cacheKey];
    if (cached != null) return cached;

    final pretokenized = _getPretokenized(ayahs);

    // Base font scales smoothly with viewport width and yields large, readable Uthmani text.
    final baseFont = (w / 13.8).clamp(21.0, 30.0);
    final fontSize = (baseFont * s).clamp(14.0, 64.0);
    final linePitch = fontSize * 1.95;
    final spaceW = fontSize * 0.30;
    final maxLineW = w * 0.90;
    final maxLinesPerPage = math.max(2, ((h - 6.0) / linePitch).floor());

    final pages = <FlexPageSlice>[];
    final ayahToPageIdx = <int, int>{};
    final madinahToFlexIdx = <int, int>{};

    var curPageLines = <FlexLine>[];
    Ayah? curPageFirstAyah;
    var curLineTokens = <FlexToken>[];
    var curLineWidth = 0.0;

    void flushPage() {
      if (curPageLines.isEmpty || curPageFirstAyah == null) return;
      final first = curPageFirstAyah!;
      final pageIdx = pages.length;
      pages.add(
        FlexPageSlice(
          pageNumber: pageIdx + 1,
          lines: curPageLines,
          firstAyah: first,
          madinahPage: first.page,
          surahNumber: first.surah,
          juzNumber: first.juz,
        ),
      );
      madinahToFlexIdx.putIfAbsent(first.page, () => pageIdx);
      curPageLines = <FlexLine>[];
      curPageFirstAyah = null;
    }

    void pushLine(FlexLine line, Ayah anchor) {
      if (curPageLines.length >= maxLinesPerPage) {
        flushPage();
      }
      final pageIdx = pages.length;
      curPageFirstAyah ??= anchor;
      curPageLines.add(line);
      madinahToFlexIdx.putIfAbsent(anchor.page, () => pageIdx);
      final tokens = line.tokens;
      for (var i = 0; i < tokens.length; i++) {
        ayahToPageIdx.putIfAbsent(tokens[i].ayah.id, () => pageIdx);
      }
    }

    void flushVerseLine({bool centered = false}) {
      if (curLineTokens.isEmpty) return;
      pushLine(
        FlexLine(
          kind: FlexLineKind.verse,
          tokens: curLineTokens,
          centered: centered,
        ),
        curLineTokens.first.ayah,
      );
      curLineTokens = <FlexToken>[];
      curLineWidth = 0.0;
    }

    for (var aIdx = 0; aIdx < pretokenized.length; aIdx++) {
      final entry = pretokenized[aIdx];
      final ayah = entry.ayah;
      if (ayah.number == 1) {
        flushVerseLine(centered: true);
        // Reserve room so a Surah header is never stranded alone on the bottom line.
        final needed = math.min(
          (ayah.surah != 1 && ayah.surah != 9) ? 3 : 2,
          maxLinesPerPage,
        );
        if (curPageLines.isNotEmpty &&
            curPageLines.length + needed > maxLinesPerPage) {
          flushPage();
        }
        pushLine(
          FlexLine(
            kind: FlexLineKind.surahBanner,
            surahNumber: ayah.surah,
            centered: true,
          ),
          ayah,
        );
        if (ayah.surah != 1 && ayah.surah != 9) {
          pushLine(
            const FlexLine(kind: FlexLineKind.basmalah, centered: true),
            ayah,
          );
        }
      }

      final tokens = entry.tokens;
      for (var tIdx = 0; tIdx < tokens.length; tIdx++) {
        final wt = tokens[tIdx];
        final tw = wt.weight * fontSize;
        final nextW = curLineTokens.isEmpty ? tw : curLineWidth + spaceW + tw;
        if (curLineTokens.isNotEmpty && nextW > maxLineW) {
          flushVerseLine();
        }
        curLineTokens.add(wt.token);
        curLineWidth = curLineTokens.length == 1 ? tw : curLineWidth + spaceW + tw;
      }
    }

    if (ayahs.isNotEmpty) {
      flushVerseLine(centered: true);
      flushPage();
    }

    final result = FlexPaginationResult(
      pages: pages,
      fontSize: fontSize,
      linePitch: linePitch,
      ayahToPageIndex: ayahToPageIdx,
      madinahPageToFlexIndex: madinahToFlexIdx,
    );
    if (_resultCache.length > 16) {
      _resultCache.clear();
    }
    _resultCache[cacheKey] = result;
    return result;
  }

  /// Clears memoized pagination cache (useful in tests).
  static void clearCache() {
    _resultCache.clear();
  }
}
