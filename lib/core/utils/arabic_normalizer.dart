/// Offline Arabic text normalization utility for smart search.
///
/// Strips Tashkeel / Quranic annotation marks and unifies common letter
/// variants so users can search Quran verses, Surahs, and Azkar without
/// typing diacritics.
class ArabicNormalizer {
  const ArabicNormalizer._();

  // Arabic diacritics, superscript Alef, Quranic annotation marks, and Tatweel.
  static final RegExp _diacriticsRegex = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED\u0640\u06DD\u06DE\u06E9\u06FD\u06FE]',
  );

  static final RegExp _whitespaceRegex = RegExp(r'\s+');

  /// Normalizes Arabic text for accent-insensitive, variant-tolerant matching.
  static String normalize(String input) {
    if (input.isEmpty) return '';
    var text = input.replaceAll(_diacriticsRegex, '');
    text = text
        // Unify Alif variants (أ إ آ ٱ ٲ ٳ) -> ا
        .replaceAll(RegExp(r'[أإآٱٲٳ]'), 'ا')
        // Unify Taa Marbuta -> ه
        .replaceAll('ة', 'ه')
        // Unify Alif Maqsura -> ي
        .replaceAll('ى', 'ي')
        // Unify Hamza seats -> و / ي
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        // Remove decorative Arabic/Quranic parenthesis markers
        .replaceAll(RegExp(r'[﴿﴾۝۞]'), ' ')
        .trim()
        .toLowerCase();
    return text.replaceAll(_whitespaceRegex, ' ');
  }
}
