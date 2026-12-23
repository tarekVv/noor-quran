import 'package:just_audio/just_audio.dart';

/// Lightweight offline player for the bundled Qalam calligraphic writing sound
/// (`assets/audio/calligraphy_write.wav`).
///
/// Silently absorbs Web autoplay restrictions (`NotAllowedError`) and missing
/// platform channels in automated tests so splash playback never throws or logs
/// uncaught errors.
class SplashSoundPlayer {
  SplashSoundPlayer({this.assetPath = 'assets/audio/calligraphy_write.wav'});

  final String assetPath;
  AudioPlayer? _player;
  bool _disposed = false;

  Future<void> play() async {
    if (_disposed) return;
    try {
      final p = AudioPlayer();
      _player = p;
      await p.setAsset(assetPath);
      if (_disposed) {
        await p.dispose();
        return;
      }
      await p.setVolume(0.85);
      await p.play();
    } catch (_) {
      // Ignore browser autoplay blocks or headless test environments cleanly.
    }
  }

  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    _disposed = true;
    final p = _player;
    _player = null;
    try {
      await p?.stop();
      await p?.dispose();
    } catch (_) {}
  }
}
