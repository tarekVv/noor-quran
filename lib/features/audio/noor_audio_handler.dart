import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'media_art_helper_stub.dart'
    if (dart.library.io) 'media_art_helper_io.dart';

/// System-level media notification handler backed by `audio_service` + a single
/// persistent `just_audio` [AudioPlayer] so Quran recitation, Ayah-by-Ayah
/// auto-advance, and live Quran Radio continue smoothly in the background with
/// Android notification shade / iOS Lock Screen / Web MediaSession controls.
class NoorAudioHandler extends BaseAudioHandler with SeekHandler {
  NoorAudioHandler._(this._player);

  static NoorAudioHandler? instance;

  static Future<NoorAudioHandler?> init() async {
    if (instance != null) return instance;
    try {
      final player = AudioPlayer();
      final handler = await AudioService.init<NoorAudioHandler>(
        builder: () => NoorAudioHandler._(player),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.noor.quran.channel.audio',
          androidNotificationChannelName: 'Noor Quran Audio',
          androidNotificationChannelDescription:
              'Quran recitation and live Quran radio playback controls',
          androidNotificationOngoing: false,
          androidStopForegroundOnPause: true,
          androidNotificationIcon: 'drawable/ic_launcher_monochrome',
          notificationColor: Color(0xFF071A29),
        ),
      );
      await handler._configureSession();
      handler._bindPlayerStreams();
      instance = handler;
      return handler;
    } catch (_) {
      // Safe fallback in widget tests or unsupported desktop targets.
      return null;
    }
  }

  final AudioPlayer _player;
  final List<StreamSubscription<dynamic>> _subs = [];
  final _errorCtrl = StreamController<String>.broadcast();
  final _completedCtrl = StreamController<void>.broadcast();
  bool _isLive = false;
  int _gen = 0;
  int _completedGen = -1;
  double _desiredSpeed = 1.0;
  Uri? _artUri;
  bool _artLookupDone = false;

  Future<void> Function()? onPlayRequested;
  Future<void> Function()? onPauseRequested;
  Future<void> Function()? onStopRequested;
  Future<void> Function()? onSkipToNext;
  Future<void> Function()? onSkipToPrevious;

  Stream<bool> get playingStream => _player.playingStream;
  Stream<bool> get bufferingStream => _player.processingStateStream.map(
        (s) => s == ProcessingState.loading || s == ProcessingState.buffering,
      );
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<void> get completedStream => _completedCtrl.stream;
  Stream<String> get errorStream => _errorCtrl.stream;

  Future<void> _configureSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      _subs.add(
        session.becomingNoisyEventStream.listen((_) {
          unawaited(pause());
        }),
      );
    } catch (_) {}
  }

  void _bindPlayerStreams() {
    _subs.add(
      _player.playbackEventStream.listen(
        (_) => _broadcastPlaybackState(),
        onError: (Object error, StackTrace _) {
          if (!_errorCtrl.isClosed) {
            _errorCtrl.add(error.toString());
          }
          _broadcastPlaybackState(
            processingStateOverride: AudioProcessingState.error,
          );
        },
      ),
    );
    _subs.add(
      _player.playingStream.listen((_) => _broadcastPlaybackState()),
    );
    _subs.add(
      _player.processingStateStream.listen((state) {
        if (state == ProcessingState.completed && _completedGen != _gen) {
          _completedGen = _gen;
          if (!_completedCtrl.isClosed) {
            _completedCtrl.add(null);
          }
        }
        _broadcastPlaybackState();
      }),
    );
    _subs.add(
      _player.durationStream.listen(updateDuration),
    );
  }

  Future<Uri?> _ensureArtUri() async {
    if (_artLookupDone) return _artUri;
    _artLookupDone = true;
    _artUri = await resolveLocalMediaArtUri('assets/branding/play_store_512.png');
    return _artUri;
  }

  AudioProcessingState _mapProcessingState(ProcessingState s) {
    return switch (s) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.loading,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };
  }

  void _broadcastPlaybackState({
    AudioProcessingState? processingStateOverride,
  }) {
    final playing = _player.playing;
    final processingState = processingStateOverride ??
        _mapProcessingState(_player.processingState);

    final controls = <MediaControl>[
      MediaControl.skipToPrevious,
      playing ? MediaControl.pause : MediaControl.play,
      MediaControl.skipToNext,
      MediaControl.stop,
    ];

    final actions = <MediaAction>{
      MediaAction.play,
      MediaAction.pause,
      MediaAction.playPause,
      MediaAction.stop,
      MediaAction.skipToNext,
      MediaAction.skipToPrevious,
      if (!_isLive) MediaAction.seek,
      if (!_isLive) MediaAction.seekForward,
      if (!_isLive) MediaAction.seekBackward,
    };

    playbackState.add(
      playbackState.value.copyWith(
        controls: controls,
        systemActions: actions,
        androidCompactActionIndices: const [0, 1, 2],
        processingState: processingState,
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _isLive ? 1.0 : _player.speed,
        queueIndex: 0,
      ),
    );
  }

  void updateDuration(Duration? duration) {
    final current = mediaItem.value;
    if (current == null || _isLive) return;
    if (current.duration == duration) return;
    mediaItem.add(current.copyWith(duration: duration));
  }

  Future<void> loadAndPlay({
    required String url,
    required bool loop,
    required bool isLive,
    required String title,
    required String subtitle,
    required String album,
    double speed = 1.0,
  }) async {
    final gen = ++_gen;
    _completedGen = -1;
    _isLive = isLive;
    _desiredSpeed = speed;

    final artUri = await _ensureArtUri();
    if (gen != _gen) return;

    mediaItem.add(
      MediaItem(
        id: url,
        title: title,
        artist: subtitle,
        album: album,
        artUri: artUri,
        duration: null,
        playable: true,
      ),
    );
    _broadcastPlaybackState(
      processingStateOverride: AudioProcessingState.loading,
    );

    await _player.setLoopMode(loop ? LoopMode.one : LoopMode.off);
    if (gen != _gen) return;

    if (!isLive && (_desiredSpeed - 1.0).abs() > 0.01) {
      try {
        await _player.setSpeed(_desiredSpeed);
      } catch (_) {}
      if (gen != _gen) return;
    } else if (isLive) {
      try {
        await _player.setSpeed(1.0);
      } catch (_) {}
      if (gen != _gen) return;
    }

    // On Web, live radio streams must pass preload: false so just_audio_web
    // does not stall waiting for duration metadata. On native mobile, preload
    // connects immediately so unreachable streams fail promptly and surface UI errors.
    final preload = kIsWeb ? !isLive : true;
    await _player
        .setUrl(url, preload: preload)
        .timeout(const Duration(seconds: 12));
    if (gen != _gen) return;

    // On web, p.play() can occasionally wait on an infinite stream while
    // playingStream has already flipped to true; race both with a 12s cap.
    final ready = Completer<void>();
    final playSub = _player.playingStream.listen((playing) {
      if (playing && !ready.isCompleted) {
        ready.complete();
      }
    });
    unawaited(
      _player.play().then((_) {
        if (!ready.isCompleted) ready.complete();
      }).catchError((Object err, StackTrace st) {
        if (!ready.isCompleted) {
          if (gen != _gen) {
            ready.complete();
          } else {
            ready.completeError(err, st);
          }
        }
      }),
    );
    try {
      await ready.future.timeout(const Duration(seconds: 12));
    } finally {
      await playSub.cancel();
    }
    if (gen == _gen) {
      _broadcastPlaybackState();
    }
  }

  Future<void> resumeEngineOnly() async {
    await _player.play();
  }

  Future<void> pauseEngineOnly() async {
    await _player.pause();
  }

  Future<void> stopEngineOnly() async {
    ++_gen;
    _completedGen = -1;
    try {
      await _player.stop();
    } catch (_) {}
    mediaItem.add(null);
    playbackState.add(
      playbackState.value.copyWith(
        controls: const [],
        systemActions: const {},
        processingState: AudioProcessingState.idle,
        playing: false,
        updatePosition: Duration.zero,
        bufferedPosition: Duration.zero,
      ),
    );
  }

  Future<void> setLoopOne(bool loop) async {
    await _player.setLoopMode(loop ? LoopMode.one : LoopMode.off);
  }

  @override
  Future<void> setSpeed(double speed) async {
    _desiredSpeed = speed;
    try {
      await _player.setSpeed(speed);
    } catch (_) {}
    _broadcastPlaybackState();
  }

  @override
  Future<void> play() async {
    final cb = onPlayRequested;
    if (cb != null) {
      await cb();
      return;
    }
    await _player.play();
  }

  @override
  Future<void> pause() async {
    final cb = onPauseRequested;
    if (cb != null) {
      await cb();
      return;
    }
    await _player.pause();
  }

  @override
  Future<void> stop() async {
    final cb = onStopRequested;
    if (cb != null) {
      await cb();
      return;
    }
    await stopEngineOnly();
  }

  @override
  Future<void> seek(Duration position) async {
    if (_isLive) return;
    _completedGen = -1;
    await _player.seek(position);
    _broadcastPlaybackState();
  }

  @override
  Future<void> skipToNext() async {
    final cb = onSkipToNext;
    if (cb != null) {
      await cb();
    }
  }

  @override
  Future<void> skipToPrevious() async {
    final cb = onSkipToPrevious;
    if (cb != null) {
      await cb();
    }
  }

  Future<void> disposeResources() async {
    for (final s in _subs) {
      try {
        await s.cancel();
      } catch (_) {}
    }
    _subs.clear();
    await _errorCtrl.close();
    await _completedCtrl.close();
    await _player.dispose();
  }
}
