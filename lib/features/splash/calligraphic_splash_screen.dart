import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'calligraphic_phrase_painter.dart';
import 'noor_calligraphy_painter.dart';
import 'splash_sound_player.dart';

/// Signature launch screen playing the smooth calligraphic handwriting animation:
///   1. `0..2900 ms`: Noor (ن → ق → ص → Tashkeel) emblem.
///   2. `2650..3150 ms`: Bilingual wordmark (`نور • Noor`) & subtle tagline.
///   3. `3050..5550 ms`: Vocalized dedication phrase (`نَرْجُو الدُّعَاءَ لِعَاصِمٍ بِالرَّحْمَةِ`),
///      writing bare letters first then adding Tashkeel marks right-to-left.
///   4. `5550..6650 ms`: Full `1.1 s` serene hold after all writing completes.
///
/// Plays the bundled offline CC0 fountain-pen writing recording
/// (`assets/audio/calligraphy_write.mp3`) synced to the handwriting strokes.
class CalligraphicSplashScreen extends StatefulWidget {
  const CalligraphicSplashScreen({
    super.key,
    required this.onFinished,
    this.isReplay = false,
    this.enableSound = true,
  });

  final VoidCallback onFinished;
  final bool isReplay;
  final bool enableSound;

  /// Total animation timeline duration (5550 ms writing + 1100 ms serene hold).
  static const int totalDurationMs = 6650;

  @override
  State<CalligraphicSplashScreen> createState() =>
      _CalligraphicSplashScreenState();
}

