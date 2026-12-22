import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/utils/svg_path_parser.dart';

/// Contour IDs belonging strictly to the bare letter bodies (written first).
const Set<String> _wordBodyContourIds = {
  'letter-noon-noon-body-0',
  'letter-qaf-sad-interwoven-body-0',
  'letter-qaf-sad-sad-counter-eye-1',
  'letter-qaf-sad-qaf-counter-eye-3',
};

/// Represents a single ordered centerline brush-reveal stroke loaded from
/// `assets/branding/noor_handwriting_strokes.json` with pre-computed metrics
/// for silky-smooth 60/120 Hz mobile rendering.
class HandwritingStroke {
  HandwritingStroke({
    required this.id,
    required this.phase,
    required this.start,
    required this.end,
    required this.width,
    required this.path,
  }) : metrics = path.computeMetrics().toList(growable: false);

  final String id;
  final String phase; // 'word' | 'tashkeel'
  final double start;
  final double end;
  final double width;
  final Path path;
  final List<PathMetric> metrics;
}

/// Pre-parsed bundle separating bare letter bodies (`wordBodyPath`) from dots &
/// diacritics (`tashkeelPath`) so Phase 1 writes the full word cleanly BEFORE
/// Phase 2 places dots and the Quranic `قٓ` wavy Maddah.
class NoorCalligraphyAssets {
  const NoorCalligraphyAssets({
    required this.emblemPath,
    required this.wordBodyPath,
    required this.tashkeelPath,
    required this.strokes,
    required this.wordEnd,
    required this.firstTashkeelStart,
    required this.durationMs,
  });

  final Path emblemPath;
  final Path wordBodyPath;
  final Path tashkeelPath;
  final List<HandwritingStroke> strokes;
  final double wordEnd;
  final double firstTashkeelStart;
  final int durationMs;

  static NoorCalligraphyAssets? _cached;

  static Future<NoorCalligraphyAssets> load() async {
    final existing = _cached;
    if (existing != null) return existing;
    final svgText = await rootBundle.loadString('assets/branding/noor_emblem.svg');
    final jsonText = await rootBundle.loadString(
      'assets/branding/noor_handwriting_strokes.json',
    );
    final parsed = parse(svgText: svgText, jsonText: jsonText);
    _cached = parsed;
    return parsed;
  }

  static NoorCalligraphyAssets parse({
    required String svgText,
    required String jsonText,
  }) {
    final combined = Path()..fillType = PathFillType.evenOdd;
    final wordPath = Path()..fillType = PathFillType.evenOdd;
    final tashPath = Path()..fillType = PathFillType.evenOdd;

    for (final entry in SvgPathParser.extractTaggedPaths(svgText)) {
      final p = SvgPathParser.parse(entry.d);
      combined.addPath(p, Offset.zero);
      if (_wordBodyContourIds.contains(entry.id)) {
        wordPath.addPath(p, Offset.zero);
      } else {
        tashPath.addPath(p, Offset.zero);
      }
    }

    final map = jsonDecode(jsonText) as Map<String, dynamic>;
    final rawStrokes = map['strokes'] as List<dynamic>;
    var maxWordEnd = 0.0;
    var minTashStart = 1.0;

    final strokes = rawStrokes.map((raw) {
      final m = raw as Map<String, dynamic>;
      final phase = (m['phase'] as String?) ?? 'word';
      final start = (m['start'] as num).toDouble();
      final end = (m['end'] as num).toDouble();
      if (phase == 'word' && end > maxWordEnd) {
        maxWordEnd = end;
      } else if (phase == 'tashkeel' && start < minTashStart) {
        minTashStart = start;
      }
      return HandwritingStroke(
        id: m['id'] as String,
        phase: phase,
        start: start,
        end: end,
        width: (m['width'] as num).toDouble(),
        path: SvgPathParser.parse(m['d'] as String, fillType: PathFillType.nonZero),
      );
    }).toList(growable: false);

    return NoorCalligraphyAssets(
      emblemPath: combined,
      wordBodyPath: wordPath,
      tashkeelPath: tashPath,
      strokes: strokes,
      wordEnd: maxWordEnd,
      firstTashkeelStart: minTashStart,
      durationMs: (map['durationMs'] as num?)?.toInt() ?? 3200,
    );
  }
}

