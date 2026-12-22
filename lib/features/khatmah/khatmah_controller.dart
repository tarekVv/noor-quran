import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_controller.dart';

@immutable
class KhatmahRecord {
  const KhatmahRecord({
    required this.completedAtIso,
    required this.targetDays,
  });

  final String completedAtIso;
  final int targetDays;

  Map<String, dynamic> toJson() => {
        'completedAtIso': completedAtIso,
        'targetDays': targetDays,
      };

  static KhatmahRecord fromJson(Map<String, dynamic> json) => KhatmahRecord(
        completedAtIso: json['completedAtIso'] as String,
        targetDays: (json['targetDays'] as num?)?.toInt() ?? 30,
      );
}

@immutable
class KhatmahState {
  const KhatmahState({
    required this.targetDays,
    required this.completedPages,
    required this.streakDays,
    required this.lastCompletedDate,
    required this.history,
  });

  static const int totalQuranPages = 604;

  final int targetDays;
  final int completedPages;
  final int streakDays;
  final String lastCompletedDate;
  final List<KhatmahRecord> history;

  int get dailyGoalPages => (totalQuranPages / targetDays).ceil().clamp(1, totalQuranPages);
  int get todayFromPage => (completedPages + 1).clamp(1, totalQuranPages);
  int get todayToPage => (completedPages + dailyGoalPages).clamp(1, totalQuranPages);
  double get progress => (completedPages / totalQuranPages).clamp(0.0, 1.0);
  bool get isCompleted => completedPages >= totalQuranPages;

  KhatmahState copyWith({
    int? targetDays,
    int? completedPages,
    int? streakDays,
    String? lastCompletedDate,
    List<KhatmahRecord>? history,
  }) {
    return KhatmahState(
      targetDays: targetDays ?? this.targetDays,
      completedPages: completedPages ?? this.completedPages,
      streakDays: streakDays ?? this.streakDays,
      lastCompletedDate: lastCompletedDate ?? this.lastCompletedDate,
      history: history ?? this.history,
    );
  }

  Map<String, dynamic> toJson() => {
        'targetDays': targetDays,
        'completedPages': completedPages,
        'streakDays': streakDays,
        'lastCompletedDate': lastCompletedDate,
        'history': history.map((e) => e.toJson()).toList(),
      };

  static KhatmahState fromJson(Map<String, dynamic> map) {
    final histRaw = map['history'] as List<dynamic>? ?? const [];
    return KhatmahState(
      targetDays: ((map['targetDays'] as num?)?.toInt() ?? 30).clamp(1, 365),
      completedPages:
          ((map['completedPages'] as num?)?.toInt() ?? 0).clamp(0, totalQuranPages),
      streakDays: (map['streakDays'] as num?)?.toInt() ?? 0,
      lastCompletedDate: map['lastCompletedDate'] as String? ?? '',
      history: histRaw
          .map((e) => KhatmahRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

final khatmahProvider =
    NotifierProvider<KhatmahController, KhatmahState>(KhatmahController.new);

class KhatmahController extends Notifier<KhatmahState> {
  static const _kData = 'noor.khatmah.state';

  @override
  KhatmahState build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final raw = prefs?.getString(_kData);
    if (raw == null || raw.isEmpty) {
      return const KhatmahState(
        targetDays: 30,
        completedPages: 0,
        streakDays: 0,
        lastCompletedDate: '',
        history: [],
      );
    }
    try {
      return KhatmahState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const KhatmahState(
        targetDays: 30,
        completedPages: 0,
        streakDays: 0,
        lastCompletedDate: '',
        history: [],
      );
    }
  }

  void setTargetDays(int days) {
    state = state.copyWith(targetDays: days.clamp(1, 365));
    _persist();
  }

  void markTodayPortionComplete() {
    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final nextPages = (state.completedPages + state.dailyGoalPages)
        .clamp(0, KhatmahState.totalQuranPages);
    var nextStreak = state.streakDays;
    if (state.lastCompletedDate != today) {
      nextStreak += 1;
    }
    var nextHistory = List<KhatmahRecord>.from(state.history);
    if (nextPages >= KhatmahState.totalQuranPages && !state.isCompleted) {
      nextHistory.insert(
        0,
        KhatmahRecord(
          completedAtIso: now.toIso8601String(),
          targetDays: state.targetDays,
        ),
      );
    }
    state = state.copyWith(
      completedPages: nextPages,
      streakDays: nextStreak,
      lastCompletedDate: today,
      history: nextHistory,
    );
    _persist();
  }

  void startNewKhatmah({int? targetDays}) {
    state = state.copyWith(
      targetDays: targetDays ?? state.targetDays,
      completedPages: 0,
      lastCompletedDate: '',
    );
    _persist();
  }

  void restoreFromJson(Map<String, dynamic> map) {
    state = KhatmahState.fromJson(map);
    _persist();
  }

  void _persist() {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs == null) return;
    unawaited(prefs.setString(_kData, jsonEncode(state.toJson())));
  }
}
