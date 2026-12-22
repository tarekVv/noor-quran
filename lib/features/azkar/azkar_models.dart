/// Data models for offline Hisn al-Muslim Azkar & Duas.
class ZikrItem {
  const ZikrItem({
    required this.id,
    required this.text,
    required this.translationEn,
    required this.count,
    required this.fadlAr,
    required this.fadlEn,
    required this.referenceAr,
    required this.referenceEn,
    this.prayerTags = const [],
  });

  final String id;
  final String text;
  final String translationEn;
  final int count;
  final String fadlAr;
  final String fadlEn;
  final String referenceAr;
  final String referenceEn;
  final List<String> prayerTags;

  bool matchesPrayer(String? prayerKey) =>
      prayerKey == null || prayerTags.isEmpty || prayerTags.contains(prayerKey);

  factory ZikrItem.fromJson(Map<String, dynamic> json) {
    final rawPrayers = json['prayers'] as List<dynamic>?;
    return ZikrItem(
      id: json['id'] as String,
      text: json['text'] as String,
      translationEn: json['translation_en'] as String? ?? '',
      count: (json['count'] as num).toInt(),
      fadlAr: json['fadl_ar'] as String? ?? '',
      fadlEn: json['fadl_en'] as String? ?? '',
      referenceAr: json['reference_ar'] as String? ?? '',
      referenceEn: json['reference_en'] as String? ?? '',
      prayerTags: rawPrayers == null
          ? const []
          : rawPrayers.map((e) => e.toString()).toList(growable: false),
    );
  }
}

class AzkarCategory {
  const AzkarCategory({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.iconKey,
    required this.isDaily,
    required this.items,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String iconKey;
  final bool isDaily;
  final List<ZikrItem> items;

  factory AzkarCategory.fromJson(Map<String, dynamic> json) {
    final itemsJson = json['items'] as List<dynamic>;
    return AzkarCategory(
      id: json['id'] as String,
      titleAr: json['title_ar'] as String,
      titleEn: json['title_en'] as String,
      iconKey: json['icon'] as String? ?? 'auto_awesome_rounded',
      isDaily: json['isDaily'] as bool? ?? false,
      items: itemsJson
          .map((e) => ZikrItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  String titleFor(bool isArabic) => isArabic ? titleAr : titleEn;
}
