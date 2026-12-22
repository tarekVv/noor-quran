import 'dart:ui';

/// Zero-dependency pure-Dart SVG path `d` attribute parser supporting
/// M/m, L/l, H/h, V/v, C/c, and Z/z commands used by `noor_emblem.svg` and
/// `noor_handwriting_strokes.json`.
class SvgPathParser {
  const SvgPathParser._();

  static final RegExp _tokenRegex = RegExp(
    r'[MmLlHhVvCcZz]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?',
  );

  static const int maxPathDataLength = 200000;

  /// Parses an SVG path `d` string into a Flutter [Path].
  /// Malformed, truncated, or oversized input returns safely without throwing.
  static Path parse(String d, {PathFillType fillType = PathFillType.evenOdd}) {
    final path = Path()..fillType = fillType;
    if (d.length > maxPathDataLength) return path;
    final tokens = _tokenRegex.allMatches(d).map((m) => m.group(0)!).toList();
    var i = 0;
    String cmd = '';
    var cx = 0.0;
    var cy = 0.0;
    var sx = 0.0;
    var sy = 0.0;

    bool isCmd(String s) =>
        s.length == 1 && 'MmLlHhVvCcZz'.contains(s);

    double? nextDouble() {
      if (i >= tokens.length) return null;
      final value = double.tryParse(tokens[i++]);
      if (value == null || !value.isFinite) return null;
      return value;
    }

    while (i < tokens.length) {
      if (isCmd(tokens[i])) {
        cmd = tokens[i++];
      }
      switch (cmd) {
        case 'M':
          final x = nextDouble();
          final y = nextDouble();
          if (x == null || y == null) return path;
          cx = x;
          cy = y;
          sx = cx;
          sy = cy;
          path.moveTo(cx, cy);
          cmd = 'L';
          break;
        case 'm':
          final dx = nextDouble();
          final dy = nextDouble();
          if (dx == null || dy == null) return path;
          cx += dx;
          cy += dy;
          sx = cx;
          sy = cy;
          path.moveTo(cx, cy);
          cmd = 'l';
          break;
        case 'L':
          final x = nextDouble();
          final y = nextDouble();
          if (x == null || y == null) return path;
          cx = x;
          cy = y;
          path.lineTo(cx, cy);
          break;
        case 'l':
          final dx = nextDouble();
          final dy = nextDouble();
          if (dx == null || dy == null) return path;
          cx += dx;
          cy += dy;
          path.lineTo(cx, cy);
          break;
        case 'H':
          final x = nextDouble();
          if (x == null) return path;
          cx = x;
          path.lineTo(cx, cy);
          break;
        case 'h':
          final dx = nextDouble();
          if (dx == null) return path;
          cx += dx;
          path.lineTo(cx, cy);
          break;
        case 'V':
          final y = nextDouble();
          if (y == null) return path;
          cy = y;
          path.lineTo(cx, cy);
          break;
        case 'v':
          final dy = nextDouble();
          if (dy == null) return path;
          cy += dy;
          path.lineTo(cx, cy);
          break;
        case 'C':
          final x1 = nextDouble();
          final y1 = nextDouble();
          final x2 = nextDouble();
          final y2 = nextDouble();
          final x = nextDouble();
          final y = nextDouble();
          if (x1 == null ||
              y1 == null ||
              x2 == null ||
              y2 == null ||
              x == null ||
              y == null) {
            return path;
          }
          cx = x;
          cy = y;
          path.cubicTo(x1, y1, x2, y2, cx, cy);
          break;
        case 'c':
          final dx1 = nextDouble();
          final dy1 = nextDouble();
          final dx2 = nextDouble();
          final dy2 = nextDouble();
          final dx = nextDouble();
          final dy = nextDouble();
          if (dx1 == null ||
              dy1 == null ||
              dx2 == null ||
              dy2 == null ||
              dx == null ||
              dy == null) {
            return path;
          }
          final x1 = cx + dx1;
          final y1 = cy + dy1;
          final x2 = cx + dx2;
          final y2 = cy + dy2;
          cx += dx;
          cy += dy;
          path.cubicTo(x1, y1, x2, y2, cx, cy);
          break;
        case 'Z':
        case 'z':
          path.close();
          cx = sx;
          cy = sy;
          break;
        default:
          // Ignore unexpected token safely to avoid infinite loop.
          i++;
      }
    }
    return path;
  }

  /// Extracts all `<path d="..."/>` strings from a simple SVG document.
  static List<String> extractPathData(String svgContent) {
    final regex = RegExp(r'''<path[^>]*\bd="([^"]+)"''', multiLine: true);
    return regex.allMatches(svgContent).map((m) => m.group(1)!).toList();
  }

  /// Extracts `<path id="..." d="..."/>` pairs preserving SVG document order.
  static List<({String id, String d})> extractTaggedPaths(String svgContent) {
    final regex = RegExp(
      r'''<path[^>]*\bid="([^"]+)"[^>]*\bd="([^"]+)"''',
      multiLine: true,
    );
    return regex
        .allMatches(svgContent)
        .map((m) => (id: m.group(1)!, d: m.group(2)!))
        .toList();
  }
}
