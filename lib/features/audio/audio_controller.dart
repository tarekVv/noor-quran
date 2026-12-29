import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mushaf_text/mushaf_text.dart';

import '../../core/security/secure_network.dart';
import '../../core/services/local_notifications_service.dart';
import '../quran/quran_controller.dart';
import '../settings/settings_controller.dart';
import 'audio_catalog_defaults.dart';
import 'audio_engine.dart';
import 'audio_models.dart';
import 'audio_repository.dart';

final audioUriResolverProvider = Provider<Future<String> Function(String)>(
  (ref) => (url) async =>
      (await SecureNetwork.resolvePlayableAudioUri(url)).toString(),
);

final audioEngineProvider = Provider<NoorAudioEngine>((ref) {
  final engine = JustAudioEngine();
  ref.onDispose(() {
    unawaited(engine.dispose());
  });
  return engine;
});

final recitersCatalogProvider = FutureProvider<List<ReciterItem>>((ref) async {
  final prefs = ref.read(sharedPreferencesProvider);
  final refreshed = await AudioRepository.refreshReciters(prefs);
  return refreshed;
});

final radiosCatalogProvider =
    FutureProvider<List<RadioStationItem>>((ref) async {
  final prefs = ref.read(sharedPreferencesProvider);
  final refreshed = await AudioRepository.refreshRadios(prefs);
  return refreshed;
});

final audioControllerProvider =
    NotifierProvider<NoorAudioController, NoorAudioState>(
  NoorAudioController.new,
);

class NoorAudioController extends Notifier<NoorAudioState> {
  static const _kFavReciters = 'noor.audio.favReciters';
  static const _kFavRadios = 'noor.audio.favRadios';
  static const _kLastReciterId = 'noor.audio.lastReciterId';
  static const _kAutoPlayNext = 'noor.audio.autoPlayNext';

  Timer? _sleepTimer;
  int _requestSeq = 0;
  String? _loadedUrl;
  bool _requestedNotificationPerm = false;
  final List<StreamSubscription<dynamic>> _subs = [];

  void _ensureNotificationPermissionOnce() {
    if (_requestedNotificationPerm) return;
    _requestedNotificationPerm = true;
    unawaited(LocalNotificationsService.instance.requestPermissions());
  }

