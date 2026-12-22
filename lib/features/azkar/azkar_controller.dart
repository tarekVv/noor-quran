import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_controller.dart';
import 'azkar_models.dart';
import 'azkar_repository.dart';

final azkarCategoriesProvider = FutureProvider<List<AzkarCategory>>((ref) {
  return AzkarRepository.loadCategories();
});

@immutable
class AzkarProgressState {
  const AzkarProgressState({
    required this.lastResetDate,
    required this.counts,
  });

  final String lastResetDate;
  /// Map of `itemId -> completedCount`.
  final Map<String, int> counts;

  AzkarProgressState copyWith({
    String? lastResetDate,
    Map<String, int>? counts,
  }) {
    return AzkarProgressState(
      lastResetDate: lastResetDate ?? this.lastResetDate,
      counts: counts ?? this.counts,
    );
  }
}

String todayLocalKey([DateTime? now]) {
  final d = now ?? DateTime.now();
  return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

String zikrCountKey(String itemId, [String? prefix]) =>
    (prefix == null || prefix.isEmpty) ? itemId : '$prefix::$itemId';

final azkarProgressProvider =
    NotifierProvider<AzkarProgressController, AzkarProgressState>(
  AzkarProgressController.new,
);

class AzkarProgressController extends Notifier<AzkarProgressState> {
  static const _kDate = 'noor.azkar.lastResetDate';
  static const _kCounts = 'noor.azkar.counts';

  @override
  AzkarProgressState build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final today = todayLocalKey();
    if (prefs == null) {
      return AzkarProgressState(lastResetDate: today, counts: const {});
    }
    final savedDate = prefs.getString(_kDate) ?? today;
    final autoReset = ref.read(settingsProvider).autoResetDailyAzkar;
    if (autoReset && savedDate != today) {
      // Automatic local-midnight reset for all Azkar & Duas counters only.
      // Electronic Tasbih is intentionally never reset here.
      unawaited(prefs.setString(_kDate, today));
      unawaited(prefs.setString(_kCounts, '{}'));
      return AzkarProgressState(lastResetDate: today, counts: const {});
    }
    final rawCounts = prefs.getString(_kCounts);
    if (rawCounts == null || rawCounts.isEmpty) {
      return AzkarProgressState(lastResetDate: savedDate, counts: const {});
    }
    try {
      final decoded = jsonDecode(rawCounts) as Map<String, dynamic>;
      final mapped = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
      return AzkarProgressState(lastResetDate: savedDate, counts: mapped);
    } catch (_) {
      return AzkarProgressState(lastResetDate: savedDate, counts: const {});
    }
  }

  /// Checks if the local calendar date rolled over since last interaction.
  /// Returns `true` if all Azkar & Duas counters were automatically reset.
  /// Never touches Electronic Tasbih.
  bool checkMidnightReset({DateTime? now}) {
    if (!ref.read(settingsProvider).autoResetDailyAzkar) return false;
    final today = todayLocalKey(now);
    if (state.lastResetDate != today) {
      state = AzkarProgressState(lastResetDate: today, counts: const {});
      _persist();
      return true;
    }
    return false;
  }

  int completedFor(String itemId, {String? countKeyPrefix}) =>
      state.counts[zikrCountKey(itemId, countKeyPrefix)] ?? 0;

  /// Increments count for [item], returning true if this tap completed it.
  bool increment(ZikrItem item, {String? countKeyPrefix}) {
    checkMidnightReset();
    final key = zikrCountKey(item.id, countKeyPrefix);
    final cur = state.counts[key] ?? 0;
    if (cur >= item.count) return false;
    final next = cur + 1;
    final updated = Map<String, int>.from(state.counts)..[key] = next;
    state = state.copyWith(counts: updated);
    _persist();
    return next >= item.count;
  }

  void resetItem(String itemId, {String? countKeyPrefix}) {
    final key = zikrCountKey(itemId, countKeyPrefix);
    final updated = Map<String, int>.from(state.counts)..remove(key);
    state = state.copyWith(counts: updated);
    _persist();
  }

  void resetCategory(
    AzkarCategory category, {
    String? prayerKey,
    String? countKeyPrefix,
  }) {
    final updated = Map<String, int>.from(state.counts);
    for (final item in category.items) {
      if (item.matchesPrayer(prayerKey)) {
        updated.remove(zikrCountKey(item.id, countKeyPrefix));
      }
    }
    state = state.copyWith(counts: updated);
    _persist();
  }

  void resetAll() {
    state = AzkarProgressState(lastResetDate: todayLocalKey(), counts: const {});
    _persist();
  }

  void restoreCounts(Map<String, int> prev) {
    state = state.copyWith(counts: Map<String, int>.from(prev));
    _persist();
  }

  int completedItemsIn(
    AzkarCategory category, {
    String? prayerKey,
    String? countKeyPrefix,
  }) {
    var done = 0;
    for (final item in category.items) {
      if (!item.matchesPrayer(prayerKey)) continue;
      final key = zikrCountKey(item.id, countKeyPrefix);
      if ((state.counts[key] ?? 0) >= item.count) done++;
    }
    return done;
  }

  void _persist() {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs == null) return;
    unawaited(prefs.setString(_kDate, state.lastResetDate));
    unawaited(prefs.setString(_kCounts, jsonEncode(state.counts)));
  }
}
