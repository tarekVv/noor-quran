import 'dart:async';

import 'package:just_audio/just_audio.dart';

/// Abstract audio engine so production uses [JustAudioEngine] while automated
/// tests run deterministically with a fake engine and zero platform channels.
abstract class NoorAudioEngine {
  Stream<bool> get playingStream;
  Stream<bool> get bufferingStream;
  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  Stream<void> get completedStream;

  Future<void> setUrlAndPlay(
    String url, {
    required bool loop,
    bool isLive = false,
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
  AudioPlayer? _player;
  final List<StreamSubscription<dynamic>> _playerSubs = [];
  int _gen = 0;
  double _desiredSpeed = 1.0;
  bool _disposed = false;

  final _playingCtrl = StreamController<bool>.broadcast();
  final _bufferingCtrl = StreamController<bool>.broadcast();
  final _positionCtrl = StreamController<Duration>.broadcast();
  final _durationCtrl = StreamController<Duration?>.broadcast();
  final _completedCtrl = StreamController<void>.broadcast();

  void _emit<T>(StreamController<T> ctrl, T value) {
    if (!_disposed && !ctrl.isClosed) {
      ctrl.add(value);
    }
  }

  /// Tears down the current [AudioPlayer] and cancels all of its stream
  /// subscriptions so stale buffering/playing/completion events can never bleed
  /// into a newly selected stream (for example, Recitation -> Live Radio or
  /// switching between reciters mid-Surah).
  Future<void> _resetPlayer() async {
    ++_gen;
    final subs = List<StreamSubscription<dynamic>>.from(_playerSubs);
    _playerSubs.clear();
    for (final s in subs) {
      try {
        await s.cancel();
      } catch (_) {}
    }
    final old = _player;
    _player = null;
    if (old != null) {
      try {
        await old.stop();
      } catch (_) {}
      try {
        await old.dispose();
      } catch (_) {}
    }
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
  Future<void> setUrlAndPlay(
    String url, {
    required bool loop,
    bool isLive = false,
  }) async {
    await _resetPlayer();
    if (_disposed) return;

    final gen = _gen;
    final p = AudioPlayer();
    _player = p;

    _playerSubs.add(
      p.playingStream.listen((playing) {
        if (gen == _gen) _emit(_playingCtrl, playing);
      }),
    );
    _playerSubs.add(
      p.processingStateStream.listen((state) {
        if (gen != _gen) return;
        _emit(
          _bufferingCtrl,
          state == ProcessingState.loading ||
              state == ProcessingState.buffering,
        );
        if (state == ProcessingState.completed) {
          _emit(_completedCtrl, null);
        }
      }),
    );
    _playerSubs.add(
      p.positionStream.listen((pos) {
        if (gen == _gen) _emit(_positionCtrl, pos);
      }),
    );
    _playerSubs.add(
      p.durationStream.listen((dur) {
        if (gen == _gen) _emit(_durationCtrl, dur);
      }),
    );

    await p.setLoopMode(loop ? LoopMode.one : LoopMode.off);
    if (gen != _gen || _disposed) return;

    if (!isLive && (_desiredSpeed - 1.0).abs() > 0.01) {
      try {
        await p.setSpeed(_desiredSpeed);
      } catch (_) {}
      if (gen != _gen || _disposed) return;
    }

    // Live radio streams must pass preload: false so just_audio_web does not
    // stall waiting for total duration/metadata on an infinite HTTP stream.
    await p.setUrl(url, preload: !isLive);
    if (gen != _gen || _disposed) return;

    // On web, p.play() can occasionally wait on an infinite stream while
    // playingStream has already flipped to true; race both with a 10s cap.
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
      await ready.future.timeout(const Duration(seconds: 10));
    } finally {
      await playSub.cancel();
    }
  }

  @override
  Future<void> play() async {
    final p = _player;
    if (p == null) return;
    await p.play();
  }

  @override
  Future<void> pause() async {
    await _player?.pause();
  }

  @override
  Future<void> stop() async {
    await _resetPlayer();
    _emit(_playingCtrl, false);
    _emit(_bufferingCtrl, false);
  }

  @override
  Future<void> seek(Duration position) async {
    await _player?.seek(position);
  }

  @override
  Future<void> setSpeed(double speed) async {
    _desiredSpeed = speed;
    final p = _player;
    if (p != null) {
      try {
        await p.setSpeed(speed);
      } catch (_) {}
    }
  }

  @override
  Future<void> setLoopOne(bool loop) async {
    await _player?.setLoopMode(loop ? LoopMode.one : LoopMode.off);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _resetPlayer();
    await _playingCtrl.close();
    await _bufferingCtrl.close();
    await _positionCtrl.close();
    await _durationCtrl.close();
    await _completedCtrl.close();
  }
}
