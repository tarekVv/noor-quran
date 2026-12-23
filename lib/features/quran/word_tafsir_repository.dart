import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/arabic_normalizer.dart';
import 'tafsir_repository.dart';

/// A single entry from *الميسر في غريب القرآن* (King Fahd Complex, MIT via
/// `meibassam/Quran-Data-JSON`).
class WordMeaningMatch {
  const WordMeaningMatch({
    required this.surah,
    required this.ayah,
    required this.phrase,
    required this.meaning,
    required this.isSameAyah,
  });

  final int surah;
  final int ayah;
  final String phrase;
  final String meaning;
  final bool isSameAyah;
}

/// Combined offline lookup result for a tapped word inside an Ayah:
/// - [exactMatches]: word/phrase meanings from the exact same Ayah
/// - [relatedMatches]: up to 3 cross-Quran meanings sharing the normalized word
/// - [tafsir]: full simplified bilingual tafsir (`التفسير الميسر` + `Al-Mukhtasar`)
class WordLookupResult {
  const WordLookupResult({
    required this.selectedWord,
    required this.normalizedWord,
    required this.exactMatches,
    required this.relatedMatches,
    required this.tafsir,
  });

  final String selectedWord;
  final String normalizedWord;
  final List<WordMeaningMatch> exactMatches;
  final List<WordMeaningMatch> relatedMatches;
  final TafsirEntry tafsir;

  bool get hasDirectMeaning => exactMatches.isNotEmpty;
  bool get hasAnyGharibMatch =>
      exactMatches.isNotEmpty || relatedMatches.isNotEmpty;
}

/// 100% offline repository serving word/phrase meanings from
/// `assets/data/gharib_ar_muyassar.tsv` (`114` surahs, `11,362` entries).
abstract final class WordTafsirRepository {
  static const String _assetPath = 'assets/data/gharib_ar_muyassar.tsv';

  static Map<String, List<WordMeaningMatch>>? _byAyah;
  static Map<String, List<WordMeaningMatch>>? _byNormWord;
  static Future<void>? _loading;

  /// Quranic stop marks, rub' markers, and punctuation stripped when turning an
  /// Uthmani Ayah line into tappable word tokens.
  static final RegExp _nonWordEdge = RegExp(
    r'^[\s﴿﴾\(\)\[\]\{\}.,;:!؟،؛ـ۞۩ۖۗۘۙۚۛۜ\d٠-٩۰-۹]+|'
    r'[\s﴿﴾\(\)\[\]\{\}.,;:!؟،؛ـ۞۩ۖۗۘۙۚۛۜ\d٠-٩۰-۹]+$',
  );

