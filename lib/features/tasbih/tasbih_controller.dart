import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_controller.dart';

@immutable
class TasbihPhrase {
  const TasbihPhrase({
    required this.id,
    required this.textAr,
    this.meaningEn = '',
    this.defaultTarget = 33,
    this.isCustom = false,
  });

  final String id;
  final String textAr;
  final String meaningEn;
  final int defaultTarget;
  final bool isCustom;

  Map<String, dynamic> toJson() => {
        'id': id,
        'textAr': textAr,
        'meaningEn': meaningEn,
        'defaultTarget': defaultTarget,
        'isCustom': isCustom,
      };

  static TasbihPhrase fromJson(Map<String, dynamic> json) => TasbihPhrase(
        id: json['id'] as String,
        textAr: json['textAr'] as String,
        meaningEn: json['meaningEn'] as String? ?? '',
        defaultTarget: (json['defaultTarget'] as num?)?.toInt() ?? 33,
        isCustom: json['isCustom'] as bool? ?? false,
      );
}

const List<TasbihPhrase> defaultTasbihPhrases = [
  TasbihPhrase(
    id: 'subhanallah',
    textAr: 'سُبْحَانَ اللَّهِ',
    meaningEn: 'Glory be to Allah',
    defaultTarget: 33,
  ),
  TasbihPhrase(
    id: 'alhamdulillah',
    textAr: 'الْحَمْدُ لِلَّهِ',
    meaningEn: 'All praise is for Allah',
    defaultTarget: 33,
  ),
  TasbihPhrase(
    id: 'allahuakbar',
    textAr: 'اللَّهُ أَكْبَرُ',
    meaningEn: 'Allah is the Greatest',
    defaultTarget: 33,
  ),
  TasbihPhrase(
    id: 'lailahaillallah',
    textAr: 'لَا إِلَهَ إِلَّا اللَّهُ',
    meaningEn: 'There is no deity except Allah',
    defaultTarget: 100,
  ),
  TasbihPhrase(
    id: 'astaghfirullah',
    textAr: 'أَسْتَغْفِرُ اللَّهَ',
    meaningEn: 'I seek forgiveness from Allah',
    defaultTarget: 100,
  ),
  TasbihPhrase(
    id: 'salawat',
    textAr: 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    meaningEn: 'Peace & blessings upon Prophet Muhammad',
    defaultTarget: 10,
  ),
];

@immutable
class TasbihState {
  const TasbihState({
    required this.phrases,
    required this.activePhraseId,
    required this.currentCount,
    required this.target,
    required this.cycles,
    required this.lifetimeTotal,
    this.phraseCounts = const {},
    this.phraseCycles = const {},
    this.phraseTargets = const {},
  });

  final List<TasbihPhrase> phrases;
  final String activePhraseId;
  final int currentCount;
  /// 0 means infinite / no target.
  final int target;
  final int cycles;
  final int lifetimeTotal;
  final Map<String, int> phraseCounts;
  final Map<String, int> phraseCycles;
  final Map<String, int> phraseTargets;

  TasbihPhrase get activePhrase => phrases.firstWhere(
        (p) => p.id == activePhraseId,
        orElse: () => phrases.first,
      );

  TasbihState copyWith({
    List<TasbihPhrase>? phrases,
    String? activePhraseId,
    int? currentCount,
    int? target,
    int? cycles,
    int? lifetimeTotal,
    Map<String, int>? phraseCounts,
    Map<String, int>? phraseCycles,
    Map<String, int>? phraseTargets,
  }) {
    return TasbihState(
      phrases: phrases ?? this.phrases,
      activePhraseId: activePhraseId ?? this.activePhraseId,
      currentCount: currentCount ?? this.currentCount,
      target: target ?? this.target,
      cycles: cycles ?? this.cycles,
      lifetimeTotal: lifetimeTotal ?? this.lifetimeTotal,
      phraseCounts: phraseCounts ?? this.phraseCounts,
      phraseCycles: phraseCycles ?? this.phraseCycles,
      phraseTargets: phraseTargets ?? this.phraseTargets,
    );
  }

