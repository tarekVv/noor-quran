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

  Future<void> setUrlAndPlay(String url, {required bool loop});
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
  final _playingCtrl = StreamController<bool>.broadcast();
  final _bufferingCtrl = StreamController<bool>.broadcast();
  final _positionCtrl = StreamController<Duration>.broadcast();
  final _durationCtrl = StreamController<Duration?>.broadcast();
  final _completedCtrl = StreamController<void>.broadcast();
  bool _wired = false;

  AudioPlayer _ensurePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    final p = AudioPlayer();
    _player = p;
    if (!_wired) {
      _wired = true;
      p.playingStream.listen(_playingCtrl.add);
      p.processingStateStream.listen((state) {
        _bufferingCtrl.add(
          state == ProcessingState.loading ||
              state == ProcessingState.buffering,
        );
        if (state == ProcessingState.completed) {
          _completedCtrl.add(null);
        }
      });
      p.positionStream.listen(_positionCtrl.add);
      p.durationStream.listen(_durationCtrl.add);
    }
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
  Future<void> setUrlAndPlay(String url, {required bool loop}) async {
    final p = _ensurePlayer();
    await p.setLoopMode(loop ? LoopMode.one : LoopMode.off);
    await p.setUrl(url);
    await p.play();
  }

  @override
  Future<void> play() => _ensurePlayer().play();

  @override
  Future<void> pause() async {
    await _player?.pause();
  }

  @override
  Future<void> stop() async {
    await _player?.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    await _player?.seek(position);
  }

  @override
  Future<void> setSpeed(double speed) async {
    await _ensurePlayer().setSpeed(speed);
  }

  @override
  Future<void> setLoopOne(bool loop) async {
    await _ensurePlayer().setLoopMode(loop ? LoopMode.one : LoopMode.off);
  }

  @override
  Future<void> dispose() async {
    await _player?.dispose();
    await _playingCtrl.close();
    await _bufferingCtrl.close();
    await _positionCtrl.close();
    await _durationCtrl.close();
    await _completedCtrl.close();
  }
}