  static final RegExp _uthmaniExtraMarks = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u08D4-\u08FF]',
  );

  static final RegExp _splitWs = RegExp(r'\s+');

  /// Normalizes an Uthmani/standard Arabic word for robust lookup matching
  /// (strips Tashkeel, small alif/dagger alif, waqf signs, tatweel, unifies
  /// Alif/Wasla/Hamza/Ya/Ta-Marbuta).
  static String normalizeQuranWord(String raw) {
    final cleaned = raw
        .replaceAll(_nonWordEdge, '')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ٰ', 'ا') // dagger alif in Uthmani script (e.g. الرَّحْمَـٰنِ)
        .replaceAll(_uthmaniExtraMarks, '');
    return ArabicNormalizer.normalize(cleaned).replaceAll(' ', '');
  }

  /// Strips one common Arabic proclitic (`و`, `ف`, `ب`, `ل`, `ك`, `ال`) so
  /// e.g. `والعالمين` or `بالرحمن` can match `العالمين` or `الرحمن` in Gharib.
  static Set<String> _lookupCandidates(String norm) {
    final cands = <String>{};
    if (norm.isEmpty) return cands;
    cands.add(norm);
    // Remove leading bare alef if dagger-alif doubled or kept.
    if (norm.startsWith('ال') && norm.length > 3) {
      cands.add(norm.substring(2));
    }
    if (norm.length > 3) {
      final first = norm[0];
      if (first == 'و' || first == 'ف' || first == 'ب' || first == 'ك' || first == 'ل') {
        final rest = norm.substring(1);
        cands.add(rest);
        if (rest.startsWith('ال') && rest.length > 3) {
          cands.add(rest.substring(2));
        }
      }
      if (norm.startsWith('لل') && norm.length > 3) {
        cands.add(norm.substring(2));
        cands.add('ال${norm.substring(2)}');
      }
    }
    return cands.where((e) => e.length >= 2).toSet();
  }

  /// Splits an Uthmani Ayah string into tappable word tokens, omitting standalone
  /// waqf marks (`ۖ ۗ ۚ ۛ ۜ ۩ ۞`) and verse numbers.
  static List<String> tokenizeAyahWords(String ayahText) {
    final out = <String>[];
    for (final raw in ayahText.split(_splitWs)) {
      final cleaned = raw.replaceAll(_nonWordEdge, '').trim();
      if (cleaned.isEmpty) continue;
      if (normalizeQuranWord(cleaned).isEmpty) continue;
      out.add(cleaned);
    }
    return out;
  }

  /// Parses `surah\tayah\tphrase\tmeaning` UTF-8 TSV lines into ayah + word indexes.
  static ({
    Map<String, List<WordMeaningMatch>> byAyah,
    Map<String, List<WordMeaningMatch>> byNormWord,
  }) parseTsv(String raw) {
    final byAyah = <String, List<WordMeaningMatch>>{};
    final byNormWord = <String, List<WordMeaningMatch>>{};

    for (final line in raw.split('\n')) {
      if (line.isEmpty) continue;
      final parts = line.split('\t');
      if (parts.length < 4) continue;
      final surah = int.tryParse(parts[0].trim());
      final ayah = int.tryParse(parts[1].trim());
      final phrase = parts[2].trim();
      final meaning = parts.sublist(3).join(' ').trim();
      if (surah == null || ayah == null || phrase.isEmpty || meaning.isEmpty) {
        continue;
      }

      final match = WordMeaningMatch(
        surah: surah,
        ayah: ayah,
        phrase: phrase,
        meaning: meaning,
        isSameAyah: false,
      );
      byAyah.putIfAbsent('$surah:$ayah', () => []).add(match);

      final tokens = tokenizeAyahWords(phrase);
      final seenForLine = <String>{};
      for (final tok in tokens) {
        final norm = normalizeQuranWord(tok);
        if (norm.length < 2) continue;
        for (final cand in _lookupCandidates(norm)) {
          if (seenForLine.add(cand)) {
            byNormWord.putIfAbsent(cand, () => []).add(match);
          }
        }
      }
    }
    return (byAyah: byAyah, byNormWord: byNormWord);
  }

  static Future<void> ensureLoaded() {
    if (_byAyah != null && _byNormWord != null) return Future.value();
    return _loading ??= _loadAll();
  }

  static Future<void> _loadAll() async {
    try {
      final raw = await rootBundle.loadString(_assetPath);
      final parsed = parseTsv(raw);
      _byAyah = parsed.byAyah;
      _byNormWord = parsed.byNormWord;
    } finally {
      _loading = null;
    }
  }

  /// Looks up a single word inside [surah]:[ayah], prioritizing entries from the
  /// same Ayah first, then up to 3 cross-Quran matches, plus the full Tafsir.
  static Future<WordLookupResult> lookupWord({
    required int surah,
    required int ayah,
    required String word,
  }) async {
    await Future.wait([ensureLoaded(), TafsirRepository.ensureLoaded()]);
    final tafsir = await TafsirRepository.forAyah(surah, ayah);
    final norm = normalizeQuranWord(word);
    final cands = _lookupCandidates(norm);

    final exactMatches = <WordMeaningMatch>[];
    final seenExact = <String>{};

    final sameAyahEntries = _byAyah?['$surah:$ayah'] ?? const [];
    for (final e in sameAyahEntries) {
      final phraseTokens = tokenizeAyahWords(e.phrase)
          .map(normalizeQuranWord)
          .where((t) => t.isNotEmpty)
          .toList(growable: false);
      final phraseMatched = phraseTokens.any((pt) {
        if (cands.contains(pt)) return true;
        final pCands = _lookupCandidates(pt);
        return pCands.any(cands.contains);
      });
      // Also handle light stem substring when word >= 3 chars (e.g. dagger alif differences).
      final fuzzyMatched = !phraseMatched &&
          norm.length >= 3 &&
          phraseTokens.any((pt) => pt.length >= 3 && (pt.contains(norm) || norm.contains(pt)));
      if (phraseMatched || fuzzyMatched) {
        final key = '${e.surah}:${e.ayah}:${e.phrase}';
        if (seenExact.add(key)) {
          exactMatches.add(
            WordMeaningMatch(
              surah: e.surah,
              ayah: e.ayah,
              phrase: e.phrase,
              meaning: e.meaning,
              isSameAyah: true,
            ),
          );
        }
      }
    }

    final relatedMatches = <WordMeaningMatch>[];
    final seenRelated = <String>{...seenExact};
    if (exactMatches.isEmpty && cands.isNotEmpty) {
      final normWordMap = _byNormWord ?? const {};
      // Try exact normalized word first, then proclitic-stripped candidates.
      final orderedCands = [
        if (cands.contains(norm)) norm,
        ...cands.where((k) => k != norm),
      ];
      for (final cand in orderedCands) {
        final list = normWordMap[cand];
        if (list == null) continue;
        for (final e in list) {
          if (e.surah == surah && e.ayah == ayah) continue;
          final key = '${e.phrase}|${e.meaning}';
          if (seenRelated.add(key)) {
            relatedMatches.add(e);
            if (relatedMatches.length >= 3) break;
          }
        }
        if (relatedMatches.length >= 3) break;
      }
    }

    return WordLookupResult(
      selectedWord: word,
      normalizedWord: norm,
      exactMatches: exactMatches,
      relatedMatches: relatedMatches,
      tafsir: tafsir,
    );
  }

  /// Returns all Gharib word-meaning entries defined for a specific Ayah.
  static Future<List<WordMeaningMatch>> forAyah(int surah, int ayah) async {
    await ensureLoaded();
    return (_byAyah?['$surah:$ayah'] ?? const [])
        .map(
          (e) => WordMeaningMatch(
            surah: e.surah,
            ayah: e.ayah,
            phrase: e.phrase,
            meaning: e.meaning,
            isSameAyah: true,
          ),
        )
        .toList(growable: false);
  }

  /// Seeds in-memory indexes for fast deterministic unit/widget tests.
  static void seedForTests(String tsvRaw) {
    final parsed = parseTsv(tsvRaw);
    _byAyah = parsed.byAyah;
    _byNormWord = parsed.byNormWord;
  }
}

final wordLookupProvider = FutureProvider.family<WordLookupResult,
    ({int surah, int ayah, String word})>((ref, key) {
  return WordTafsirRepository.lookupWord(
    surah: key.surah,
    ayah: key.ayah,
    word: key.word,
  );
});