  Map<String, dynamic> toJson() => {
        'customPhrases': phrases
            .where((p) => p.isCustom)
            .map((p) => p.toJson())
            .toList(),
        'activePhraseId': activePhraseId,
        'currentCount': currentCount,
        'target': target,
        'cycles': cycles,
        'lifetimeTotal': lifetimeTotal,
        'phraseCounts': phraseCounts,
        'phraseCycles': phraseCycles,
        'phraseTargets': phraseTargets,
      };
}

final tasbihProvider =
    NotifierProvider<TasbihController, TasbihState>(TasbihController.new);

class TasbihController extends Notifier<TasbihState> {
  static const _kData = 'noor.tasbih.state';

  @override
  TasbihState build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final raw = prefs?.getString(_kData);
    if (raw == null || raw.isEmpty) {
      return const TasbihState(
        phrases: defaultTasbihPhrases,
        activePhraseId: 'subhanallah',
        currentCount: 0,
        target: 33,
        cycles: 0,
        lifetimeTotal: 0,
      );
    }
    try {
      return _decode(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const TasbihState(
        phrases: defaultTasbihPhrases,
        activePhraseId: 'subhanallah',
        currentCount: 0,
        target: 33,
        cycles: 0,
        lifetimeTotal: 0,
      );
    }
  }

  Map<String, int> _parseIntMap(dynamic raw) {
    if (raw is! Map) return const {};
    final out = <String, int>{};
    raw.forEach((k, v) {
      if (k is String && v is num) {
        out[k] = v.toInt();
      }
    });
    return out;
  }

  TasbihState _decode(Map<String, dynamic> map) {
    final customRaw = map['customPhrases'] as List<dynamic>? ?? const [];
    final customs = customRaw
        .map((e) => TasbihPhrase.fromJson(e as Map<String, dynamic>))
        .toList();
    final activeId = map['activePhraseId'] as String? ?? 'subhanallah';
    final currentCount = (map['currentCount'] as num?)?.toInt() ?? 0;
    final target = (map['target'] as num?)?.toInt() ?? 33;
    final cycles = (map['cycles'] as num?)?.toInt() ?? 0;
    final lifetimeTotal = (map['lifetimeTotal'] as num?)?.toInt() ?? 0;

    final phraseCounts = map.containsKey('phraseCounts')
        ? _parseIntMap(map['phraseCounts'])
        : <String, int>{if (currentCount > 0) activeId: currentCount};
    final phraseCycles = map.containsKey('phraseCycles')
        ? _parseIntMap(map['phraseCycles'])
        : <String, int>{if (cycles > 0) activeId: cycles};
    final phraseTargets = _parseIntMap(map['phraseTargets']);

    return TasbihState(
      phrases: [...defaultTasbihPhrases, ...customs],
      activePhraseId: activeId,
      currentCount: currentCount,
      target: target,
      cycles: cycles,
      lifetimeTotal: lifetimeTotal,
      phraseCounts: phraseCounts,
      phraseCycles: phraseCycles,
      phraseTargets: phraseTargets,
    );
  }

  /// Increments count by 1. Never resets `currentCount` automatically —
  /// returns `true` when a cycle milestone is reached.
  bool increment() {
    final nextCount = state.currentCount + 1;
    final milestone = state.target > 0 && nextCount % state.target == 0;
    final nextCycles = milestone ? state.cycles + 1 : state.cycles;
    final nextTotal = state.lifetimeTotal + 1;
    final updatedCounts = Map<String, int>.from(state.phraseCounts)
      ..[state.activePhraseId] = nextCount;
    final updatedCycles = Map<String, int>.from(state.phraseCycles)
      ..[state.activePhraseId] = nextCycles;
    state = state.copyWith(
      currentCount: nextCount,
      cycles: nextCycles,
      lifetimeTotal: nextTotal,
      phraseCounts: updatedCounts,
      phraseCycles: updatedCycles,
    );
    _persist();
    return milestone;
  }

  void selectPhrase(String id) {
    final phrase = state.phrases.firstWhere(
      (p) => p.id == id,
      orElse: () => state.phrases.first,
    );
    final savedCount = state.phraseCounts[phrase.id] ?? 0;
    final savedCycles = state.phraseCycles[phrase.id] ?? 0;
    final savedTarget = state.phraseTargets[phrase.id] ?? phrase.defaultTarget;
    state = state.copyWith(
      activePhraseId: phrase.id,
      currentCount: savedCount,
      cycles: savedCycles,
      target: savedTarget,
    );
    _persist();
  }