  @override
  NoorAudioState build() {
    final engine = ref.read(audioEngineProvider);
    _subs.clear();

    engine.setRemoteCallbacks(
      onPlay: () async {
        if (!state.isPlaying) {
          await togglePlayPause();
        }
      },
      onPause: () async {
        if (state.isPlaying) {
          await togglePlayPause();
        }
      },
      onStop: () async {
        await stop();
      },
      onSkipToNext: () async {
        switch (state.mode) {
          case AudioPlaybackMode.surah:
            await nextSurah();
            break;
          case AudioPlaybackMode.ayah:
            await nextAyah();
            break;
          case AudioPlaybackMode.radio:
            await nextRadio();
            break;
          case AudioPlaybackMode.idle:
            break;
        }
      },
      onSkipToPrevious: () async {
        switch (state.mode) {
          case AudioPlaybackMode.surah:
            await previousSurah();
            break;
          case AudioPlaybackMode.ayah:
            await previousAyah();
            break;
          case AudioPlaybackMode.radio:
            await previousRadio();
            break;
          case AudioPlaybackMode.idle:
            break;
        }
      },
    );

    _subs.add(
      engine.playingStream.listen((playing) {
        if (state.mode != AudioPlaybackMode.idle) {
          state = state.copyWith(isPlaying: playing);
        }
      }),
    );
    _subs.add(
      engine.bufferingStream.listen((buffering) {
        if (state.mode != AudioPlaybackMode.idle) {
          state = state.copyWith(isBuffering: buffering);
        }
      }),
    );
    _subs.add(
      engine.positionStream.listen((pos) {
        if (state.mode == AudioPlaybackMode.surah ||
            state.mode == AudioPlaybackMode.ayah) {
          state = state.copyWith(position: pos);
        }
      }),
    );
    _subs.add(
      engine.durationStream.listen((dur) {
        if ((state.mode == AudioPlaybackMode.surah ||
                state.mode == AudioPlaybackMode.ayah) &&
            dur != null) {
          state = state.copyWith(duration: dur);
        }
      }),
    );
    _subs.add(
      engine.completedStream.listen((_) {
        if (state.mode == AudioPlaybackMode.surah &&
            !state.loopOne &&
            state.autoPlayNext) {
          unawaited(nextSurah());
        } else if (state.mode == AudioPlaybackMode.ayah &&
            !state.loopOne &&
            state.autoAdvanceAyah) {
          unawaited(nextAyah());
        }
      }),
    );
    _subs.add(
      engine.errorStream.listen((_) {
        if (state.mode == AudioPlaybackMode.idle) return;
        final isArabic = ref.read(settingsProvider).isArabic;
        final msg = switch (state.mode) {
          AudioPlaybackMode.radio => isArabic
              ? 'تعذّر الاتصال بالبث المباشر — حاول مرة أخرى.'
              : 'Unable to connect to live radio — please retry.',
          AudioPlaybackMode.ayah => isArabic
              ? 'تعذّر تشغيل الآية — تحقق من اتصال الإنترنت.'
              : 'Unable to play Ayah — check your internet connection.',
          _ => isArabic
              ? 'تعذّر التشغيل — تحقق من اتصال الإنترنت.'
              : 'Playback failed — check your internet connection.',
        };
        state = state.copyWith(
          isPlaying: false,
          isBuffering: false,
          errorMessage: msg,
        );
      }),
    );

    ref.onDispose(() {
      _sleepTimer?.cancel();
      for (final s in _subs) {
        unawaited(s.cancel());
      }
    });

    final settings = ref.read(settingsProvider);
    final prefs = ref.read(sharedPreferencesProvider);
    final autoPlayNext = prefs?.getBool(_kAutoPlayNext) ?? true;
    final initialReciter = defaultMp3QuranReciters.firstWhere(
      (r) => r.id == settings.listeningReciterId,
      orElse: () => defaultMp3QuranReciters.first,
    );
    final initialAyahReciter = ayahReciterById(settings.readingReciterId);

    return NoorAudioState(
      reciter: initialReciter,
      moshaf: initialReciter.moshafs.first,
      ayahReciter: initialAyahReciter,
      autoPlayNext: autoPlayNext,
    );
  }

  void toggleAutoPlayNext() {
    final next = !state.autoPlayNext;
    state = state.copyWith(autoPlayNext: next);
    unawaited(
      ref.read(sharedPreferencesProvider)?.setBool(_kAutoPlayNext, next),
    );
  }

  Set<int> get favoriteReciterIds {
    final raw =
        ref.read(sharedPreferencesProvider)?.getStringList(_kFavReciters) ??
            const [];
    return raw.map(int.tryParse).whereType<int>().toSet();
  }

  Set<int> get favoriteRadioIds {
    final raw =
        ref.read(sharedPreferencesProvider)?.getStringList(_kFavRadios) ??
            const [];
    return raw.map(int.tryParse).whereType<int>().toSet();
  }

  void toggleFavoriteReciter(int id) {
    final next = Set<int>.from(favoriteReciterIds);
    if (!next.add(id)) next.remove(id);
    unawaited(
      ref.read(sharedPreferencesProvider)?.setStringList(
            _kFavReciters,
            next.map((e) => '$e').toList(),
          ),
    );
  }

  void toggleFavoriteRadio(int id) {
    final next = Set<int>.from(favoriteRadioIds);
    if (!next.add(id)) next.remove(id);
    unawaited(
      ref.read(sharedPreferencesProvider)?.setStringList(
            _kFavRadios,
            next.map((e) => '$e').toList(),
          ),
    );
  }

