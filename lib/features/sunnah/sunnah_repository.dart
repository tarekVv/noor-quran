import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/security/secure_network.dart';
import '../../core/utils/arabic_normalizer.dart';
import 'sunnah_models.dart';

/// Offline-first Hadith repository covering all 18 Sunnah.com collections
/// with full scholarly analysis, multi-scholar authenticity grades, narrator
/// attribution, and in-book reference numbering.
///
/// Enforces strict HTTPS allowlisting (`cdn.jsdelivr.net`) via [SecureNetwork]
/// and sanitized alphanumeric local disk cache keys (zero path traversal).
class SunnahRepository {
  SunnahRepository._();

  static const String _assetPath = 'assets/data/sunnah_offline.json';
  static const String _fawazBase =
      'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions';
  static const String _abBase =
      'https://cdn.jsdelivr.net/gh/AhmedBaset/hadith-json@main/db/by_chapter';

  static final RegExp _safeKeyRegex = RegExp(r'^[a-z0-9_]+$');
  static final RegExp _safePathRegex = RegExp(r'^[a-z0-9_/]+$');
  static final RegExp _narratorPrefixRegex = RegExp(
    r'^((?:Narrated|It was narrated (?:from|that)|It is narrated (?:from|on the authority of)|Reported by)[^:\n]{3,140}:)\s*(.*)$',
    dotAll: true,
  );

  static SunnahLibrary? _cachedLibrary;
  static final Map<String, List<SunnahHadith>> _memorySectionCache = {};

  static String _sanitizeSectionKey(String collectionId, int sectionNumber) {
    final cleanId = collectionId.toLowerCase().trim();
    if (!_safeKeyRegex.hasMatch(cleanId) ||
        sectionNumber < 1 ||
        sectionNumber > 200) {
      throw const SecureNetworkException(
        SecureNetworkErrorKind.untrustedUrl,
        'Invalid collection or section identifier.',
      );
    }
    return '${cleanId}_$sectionNumber';
  }

  static String _sanitizeSourcePath(String sourcePath) {
    final clean = sourcePath.trim();
    if (clean.isEmpty ||
        clean.contains('..') ||
        clean.startsWith('/') ||
        clean.endsWith('/') ||
        !_safePathRegex.hasMatch(clean)) {
      throw const SecureNetworkException(
        SecureNetworkErrorKind.untrustedUrl,
        'Invalid Hadith collection source path.',
      );
    }
    return clean;
  }

  static String _sanitizeSourceFile(String sourceFile) {
    final clean = sourceFile.toLowerCase().trim();
    if (clean.isEmpty || !_safeKeyRegex.hasMatch(clean)) {
      throw const SecureNetworkException(
        SecureNetworkErrorKind.untrustedUrl,
        'Invalid Hadith chapter file identifier.',
      );
    }
    return clean;
  }

  static (String narrator, String body) _splitNarrator(String textEn) {
    final trimmed = textEn.trim();
    if (trimmed.isEmpty) return ('', '');
    final m = _narratorPrefixRegex.firstMatch(trimmed);
    if (m != null) {
      return (m.group(1)?.trim() ?? '', m.group(2)?.trim() ?? '');
    }
    return ('', trimmed);
  }

