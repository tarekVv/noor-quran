import 'dart:convert';

import 'package:flutter/services.dart';

import 'azkar_models.dart';

/// Loads bundled Hisn al-Muslim JSON offline from `assets/data/azkar_hisn_almuslim.json`.
class AzkarRepository {
  const AzkarRepository._();

  static const String assetPath = 'assets/data/azkar_hisn_almuslim.json';

  static Future<List<AzkarCategory>> loadCategories() async {
    final raw = await rootBundle.loadString(assetPath);
    return parseJson(raw);
  }

  static List<AzkarCategory> parseJson(String raw) {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final list = data['categories'] as List<dynamic>;
    return list
        .map((e) => AzkarCategory.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
