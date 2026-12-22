import 'package:flutter/material.dart';

/// Returns the Private Use Area glyph codepoint for Surah [surahNumber] (1..114)
/// in the bundled Quran.com `SurahNames.ttf` calligraphic font (`\uE001`..`\uE114`).
String surahCalligraphyGlyph(int surahNumber) {
  final n = surahNumber.clamp(1, 114).toString().padLeft(3, '0');
  return String.fromCharCode(int.parse('e$n', radix: 16));
}

/// Renders a Surah name using the bundled Quran.com calligraphic `SurahNames`
/// font while exposing proper Arabic semantics for accessibility.
class SurahCalligraphyName extends StatelessWidget {
  const SurahCalligraphyName({
    super.key,
    required this.surahNumber,
    required this.semanticNameAr,
    this.fontSize = 30,
    required this.color,
    this.textAlign = TextAlign.start,
  });

  final int surahNumber;
  final String semanticNameAr;
  final double fontSize;
  final Color color;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'سورة $semanticNameAr',
      excludeSemantics: true,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Text(
          surahCalligraphyGlyph(surahNumber),
          maxLines: 1,
          overflow: TextOverflow.visible,
          textAlign: textAlign,
          style: TextStyle(
            fontFamily: 'SurahNames',
            fontSize: fontSize,
            height: 1.25,
            color: color,
          ),
        ),
      ),
    );
  }
}