  static List<SunnahScholarGrade> _detectArabicTakhrij(String textAr) {
    final out = <SunnahScholarGrade>[];
    if (textAr.contains('متفق عليه') || textAr.contains('رواه البخاري ومسلم')) {
      out.add(
        const SunnahScholarGrade(
          scholar: 'التخريج الكلاسيكي',
          grade: 'Agreed Upon (Sahih)',
        ),
      );
    } else if (textAr.contains('رواه البخاري') ||
        textAr.contains('أخرجه البخاري')) {
      out.add(
        const SunnahScholarGrade(
          scholar: 'التخريج الكلاسيكي',
          grade: 'Sahih (Bukhari)',
        ),
      );
    } else if (textAr.contains('رواه مسلم') ||
        textAr.contains('أخرجه مسلم')) {
      out.add(
        const SunnahScholarGrade(
          scholar: 'التخريج الكلاسيكي',
          grade: 'Sahih (Muslim)',
        ),
      );
    }
    if (textAr.contains('حديث حسن صحيح') || textAr.contains('حسن صحيح')) {
      out.add(
        const SunnahScholarGrade(
          scholar: 'التخريج الكلاسيكي',
          grade: 'Hasan Sahih',
        ),
      );
    } else if (textAr.contains('إسناد صحيح') || textAr.contains('إسناده صحيح')) {
      out.add(
        const SunnahScholarGrade(
          scholar: 'التخريج الكلاسيكي',
          grade: 'Isnaad Sahih',
        ),
      );
    } else if (textAr.contains('حديث صحيح')) {
      out.add(
        const SunnahScholarGrade(
          scholar: 'التخريج الكلاسيكي',
          grade: 'Sahih',
        ),
      );
    } else if (textAr.contains('إسناد حسن') || textAr.contains('إسناده حسن')) {
      out.add(
        const SunnahScholarGrade(
          scholar: 'التخريج الكلاسيكي',
          grade: 'Isnaad Hasan',
        ),
      );
    } else if (textAr.contains('حديث حسن')) {
      out.add(
        const SunnahScholarGrade(
          scholar: 'التخريج الكلاسيكي',
          grade: 'Hasan',
        ),
      );
    } else if (textAr.contains('حديث ضعيف') || textAr.contains('إسناده ضعيف')) {
      out.add(
        const SunnahScholarGrade(
          scholar: 'التخريج الكلاسيكي',
          grade: 'Daif',
        ),
      );
    }
    return out;
  }

  static SunnahLibrary parseJson(String raw) {
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final rawCols = (decoded['collections'] as List?) ?? const [];
    final collections = rawCols
        .whereType<Map<String, dynamic>>()
        .map(SunnahCollectionMeta.fromJson)
        .toList(growable: false);

    final rawOffline =
        (decoded['offlineSections'] as Map<String, dynamic>?) ?? const {};
    final offlineSections = <String, List<SunnahHadith>>{};
    rawOffline.forEach((key, value) {
      if (value is List) {
        final list = value
            .whereType<Map<String, dynamic>>()
            .map(SunnahHadith.fromJson)
            .toList(growable: false);
        offlineSections[key] = list;
        _memorySectionCache[key] = list;
      }
    });

    return SunnahLibrary(
      collections: collections,
      offlineSections: offlineSections,
    );
  }

  static Future<SunnahLibrary> loadLibrary() async {
    final existing = _cachedLibrary;
    if (existing != null) return existing;

    final raw = await rootBundle.loadString(_assetPath);
    final lib = parseJson(raw);
    _cachedLibrary = lib;
    return lib;
  }

