import 'package:flutter/foundation.dart';

/// Standardized Sunnah.com-style authenticity classification.
enum SunnahGradeCategory { sahih, hasan, daif, mawdu, unknown }

/// Utility for classifying and translating Hadith grades & scholar names into
/// clean bilingual Arabic/English labels.
class SunnahGradeAnalyzer {
  const SunnahGradeAnalyzer._();

  static SunnahGradeCategory classify(String rawGrade) {
    final g = rawGrade.toLowerCase().trim();
    if (g.isEmpty) return SunnahGradeCategory.unknown;
    if (g.contains('mawdu') ||
        g.contains('fabricat') ||
        g.contains('موضوع')) {
      return SunnahGradeCategory.mawdu;
    }
    if (g.contains('daif') ||
        g.contains("da'if") ||
        g.contains('weak') ||
        g.contains('munkar') ||
        g.contains('ضعيف')) {
      return SunnahGradeCategory.daif;
    }
    if (g.contains('sahih') ||
        g.contains('agreed upon') ||
        g.contains('متفق عليه') ||
        g.contains('صحيح')) {
      return SunnahGradeCategory.sahih;
    }
    if (g.contains('hasan') || g.contains('حسن')) {
      return SunnahGradeCategory.hasan;
    }
    return SunnahGradeCategory.unknown;
  }

  static String localizeGrade(String rawGrade, {required bool isArabic}) {
    final trimmed = rawGrade.trim();
    if (trimmed.isEmpty || !isArabic) return trimmed;
    final lower = trimmed.toLowerCase();
    if (lower == 'agreed upon (sahih)') return 'متفق عليه (صحيح)';
    if (lower == 'sahih (bukhari)') return 'رواه البخاري (صحيح)';
    if (lower == 'sahih (muslim)') return 'رواه مسلم (صحيح)';
    if (lower == 'sahih / hasan') return 'صحيح / حسن';
    if (lower == 'sahih') return 'صحيح';
    if (lower == 'sahih lighairihi') return 'صحيح لغيره';
    if (lower == 'isnaad sahih') return 'إسناده صحيح';
    if (lower == 'hasan sahih') return 'حسن صحيح';
    if (lower == 'hasan') return 'حسن';
    if (lower == 'hasan lighairihi') return 'حسن لغيره';
    if (lower == 'isnaad hasan') return 'إسناده حسن';
    if (lower == 'daif jiddan' || lower == "da'if jiddan") return 'ضعيف جداً';
    if (lower == 'daif' || lower == "da'if") return 'ضعيف';
    if (lower == 'daif isnad' || lower == "da'if isnad") return 'إسناده ضعيف';
    if (lower == 'mawdu' || lower == 'fabricated') return 'موضوع';
    if (lower == 'munkar') return 'منكر';
    if (lower == 'shadhdh' || lower == 'shadh') return 'شاذ';
    if (lower == 'maqlub') return 'مقلوب';
    if (lower == 'maqtu') return 'مقطوع';
    if (lower == 'mauquf' || lower == 'mawquf') return 'موقوف';
    return trimmed;
  }

  static String localizeScholar(String rawScholar, {required bool isArabic}) {
    final trimmed = rawScholar.trim();
    if (trimmed.isEmpty || !isArabic) return trimmed;
    final lower = trimmed.toLowerCase();
    if (lower.contains('albani')) return 'الألباني';
    if (lower.contains('arnaut') || lower.contains('arnaoot')) {
      return 'شعيب الأرنؤوط';
    }
    if (lower.contains('zubair ali zai')) return 'الزبير علي زئي';
    if (lower.contains('muhyi al-din')) return 'محمد محيي الدين عبد الحميد';
    if (lower.contains('abu ghuddah')) return 'عبد الفتاح أبو غدة';
    if (lower.contains('bashar awad')) return 'بشار عواد معروف';
    if (lower.contains('hilali')) return 'سليم الهلالي';
    if (lower.contains('darussalam')) return 'دار السلام';
    if (lower.contains('ahmed muhammad shakir') || lower.contains('ahmad shakir')) {
      return 'أحمد شاكر';
    }
    return trimmed;
  }
}

@immutable
class SunnahScholarGrade {
  const SunnahScholarGrade({
    required this.scholar,
    required this.grade,
  });

  final String scholar;
  final String grade;

