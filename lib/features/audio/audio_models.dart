import 'package:flutter/foundation.dart';

import '../../core/security/secure_network.dart';

enum AudioPlaybackMode { idle, surah, ayah, radio }

/// Live-verified EveryAyah reciter for verse-by-verse playback while reading.
@immutable
class AyahReciterItem {
  const AyahReciterItem({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.styleAr,
    required this.styleEn,
    required this.subfolder,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String styleAr;
  final String styleEn;
  final String subfolder;

  String nameFor(bool isArabic) => isArabic ? nameAr : nameEn;
  String styleFor(bool isArabic) => isArabic ? styleAr : styleEn;

  /// Builds a strictly validated HTTPS URL like
  /// `https://everyayah.com/data/Minshawy_Murattal_128kbps/001001.mp3`.
  String? ayahAudioUrl(int surah, int ayah) {
    if (surah < 1 || surah > 114 || ayah < 1 || ayah > 286) return null;
    final sPad = surah.toString().padLeft(3, '0');
    final aPad = ayah.toString().padLeft(3, '0');
    try {
      return SecureNetwork.validateAudioUri(
        'https://everyayah.com/data/$subfolder/$sPad$aPad.mp3',
      ).toString();
    } catch (_) {
      return null;
    }
  }
}

@immutable
class MoshafItem {
  const MoshafItem({
    required this.id,
    required this.name,
    required this.server,
    required this.surahs,
  });

  final int id;
  final String name;
  final String server;
  final List<int> surahs;

  /// Builds a strictly validated HTTPS URL like `https://cdn.mp3quran.net/audio/.../001.mp3`.
  String? surahAudioUrl(int surahNumber) {
    if (surahNumber < 1 || surahNumber > 114) return null;
    if (!surahs.contains(surahNumber)) return null;
    final base = server.endsWith('/') ? server : '$server/';
    final padded = surahNumber.toString().padLeft(3, '0');
    try {
      return SecureNetwork.validateAudioUri('$base$padded.mp3').toString();
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'server': server,
        'surahs': surahs,
      };

  static MoshafItem? fromApiJson(Map<String, dynamic> json) {
    final rawServer = (json['server'] as String?)?.trim() ?? '';
    if (rawServer.isEmpty) return null;
    final String safeServer;
    try {
      final uri = SecureNetwork.validateAudioUri(rawServer);
      safeServer = uri.toString().endsWith('/')
          ? uri.toString()
          : '${uri.toString()}/';
    } catch (_) {
      return null;
    }
    final rawList = (json['surah_list'] as String?) ?? '';
    final surahs = rawList.isNotEmpty
        ? rawList
            .split(',')
            .map((e) => int.tryParse(e.trim()))
            .whereType<int>()
            .where((n) => n >= 1 && n <= 114)
            .toList(growable: false)
        : (json['surahs'] as List?)
                ?.whereType<num>()
                .map((e) => e.toInt())
                .where((n) => n >= 1 && n <= 114)
                .toList(growable: false) ??
            List<int>.generate(114, (i) => i + 1);
    if (surahs.isEmpty) return null;
    return MoshafItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?)?.trim() ?? 'حفص عن عاصم',
      server: safeServer,
      surahs: surahs,
    );
  }
}

@immutable
class ReciterItem {
  const ReciterItem({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.moshafs,
  });

  final int id;
  final String nameAr;
  final String nameEn;
  final List<MoshafItem> moshafs;

  String nameFor(bool isArabic) => isArabic ? nameAr : nameEn;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameAr': nameAr,
        'nameEn': nameEn,
        'moshafs': moshafs.map((m) => m.toJson()).toList(),
      };

