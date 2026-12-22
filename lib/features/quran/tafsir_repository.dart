import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bilingual simplified tafsir entry for a single Quran ayah:
/// - [ar]: *التفسير الميسر* (King Fahd Glorious Quran Printing Complex)
/// - [en]: *English Al-Mukhtasar* (with *The Clear Quran* fallback for 5 merged verses)
class TafsirEntry {
  const TafsirEntry({required this.ar, required this.en});

  final String ar;
  final String en;

  bool get isEmpty => ar.isEmpty && en.isEmpty;
}

/// 100% offline repository serving simplified Arabic & English tafsir for all
/// 6,236 ayahs from bundled TSV assets (`assets/data/tafsir_*_muyassar.tsv`).
abstract final class TafsirRepository {
  static const String _arAsset = 'assets/data/tafsir_ar_muyassar.tsv';
  static const String _enAsset = 'assets/data/tafsir_en_muyassar.tsv';

  static Map<String, String>? _arMap;
  static Map<String, String>? _enMap;
  static Future<void>? _loading;

  /// Parses a `surah\tayah\ttext` UTF-8 TSV string into a `'surah:ayah' -> text` map.
  static Map<String, String> parseTsv(String raw) {
    final map = <String, String>{};
    for (final line in raw.split('\n')) {
      if (line.isEmpty) continue;
      final firstTab = line.indexOf('\t');
      if (firstTab <= 0) continue;
      final secondTab = line.indexOf('\t', firstTab + 1);
      if (secondTab <= firstTab) continue;
      final surah = line.substring(0, firstTab).trim();
      final ayah = line.substring(firstTab + 1, secondTab).trim();
      final text = line.substring(secondTab + 1).trim();
      if (surah.isNotEmpty && ayah.isNotEmpty && text.isNotEmpty) {
        map['$surah:$ayah'] = text;
      }
    }
    return map;
  }

  /// Ensures both Arabic and English tafsir maps are loaded into memory.
  static Future<void> ensureLoaded() {
    if (_arMap != null && _enMap != null) return Future.value();
    return _loading ??= _loadAll();
  }

  static Future<void> _loadAll() async {
    try {
      final results = await Future.wait([
        rootBundle.loadString(_arAsset),
        rootBundle.loadString(_enAsset),
      ]);
      _arMap = parseTsv(results[0]);
      _enMap = parseTsv(results[1]);
    } finally {
      _loading = null;
    }
  }

  /// Returns cached bilingual tafsir synchronously if already loaded, else null.
  static TafsirEntry? cachedForAyah(int surah, int ayah) {
    final arMap = _arMap;
    final enMap = _enMap;
    if (arMap == null || enMap == null) return null;
    final key = '$surah:$ayah';
    return TafsirEntry(ar: arMap[key] ?? '', en: enMap[key] ?? '');
  }

  /// Returns bilingual simplified tafsir for [surah]:[ayah] (100% offline).
  static Future<TafsirEntry> forAyah(int surah, int ayah) async {
    await ensureLoaded();
    final key = '$surah:$ayah';
    return TafsirEntry(
      ar: _arMap?[key] ?? '',
      en: _enMap?[key] ?? '',
    );
  }

  /// Seeds in-memory maps for fast deterministic widget tests.
  static void seedForTests({
    required Map<String, String> ar,
    required Map<String, String> en,
  }) {
    _arMap = Map<String, String>.from(ar);
    _enMap = Map<String, String>.from(en);
  }
}

final ayahTafsirProvider =
    FutureProvider.family<TafsirEntry, ({int surah, int ayah})>((ref, key) {
  return TafsirRepository.forAyah(key.surah, key.ayah);
});
