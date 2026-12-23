import 'package:just_audio/just_audio.dart';

/// Lightweight offline player for the bundled CC0 studio-recorded calligraphy
/// fountain-pen writing sound (`assets/audio/calligraphy_write.mp3`).
///
/// Silently absorbs Web autoplay restrictions (`NotAllowedError`) and missing
/// platform channels in automated tests so splash playback never throws or logs
/// uncaught errors.
class SplashSoundPlayer {
  SplashSoundPlayer({this.assetPath = 'assets/audio/calligraphy_write.mp3'});

  final String assetPath;
  AudioPlayer? _player;
  bool _disposed = false;

  /// Loads and plays the writing sound effect. Returns `false` if playback is
  /// blocked (for example, by Web autoplay policy) or unavailable.
  Future<bool> play({Duration? seekTo}) async {
    if (_disposed) return false;
    try {
      await _player?.stop();
      await _player?.dispose();
      if (_disposed) return false;

      final p = AudioPlayer();
      _player = p;
      await p.setAsset(assetPath);
      if (_disposed) {
        await p.dispose();
        return false;
      }
      await p.setVolume(1.0);
      if (seekTo != null) {
        final clampedMs = seekTo.inMilliseconds.clamp(0, 5500);
        await p.seek(Duration(milliseconds: clampedMs));
      }
      await p.play();
      return true;
    } catch (_) {
      // Ignore browser autoplay blocks or headless test environments cleanly.
      return false;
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
