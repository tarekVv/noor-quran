import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Four appearance modes supported by نور / Noor.
enum NoorThemeMode {
  dark,
  light,
  sepia,
  system,
}

/// Six bundled offline Arabic fonts users can choose from in Settings.
enum NoorArabicFont {
  ibmPlex,
  cairo,
  tajawal,
  amiri,
  arefRuqaa,
  scheherazade,
}

extension NoorArabicFontX on NoorArabicFont {
  String get fontFamily {
    switch (this) {
      case NoorArabicFont.ibmPlex:
        return 'IBMPlexSansArabic';
      case NoorArabicFont.cairo:
        return 'Cairo';
      case NoorArabicFont.tajawal:
        return 'Tajawal';
      case NoorArabicFont.amiri:
        return 'Amiri';
      case NoorArabicFont.arefRuqaa:
        return 'ArefRuqaa';
      case NoorArabicFont.scheherazade:
        return 'ScheherazadeNew';
    }
  }

  String get displayNameAr {
    switch (this) {
      case NoorArabicFont.ibmPlex:
        return 'آي بي إم بلكس';
      case NoorArabicFont.cairo:
        return 'كايرو';
      case NoorArabicFont.tajawal:
        return 'تجوّل';
      case NoorArabicFont.amiri:
        return 'أميري';
      case NoorArabicFont.arefRuqaa:
        return 'رقعة عارف';
      case NoorArabicFont.scheherazade:
        return 'شهرزاد';
    }
  }

  String get displayNameEn {
    switch (this) {
      case NoorArabicFont.ibmPlex:
        return 'IBM Plex';
      case NoorArabicFont.cairo:
        return 'Cairo';
      case NoorArabicFont.tajawal:
        return 'Tajawal';
      case NoorArabicFont.amiri:
        return 'Amiri';
      case NoorArabicFont.arefRuqaa:
        return 'Aref Ruqaa';
      case NoorArabicFont.scheherazade:
        return 'Scheherazade';
    }
  }

  String get styleTagAr {
    switch (this) {
      case NoorArabicFont.ibmPlex:
        return 'عصري واضح';
      case NoorArabicFont.cairo:
        return 'شهير وأنيق';
      case NoorArabicFont.tajawal:
        return 'سلس ومريح';
      case NoorArabicFont.amiri:
        return 'نسخ كلاسيكي';
      case NoorArabicFont.arefRuqaa:
        return 'خطّي زخرفي';
      case NoorArabicFont.scheherazade:
        return 'نسخ تراثي';
    }
  }

  String get styleTagEn {
    switch (this) {
      case NoorArabicFont.ibmPlex:
        return 'Modern Sans';
      case NoorArabicFont.cairo:
        return 'Popular Modern';
      case NoorArabicFont.tajawal:
        return 'Smooth Clean';
      case NoorArabicFont.amiri:
        return 'Classic Naskh';
      case NoorArabicFont.arefRuqaa:
        return 'Calligraphic';
      case NoorArabicFont.scheherazade:
        return 'Traditional Naskh';
    }
  }

  double get readingHeight {
    switch (this) {
      case NoorArabicFont.ibmPlex:
      case NoorArabicFont.cairo:
      case NoorArabicFont.tajawal:
        return 1.85;
      case NoorArabicFont.amiri:
        return 1.95;
      case NoorArabicFont.arefRuqaa:
      case NoorArabicFont.scheherazade:
        return 2.05;
    }
  }
}

/// Custom semantic color extension aligned with `docs/UI_UX_SPEC.md`.
/// All text/background pairs are WCAG AA (>= 4.5:1) verified.
@immutable
class NoorColors extends ThemeExtension<NoorColors> {
  const NoorColors({
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.card,
    required this.accent,
    required this.onAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.divider,
    required this.outline,
    required this.highlightChip,
    required this.onHighlightChip,
    required this.success,
    required this.warning,
    required this.error,
    required this.brandGold,
    required this.brandNavy,
    required this.tajweedGhunnah,
    required this.tajweedQalqalah,
    required this.tajweedSilent,
    required this.tajweedMaddLazim,
    required this.tajweedMaddArid,
    required this.isDark,
  });

  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color card;
  final Color accent;
  final Color onAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color divider;
  final Color outline;
  final Color highlightChip;
  final Color onHighlightChip;
  final Color success;
  final Color warning;
  final Color error;
  final Color brandGold;
  final Color brandNavy;
  final Color tajweedGhunnah;
  final Color tajweedQalqalah;
  final Color tajweedSilent;
  final Color tajweedMaddLazim;
  final Color tajweedMaddArid;
  final bool isDark;

  static const Color midnightNavy = Color(0xFF071A29);
  static const Color warmPaleGold = Color(0xFFFFE9A6);
  static const Color obsidianBlack = Color(0xFF000000);

