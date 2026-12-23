import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'calligraphic_phrase_painter.dart';
import 'daily_memorial_duas.dart';
import 'noor_calligraphy_painter.dart';
import 'splash_sound_player.dart';

/// Signature launch screen playing the smooth calligraphic handwriting animation:
///   1. `0..2700 ms`: Noor (ن → ق → ص → Tashkeel) emblem.
///   2. `2500..2950 ms`: Bilingual wordmark (`نور • Noor`) & subtle tagline.
///   3. `2900..4450 ms`: Fixed vocalized dedication (`نَرْجُو الدُّعَاءَ لِعَاصِمٍ بِالرَّحْمَةِ`).
///   4. `4500..6500 ms`: Today's rotated memorial Dua (fair 6-day cycle,
///      written bare first then Tashkeel right-to-left in the same Amiri style).
///   5. `6500..7700 ms`: Full `1.20 s` serene silent hold after all writing completes.
///
/// Plays the bundled offline CC0 fountain-pen writing recording
/// (`assets/audio/calligraphy_write.mp3`) synced to the handwriting strokes.
class CalligraphicSplashScreen extends StatefulWidget {
  const CalligraphicSplashScreen({
    super.key,
    required this.onFinished,
    this.isReplay = false,
    this.enableSound = true,
    this.debugDuaIndexOverride,
  });

  final VoidCallback onFinished;
  final bool isReplay;
  final bool enableSound;

  /// Optional deterministic override (`0..5`) used by automated tests to inspect
  /// every rotated memorial Dua independently of the system clock.
  final int? debugDuaIndexOverride;

  /// Total animation timeline duration (6500 ms writing + 1200 ms serene hold).
  static const int totalDurationMs = 7700;

  @override
  State<CalligraphicSplashScreen> createState() =>
      _CalligraphicSplashScreenState();
}

class _CalligraphicSplashScreenState extends State<CalligraphicSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final SplashSoundPlayer _soundPlayer;
  late final MemorialDua _todayDua;
  NoorCalligraphyAssets? _assets;
  bool _completed = false;
  bool _reduceMotionHandled = false;
  bool _autoplayBlocked = false;
  bool _audioStoppedAtHold = false;

  @override
  void initState() {
    super.initState();
    final overrideIdx = widget.debugDuaIndexOverride;
    _todayDua = overrideIdx != null
        ? kMemorialDuas[((overrideIdx % kMemorialDuas.length) +
                kMemorialDuas.length) %
            kMemorialDuas.length]
        : dailyMemorialDuaForDate(DateTime.now());
    _soundPlayer = SplashSoundPlayer();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(
        milliseconds: CalligraphicSplashScreen.totalDurationMs,
      ),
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
    if (ms >= 6500 && !_audioStoppedAtHold) {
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
    Future<void>.delayed(const Duration(milliseconds: 1200), _finish);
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
    final isShort = size.height < 700;
    final emblemBox = math.min(
      math.min(size.width * 0.46, size.height * (isShort ? 0.25 : 0.30)),
      240.0,
    );
    final phraseWidth = math.min(size.width - 36.0, 420.0);
    final duaFontSize = size.width < 400 ? 15.5 : 18.0;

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
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final ms = _controller.value *
                          CalligraphicSplashScreen.totalDurationMs;

                      // 0..2700ms: Logo handwriting (ن → ق → ص → Tashkeel).
                      final logoWriteT = (ms / 2700.0).clamp(0.0, 1.0);
                      final logoGlowRaw =
                          ((ms - 2350.0) / 800.0).clamp(0.0, 1.0);
                      final logoGlow = math.sin(logoGlowRaw * math.pi);

                      // 2500..2950ms: Bilingual wordmark & tagline fade in.
                      final wordT = disableAnimations
                          ? 1.0
                          : Curves.easeOutCubic.transform(
                              ((ms - 2500.0) / 450.0).clamp(0.0, 1.0),
                            );

                      // 2900..4450ms: Fixed dedication phrase reveal.
                      final phraseT = disableAnimations
                          ? 1.0
                          : ((ms - 2900.0) / 1550.0).clamp(0.0, 1.0);
                      final phraseGlowRaw =
                          ((ms - 4200.0) / 700.0).clamp(0.0, 1.0);
                      final phraseGlow = math.sin(phraseGlowRaw * math.pi);

                      // 4500..6500ms: Daily rotated vocalized memorial Dua.
                      final duaT = disableAnimations
                          ? 1.0
                          : ((ms - 4500.0) / 2000.0).clamp(0.0, 1.0);
                      final duaGlowRaw =
                          ((ms - 6200.0) / 800.0).clamp(0.0, 1.0);
                      final duaGlow = math.sin(duaGlowRaw * math.pi);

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
                          SizedBox(height: isShort ? 8 : 12),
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
                                              fontSize: 26,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xEBFFE9A6),
                                            ),
                                          ),
                                          TextSpan(
                                            text: '  •  ',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 15,
                                              color: const Color(0xFFFFE9A6)
                                                  .withValues(alpha: 0.5),
                                            ),
                                          ),
                                          const TextSpan(
                                            text: 'Noor',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 17,
                                              fontWeight: FontWeight.w500,
                                              letterSpacing: 1.4,
                                              color: Color(0xEBFFE9A6),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.appTagline,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFFB8C2CC),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: isShort ? 8 : 12),
                          CalligraphicPhraseReveal(
                            progress: phraseT,
                            glowOpacity: phraseGlow,
                            bareText: kAsimPrayerBare,
                            vocalizedText: kAsimPrayerVocalized,
                            fontSize: size.width < 400 ? 22 : 25,
                            lineHeight: 1.7,
                            maxWidth: math.min(phraseWidth, 340.0),
                            maxLines: 1,
                            semanticKey:
                                const ValueKey('splash_dedication_phrase'),
                            showUnderline: true,
                            disableAnimations: disableAnimations,
                          ),
                          SizedBox(height: isShort ? 6 : 10),
                          CalligraphicPhraseReveal(
                            progress: duaT,
                            glowOpacity: duaGlow,
                            bareText: _todayDua.bare,
                            vocalizedText: _todayDua.vocalized,
                            fontSize: duaFontSize,
                            lineHeight: 1.85,
                            maxWidth: phraseWidth,
                            semanticKey: const ValueKey('splash_daily_dua'),
                            showUnderline: false,
                            disableAnimations: disableAnimations,
                            inkColor: const Color(0xE0FFE9A6),
                          ),
                          if (kIsWeb && _autoplayBlocked && ms < 6400) ...[
                            const SizedBox(height: 12),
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
                            const SizedBox(height: 14),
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
