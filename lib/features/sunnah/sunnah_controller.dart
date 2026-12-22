import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_controller.dart';
import 'sunnah_models.dart';
import 'sunnah_repository.dart';

final sunnahLibraryProvider = FutureProvider<SunnahLibrary>((ref) {
  return SunnahRepository.loadLibrary();
});

final sunnahHadithOfDayProvider = Provider<SunnahHadith?>((ref) {
  final lib = ref.watch(sunnahLibraryProvider).valueOrNull;
  if (lib == null) return null;
  final pool = lib.allBundledHadiths;
  if (pool.isEmpty) return null;
  final now = DateTime.now();
  final seed = now.year * 1000 + now.difference(DateTime(now.year, 1, 1)).inDays;
  return pool[(seed * 2654435761) % pool.length];
});

final sunnahBookmarksProvider =
    NotifierProvider<SunnahBookmarksController, List<SunnahHadith>>(
  SunnahBookmarksController.new,
);

class SunnahBookmarksController extends Notifier<List<SunnahHadith>> {
  static const _kBookmarks = 'noor.sunnah.bookmarks';

  @override
  List<SunnahHadith> build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final raw = prefs?.getString(_kBookmarks);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map(SunnahHadith.fromJson)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  bool isBookmarked(String uniqueKey) =>
      state.any((h) => h.uniqueKey == uniqueKey);

  void toggleBookmark(SunnahHadith hadith) {
    final exists = isBookmarked(hadith.uniqueKey);
    final next = exists
        ? state.where((h) => h.uniqueKey != hadith.uniqueKey).toList()
        : [hadith, ...state];
    state = next;
    final prefs = ref.read(sharedPreferencesProvider);
    unawaited(
      prefs?.setString(
        _kBookmarks,
        jsonEncode(next.map((e) => e.toJson()).toList()),
      ),
    );
  }
}