  Future<void> selectReciter(ReciterItem reciter, {MoshafItem? moshaf}) async {
    final chosenMoshaf = moshaf ?? reciter.moshafs.first;
    final isArabic = ref.read(settingsProvider).isArabic;
    unawaited(
      ref.read(sharedPreferencesProvider)?.setInt(_kLastReciterId, reciter.id),
    );
    ref.read(settingsProvider.notifier).setListeningReciterId(reciter.id);

    if (state.mode == AudioPlaybackMode.surah && state.surahNumber != null) {
      final activeSurah = state.surahNumber!;
      if (chosenMoshaf.surahs.contains(activeSurah)) {
        await playSurah(
          reciter: reciter,
          moshaf: chosenMoshaf,
          surahNumber: activeSurah,
        );
      } else {
        await stop();
        state = state.copyWith(
          reciter: reciter,
          moshaf: chosenMoshaf,
          errorMessage: isArabic
              ? 'هذه السورة غير متوفرة بصوت القارئ المختار.'
              : 'This Surah is not available for the selected reciter.',
        );
      }
      return;
    }

    state = state.copyWith(reciter: reciter, moshaf: chosenMoshaf);
  }

  /// Plays a single Ayah verse-by-verse using the selected or default Reading
  /// Page reciter (defaults to **Mohammed Siddiq Al-Minshawi**).
  Future<void> playAyah({
    required int surahNumber,
    required int ayahNumber,
    int? ayahId,
    int? page,
    AyahReciterItem? reciterOverride,
  }) async {
    final seq = ++_requestSeq;
    final isArabic = ref.read(settingsProvider).isArabic;
    final reciter = reciterOverride ??
        ayahReciterById(ref.read(settingsProvider).readingReciterId);
    final url = reciter.ayahAudioUrl(surahNumber, ayahNumber);
    final meta = ref.read(surahMetaProvider(surahNumber));
    final title = isArabic
        ? 'سورة ${meta?.nameAr ?? '$surahNumber'} • آية $ayahNumber'
        : 'Surah ${meta?.nameEn ?? '$surahNumber'} • Ayah $ayahNumber';

    if (url == null) {
      state = state.copyWith(
        errorMessage: isArabic
            ? 'رابط الآية غير متاح أو غير موثوق.'
            : 'Ayah audio URL is unavailable or untrusted.',
        isBuffering: false,
        isPlaying: false,
      );
      return;
    }

    int? resolvedId = ayahId;
    int? resolvedPage = page;
    if (resolvedId == null || resolvedPage == null) {
      try {
        final ayahs = await Quran.surahAyahs(surahNumber);
        for (final a in ayahs) {
          if (a.number == ayahNumber) {
            resolvedId ??= a.id;
            resolvedPage ??= a.page;
            break;
          }
        }
      } catch (_) {}
      if (seq != _requestSeq) return;
    }

    final prevMode = state.mode;
    state = state.copyWith(
      mode: AudioPlaybackMode.ayah,
      surahNumber: surahNumber,
      ayahNumber: ayahNumber,
      ayahId: resolvedId,
      ayahPage: resolvedPage,
      ayahReciter: reciter,
      title: title,
      subtitle: '${reciter.nameFor(isArabic)} (${reciter.styleFor(isArabic)})',
      position: Duration.zero,
      duration: Duration.zero,
      isPlaying: false,
      isBuffering: true,
      clearError: true,
    );

    try {
      _ensureNotificationPermissionOnce();
      final engine = ref.read(audioEngineProvider);
      _loadedUrl = null;
      if (prevMode != AudioPlaybackMode.idle &&
          prevMode != AudioPlaybackMode.ayah) {
        await engine.stop();
        if (seq != _requestSeq) return;
      }
      await engine.setSpeed(state.speed);
      await engine.setUrlAndPlay(
        url,
        loop: state.loopOne,
        isLive: false,
        metadata: NoorAudioMetadata(
          title: title,
          subtitle:
              '${reciter.nameFor(isArabic)} (${reciter.styleFor(isArabic)})',
          album: isArabic ? 'نور • تلاوة الآيات' : 'Noor • Ayah Recitation',
          isLive: false,
        ),
      );
      if (seq != _requestSeq) return;
      _loadedUrl = url;
      state = state.copyWith(isPlaying: true, isBuffering: false);
    } catch (_) {
      if (seq != _requestSeq) return;
      _loadedUrl = null;
      state = state.copyWith(
        isPlaying: false,
        isBuffering: false,
        errorMessage: isArabic
            ? 'تعذّر تشغيل الآية — تحقق من اتصال الإنترنت.'
            : 'Unable to play Ayah — check your internet connection.',
      );
    }
  }

