import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/security/secure_network.dart';
import 'audio_catalog_defaults.dart';
import 'audio_models.dart';

/// Fetches, validates (via [SecureNetwork]), and caches `mp3quran.net` v3
/// reciters and live Quran radio stations, falling back gracefully to
/// [defaultMp3QuranReciters] and [defaultQuranRadioStations] when offline.
class AudioRepository {
  AudioRepository._();

  static const _kRecitersCache = 'noor.audio.recitersCache.v1';
  static const _kRadiosCache = 'noor.audio.radiosCache.v3';

  static const Set<int> _curatedRadioIds = {
    99001,
    109082,
    108,
    123,
    109,
    115,
    109060,
    116,
    10904,
    114,
    10906,
    10907,
  };

  static Future<List<ReciterItem>> loadCachedReciters(
    SharedPreferences? prefs,
  ) async {
    final raw = prefs?.getString(_kRecitersCache);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List;
        final parsed = decoded
            .whereType<Map<String, dynamic>>()
            .map(ReciterItem.fromCacheJson)
            .whereType<ReciterItem>()
            .toList(growable: false);
        if (parsed.isNotEmpty) return parsed;
      } catch (_) {}
    }
    return defaultMp3QuranReciters;
  }

  static Future<List<ReciterItem>> refreshReciters(
    SharedPreferences? prefs,
  ) async {
    try {
      final results = await Future.wait([
        SecureNetwork.getJson(
          'https://www.mp3quran.net/api/v3/reciters?language=ar',
          maxBytes: 3 * 1024 * 1024,
        ),
        SecureNetwork.getJson(
          'https://www.mp3quran.net/api/v3/reciters?language=en',
          maxBytes: 3 * 1024 * 1024,
        ),
      ]);
      final arList = ((results[0] as Map<String, dynamic>)['reciters'] as List?) ??
          const [];
      final enList = ((results[1] as Map<String, dynamic>)['reciters'] as List?) ??
          const [];
      final enNames = <int, String>{};
      for (final e in enList) {
        if (e is Map<String, dynamic>) {
          final id = (e['id'] as num?)?.toInt();
          final name = (e['name'] as String?)?.trim();
          if (id != null && name != null && name.isNotEmpty) {
            enNames[id] = name;
          }
        }
      }

      final parsed = <ReciterItem>[];
      for (final r in arList) {
        if (r is! Map<String, dynamic>) continue;
        final id = (r['id'] as num?)?.toInt() ?? 0;
        final arName = (r['name'] as String?)?.trim() ?? '';
        if (arName.isEmpty) continue;
        final moshafs = ((r['moshaf'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(MoshafItem.fromApiJson)
            .whereType<MoshafItem>()
            .toList(growable: false);
        if (moshafs.isEmpty) continue;
        parsed.add(
          ReciterItem(
            id: id,
            nameAr: arName,
            nameEn: enNames[id] ?? arName,
            moshafs: moshafs,
          ),
        );
      }

      if (parsed.isNotEmpty) {
        unawaited(
          prefs?.setString(
            _kRecitersCache,
            jsonEncode(parsed.map((e) => e.toJson()).toList()),
          ),
        );
        return parsed;
      }
    } catch (_) {
      // Offline or rate-limited: keep cached/default reciters gracefully.
    }
    return loadCachedReciters(prefs);
  }

  static Future<List<RadioStationItem>> loadCachedRadios(
    SharedPreferences? prefs,
  ) async {
    final raw = prefs?.getString(_kRadiosCache);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List;
        final parsed = decoded
            .whereType<Map<String, dynamic>>()
            .map(RadioStationItem.fromCacheJson)
            .whereType<RadioStationItem>()
            .toList(growable: false);
        if (parsed.isNotEmpty) return parsed;
      } catch (_) {}
    }
    return defaultQuranRadioStations;
  }

  static Future<List<RadioStationItem>> refreshRadios(
    SharedPreferences? prefs,
  ) async {
    try {
      final results = await Future.wait([
        SecureNetwork.getJson(
          'https://www.mp3quran.net/api/v3/radios?language=ar',
          maxBytes: 2 * 1024 * 1024,
        ),
        SecureNetwork.getJson(
          'https://www.mp3quran.net/api/v3/radios?language=en',
          maxBytes: 2 * 1024 * 1024,
        ),
      ]);
      final arList =
          ((results[0] as Map<String, dynamic>)['radios'] as List?) ?? const [];
      final enList =
          ((results[1] as Map<String, dynamic>)['radios'] as List?) ?? const [];
      final enNames = <int, String>{};
      for (final e in enList) {
        if (e is Map<String, dynamic>) {
          final id = (e['id'] as num?)?.toInt();
          final name = (e['name'] as String?)?.trim();
          if (id != null && name != null && name.isNotEmpty) {
            enNames[id] = name;
          }
        }
      }

      final seenIds = <int>{};
      final parsed = <RadioStationItem>[];
      // Keep curated Quran.com/ar/radio-style defaults pinned first.
      for (final d in defaultQuranRadioStations.where((e) => e.isCurated)) {
        seenIds.add(d.id);
        parsed.add(d);
      }

      for (final item in arList) {
        if (item is! Map<String, dynamic>) continue;
        final id = (item['id'] as num?)?.toInt() ?? 0;
        if (seenIds.contains(id)) continue;
        final arName = (item['name'] as String?)?.trim() ?? '';
        final rawUrl = (item['url'] as String?)?.trim() ?? '';
        if (arName.isEmpty || rawUrl.isEmpty) continue;
        final String safeUrl;
        try {
          safeUrl = SecureNetwork.validateAudioUri(rawUrl).toString();
        } catch (_) {
          continue; // Drop untrusted/malformed streams silently.
        }
        seenIds.add(id);
        parsed.add(
          RadioStationItem(
            id: id,
            nameAr: arName,
            nameEn: enNames[id] ?? arName,
            url: safeUrl,
            isCurated: _curatedRadioIds.contains(id),
          ),
        );
      }

      if (parsed.isNotEmpty) {
        unawaited(
          prefs?.setString(
            _kRadiosCache,
            jsonEncode(parsed.map((e) => e.toJson()).toList()),
          ),
        );
        return parsed;
      }
    } catch (_) {
      // Offline: retain cached/default curated radios cleanly.
    }
    return loadCachedRadios(prefs);
  }
}
