import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Bare (unvocalized) dedication phrase written during Phase 1 of the splash reveal.
const String kAsimPrayerBare = 'نرجو الدعاء لعاصم بالرحمة';

/// Full vocalized (بالتشكيل) dedication phrase revealed during Phase 2.
const String kAsimPrayerVocalized = 'نَرْجُو الدُّعَاءَ لِعَاصِمٍ بِالرَّحْمَةِ';

/// Displays any single- or multi-line Arabic phrase with the same two-phase
/// right-to-left calligraphic handwriting aesthetic as the Noor (ن ق ص) logo:
///   1. Phase 1 (`0.00..0.66`): writes the bare Arabic lines sequentially top-to-
///      bottom, sweeping each line right-to-left with a slanted Qalam mask.
///   2. Pause (`0.66..0.69`): calm breath before placing Tashkeel marks.
///   3. Phase 2 (`0.69..1.00`): glides back across each line right-to-left
///      replacing bare ink cleanly with full vocalized Tashkeel (zero double-ink
///      darkening), plus an optional tapered golden underline.
class CalligraphicPhraseReveal extends StatelessWidget {
  const CalligraphicPhraseReveal({
    super.key,
    required this.progress,
    required this.glowOpacity,
    this.bareText = kAsimPrayerBare,
    this.vocalizedText = kAsimPrayerVocalized,
    this.fontSize = 26,
    this.lineHeight = 1.9,
    this.maxWidth = 340,
    this.maxLines,
    this.semanticKey = const ValueKey('splash_dedication_phrase'),
    this.showUnderline = true,
    this.disableAnimations = false,
    this.inkColor = const Color(0xFFFFE9A6),
  });

  final double progress;
  final double glowOpacity;
  final String bareText;
  final String vocalizedText;
  final double fontSize;
  final double lineHeight;
  final double maxWidth;
  final int? maxLines;
  final Key semanticKey;
  final bool showUnderline;
  final bool disableAnimations;
  final Color inkColor;

  @override
  Widget build(BuildContext context) {
    final p = disableAnimations ? 1.0 : progress.clamp(0.0, 1.0);
    final textStyle = TextStyle(
      fontFamily: 'Amiri',
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: lineHeight,
      color: inkColor,
    );

    final measureTp = TextPainter(
      text: TextSpan(text: vocalizedText, style: textStyle),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
      maxLines: maxLines,
    )..layout(maxWidth: maxWidth);

    final padY = showUnderline ? 18.0 : 12.0;
    final boxHeight = math.max(52.0, measureTp.height + padY);
    final boxWidth = maxWidth;

    return Semantics(
      key: semanticKey,
      label: vocalizedText,
      readOnly: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: boxWidth,
          height: boxHeight,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _CalligraphicPhrasePainter(
                bareText: bareText,
                vocalizedText: vocalizedText,
                progress: p,
                glowOpacity: disableAnimations ? 0.0 : glowOpacity,
                inkColor: inkColor,
                textStyle: textStyle,
                maxLines: maxLines,
                showUnderline: showUnderline,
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
    required this.bareText,
    required this.vocalizedText,
    required this.progress,
    required this.glowOpacity,
    required this.inkColor,
    required this.textStyle,
    required this.maxLines,
    required this.showUnderline,
  });

  final String bareText;
  final String vocalizedText;
  final double progress;
  final double glowOpacity;
  final Color inkColor;
  final TextStyle textStyle;
  final int? maxLines;
  final bool showUnderline;

  /// Maps single-line normalized word-phase `u` (`0..1`) with subtle natural
  /// pen-lift cadences matching the Qalam writing sound.
  double _cadencedSingleLineProgress(double u) {
    const segs = <(double, double, double, double)>[
      (0.00, 0.21, 0.00, 0.22),
      (0.24, 0.48, 0.22, 0.48),
      (0.51, 0.72, 0.48, 0.72),
      (0.75, 1.00, 0.72, 1.00),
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

  TextPainter _layoutText(String text, double width) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: textStyle),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
      maxLines: maxLines,
    );
    tp.layout(minWidth: width, maxWidth: width);
    return tp;
  }