  Future<void> nextAyah() async {
    final s = state.surahNumber;
    final a = state.ayahNumber;
    if (s == null || a == null) return;
    final maxAyah = Quran.surah(s).ayahCount;
    if (a < maxAyah) {
      await playAyah(
        surahNumber: s,
        ayahNumber: a + 1,
        reciterOverride: state.ayahReciter,
      );
    } else if (s < Quran.surahs.length) {
      await playAyah(
        surahNumber: s + 1,
        ayahNumber: 1,
        reciterOverride: state.ayahReciter,
      );
    } else {
      await stop();
    }
  }

  Future<void> previousAyah() async {
    final s = state.surahNumber;
    final a = state.ayahNumber;
    if (s == null || a == null) return;
    if (a > 1) {
      await playAyah(
        surahNumber: s,
        ayahNumber: a - 1,
        reciterOverride: state.ayahReciter,
      );
    } else if (s > 1) {
      final prevMax = Quran.surah(s - 1).ayahCount;
      await playAyah(
        surahNumber: s - 1,
        ayahNumber: prevMax,
        reciterOverride: state.ayahReciter,
      );
    }
  }

  /// Updates the default Reading Page reciter and restarts the active Ayah if playing.
  Future<void> switchReadingReciter(AyahReciterItem reciter) async {
    ref.read(settingsProvider.notifier).setReadingReciterId(reciter.id);
    if (state.mode == AudioPlaybackMode.ayah &&
        state.surahNumber != null &&
        state.ayahNumber != null) {
      await playAyah(
        surahNumber: state.surahNumber!,
        ayahNumber: state.ayahNumber!,
        ayahId: state.ayahId,
        page: state.ayahPage,
        reciterOverride: reciter,
      );
    } else {
      state = state.copyWith(ayahReciter: reciter);
    }
  }

  Future<void> playSurah({
    required ReciterItem reciter,
    required MoshafItem moshaf,
    required int surahNumber,
  }) async {
    final seq = ++_requestSeq;
    final url = moshaf.surahAudioUrl(surahNumber);
    final isArabic = ref.read(settingsProvider).isArabic;
    final meta = ref.read(surahMetaProvider(surahNumber));
    final title = isArabic
        ? 'سورة ${meta?.nameAr ?? '$surahNumber'}'
        : 'Surah ${meta?.nameEn ?? '$surahNumber'}';

    if (url == null) {
      state = state.copyWith(
        errorMessage: isArabic
            ? 'رابط السورة غير متاح أو غير موثوق.'
            : 'Surah audio URL is unavailable or untrusted.',
        isBuffering: false,
        isPlaying: false,
      );
      return;
    }

    unawaited(
      ref.read(sharedPreferencesProvider)?.setInt(_kLastReciterId, reciter.id),
    );

    final prevMode = state.mode;
    state = state.copyWith(
      mode: AudioPlaybackMode.surah,
      reciter: reciter,
      moshaf: moshaf,
      surahNumber: surahNumber,
      title: title,
      subtitle: reciter.nameFor(isArabic),
      position: Duration.zero,
      duration: Duration.zero,
      isPlaying: false,
      isBuffering: true,
      clearError: true,
    );

    try {
      _ensureNotificationPermissionOnce();
      final engine = ref.read(audioEngineProvider);
      _loadedUrl = null;
      if (prevMode != AudioPlaybackMode.idle &&
          prevMode != AudioPlaybackMode.surah) {
        await engine.stop();
        if (seq != _requestSeq) return;
      }
      await engine.setSpeed(state.speed);
      await engine.setUrlAndPlay(
        url,
        loop: state.loopOne,
        isLive: false,
        metadata: NoorAudioMetadata(
          title: title,
          subtitle: reciter.nameFor(isArabic),
          album: isArabic ? 'نور • القرآن الكريم' : 'Noor • Holy Quran',
          isLive: false,
        ),
      );
      if (seq != _requestSeq) return;
      _loadedUrl = url;
      state = state.copyWith(isPlaying: true, isBuffering: false);
    } catch (_) {
      if (seq != _requestSeq) return;
      _loadedUrl = null;
      state = state.copyWith(
        isPlaying: false,
        isBuffering: false,
        errorMessage: isArabic
            ? 'تعذّر التشغيل — تحقق من اتصال الإنترنت.'
            : 'Playback failed — check your internet connection.',
      );
    }
  }

