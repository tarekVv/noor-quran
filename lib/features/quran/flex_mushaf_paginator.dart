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

/// Fast pure-Dart flex-reflow paginator for the entire 6,236-ayah Quran.
///
/// When the user enlarges or shrinks the Quran font size (`quranFontScale != 1.0`),
/// overflowing verses cleanly carry onto subsequent pages instead of overflowing
/// or scrolling inside a single fixed page.
abstract final class FlexMushafPaginator {
  static final RegExp _combiningMarks = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u08D4-\u08FF]',
  );

  static List<Ayah>? _allAyahsCache;
  static final Map<String, FlexPaginationResult> _resultCache = {};

  /// Ensures all 6,236 ayahs are loaded once and cached in memory.
  static Future<List<Ayah>> ensureLoaded() async {
    final cached = _allAyahsCache;
    if (cached != null && cached.isNotEmpty) return cached;
    final loaded = await Quran.ayahs();
    _allAyahsCache = loaded;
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
    if (isEndMark) {
      return fontSize * 1.15;
    }
    var baseWeight = 0.0;
    final stripped = text.replaceAll(_combiningMarks, '');
    for (final rune in stripped.runes) {
      final ch = String.fromCharCode(rune);
      // Narrow vertical glyphs (alif, lam, etc.) vs wide glyphs (sin, sad, mim, etc.).
      if (ch == 'ا' || ch == 'ٱ' || ch == 'أ' || ch == 'إ' || ch == 'آ' || ch == 'ل' || ch == 'ر' || ch == 'ز' || ch == 'و') {
        baseWeight += 0.30;
      } else if (ch == 'س' || ch == 'ش' || ch == 'ص' || ch == 'ض' || ch == 'ط' || ch == 'ظ') {
        baseWeight += 0.62;
      } else if (ch == 'ى' || ch == 'ي' || ch == 'ئ' || ch == 'ن' || ch == 'ب' || ch == 'ت' || ch == 'ث') {
        baseWeight += 0.38;
      } else {
        baseWeight += 0.48;
      }
    }
    return math.max(fontSize * 0.42, baseWeight * fontSize * 1.05);
  }

  static List<FlexToken> _tokensForAyah(Ayah ayah) {
    final out = <FlexToken>[];
    final text = ayah.text;
    var at = 0;
    while (at < text.length) {
      if (text[at] == ' ') {
        at++;
        continue;
      }
      var end = at;
      while (end < text.length && text[end] != ' ') {
        end++;
      }
      out.add(
        FlexToken(
          ayah: ayah,
          text: text.substring(at, end),
          isEndMark: false,
          charStart: at,
        ),
      );
      at = end;
    }
    out.add(
      FlexToken(
        ayah: ayah,
        text: toArabicNumerals(ayah.number),
        isEndMark: true,
      ),
    );
    return out;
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
    final s = fontScale.clamp(0.75, 1.70);
    final cacheKey = '${w.round()}x${h.round()}@${(s * 100).round()}#${ayahs.length}';
    final cached = _resultCache[cacheKey];
    if (cached != null) return cached;

    // Base font scales smoothly with viewport width and matches Madinah density at 1.0x.
    final baseFont = (w / 15.6).clamp(18.5, 25.5);
    final fontSize = (baseFont * s).clamp(14.0, 44.0);
    final linePitch = fontSize * 1.98;
    final spaceW = fontSize * 0.30;
    final maxLineW = w * 0.90;
    final maxLinesPerPage = math.max(4, (h / linePitch).floor());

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
      for (final tok in line.tokens) {
        ayahToPageIdx.putIfAbsent(tok.ayah.id, () => pageIdx);
      }
    }

    void flushVerseLine(Ayah fallbackAnchor, {bool centered = false}) {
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

    for (final ayah in ayahs) {
      if (ayah.number == 1) {
        flushVerseLine(ayah, centered: true);
        // Reserve room so a Surah header is never stranded alone on the bottom line.
        final needed = (ayah.surah != 1 && ayah.surah != 9) ? 3 : 2;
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

      final tokens = _tokensForAyah(ayah);
      for (final tok in tokens) {
        final tw = estimateTokenWidth(tok.text, fontSize, tok.isEndMark);
        final nextW = curLineTokens.isEmpty ? tw : curLineWidth + spaceW + tw;
        if (curLineTokens.isNotEmpty && nextW > maxLineW) {
          flushVerseLine(tok.ayah);
        }
        curLineTokens.add(tok);
        curLineWidth = curLineTokens.length == 1 ? tw : curLineWidth + spaceW + tw;
      }
    }

    if (ayahs.isNotEmpty) {
      flushVerseLine(ayahs.last, centered: true);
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
  static void clearCache() => _resultCache.clear();
}