  void setTarget(int target) {
    final clamped = target < 0 ? 0 : target;
    final nextCycles = clamped > 0 ? state.currentCount ~/ clamped : state.cycles;
    final updatedTargets = Map<String, int>.from(state.phraseTargets)
      ..[state.activePhraseId] = clamped;
    final updatedCycles = Map<String, int>.from(state.phraseCycles)
      ..[state.activePhraseId] = nextCycles;
    state = state.copyWith(
      target: clamped,
      cycles: nextCycles,
      phraseTargets: updatedTargets,
      phraseCycles: updatedCycles,
    );
    _persist();
  }

  /// Manual reset for ONLY the currently active dhikr.
  /// Preserves `lifetimeTotal` and every other phrase's saved count.
  void resetCurrent() {
    final updatedCounts = Map<String, int>.from(state.phraseCounts)
      ..[state.activePhraseId] = 0;
    final updatedCycles = Map<String, int>.from(state.phraseCycles)
      ..[state.activePhraseId] = 0;
    state = state.copyWith(
      currentCount: 0,
      cycles: 0,
      phraseCounts: updatedCounts,
      phraseCycles: updatedCycles,
    );
    _persist();
  }

  /// Manual full reset of all Tasbih phrase counts, cycles, and lifetime total.
  void resetAll() {
    state = state.copyWith(
      currentCount: 0,
      cycles: 0,
      lifetimeTotal: 0,
      phraseCounts: const {},
      phraseCycles: const {},
    );
    _persist();
  }

  void addCustomPhrase({
    required String textAr,
    String meaningEn = '',
    int defaultTarget = 33,
  }) {
    final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
    final phrase = TasbihPhrase(
      id: id,
      textAr: textAr.trim(),
      meaningEn: meaningEn.trim(),
      defaultTarget: defaultTarget,
      isCustom: true,
    );
    final updatedTargets = Map<String, int>.from(state.phraseTargets)
      ..[id] = defaultTarget;
    state = state.copyWith(
      phrases: [...state.phrases, phrase],
      activePhraseId: id,
      target: defaultTarget,
      currentCount: 0,
      cycles: 0,
      phraseTargets: updatedTargets,
    );
    _persist();
  }

  void editCustomPhrase({
    required String id,
    required String textAr,
    String meaningEn = '',
    int defaultTarget = 33,
  }) {
    final updated = state.phrases.map((p) {
      if (p.id != id) return p;
      return TasbihPhrase(
        id: p.id,
        textAr: textAr.trim(),
        meaningEn: meaningEn.trim(),
        defaultTarget: defaultTarget,
        isCustom: p.isCustom,
      );
    }).toList();
    state = state.copyWith(phrases: updated);
    _persist();
  }

  void deleteCustomPhrase(String id) {
    final updated = state.phrases.where((p) => p.id != id || !p.isCustom).toList();
    final updatedCounts = Map<String, int>.from(state.phraseCounts)..remove(id);
    final updatedCycles = Map<String, int>.from(state.phraseCycles)..remove(id);
    final updatedTargets = Map<String, int>.from(state.phraseTargets)..remove(id);
    if (state.activePhraseId == id) {
      final fallback = updated.first;
      state = state.copyWith(
        phrases: updated,
        activePhraseId: fallback.id,
        currentCount: updatedCounts[fallback.id] ?? 0,
        cycles: updatedCycles[fallback.id] ?? 0,
        target: updatedTargets[fallback.id] ?? fallback.defaultTarget,
        phraseCounts: updatedCounts,
        phraseCycles: updatedCycles,
        phraseTargets: updatedTargets,
      );
    } else {
      state = state.copyWith(
        phrases: updated,
        phraseCounts: updatedCounts,
        phraseCycles: updatedCycles,
        phraseTargets: updatedTargets,
      );
    }
    _persist();
  }

  void restoreFromJson(Map<String, dynamic> map) {
    state = _decode(map);
    _persist();
  }

  void _persist() {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs == null) return;
    unawaited(prefs.setString(_kData, jsonEncode(state.toJson())));
  }
}