  /// Mode 1: Dark — Midnight / OLED Night (Default Brand Theme)
  static const NoorColors dark = NoorColors(
    background: Color(0xFF000000),
    surface: Color(0xFF071A29),
    surfaceVariant: Color(0xFF0B2235),
    card: Color(0xFF0E2940),
    accent: Color(0xFFFFE9A6),
    onAccent: Color(0xFF071A29),
    textPrimary: Color(0xFFF4EFE6),
    textSecondary: Color(0xFFB8C2CC),
    textMuted: Color(0xFF8C9AA8),
    divider: Color(0xFF1F3D54),
    outline: Color(0xFF3E617D),
    highlightChip: Color(0xFF1A354D),
    onHighlightChip: Color(0xFFFFE9A6),
    success: Color(0xFF5CE0A8),
    warning: Color(0xFFF5B951),
    error: Color(0xFFFF7B7B),
    brandGold: Color(0xFFFFE9A6),
    brandNavy: Color(0xFF071A29),
    tajweedGhunnah: Color(0xFF52D681),
    tajweedQalqalah: Color(0xFF58C4FF),
    tajweedSilent: Color(0xFF8C9AA8),
    tajweedMaddLazim: Color(0xFFFF7F8A),
    tajweedMaddArid: Color(0xFFF5B951),
    isDark: true,
  );

