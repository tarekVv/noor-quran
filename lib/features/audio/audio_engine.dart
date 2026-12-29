import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'noor_audio_handler.dart';

/// Metadata displayed in Android notification shade, iOS Lock Screen, and
/// browser MediaSession controls.
@immutable
class NoorAudioMetadata {
  const NoorAudioMetadata({
    required this.title,
    required this.subtitle,
    required this.album,
    this.isLive = false,
  });

  final String title;
  final String subtitle;
  final String album;
  final bool isLive;
}

/// Abstract audio engine so production uses [JustAudioEngine] (backed by
/// [NoorAudioHandler] when initialized) while automated tests run
/// deterministically with a fake engine and zero platform channels.
abstract class NoorAudioEngine {
  Stream<bool> get playingStream;
  Stream<bool> get bufferingStream;
  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  Stream<void> get completedStream;
  Stream<String> get errorStream;

  void setRemoteCallbacks({
    Future<void> Function()? onPlay,
    Future<void> Function()? onPause,
    Future<void> Function()? onStop,
    Future<void> Function()? onSkipToNext,
    Future<void> Function()? onSkipToPrevious,
  });

  Future<void> setUrlAndPlay(
    String url, {
    required bool loop,
    bool isLive = false,
    NoorAudioMetadata? metadata,
  });
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> seek(Duration position);
  Future<void> setSpeed(double speed);
  Future<void> setLoopOne(bool loop);
  Future<void> dispose();
}

class JustAudioEngine implements NoorAudioEngine {
  JustAudioEngine({NoorAudioHandler? handler})
      : _handler = handler ?? NoorAudioHandler.instance {
    final h = _handler;
    if (h != null) {
      _handlerSubs.add(
        h.playingStream.listen((v) => _emit(_playingCtrl, v)),
      );
      _handlerSubs.add(
        h.bufferingStream.listen((v) => _emit(_bufferingCtrl, v)),
      );
      _handlerSubs.add(
        h.positionStream.listen((v) => _emit(_positionCtrl, v)),
      );
      _handlerSubs.add(
        h.durationStream.listen((v) => _emit(_durationCtrl, v)),
      );
      _handlerSubs.add(
        h.completedStream.listen((_) => _emit(_completedCtrl, null)),
      );
      _handlerSubs.add(
        h.errorStream.listen((e) => _emit(_errorCtrl, e)),
      );
    }
  }

  final NoorAudioHandler? _handler;
  final List<StreamSubscription<dynamic>> _handlerSubs = [];

  AudioPlayer? _localPlayer;
  final List<StreamSubscription<dynamic>> _playerSubs = [];
  int _gen = 0;
  int _completedGen = -1;
  double _desiredSpeed = 1.0;
  bool _disposed = false;

  final _playingCtrl = StreamController<bool>.broadcast();
  final _bufferingCtrl = StreamController<bool>.broadcast();
  final _positionCtrl = StreamController<Duration>.broadcast();
  final _durationCtrl = StreamController<Duration?>.broadcast();
  final _completedCtrl = StreamController<void>.broadcast();
  final _errorCtrl = StreamController<String>.broadcast();

  void _emit<T>(StreamController<T> ctrl, T value) {
    if (!_disposed && !ctrl.isClosed) {
      ctrl.add(value);
    }
  }

  AudioPlayer _ensureLocalPlayer() {
    final existing = _localPlayer;
    if (existing != null) return existing;

    final p = AudioPlayer();
    _localPlayer = p;
    _playerSubs.add(
      p.playingStream.listen((playing) => _emit(_playingCtrl, playing)),
    );
    _playerSubs.add(
      p.processingStateStream.listen((state) {
        _emit(
          _bufferingCtrl,
          state == ProcessingState.loading ||
              state == ProcessingState.buffering,
        );
        if (state == ProcessingState.completed && _completedGen != _gen) {
          _completedGen = _gen;
          _emit(_completedCtrl, null);
        }
      }),
    );
    _playerSubs.add(
      p.playbackEventStream.listen(
        (_) {},
        onError: (Object error, StackTrace _) {
          _emit(_playingCtrl, false);
          _emit(_bufferingCtrl, false);
          _emit(_errorCtrl, error.toString());
        },
      ),
    );
    _playerSubs.add(
      p.positionStream.listen((pos) => _emit(_positionCtrl, pos)),
    );
    _playerSubs.add(
      p.durationStream.listen((dur) => _emit(_durationCtrl, dur)),
    );
    return p;
  }

  @override
  Stream<bool> get playingStream => _playingCtrl.stream;
  @override
  Stream<bool> get bufferingStream => _bufferingCtrl.stream;
  @override
  Stream<Duration> get positionStream => _positionCtrl.stream;
  @override
  Stream<Duration?> get durationStream => _durationCtrl.stream;
  @override
  Stream<void> get completedStream => _completedCtrl.stream;
  @override
  Stream<String> get errorStream => _errorCtrl.stream;