  factory SunnahScholarGrade.fromJson(Map<String, dynamic> json) {
    return SunnahScholarGrade(
      scholar: (json['s'] as String?) ?? '',
      grade: (json['g'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'s': scholar, 'g': grade};
}

@immutable
class SunnahSectionMeta {
  const SunnahSectionMeta({
    required this.number,
    this.sourceFile,
    required this.titleAr,
    required this.titleEn,
    required this.firstHadith,
    required this.lastHadith,
    required this.isOffline,
  });

  final int number;
  final String? sourceFile;
  final String titleAr;
  final String titleEn;
  final int firstHadith;
  final int lastHadith;
  final bool isOffline;

  String get effectiveSourceFile =>
      (sourceFile != null && sourceFile!.isNotEmpty) ? sourceFile! : '$number';

  String titleFor(bool isArabic) => isArabic ? titleAr : titleEn;

  factory SunnahSectionMeta.fromJson(Map<String, dynamic> json) {
    final numVal = (json['num'] as num?)?.toInt() ?? 1;
    return SunnahSectionMeta(
      number: numVal,
      sourceFile: json['srcFile'] as String?,
      titleAr: (json['titleAr'] as String?) ?? '',
      titleEn: (json['titleEn'] as String?) ?? '',
      firstHadith: (json['first'] as num?)?.toInt() ?? 0,
      lastHadith: (json['last'] as num?)?.toInt() ?? 0,
      isOffline: json['offline'] as bool? ?? false,
    );
  }
}

@immutable
class SunnahCollectionMeta {
  const SunnahCollectionMeta({
    required this.id,
    this.group = 'nine_books',
    this.source = 'fawaz',
    this.sourcePath = '',
    required this.nameAr,
    required this.nameEn,
    required this.authorAr,
    required this.authorEn,
    this.introAr = '',
    this.introEn = '',
    required this.fullyBundled,
    required this.hadithCount,
    required this.sections,
  });

  final String id;
  final String group;
  final String source;
  final String sourcePath;
  final String nameAr;
  final String nameEn;
  final String authorAr;
  final String authorEn;
  final String introAr;
  final String introEn;
  final bool fullyBundled;
  final int hadithCount;
  final List<SunnahSectionMeta> sections;

  String nameFor(bool isArabic) => isArabic ? nameAr : nameEn;
  String authorFor(bool isArabic) => isArabic ? authorAr : authorEn;
  String introFor(bool isArabic) => isArabic ? introAr : introEn;

  factory SunnahCollectionMeta.fromJson(Map<String, dynamic> json) {
    final rawSections = (json['sections'] as List?) ?? const [];
    return SunnahCollectionMeta(
      id: (json['id'] as String?) ?? '',
      group: (json['group'] as String?) ?? 'nine_books',
      source: (json['source'] as String?) ?? 'fawaz',
      sourcePath: (json['sourcePath'] as String?) ?? '',
      nameAr: (json['nameAr'] as String?) ?? '',
      nameEn: (json['nameEn'] as String?) ?? '',
      authorAr: (json['authorAr'] as String?) ?? '',
      authorEn: (json['authorEn'] as String?) ?? '',
      introAr: (json['introAr'] as String?) ?? '',
      introEn: (json['introEn'] as String?) ?? '',
      fullyBundled: json['fullyBundled'] as bool? ?? false,
      hadithCount: (json['hadithCount'] as num?)?.toInt() ?? 0,
      sections: rawSections
          .whereType<Map<String, dynamic>>()
          .map(SunnahSectionMeta.fromJson)
          .toList(growable: false),
    );
  }
}

@immutable
class SunnahHadith {
  const SunnahHadith({
    required this.collectionId,
    required this.sectionNumber,
    required this.hadithNumber,
    required this.bookRef,
    this.inBookHadith,
    required this.textAr,
    required this.textEn,
    this.narratorEn = '',
    required this.grade,
    this.grades = const [],
  });

  final String collectionId;
  final int sectionNumber;
  final int hadithNumber;
  final int bookRef;
  final int? inBookHadith;
  final String textAr;
  final String textEn;
  final String narratorEn;
  final String grade;
  final List<SunnahScholarGrade> grades;

  int get effectiveInBookHadith => inBookHadith ?? hadithNumber;

  String get uniqueKey => '${collectionId}_$hadithNumber';

  SunnahGradeCategory get gradeCategory => SunnahGradeAnalyzer.classify(grade);

  factory SunnahHadith.fromJson(Map<String, dynamic> json) {
    final rawGrades = (json['gs'] as List?) ?? const [];
    final parsedGrades = rawGrades
        .whereType<Map<String, dynamic>>()
        .map(SunnahScholarGrade.fromJson)
        .toList(growable: false);
    final numId = (json['n'] as num?)?.toInt() ?? 0;
    return SunnahHadith(
      collectionId: (json['c'] as String?) ?? '',
      sectionNumber: (json['s'] as num?)?.toInt() ?? 1,
      hadithNumber: numId,
      bookRef: (json['b'] as num?)?.toInt() ?? 1,
      inBookHadith: (json['ib'] as num?)?.toInt(),
      textAr: (json['ar'] as String?) ?? '',
      textEn: (json['en'] as String?) ?? '',
      narratorEn: (json['nar'] as String?) ?? '',
      grade: (json['g'] as String?) ?? '',
      grades: parsedGrades,
    );
  }

  Map<String, dynamic> toJson() => {
        'c': collectionId,
        's': sectionNumber,
        'n': hadithNumber,
        'b': bookRef,
        'ib': effectiveInBookHadith,
        'ar': textAr,
        'en': textEn,
        'nar': narratorEn,
        'g': grade,
        'gs': grades.map((e) => e.toJson()).toList(growable: false),
      };
}

class SunnahLibrary {
  const SunnahLibrary({
    required this.collections,
    required this.offlineSections,
  });

  final List<SunnahCollectionMeta> collections;
  final Map<String, List<SunnahHadith>> offlineSections;

  List<SunnahCollectionMeta> byGroup(String group) =>
      collections.where((c) => c.group == group).toList(growable: false);

  SunnahCollectionMeta? collectionById(String id) {
    for (final c in collections) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<SunnahHadith> get allBundledHadiths {
    final out = <SunnahHadith>[];
    for (final list in offlineSections.values) {
      out.addAll(list);
    }
    return out;
  }
}
