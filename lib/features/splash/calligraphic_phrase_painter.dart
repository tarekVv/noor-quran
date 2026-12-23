import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Bare (unvocalized) dedication phrase written during Phase 1 of the splash reveal.
const String kAsimPrayerBare = 'نرجو الدعاء لعاصم بالرحمة';

/// Full vocalized (بالتشكيل) dedication phrase revealed during Phase 2.
const String kAsimPrayerVocalized = 'نَرْجُو الدُّعَاءَ لِعَاصِمٍ بِالرَّحْمَةِ';

/// Displays `نَرْجُو الدُّعَاءَ لِعَاصِمٍ بِالرَّحْمَةِ` with the same two-phase
/// right-to-left calligraphic handwriting aesthetic as the Noor (ن ق ص) logo:
///   1. Phase 1 (`0.00..0.66`): writes the bare Arabic word bodies (`نرجو` →
///      `الدعاء` → `لعاصم` → `بالرحمة`) using a soft 35° slanted Qalam mask.
///   2. Phase 2 (`0.69..1.00`): glides back right-to-left adding full Tashkeel
///      marks onto the completed letters (replacing bare ink cleanly with zero
///      double-ink darkening) plus a delicate tapered golden underline.
class CalligraphicPhraseReveal extends StatelessWidget {
  const CalligraphicPhraseReveal({
    super.key,
    required this.progress,
    required this.glowOpacity,
    this.disableAnimations = false,
    this.inkColor = const Color(0xFFFFE9A6),
  });

  final double progress;
  final double glowOpacity;
  final bool disableAnimations;
  final Color inkColor;

  static const TextStyle _phraseStyle = TextStyle(
    fontFamily: 'Amiri',
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.9,
  );

  @override
  Widget build(BuildContext context) {
    final p = disableAnimations ? 1.0 : progress.clamp(0.0, 1.0);

    return Semantics(
      key: const ValueKey('splash_dedication_phrase'),
      label: kAsimPrayerVocalized,
      readOnly: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 340,
          height: 68,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _CalligraphicPhrasePainter(
                progress: p,
                glowOpacity: disableAnimations ? 0.0 : glowOpacity,
                inkColor: inkColor,
                textStyle: _phraseStyle.copyWith(color: inkColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalligraphicPhrasePainter extends CustomPainter {
  _CalligraphicPhrasePainter({
    required this.progress,
    required this.glowOpacity,
    required this.inkColor,
    required this.textStyle,
  });

  final double progress;
  final double glowOpacity;
  final Color inkColor;
  final TextStyle textStyle;

  /// Maps normalized word-phase `u` (`0..1`) across 4 word beats with tiny natural
  /// pen-lift pauses matching the synthesized Qalam writing sound.
  double _cadencedWordProgress(double u) {
    const segs = <(double, double, double, double)>[
      // (tStart, tEnd, xStart, xEnd) right-to-left fractional sweep
      (0.00, 0.21, 0.00, 0.22), // نرجو
      (0.24, 0.48, 0.22, 0.48), // الدعاء
      (0.51, 0.72, 0.48, 0.72), // لعاصم
      (0.75, 1.00, 0.72, 1.00), // بالرحمة
    ];
    for (final s in segs) {
      if (u <= s.$1) return s.$3;
      if (u <= s.$2) {
        final local = ((u - s.$1) / (s.$2 - s.$1)).clamp(0.0, 1.0);
        final eased = Curves.easeInOutSine.transform(local);
        return s.$3 + (s.$4 - s.$3) * eased;
      }
    }
    return 1.0;
  }

  TextPainter _layoutText(String text) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: textStyle),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
      maxLines: 1,
    );
    tp.layout();
    return tp;
  }

  void _drawSlantedMask({
    required Canvas canvas,
    required Rect bounds,
    required double leftX,
    required double rightX,
    required double feather,
    double slant = 12.0,
  }) {
    if (rightX <= leftX) return;
    final path = Path()
      ..moveTo(leftX + slant, bounds.top - 10)
      ..lineTo(rightX + slant + 16, bounds.top - 10)
      ..lineTo(rightX - slant + 16, bounds.bottom + 10)
      ..lineTo(leftX - slant, bounds.bottom + 10)
      ..close();

    final gradPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: const [Color(0x00FFFFFF), Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
        stops: [
          0.0,
          (feather / math.max(1.0, rightX - leftX)).clamp(0.0, 0.45),
          1.0,
        ],
      ).createShader(Rect.fromLTRB(leftX, bounds.top, rightX + 16, bounds.bottom));
    canvas.drawPath(path, gradPaint);
  }

  void _drawSlantedInverseMask({
    required Canvas canvas,
    required Rect bounds,
    required double cutoffX,
    required double feather,
    double slant = 12.0,
  }) {
    final leftLimit = bounds.left - 24;
    if (cutoffX <= leftLimit) return;
    final path = Path()
      ..moveTo(leftLimit, bounds.top - 10)
      ..lineTo(cutoffX + slant, bounds.top - 10)
      ..lineTo(cutoffX - slant, bounds.bottom + 10)
      ..lineTo(leftLimit, bounds.bottom + 10)
      ..close();

    final gradPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: const [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
        stops: [
          0.0,
          ((cutoffX - feather - leftLimit) / math.max(1.0, cutoffX - leftLimit))
              .clamp(0.55, 1.0),
          1.0,
        ],
      ).createShader(Rect.fromLTRB(leftLimit, bounds.top, cutoffX + slant, bounds.bottom));
    canvas.drawPath(path, gradPaint);
  }

  void _drawNibShimmer(Canvas canvas, Offset tip, double radius, double alpha) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          inkColor.withValues(alpha: alpha),
          inkColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: tip, radius: radius));
    canvas.drawCircle(tip, radius, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.001) return;

