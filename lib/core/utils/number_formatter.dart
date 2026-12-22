/// Locale-aware numeral formatter for Arabic and English UI modes.
class NoorNumberFormatter {
  const NoorNumberFormatter._();

  static const _arabicIndicDigits = [
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];

  /// Converts ASCII digits to Eastern Arabic-Indic digits when [useArabicIndic]
  /// is true; otherwise returns standard Western digits.
  static String format(Object value, {bool useArabicIndic = false}) {
    final s = value.toString();
    if (!useArabicIndic) return s;
    final buffer = StringBuffer();
    for (final code in s.codeUnits) {
      if (code >= 48 && code <= 57) {
        buffer.write(_arabicIndicDigits[code - 48]);
      } else {
        buffer.writeCharCode(code);
      }
    }
    return buffer.toString();
  }
}