  static Future<File?> _diskCacheFile(String safeKey) async {
    if (kIsWeb || !_safeKeyRegex.hasMatch(safeKey)) return null;
    try {
      final dir = await getApplicationSupportDirectory();
      final cacheDir = Directory('${dir.path}/sunnah_cache_v2');
      if (!await cacheDir.exists()) {
        await cacheDir.create(recursive: true);
      }
      return File('${cacheDir.path}/$safeKey.json');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> isSectionCached(
    String collectionId,
    int sectionNumber,
  ) async {
    final key = _sanitizeSectionKey(collectionId, sectionNumber);
    if (_memorySectionCache.containsKey(key)) return true;
    final file = await _diskCacheFile(key);
    return file != null && await file.exists();
  }

  static Future<List<SunnahHadith>> loadSection({
    required String collectionId,
    required int sectionNumber,
    SunnahCollectionMeta? collection,
    SunnahSectionMeta? section,
  }) async {
    final safeKey = _sanitizeSectionKey(collectionId, sectionNumber);
    final mem = _memorySectionCache[safeKey];
    if (mem != null && mem.isNotEmpty) return mem;

    // 1. Check local disk cache first
    final cacheFile = await _diskCacheFile(safeKey);
    if (cacheFile != null && await cacheFile.exists()) {
      try {
        final raw = await cacheFile.readAsString();
        final list = (jsonDecode(raw) as List)
            .whereType<Map<String, dynamic>>()
            .map(SunnahHadith.fromJson)
            .toList(growable: false);
        if (list.isNotEmpty) {
          _memorySectionCache[safeKey] = list;
          return list;
        }
      } catch (_) {
        // Ignore corrupted cache file and refetch safely.
      }
    }

    final cleanId = collectionId.toLowerCase().trim();
    final meta = collection ?? _cachedLibrary?.collectionById(cleanId);
    final List<SunnahHadith> parsed;

    if (meta?.source == 'ahmedbaset' && meta!.sourcePath.isNotEmpty) {
      final safePath = _sanitizeSourcePath(meta.sourcePath);
      final safeFile = _sanitizeSourceFile(
        section?.effectiveSourceFile ?? '$sectionNumber',
      );
      parsed = await _fetchAhmedBasetSection(
        collectionId: cleanId,
        sectionNumber: sectionNumber,
        sourcePath: safePath,
        sourceFile: safeFile,
      );
    } else {
      parsed = await _fetchFawazSection(
        collectionId: cleanId,
        sectionNumber: sectionNumber,
      );
    }

    if (parsed.isNotEmpty) {
      _memorySectionCache[safeKey] = parsed;
      if (cacheFile != null) {
        try {
          await cacheFile.writeAsString(
            jsonEncode(parsed.map((e) => e.toJson()).toList()),
          );
        } catch (_) {}
      }
    }
    return parsed;
  }

  static Future<List<SunnahHadith>> _fetchFawazSection({
    required String collectionId,
    required int sectionNumber,
  }) async {
    final arUrl = (collectionId == 'nawawi' || collectionId == 'qudsi')
        ? '$_fawazBase/ara-$collectionId.min.json'
        : '$_fawazBase/ara-$collectionId/sections/$sectionNumber.min.json';
    final enUrl = (collectionId == 'nawawi' || collectionId == 'qudsi')
        ? '$_fawazBase/eng-$collectionId.min.json'
        : '$_fawazBase/eng-$collectionId/sections/$sectionNumber.min.json';

    final results = await Future.wait([
      SecureNetwork.getJson(arUrl, maxBytes: 4 * 1024 * 1024),
      SecureNetwork.getJson(enUrl, maxBytes: 4 * 1024 * 1024),
    ]);

    final arJson = results[0] as Map<String, dynamic>;
    final enJson = results[1] as Map<String, dynamic>;
    final arHadiths = (arJson['hadiths'] as List?) ?? const [];
    final enHadiths = (enJson['hadiths'] as List?) ?? const [];

    final enMap = <int, Map<String, dynamic>>{};
    for (final h in enHadiths) {
      if (h is Map<String, dynamic>) {
        final n = (h['hadithnumber'] as num?)?.toInt();
        if (n != null) enMap[n] = h;
      }
    }

    final parsed = <SunnahHadith>[];
    for (final h in arHadiths) {
      if (h is! Map<String, dynamic>) continue;
      final textAr = (h['text'] as String?)?.trim() ?? '';
      if (textAr.isEmpty) continue;
      final numId = (h['hadithnumber'] as num?)?.toInt() ?? 0;
      final eh = enMap[numId];
      final rawEn = (eh?['text'] as String?)?.trim() ?? '';
      final (nar, bodyEn) = _splitNarrator(rawEn);

      final scholarGrades = <SunnahScholarGrade>[];
      final rawGrades =
          (eh?['grades'] as List?) ?? (h['grades'] as List?) ?? const [];
      for (final rg in rawGrades) {
        if (rg is Map<String, dynamic>) {
          final gr = (rg['grade'] as String?)?.trim() ?? '';
          if (gr.isNotEmpty) {
            final sc = (rg['name'] as String?)?.trim() ?? 'Scholar';
            scholarGrades.add(SunnahScholarGrade(scholar: sc, grade: gr));
          }
        }
      }

      String primaryGrade = '';
      if (scholarGrades.isNotEmpty) {
        primaryGrade = scholarGrades.first.grade;
      } else if (collectionId == 'bukhari' || collectionId == 'muslim') {
        primaryGrade = 'Sahih';
        scholarGrades.add(
          const SunnahScholarGrade(
            scholar: 'الإجماع (الصحيحان)',
            grade: 'Sahih',
          ),
        );
      } else {
        final detected = _detectArabicTakhrij(textAr);
        scholarGrades.addAll(detected);
        if (detected.isNotEmpty) primaryGrade = detected.first.grade;
      }

      final ref = (h['reference'] as Map<String, dynamic>?) ?? const {};
      parsed.add(
        SunnahHadith(
          collectionId: collectionId,
          sectionNumber: sectionNumber,
          hadithNumber: numId,
          bookRef: (ref['book'] as num?)?.toInt() ?? sectionNumber,
          inBookHadith: (ref['hadith'] as num?)?.toInt() ?? numId,
          textAr: textAr,
          textEn: bodyEn,
          narratorEn: nar,
          grade: primaryGrade,
          grades: scholarGrades,
        ),
      );
    }
    return parsed;
  }

  static Future<List<SunnahHadith>> _fetchAhmedBasetSection({
    required String collectionId,
    required int sectionNumber,
    required String sourcePath,
    required String sourceFile,
  }) async {
    final url = '$_abBase/$sourcePath/$sourceFile.json';
    final json =
        await SecureNetwork.getJson(url, maxBytes: 4 * 1024 * 1024)
            as Map<String, dynamic>;
    final rawHadiths = (json['hadiths'] as List?) ?? const [];
    final parsed = <SunnahHadith>[];

    for (final h in rawHadiths) {
      if (h is! Map<String, dynamic>) continue;
      final textAr = (h['arabic'] as String?)?.trim() ?? '';
      if (textAr.isEmpty) continue;
      final eng = h['english'];
      String nar = '';
      String bodyEn = '';
      if (eng is Map<String, dynamic>) {
        nar = (eng['narrator'] as String?)?.trim() ?? '';
        bodyEn = (eng['text'] as String?)?.trim() ?? '';
      } else if (eng is String) {
        final split = _splitNarrator(eng);
        nar = split.$1;
        bodyEn = split.$2;
      }
      final numId = (h['idInBook'] as num?)?.toInt() ??
          (h['id'] as num?)?.toInt() ??
          0;
      final detected = _detectArabicTakhrij(textAr);
      parsed.add(
        SunnahHadith(
          collectionId: collectionId,
          sectionNumber: sectionNumber,
          hadithNumber: numId,
          bookRef: (h['chapterId'] as num?)?.toInt() ?? sectionNumber,
          inBookHadith: numId,
          textAr: textAr,
          textEn: bodyEn,
          narratorEn: nar,
          grade: detected.isNotEmpty ? detected.first.grade : '',
          grades: detected,
        ),
      );
    }
    return parsed;
  }

  /// Searches all bundled and in-memory cached Hadiths using Arabic normalization
  /// and case-insensitive English matching.
  static List<SunnahHadith> searchLoaded(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final normAr = ArabicNormalizer.normalize(trimmed);
    final lowerEn = trimmed.toLowerCase();
    final seen = <String>{};
    final out = <SunnahHadith>[];

    for (final sectionList in _memorySectionCache.values) {
      for (final h in sectionList) {
        if (seen.contains(h.uniqueKey)) continue;
        final matchesAr = normAr.isNotEmpty &&
            ArabicNormalizer.normalize(h.textAr).contains(normAr);
        final matchesEn = h.textEn.toLowerCase().contains(lowerEn) ||
            h.narratorEn.toLowerCase().contains(lowerEn);
        final matchesNum = '${h.hadithNumber}' == trimmed;
        if (matchesAr || matchesEn || matchesNum) {
          seen.add(h.uniqueKey);
          out.add(h);
          if (out.length >= 60) return out;
        }
      }
    }
    return out;
  }
}