class _CalligraphicSplashScreenState extends State<CalligraphicSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final SplashSoundPlayer _soundPlayer;
  NoorCalligraphyAssets? _assets;
  bool _completed = false;
  bool _reduceMotionHandled = false;
  bool _autoplayBlocked = false;
  bool _audioStoppedAtHold = false;

  @override
  void initState() {
    super.initState();
    _soundPlayer = SplashSoundPlayer();
    _controller = AnimationController(
      vsync: this,
      duration:
          const Duration(milliseconds: CalligraphicSplashScreen.totalDurationMs),
    );
    _controller.addListener(_onTick);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finish();
      }
    });
    _loadAndStart();
  }

  void _onTick() {
    final ms = _controller.value * CalligraphicSplashScreen.totalDurationMs;
    if (ms >= 5550 && !_audioStoppedAtHold) {
      _audioStoppedAtHold = true;
      unawaited(_soundPlayer.stop());
    }
  }

  Future<void> _startSound({Duration? seekTo}) async {
    final ok = await _soundPlayer.play(seekTo: seekTo);
    if (!ok && kIsWeb && mounted && !_completed) {
      setState(() => _autoplayBlocked = true);
    }
  }

  Future<void> _loadAndStart() async {
    try {
      final loaded = await NoorCalligraphyAssets.load();
      if (!mounted) return;
      setState(() => _assets = loaded);
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _handleReduceMotion();
      } else {
        if (widget.enableSound) {
          unawaited(_startSound());
        }
        unawaited(_controller.forward());
      }
    } catch (_) {
      // Fallback: never trap the user on splash if asset loading fails.
      if (!mounted) return;
      _handleReduceMotion();
    }
  }

  void _handleReduceMotion() {
    if (_reduceMotionHandled) return;
    _reduceMotionHandled = true;
    _controller.value = 1.0;
    Future<void>.delayed(const Duration(milliseconds: 1100), _finish);
  }

  void _finish() {
    if (_completed || !mounted) return;
    _completed = true;
    unawaited(_soundPlayer.stop());
    widget.onFinished();
  }

  @override
  void dispose() {
    unawaited(_soundPlayer.dispose());
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final size = MediaQuery.sizeOf(context);
    final emblemBox = math.min(
      math.min(size.width * 0.54, size.height * 0.36),
      280.0,
    );

    return Semantics(
      label: l10n.skipSplash,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: Scaffold(
          backgroundColor: const Color(0xFF000000),
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 0.78,
                colors: [Color(0xFF071A29), Color(0xFF000000)],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final ms = _controller.value *
                          CalligraphicSplashScreen.totalDurationMs;

                      // 0..2900ms: Logo handwriting (ن → ق → ص → Tashkeel).
                      final logoWriteT = (ms / 2900.0).clamp(0.0, 1.0);
                      final logoGlowRaw =
                          ((ms - 2550.0) / 800.0).clamp(0.0, 1.0);
                      final logoGlow = math.sin(logoGlowRaw * math.pi);

                      // 2650..3150ms: Bilingual wordmark & tagline fade in.
                      final wordT = disableAnimations
                          ? 1.0
                          : Curves.easeOutCubic.transform(
                              ((ms - 2650.0) / 500.0).clamp(0.0, 1.0),
                            );

                      // 3050..5550ms: Vocalized dedication phrase reveal.
                      final phraseT = disableAnimations
                          ? 1.0
                          : ((ms - 3050.0) / 2500.0).clamp(0.0, 1.0);
                      final phraseGlowRaw =
                          ((ms - 5200.0) / 900.0).clamp(0.0, 1.0);
                      final phraseGlow = math.sin(phraseGlowRaw * math.pi);

                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: emblemBox,
                            height: emblemBox,
                            child: _assets == null || disableAnimations
                                ? Image.asset(
                                    'assets/branding/splash_logo.png',
                                    fit: BoxFit.contain,
                                  )
                                : RepaintBoundary(
                                    child: CustomPaint(
                                      painter: NoorCalligraphyPainter(
                                        assets: _assets!,
                                        progress: logoWriteT,
                                        glowOpacity: logoGlow,
                                      ),
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 14),
                          Opacity(
                            opacity: wordT,
                            child: Transform.translate(
                              offset: Offset(0, (1.0 - wordT) * 6),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Directionality(
                                    textDirection: TextDirection.rtl,
                                    child: RichText(
                                      text: TextSpan(
                                        children: [
                                          const TextSpan(
                                            text: 'نور',
                                            style: TextStyle(
                                              fontFamily: 'Amiri',
                                              fontSize: 28,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xEBFFE9A6),
                                            ),
                                          ),
                                          TextSpan(
                                            text: '  •  ',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 16,
                                              color: const Color(0xFFFFE9A6)
                                                  .withValues(alpha: 0.5),
                                            ),
                                          ),
                                          const TextSpan(
                                            text: 'Noor',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 18,
                                              fontWeight: FontWeight.w500,
                                              letterSpacing: 1.4,
                                              color: Color(0xEBFFE9A6),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    l10n.appTagline,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFFB8C2CC),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          CalligraphicPhraseReveal(
                            progress: phraseT,
                            glowOpacity: phraseGlow,
                            disableAnimations: disableAnimations,
                          ),
                          if (kIsWeb && _autoplayBlocked && ms < 5400) ...[
                            const SizedBox(height: 16),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                setState(() => _autoplayBlocked = false);
                                unawaited(
                                  _startSound(
                                    seekTo: Duration(milliseconds: ms.round()),
                                  ),
                                );
                              },
                              child: Container(
                                key: const ValueKey('splash_sound_unlock_btn'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF071A29)
                                      .withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(0xFFFFE9A6)
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.volume_up_rounded,
                                      size: 16,
                                      color: Color(0xFFFFE9A6),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isArabic
                                          ? 'تشغيل صوت الكتابة'
                                          : 'Enable Writing Sound',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFFFE9A6),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          if (widget.isReplay) ...[
                            const SizedBox(height: 20),
                            Opacity(
                              opacity: wordT,
                              child: Text(
                                l10n.skipSplash,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: const Color(0xFFFFE9A6)
                                      .withValues(alpha: 0.65),
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