  Future<void> playRadio(RadioStationItem station) async {
    final seq = ++_requestSeq;
    final isArabic = ref.read(settingsProvider).isArabic;
    final url = station.validatedUrl;

    if (url == null) {
      state = state.copyWith(
        errorMessage: isArabic
            ? 'رابط الإذاعة غير موثوق.'
            : 'Radio stream URL was blocked by security policy.',
        isBuffering: false,
        isPlaying: false,
      );
      return;
    }

    state = state.copyWith(
      mode: AudioPlaybackMode.radio,
      radioStation: station,
      title: station.nameFor(isArabic),
      subtitle: isArabic ? 'بث مباشر • إذاعة القرآن' : 'LIVE • Quran Radio',
      position: Duration.zero,
      duration: Duration.zero,
      isPlaying: false,
      isBuffering: true,
      clearError: true,
    );

    try {
      _ensureNotificationPermissionOnce();
      final engine = ref.read(audioEngineProvider);
      _loadedUrl = null;
      await engine.stop();
      if (seq != _requestSeq) return;
      final playableUrl = await ref.read(audioUriResolverProvider)(url);
      if (seq != _requestSeq) return;
      await engine.setSpeed(1.0);
      await engine.setUrlAndPlay(
        playableUrl,
        loop: false,
        isLive: true,
        metadata: NoorAudioMetadata(
          title: station.nameFor(isArabic),
          subtitle:
              isArabic ? 'بث مباشر • إذاعة القرآن' : 'LIVE • Quran Radio',
          album: isArabic ? 'نور • إذاعة القرآن' : 'Noor • Quran Radio',
          isLive: true,
        ),
      );
      if (seq != _requestSeq) return;
      _loadedUrl = playableUrl;
      state = state.copyWith(isPlaying: true, isBuffering: false);
    } catch (_) {
      if (seq != _requestSeq) return;
      _loadedUrl = null;
      state = state.copyWith(
        isPlaying: false,
        isBuffering: false,
        errorMessage: isArabic
            ? 'تعذّر الاتصال بالبث المباشر — حاول مرة أخرى.'
            : 'Unable to connect to live radio — please retry.',
      );
    }
  }

  Future<void> togglePlayPause() async {
    final engine = ref.read(audioEngineProvider);
    if (state.isPlaying) {
      await engine.pause();
      state = state.copyWith(isPlaying: false);
      return;
    }
    if (state.mode == AudioPlaybackMode.idle) return;

    final needsReload = _loadedUrl == null || state.errorMessage != null;
    if (state.mode == AudioPlaybackMode.radio && state.radioStation != null) {
      // Always re-resolve live radio streams on resume because RadioJar
      // redirect tokens expire after 5 seconds (rj-ttl=5).
      await playRadio(state.radioStation!);
      return;
    } else if (state.mode == AudioPlaybackMode.surah &&
        state.reciter != null &&
        state.moshaf != null &&
        state.surahNumber != null) {
      final expected = state.moshaf!.surahAudioUrl(state.surahNumber!);
      if (needsReload || _loadedUrl != expected) {
        await playSurah(
          reciter: state.reciter!,
          moshaf: state.moshaf!,
          surahNumber: state.surahNumber!,
        );
        return;
      }
    } else if (state.mode == AudioPlaybackMode.ayah &&
        state.surahNumber != null &&
        state.ayahNumber != null) {
      final reciter = state.ayahReciter ??
          ayahReciterById(ref.read(settingsProvider).readingReciterId);
      final expected =
          reciter.ayahAudioUrl(state.surahNumber!, state.ayahNumber!);
      if (needsReload || _loadedUrl != expected) {
        await playAyah(
          surahNumber: state.surahNumber!,
          ayahNumber: state.ayahNumber!,
          ayahId: state.ayahId,
          page: state.ayahPage,
          reciterOverride: reciter,
        );
        return;
      }
    }

    await engine.play();
    state = state.copyWith(isPlaying: true, clearError: true);
  }