  @override
  void setRemoteCallbacks({
    Future<void> Function()? onPlay,
    Future<void> Function()? onPause,
    Future<void> Function()? onStop,
    Future<void> Function()? onSkipToNext,
    Future<void> Function()? onSkipToPrevious,
  }) {
    final h = _handler;
    if (h == null) return;
    h.onPlayRequested = onPlay;
    h.onPauseRequested = onPause;
    h.onStopRequested = onStop;
    h.onSkipToNext = onSkipToNext;
    h.onSkipToPrevious = onSkipToPrevious;
  }

  @override
  Future<void> setUrlAndPlay(
    String url, {
    required bool loop,
    bool isLive = false,
    NoorAudioMetadata? metadata,
  }) async {
    if (_disposed) return;

    final h = _handler;
    if (h != null) {
      await h.loadAndPlay(
        url: url,
        loop: loop,
        isLive: isLive,
        title: metadata?.title ?? 'Noor Quran',
        subtitle: metadata?.subtitle ?? '',
        album: metadata?.album ?? 'نور | Noor',
        speed: _desiredSpeed,
      );
      return;
    }

    final gen = ++_gen;
    _completedGen = -1;
    final p = _ensureLocalPlayer();

    await p.setLoopMode(loop ? LoopMode.one : LoopMode.off);
    if (gen != _gen || _disposed) return;

    if (!isLive && (_desiredSpeed - 1.0).abs() > 0.01) {
      try {
        await p.setSpeed(_desiredSpeed);
      } catch (_) {}
      if (gen != _gen || _disposed) return;
    } else if (isLive) {
      try {
        await p.setSpeed(1.0);
      } catch (_) {}
      if (gen != _gen || _disposed) return;
    }

    final preload = kIsWeb ? !isLive : true;
    await p.setUrl(url, preload: preload).timeout(const Duration(seconds: 12));
    if (gen != _gen || _disposed) return;

    final ready = Completer<void>();
    final playSub = p.playingStream.listen((playing) {
      if (playing && !ready.isCompleted) {
        ready.complete();
      }
    });
    unawaited(
      p.play().then((_) {
        if (!ready.isCompleted) ready.complete();
      }).catchError((Object err, StackTrace st) {
        if (!ready.isCompleted) {
          if (gen != _gen || _disposed) {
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
  }

  @override
  Future<void> play() async {
    final h = _handler;
    if (h != null) {
      await h.resumeEngineOnly();
      return;
    }
    final p = _localPlayer;
    if (p == null) return;
    await p.play();
  }

  @override
  Future<void> pause() async {
    final h = _handler;
    if (h != null) {
      await h.pauseEngineOnly();
      return;
    }
    await _localPlayer?.pause();
  }

  @override
  Future<void> stop() async {
    ++_gen;
    _completedGen = -1;
    final h = _handler;
    if (h != null) {
      await h.stopEngineOnly();
    } else {
      try {
        await _localPlayer?.stop();
      } catch (_) {}
    }
    _emit(_playingCtrl, false);
    _emit(_bufferingCtrl, false);
  }

  @override
  Future<void> seek(Duration position) async {
    _completedGen = -1;
    final h = _handler;
    if (h != null) {
      await h.seek(position);
      return;
    }
    await _localPlayer?.seek(position);
  }

  @override
  Future<void> setSpeed(double speed) async {
    _desiredSpeed = speed;
    final h = _handler;
    if (h != null) {
      await h.setSpeed(speed);
      return;
    }
    final p = _localPlayer;
    if (p != null) {
      try {
        await p.setSpeed(speed);
      } catch (_) {}
    }
  }

  @override
  Future<void> setLoopOne(bool loop) async {
    final h = _handler;
    if (h != null) {
      await h.setLoopOne(loop);
      return;
    }
    await _localPlayer?.setLoopMode(loop ? LoopMode.one : LoopMode.off);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    for (final s in _handlerSubs) {
      try {
        await s.cancel();
      } catch (_) {}
    }
    _handlerSubs.clear();
    final h = _handler;
    if (h != null) {
      h.onPlayRequested = null;
      h.onPauseRequested = null;
      h.onStopRequested = null;
      h.onSkipToNext = null;
      h.onSkipToPrevious = null;
    }
    for (final s in _playerSubs) {
      try {
        await s.cancel();
      } catch (_) {}
    }
    _playerSubs.clear();
    final local = _localPlayer;
    _localPlayer = null;
    if (local != null) {
      try {
        await local.stop();
      } catch (_) {}
      try {
        await local.dispose();
      } catch (_) {}
    }
    await _playingCtrl.close();
    await _bufferingCtrl.close();
    await _positionCtrl.close();
    await _durationCtrl.close();
    await _completedCtrl.close();
    await _errorCtrl.close();
  }
}