/// Renders the exact Noor (ن ق ص) Andalusi emblem via tight two-layer
/// `Canvas.saveLayer` + `BlendMode.dstIn` centerline brush masking:
///   1. Phase 1 (`word`): smoothly writes all bare letter bodies (`ن` → `ق` → `ص`).
///   2. Phase 2 (`tashkeel`): adds dots, the Quranic `قٓ` wavy Maddah, curl,
///      *ihmal* chevron, and miniature `صـ` with a delicate reed-pen tip shimmer.
class NoorCalligraphyPainter extends CustomPainter {
  NoorCalligraphyPainter({
    required this.assets,
    required this.progress,
    required this.glowOpacity,
    this.inkColor = const Color(0xFFFFE9A6),
  });

  final NoorCalligraphyAssets assets;
  final double progress;
  final double glowOpacity;
  final Color inkColor;

  /// Tight bounding box covering all 11 contours (reduces mobile GPU fill cost).
  static const Rect _tightLayerBounds = Rect.fromLTRB(220, 220, 810, 810);

  void _paintMaskedLayer({
    required Canvas canvas,
    required Path targetPath,
    required Paint fillPaint,
    required String phase,
    required List<Offset> activeTips,
  }) {
    canvas.saveLayer(_tightLayerBounds, Paint());
    canvas.drawPath(targetPath, fillPaint);

    canvas.saveLayer(_tightLayerBounds, Paint()..blendMode = BlendMode.dstIn);
    final brushPaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    for (final stroke in assets.strokes) {
      if (stroke.phase != phase || progress <= stroke.start) continue;
      final span = stroke.end - stroke.start;
      final rawT =
          span > 0 ? ((progress - stroke.start) / span).clamp(0.0, 1.0) : 1.0;
      final easedT = Curves.easeInOutSine.transform(rawT);
      brushPaint.strokeWidth = stroke.width;

      for (final metric in stroke.metrics) {
        if (easedT >= 0.999) {
          canvas.drawPath(stroke.path, brushPaint);
        } else {
          final dist = metric.length * easedT;
          final segment = metric.extractPath(0.0, dist);
          canvas.drawPath(segment, brushPaint);
          if (rawT > 0.02 && rawT < 0.98) {
            final tip = metric.getTangentForOffset(dist)?.position;
            if (tip != null) {
              activeTips.add(tip);
            }
          }
        }
      }
    }
    canvas.restore(); // restore dstIn mask layer
    canvas.restore(); // restore target fill layer
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 1024.0;
    final dx = (size.width - 1024.0 * scale) * 0.5;
    final dy = (size.height - 1024.0 * scale) * 0.5;

    // Soft ambient gold aura as the completed wordmark settles.
    if (glowOpacity > 0.01) {
      final center = Offset(size.width * 0.5, size.height * 0.5);
      final glowRadius = math.min(size.width, size.height) * 0.44;
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            inkColor.withValues(alpha: glowOpacity * 0.34),
            inkColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: glowRadius))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26);
      canvas.drawCircle(center, glowRadius, glowPaint);
    }

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    final fillPaint = Paint()
      ..color = inkColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    if (progress >= 0.999) {
      canvas.drawPath(assets.emblemPath, fillPaint);
    } else {
      final activeTips = <Offset>[];

      // Layer 1: Word letter bodies (draw directly with zero saveLayer once done).
      if (progress >= assets.wordEnd) {
        canvas.drawPath(assets.wordBodyPath, fillPaint);
      } else {
        _paintMaskedLayer(
          canvas: canvas,
          targetPath: assets.wordBodyPath,
          fillPaint: fillPaint,
          phase: 'word',
          activeTips: activeTips,
        );
      }

      // Layer 2: Dots & Tashkeel (only after word bodies finish).
      if (progress > assets.firstTashkeelStart) {
        _paintMaskedLayer(
          canvas: canvas,
          targetPath: assets.tashkeelPath,
          fillPaint: fillPaint,
          phase: 'tashkeel',
          activeTips: activeTips,
        );
      }

      // Subtle warm reed-pen nib shimmer following the active stroke tip.
      if (activeTips.isNotEmpty) {
        for (final tip in activeTips) {
          final tipPaint = Paint()
            ..shader = RadialGradient(
              colors: [
                inkColor.withValues(alpha: 0.42),
                inkColor.withValues(alpha: 0.0),
              ],
            ).createShader(Rect.fromCircle(center: tip, radius: 58));
          canvas.drawCircle(tip, 58, tipPaint);
        }
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant NoorCalligraphyPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.glowOpacity != glowOpacity ||
        oldDelegate.inkColor != inkColor ||
        oldDelegate.assets != assets;
  }
}