  Future<void> stop() async {
    ++_requestSeq;
    _loadedUrl = null;
    _sleepTimer?.cancel();
    await ref.read(audioEngineProvider).stop();
    state = state.copyWith(
      mode: AudioPlaybackMode.idle,
      isPlaying: false,
      isBuffering: false,
      position: Duration.zero,
      duration: Duration.zero,
      clearAyah: true,
      clearSleepTimer: true,
      clearError: true,
    );
  }

  Future<void> seek(Duration position) async {
    if (state.mode != AudioPlaybackMode.surah) return;
    await ref.read(audioEngineProvider).seek(position);
    state = state.copyWith(position: position);
  }

  Future<void> nextSurah() async {
    final rec = state.reciter;
    final mos = state.moshaf;
    final cur = state.surahNumber;
    if (rec == null || mos == null || cur == null || mos.surahs.isEmpty) return;
    final idx = mos.surahs.indexOf(cur);
    final nextNum = (idx >= 0 && idx + 1 < mos.surahs.length)
        ? mos.surahs[idx + 1]
        : mos.surahs.first;
    await playSurah(reciter: rec, moshaf: mos, surahNumber: nextNum);
  }

  Future<void> previousSurah() async {
    final rec = state.reciter;
    final mos = state.moshaf;
    final cur = state.surahNumber;
    if (rec == null || mos == null || cur == null || mos.surahs.isEmpty) return;
    final idx = mos.surahs.indexOf(cur);
    final prevNum = (idx > 0) ? mos.surahs[idx - 1] : mos.surahs.last;
    await playSurah(reciter: rec, moshaf: mos, surahNumber: prevNum);
  }

  Future<void> nextRadio() async {
    final stations =
        ref.read(radiosCatalogProvider).value ?? defaultQuranRadioStations;
    if (stations.isEmpty) return;
    final curId = state.radioStation?.id;
    final idx = stations.indexWhere((s) => s.id == curId);
    final nextIdx = (idx >= 0) ? (idx + 1) % stations.length : 0;
    await playRadio(stations[nextIdx]);
  }

  Future<void> previousRadio() async {
    final stations =
        ref.read(radiosCatalogProvider).value ?? defaultQuranRadioStations;
    if (stations.isEmpty) return;
    final curId = state.radioStation?.id;
    final idx = stations.indexWhere((s) => s.id == curId);
    final prevIdx =
        (idx >= 0) ? (idx - 1 + stations.length) % stations.length : 0;
    await playRadio(stations[prevIdx]);
  }

  Future<void> setSpeed(double speed) async {
    final clamped = speed.clamp(0.75, 2.0);
    state = state.copyWith(speed: clamped);
    if (state.mode == AudioPlaybackMode.surah ||
        state.mode == AudioPlaybackMode.ayah) {
      await ref.read(audioEngineProvider).setSpeed(clamped);
    }
  }

  Future<void> toggleLoopOne() async {
    final next = !state.loopOne;
    state = state.copyWith(loopOne: next);
    await ref.read(audioEngineProvider).setLoopOne(next);
  }

  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    if (duration == null) {
      state = state.copyWith(clearSleepTimer: true);
      return;
    }
    state = state.copyWith(sleepTimerEnd: DateTime.now().add(duration));
    _sleepTimer = Timer(duration, () {
      unawaited(stop());
    });
  }
}