  /// Mode 2: Light — Mushaf Cream
  static const NoorColors light = NoorColors(
    background: Color(0xFFFAF6EE),
    surface: Color(0xFFFFFDF8),
    surfaceVariant: Color(0xFFF3EDE1),
    card: Color(0xFFFFFFFF),
    accent: Color(0xFF7D6215),
    onAccent: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF14191F),
    textSecondary: Color(0xFF4A5560),
    textMuted: Color(0xFF5C6773),
    divider: Color(0xFFE3DAC9),
    outline: Color(0xFFB8AC96),
    highlightChip: Color(0xFFFFE9A6),
    onHighlightChip: Color(0xFF071A29),
    success: Color(0xFF1B6E4F),
    warning: Color(0xFF945D00),
    error: Color(0xFFB3261E),
    brandGold: Color(0xFFFFE9A6),
    brandNavy: Color(0xFF071A29),
    tajweedGhunnah: Color(0xFF166B38),
    tajweedQalqalah: Color(0xFF0D5E8F),
    tajweedSilent: Color(0xFF6E6A63),
    tajweedMaddLazim: Color(0xFFA61C2E),
    tajweedMaddArid: Color(0xFF9C5700),
    isDark: false,
  );

  /// Mode 3: Warm Sepia
  static const NoorColors sepia = NoorColors(
    background: Color(0xFFF2E7D3),
    surface: Color(0xFFEFE3CD),
    surfaceVariant: Color(0xFFE8DAC0),
    card: Color(0xFFF7EFE0),
    accent: Color(0xFF6E5410),
    onAccent: Color(0xFFFAF6EE),
    textPrimary: Color(0xFF1E1B16),
    textSecondary: Color(0xFF4F4639),
    textMuted: Color(0xFF5D5343),
    divider: Color(0xFFD7C8AC),
    outline: Color(0xFFA9987A),
    highlightChip: Color(0xFFFFE9A6),
    onHighlightChip: Color(0xFF071A29),
    success: Color(0xFF196144),
    warning: Color(0xFF824E00),
    error: Color(0xFF9E221B),
    brandGold: Color(0xFFFFE9A6),
    brandNavy: Color(0xFF071A29),
    tajweedGhunnah: Color(0xFF166B38),
    tajweedQalqalah: Color(0xFF0D5E8F),
    tajweedSilent: Color(0xFF6E6A63),
    tajweedMaddLazim: Color(0xFFA61C2E),
    tajweedMaddArid: Color(0xFF9C5700),
    isDark: false,
  );

  @override
  NoorColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceVariant,
    Color? card,
    Color? accent,
    Color? onAccent,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? divider,
    Color? outline,
    Color? highlightChip,
    Color? onHighlightChip,
    Color? success,
    Color? warning,
    Color? error,
    Color? brandGold,
    Color? brandNavy,
    Color? tajweedGhunnah,
    Color? tajweedQalqalah,
    Color? tajweedSilent,
    Color? tajweedMaddLazim,
    Color? tajweedMaddArid,
    bool? isDark,
  }) {
    return NoorColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      card: card ?? this.card,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      divider: divider ?? this.divider,
      outline: outline ?? this.outline,
      highlightChip: highlightChip ?? this.highlightChip,
      onHighlightChip: onHighlightChip ?? this.onHighlightChip,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      brandGold: brandGold ?? this.brandGold,
      brandNavy: brandNavy ?? this.brandNavy,
      tajweedGhunnah: tajweedGhunnah ?? this.tajweedGhunnah,
      tajweedQalqalah: tajweedQalqalah ?? this.tajweedQalqalah,
      tajweedSilent: tajweedSilent ?? this.tajweedSilent,
      tajweedMaddLazim: tajweedMaddLazim ?? this.tajweedMaddLazim,
      tajweedMaddArid: tajweedMaddArid ?? this.tajweedMaddArid,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  NoorColors lerp(ThemeExtension<NoorColors>? other, double t) {
    if (other is! NoorColors) return this;
    return NoorColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      card: Color.lerp(card, other.card, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      highlightChip: Color.lerp(highlightChip, other.highlightChip, t)!,
      onHighlightChip: Color.lerp(onHighlightChip, other.onHighlightChip, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      brandGold: Color.lerp(brandGold, other.brandGold, t)!,
      brandNavy: Color.lerp(brandNavy, other.brandNavy, t)!,
      tajweedGhunnah: Color.lerp(tajweedGhunnah, other.tajweedGhunnah, t)!,
      tajweedQalqalah: Color.lerp(tajweedQalqalah, other.tajweedQalqalah, t)!,
      tajweedSilent: Color.lerp(tajweedSilent, other.tajweedSilent, t)!,
      tajweedMaddLazim: Color.lerp(tajweedMaddLazim, other.tajweedMaddLazim, t)!,
      tajweedMaddArid: Color.lerp(tajweedMaddArid, other.tajweedMaddArid, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension NoorThemeContext on BuildContext {
  NoorColors get noor => Theme.of(this).extension<NoorColors>() ?? NoorColors.dark;
}

class NoorTheme {
  const NoorTheme._();

  static ThemeData build(
    NoorColors c, {
    required bool isArabic,
    NoorArabicFont arabicFont = NoorArabicFont.ibmPlex,
  }) {
    final uiFont = isArabic ? arabicFont.fontFamily : 'Inter';
    final brightness = c.isDark ? Brightness.dark : Brightness.light;
    final primary = c.isDark ? NoorColors.warmPaleGold : NoorColors.midnightNavy;
    final onPrimary = c.isDark ? NoorColors.midnightNavy : Colors.white;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      secondary: c.accent,
      onSecondary: c.onAccent,
      error: c.error,
      onError: c.isDark ? NoorColors.midnightNavy : Colors.white,
      surface: c.background,
      onSurface: c.textPrimary,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surfaceVariant,
      surfaceContainerHigh: c.card,
      onSurfaceVariant: c.textSecondary,
      outline: c.outline,
      outlineVariant: c.divider,
    );

    final baseTextTheme = ThemeData(brightness: brightness).textTheme.apply(
          fontFamily: uiFont,
          bodyColor: c.textPrimary,
          displayColor: c.textPrimary,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.background,
      fontFamily: uiFont,
      textTheme: baseTextTheme.copyWith(
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          height: 1.35,
          color: c.textPrimary,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          height: 1.35,
          color: c.textPrimary,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          fontSize: 14,
          height: 1.5,
          color: c.textPrimary,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          fontSize: 12,
          height: 1.4,
          color: c.textSecondary,
        ),
        labelLarge: baseTextTheme.labelLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
        labelSmall: baseTextTheme.labelSmall?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          height: 1.25,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: uiFont,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: c.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: c.divider, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: c.divider,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.isDark
            ? const Color(0xFF1A354D)
            : NoorColors.warmPaleGold,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(
              color: c.isDark
                  ? NoorColors.warmPaleGold
                  : NoorColors.midnightNavy,
            );
          }
          return IconThemeData(color: c.textMuted);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: uiFont,
            fontSize: 11,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected
                ? (c.isDark
                    ? NoorColors.warmPaleGold
                    : NoorColors.midnightNavy)
                : c.textMuted,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.isDark
            ? const Color(0xFF1A354D)
            : NoorColors.warmPaleGold,
        selectedIconTheme: IconThemeData(
          color: c.isDark ? NoorColors.warmPaleGold : NoorColors.midnightNavy,
        ),
        unselectedIconTheme: IconThemeData(color: c.textMuted),
        selectedLabelTextStyle: TextStyle(
          fontFamily: uiFont,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: c.isDark ? NoorColors.warmPaleGold : NoorColors.midnightNavy,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontFamily: uiFont,
          fontSize: 12,
          color: c.textMuted,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return c.isDark ? NoorColors.midnightNavy : Colors.white;
          }
          return c.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primary;
          }
          return c.surfaceVariant;
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.isDark ? c.card : NoorColors.midnightNavy,
        contentTextStyle: TextStyle(
          fontFamily: uiFont,
          color: const Color(0xFFF4EFE6),
          fontSize: 13,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      extensions: [c],
    );
  }
}