  List<Rect> _computeBands(
    List<ui.LineMetrics> lines,
    double offsetY,
    double canvasWidth,
    double canvasHeight,
  ) {
    if (lines.isEmpty) {
      return [Rect.fromLTWH(0, 0, canvasWidth, canvasHeight)];
    }
    final bands = <Rect>[];
    for (var i = 0; i < lines.length; i++) {
      final lm = lines[i];
      final top = i == 0
          ? 0.0
          : offsetY + (lines[i - 1].baseline + lines[i - 1].descent + lm.baseline - lm.ascent) * 0.5;
      final bottom = i == lines.length - 1
          ? canvasHeight
          : offsetY + (lm.baseline + lm.descent + lines[i + 1].baseline - lines[i + 1].ascent) * 0.5;
      bands.add(Rect.fromLTRB(0, top, canvasWidth, bottom));
    }
    return bands;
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

  void _paintLineBandMasked({
    required Canvas canvas,
    required TextPainter tp,
    required double dy,
    required Rect band,
    required double leftX,
    required double rightX,
    required double feather,
  }) {
    canvas.save();
    canvas.clipRect(band);
    canvas.saveLayer(band, Paint());
    tp.paint(canvas, Offset(0, dy));
    canvas.saveLayer(band, Paint()..blendMode = BlendMode.dstIn);
    _drawSlantedMask(
      canvas: canvas,
      bounds: band,
      leftX: leftX,
      rightX: rightX,
      feather: feather,
    );
    canvas.restore();
    canvas.restore();
    canvas.restore();
  }

  void _paintLineBandInverseMasked({
    required Canvas canvas,
    required TextPainter tp,
    required double dy,
    required Rect band,
    required double cutoffX,
    required double feather,
  }) {
    canvas.save();
    canvas.clipRect(band);
    canvas.saveLayer(band, Paint());
    tp.paint(canvas, Offset(0, dy));
    canvas.saveLayer(band, Paint()..blendMode = BlendMode.dstIn);
    _drawSlantedInverseMask(
      canvas: canvas,
      bounds: band,
      cutoffX: cutoffX,
      feather: feather,
    );
    canvas.restore();
    canvas.restore();
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.001) return;

    final fullTp = _layoutText(vocalizedText, size.width);
    final bareTp = _layoutText(bareText, size.width);

    final fullLines = fullTp.computeLineMetrics();
    final bareLines = bareTp.computeLineMetrics();

    final topPad = showUnderline ? 2.0 : 4.0;
    final fullBase = fullTp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    final bareBase = bareTp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    final fullDy = topPad;
    final bareDy = fullDy + (fullBase - bareBase);

    final fullBands = _computeBands(fullLines, fullDy, size.width, size.height);
    final bareBands = _computeBands(bareLines, bareDy, size.width, size.height);

    // Subtle soft ambient glow when the phrase settles.
    if (glowOpacity > 0.01) {
      final glowRect = Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.5),
        width: size.width * 0.88,
        height: math.min(size.height, 92),
      );
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            inkColor.withValues(alpha: glowOpacity * 0.22),
            inkColor.withValues(alpha: 0.0),
          ],
        ).createShader(glowRect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
      canvas.drawOval(glowRect, glowPaint);
    }

    if (progress >= 0.999) {
      fullTp.paint(canvas, Offset(0, fullDy));
    } else if (progress <= 0.66) {
      // Phase 1: Write bare letters line-by-line, right-to-left.
      final u = (progress / 0.66).clamp(0.0, 1.0);
      final lineCount = math.max(1, bareLines.length);
      final weights = [
        for (final lm in bareLines) math.max(20.0, lm.width),
      ];
      final totalW = weights.fold<double>(0.0, (a, b) => a + b);

      var acc = 0.0;
      for (var i = 0; i < lineCount; i++) {
        final lm = bareLines.isNotEmpty ? bareLines[i] : null;
        final segStart = totalW > 0 ? acc / totalW : i / lineCount;
        final segEnd = totalW > 0 ? (acc + weights[i]) / totalW : (i + 1) / lineCount;
        acc += weights.isNotEmpty ? weights[i] : 1.0;

        if (u <= segStart) continue;

        final band = bareBands[i];
        final lineRight = lm != null ? lm.left + lm.width + 12.0 : size.width + 12.0;
        final lineWidth = lm != null ? lm.width + 24.0 : size.width + 24.0;

        if (u >= segEnd) {
          canvas.save();
          canvas.clipRect(band);
          bareTp.paint(canvas, Offset(0, bareDy));
          canvas.restore();
          continue;
        }

        final localU = ((u - segStart) / math.max(0.0001, segEnd - segStart)).clamp(0.0, 1.0);
        final frac = lineCount == 1
            ? _cadencedSingleLineProgress(localU)
            : Curves.easeInOutSine.transform(localU);
        final leftEdgeX = lineRight - lineWidth * frac;

        _paintLineBandMasked(
          canvas: canvas,
          tp: bareTp,
          dy: bareDy,
          band: band,
          leftX: leftEdgeX,
          rightX: lineRight,
          feather: 18.0,
        );

        if (localU > 0.02 && localU < 0.98 && lm != null) {
          final tipY = bareDy + lm.baseline - 6.0 + math.sin(localU * math.pi * 9.0) * 4.5;
          _drawNibShimmer(canvas, Offset(leftEdgeX + 6.0, tipY), 22.0, 0.42);
        }
      }
    } else if (progress < 0.69) {
      // Calm breath before placing Tashkeel marks.
      bareTp.paint(canvas, Offset(0, bareDy));
    } else {
      // Phase 2: Sweep line-by-line right-to-left replacing bare text with full
      // vocalized Tashkeel cleanly (zero double-ink darkening).
      final u = ((progress - 0.69) / 0.31).clamp(0.0, 1.0);
      final lineCount = math.max(1, fullLines.length);
      final weights = [
        for (final lm in fullLines) math.max(20.0, lm.width),
      ];
      final totalW = weights.fold<double>(0.0, (a, b) => a + b);

      var acc = 0.0;
      for (var i = 0; i < lineCount; i++) {
        final lm = fullLines.isNotEmpty ? fullLines[i] : null;
        final segStart = totalW > 0 ? acc / totalW : i / lineCount;
        final segEnd = totalW > 0 ? (acc + weights[i]) / totalW : (i + 1) / lineCount;
        acc += weights.isNotEmpty ? weights[i] : 1.0;

        final band = fullBands[i];
        if (u <= segStart) {
          canvas.save();
          canvas.clipRect(band);
          bareTp.paint(canvas, Offset(0, bareDy));
          canvas.restore();
        } else if (u >= segEnd) {
          canvas.save();
          canvas.clipRect(band);
          fullTp.paint(canvas, Offset(0, fullDy));
          canvas.restore();
        } else {
          final localU = ((u - segStart) / math.max(0.0001, segEnd - segStart)).clamp(0.0, 1.0);
          final eased = Curves.easeInOutSine.transform(localU);
          final lineRight = lm != null ? lm.left + lm.width + 14.0 : size.width + 14.0;
          final lineWidth = lm != null ? lm.width + 28.0 : size.width + 28.0;
          final nibX = lineRight - lineWidth * eased;

          _paintLineBandInverseMasked(
            canvas: canvas,
            tp: bareTp,
            dy: bareDy,
            band: band,
            cutoffX: nibX + 4.0,
            feather: 14.0,
          );
          _paintLineBandMasked(
            canvas: canvas,
            tp: fullTp,
            dy: fullDy,
            band: band,
            leftX: nibX - 4.0,
            rightX: lineRight,
            feather: 14.0,
          );

          if (localU > 0.02 && localU < 0.98 && lm != null) {
            final tipY = fullDy + lm.baseline - 13.0 + math.sin(localU * math.pi * 11.0) * 5.0;
            _drawNibShimmer(canvas, Offset(nibX + 2.0, tipY), 18.0, 0.36);
          }
        }
      }
    }

    // Subtle tapered golden flourish underline expanding from center (0.78..1.00).
    if (showUnderline && progress > 0.78) {
      final lineT = Curves.easeOutCubic.transform(
        ((progress - 0.78) / 0.22).clamp(0.0, 1.0),
      );
      final baseW = fullLines.isNotEmpty ? fullLines.last.width : size.width * 0.6;
      final halfW = (baseW * 0.44) * lineT;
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
        oldDelegate.inkColor != inkColor ||
        oldDelegate.bareText != bareText ||
        oldDelegate.vocalizedText != vocalizedText ||
        oldDelegate.showUnderline != showUnderline;
  }
}