    final fullTp = _layoutText(kAsimPrayerVocalized);
    final bareTp = _layoutText(kAsimPrayerBare);

    // Align both strings horizontally centered and locked to their EXACT
    // alphabetic baseline so Phase 1 -> Phase 2 has zero vertical jump.
    final fullDx = (size.width - fullTp.width) * 0.5;
    final bareDx = (size.width - bareTp.width) * 0.5;
    final targetBaseline = size.height * 0.62;
    final fullBase = fullTp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    final bareBase = bareTp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    final fullDy = targetBaseline - fullBase;
    final bareDy = targetBaseline - bareBase;

    final contentLeft = math.min(fullDx, bareDx) - 18.0;
    final contentRight = math.max(fullDx + fullTp.width, bareDx + bareTp.width) + 18.0;
    final layerBounds = Rect.fromLTRB(contentLeft, 0, contentRight, size.height);

    // Subtle soft ambient glow when the dedication phrase settles.
    if (glowOpacity > 0.01) {
      final glowRect = Rect.fromCenter(
        center: Offset(size.width * 0.5, targetBaseline - 8),
        width: fullTp.width * 0.92,
        height: 36,
      );
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            inkColor.withValues(alpha: glowOpacity * 0.24),
            inkColor.withValues(alpha: 0.0),
          ],
        ).createShader(glowRect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
      canvas.drawOval(glowRect, glowPaint);
    }

    if (progress >= 0.999) {
      fullTp.paint(canvas, Offset(fullDx, fullDy));
    } else if (progress <= 0.66) {
      // Phase 1: Write bare letters right-to-left with cadenced Qalam sweeps.
      final u = (progress / 0.66).clamp(0.0, 1.0);
      final frac = _cadencedWordProgress(u);
      final rightX = bareDx + bareTp.width + 12.0;
      final sweepSpan = bareTp.width + 24.0;
      final leftEdgeX = rightX - sweepSpan * frac;

      canvas.saveLayer(layerBounds, Paint());
      bareTp.paint(canvas, Offset(bareDx, bareDy));
      canvas.saveLayer(layerBounds, Paint()..blendMode = BlendMode.dstIn);
      _drawSlantedMask(
        canvas: canvas,
        bounds: layerBounds,
        leftX: leftEdgeX,
        rightX: rightX,
        feather: 18.0,
      );
      canvas.restore();
      canvas.restore();

      if (u > 0.02 && u < 0.98) {
        final tipY = targetBaseline - 6.0 + math.sin(u * math.pi * 11.0) * 5.5;
        _drawNibShimmer(canvas, Offset(leftEdgeX + 6.0, tipY), 24.0, 0.44);
      }
    } else if (progress < 0.69) {
      // Tiny calm breath before placing Tashkeel marks.
      bareTp.paint(canvas, Offset(bareDx, bareDy));
    } else {
      // Phase 2: Sweep right-to-left revealing full vocalized Tashkeel text
      // while fading away bare text behind the nib (zero double-ink darkening).
      final u = ((progress - 0.69) / 0.31).clamp(0.0, 1.0);
      final eased = Curves.easeInOutSine.transform(u);
      final rightX = fullDx + fullTp.width + 14.0;
      final sweepSpan = fullTp.width + 28.0;
      final nibX = rightX - sweepSpan * eased;

      // Remaining un-vocalized bare portion strictly to the left of nibX.
      canvas.saveLayer(layerBounds, Paint());
      bareTp.paint(canvas, Offset(bareDx, bareDy));
      canvas.saveLayer(layerBounds, Paint()..blendMode = BlendMode.dstIn);
      _drawSlantedInverseMask(
        canvas: canvas,
        bounds: layerBounds,
        cutoffX: nibX + 4.0,
        feather: 14.0,
      );
      canvas.restore();
      canvas.restore();

      // Newly vocalized full portion strictly to the right of nibX.
      canvas.saveLayer(layerBounds, Paint());
      fullTp.paint(canvas, Offset(fullDx, fullDy));
      canvas.saveLayer(layerBounds, Paint()..blendMode = BlendMode.dstIn);
      _drawSlantedMask(
        canvas: canvas,
        bounds: layerBounds,
        leftX: nibX - 4.0,
        rightX: rightX,
        feather: 14.0,
      );
      canvas.restore();
      canvas.restore();

      if (u > 0.02 && u < 0.98) {
        final tipY = targetBaseline - 14.0 + math.sin(u * math.pi * 13.0) * 6.0;
        _drawNibShimmer(canvas, Offset(nibX + 2.0, tipY), 19.0, 0.38);
      }
    }

    // Subtle tapered golden flourish underline expanding from center (0.78..1.00).
    if (progress > 0.78) {
      final lineT = Curves.easeOutCubic.transform(
        ((progress - 0.78) / 0.22).clamp(0.0, 1.0),
      );
      final halfW = (fullTp.width * 0.44) * lineT;
      final lineY = size.height - 6.0;
      final cx = size.width * 0.5;
      final linePaint = Paint()
        ..shader = LinearGradient(
          colors: [
            inkColor.withValues(alpha: 0.0),
            inkColor.withValues(alpha: 0.52 * lineT),
            inkColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTRB(cx - halfW, lineY - 1, cx + halfW, lineY + 1))
        ..strokeWidth = 1.15
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(cx - halfW, lineY), Offset(cx + halfW, lineY), linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CalligraphicPhrasePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.glowOpacity != glowOpacity ||
        oldDelegate.inkColor != inkColor;
  }
}