  static ReciterItem? fromCacheJson(Map<String, dynamic> json) {
    final moshafs = ((json['moshafs'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(MoshafItem.fromApiJson)
        .whereType<MoshafItem>()
        .toList(growable: false);
    if (moshafs.isEmpty) return null;
    final ar = (json['nameAr'] as String?)?.trim() ?? '';
    final en = (json['nameEn'] as String?)?.trim() ?? ar;
    if (ar.isEmpty) return null;
    return ReciterItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nameAr: ar,
      nameEn: en.isEmpty ? ar : en,
      moshafs: moshafs,
    );
  }
}

@immutable
class RadioStationItem {
  const RadioStationItem({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.url,
    this.isCurated = false,
  });

  final int id;
  final String nameAr;
  final String nameEn;
  final String url;
  final bool isCurated;

  String nameFor(bool isArabic) => isArabic ? nameAr : nameEn;

  String? get validatedUrl {
    try {
      return SecureNetwork.validateAudioUri(url).toString();
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameAr': nameAr,
        'nameEn': nameEn,
        'url': url,
        'isCurated': isCurated,
      };

  static RadioStationItem? fromCacheJson(Map<String, dynamic> json) {
    final rawUrl = (json['url'] as String?)?.trim() ?? '';
    final String safeUrl;
    try {
      safeUrl = SecureNetwork.validateAudioUri(rawUrl).toString();
    } catch (_) {
      return null;
    }
    final ar = (json['nameAr'] as String?)?.trim() ?? '';
    if (ar.isEmpty) return null;
    final en = (json['nameEn'] as String?)?.trim() ?? ar;
    return RadioStationItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nameAr: ar,
      nameEn: en.isEmpty ? ar : en,
      url: safeUrl,
      isCurated: json['isCurated'] as bool? ?? false,
    );
  }
}

@immutable
class NoorAudioState {
  const NoorAudioState({
    this.mode = AudioPlaybackMode.idle,
    this.isPlaying = false,
    this.isBuffering = false,
    this.title = '',
    this.subtitle = '',
    this.surahNumber,
    this.ayahNumber,
    this.ayahId,
    this.ayahPage,
    this.ayahReciter,
    this.autoAdvanceAyah = true,
    this.autoPlayNext = true,
    this.reciter,
    this.moshaf,
    this.radioStation,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.speed = 1.0,
    this.loopOne = false,
    this.sleepTimerEnd,
    this.errorMessage,
  });

  final AudioPlaybackMode mode;
  final bool isPlaying;
  final bool isBuffering;
  final String title;
  final String subtitle;
  final int? surahNumber;
  final int? ayahNumber;
  final int? ayahId;
  final int? ayahPage;
  final AyahReciterItem? ayahReciter;
  final bool autoAdvanceAyah;
  final bool autoPlayNext;
  final ReciterItem? reciter;
  final MoshafItem? moshaf;
  final RadioStationItem? radioStation;
  final Duration position;
  final Duration duration;
  final double speed;
  final bool loopOne;
  final DateTime? sleepTimerEnd;
  final String? errorMessage;

  bool get isActive => mode != AudioPlaybackMode.idle;

  NoorAudioState copyWith({
    AudioPlaybackMode? mode,
    bool? isPlaying,
    bool? isBuffering,
    String? title,
    String? subtitle,
    int? surahNumber,
    int? ayahNumber,
    int? ayahId,
    int? ayahPage,
    AyahReciterItem? ayahReciter,
    bool clearAyah = false,
    bool? autoAdvanceAyah,
    bool? autoPlayNext,
    ReciterItem? reciter,
    MoshafItem? moshaf,
    RadioStationItem? radioStation,
    Duration? position,
    Duration? duration,
    double? speed,
    bool? loopOne,
    DateTime? sleepTimerEnd,
    bool clearSleepTimer = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NoorAudioState(
      mode: mode ?? this.mode,
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      surahNumber: surahNumber ?? this.surahNumber,
      ayahNumber: clearAyah ? null : (ayahNumber ?? this.ayahNumber),
      ayahId: clearAyah ? null : (ayahId ?? this.ayahId),
      ayahPage: clearAyah ? null : (ayahPage ?? this.ayahPage),
      ayahReciter: clearAyah ? null : (ayahReciter ?? this.ayahReciter),
      autoAdvanceAyah: autoAdvanceAyah ?? this.autoAdvanceAyah,
      autoPlayNext: autoPlayNext ?? this.autoPlayNext,
      reciter: reciter ?? this.reciter,
      moshaf: moshaf ?? this.moshaf,
      radioStation: radioStation ?? this.radioStation,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      speed: speed ?? this.speed,
      loopOne: loopOne ?? this.loopOne,
      sleepTimerEnd:
          clearSleepTimer ? null : (sleepTimerEnd ?? this.sleepTimerEnd),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
