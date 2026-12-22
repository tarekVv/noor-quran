import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'noor_calligraphy_painter.dart';

/// Signature launch screen playing the smooth 3.0s calligraphic handwriting
/// animation of نور (ن → ق → ص → Tashkeel) over radial `#071A29 → #000000`.
///
/// Supports tap-to-skip, `MediaQuery.disableAnimations` accessibility fallback,
/// and replays cleanly when opened from `More → Settings → Replay Intro`.
class CalligraphicSplashScreen extends StatefulWidget {
  const CalligraphicSplashScreen({
    super.key,
    required this.onFinished,
    this.isReplay = false,
  });

  final VoidCallback onFinished;
  final bool isReplay;

  @override
  State<CalligraphicSplashScreen> createState() =>
      _CalligraphicSplashScreenState();
}

class _CalligraphicSplashScreenState extends State<CalligraphicSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  NoorCalligraphyAssets? _assets;
  bool _completed = false;
  bool _reduceMotionHandled = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4100),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finish();
      }
    });
    _loadAndStart();
  }

  Future<void> _loadAndStart() async {
    try {
      final loaded = await NoorCalligraphyAssets.load();
      if (!mounted) return;
      setState(() => _assets = loaded);
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _handleReduceMotion();
      } else {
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
    Future<void>.delayed(const Duration(milliseconds: 850), _finish);
  }

  void _finish() {
    if (_completed || !mounted) return;
    _completed = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final size = MediaQuery.sizeOf(context);
    final emblemBox = math.min(math.min(size.width, size.height) * 0.62, 320.0);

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
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    // 0..3200ms out of 4100ms = writing phase (0.0 -> 0.78).
                    final writeT =
                        (_controller.value / 0.78).clamp(0.0, 1.0);
                    // Glow pulse peaks gently as Tashkeel completes.
                    final glowRaw =
                        ((_controller.value - 0.72) / 0.22).clamp(0.0, 1.0);
                    final glowOpacity = math.sin(glowRaw * math.pi);
                    // Bilingual wordmark fades in softly after 3030ms.
                    final wordT = disableAnimations
                        ? 1.0
                        : Curves.easeOutCubic.transform(
                            ((_controller.value - 0.74) / 0.16).clamp(0.0, 1.0),
                          );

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
                                      progress: writeT,
                                      glowOpacity: glowOpacity,
                                    ),
                                  ),
                                ),
                        ),
                        const SizedBox(height: 18),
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
                                const SizedBox(height: 6),
                                Text(
                                  l10n.appTagline,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFFB8C2CC),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (widget.isReplay) ...[
                          const SizedBox(height: 28),
                          Opacity(
                            opacity: wordT,
                            child: Text(
                              l10n.skipSplash,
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
    );
  }
}
