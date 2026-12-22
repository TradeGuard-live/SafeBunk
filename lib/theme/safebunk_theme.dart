import 'package:flutter/material.dart';

import '../models/enums.dart';

class SafeBunkThemeExtension extends ThemeExtension<SafeBunkThemeExtension> {
  final Color safeColor;
  final Color safeBgColor;
  final Color approachingColor;
  final Color approachingBgColor;
  final Color belowColor;
  final Color belowBgColor;
  final Color neutralColor;
  final Color neutralBgColor;
  final Color proxyColor;
  final Color proxyBgColor;
  final Color cardBorderColor;
  final Color mutedTextColor;
  final Color heroGradientStart;
  final Color heroGradientEnd;
  final Color accentSoftColor;

  const SafeBunkThemeExtension({
    required this.safeColor,
    required this.safeBgColor,
    required this.approachingColor,
    required this.approachingBgColor,
    required this.belowColor,
    required this.belowBgColor,
    required this.neutralColor,
    required this.neutralBgColor,
    required this.proxyColor,
    required this.proxyBgColor,
    required this.cardBorderColor,
    required this.mutedTextColor,
    required this.heroGradientStart,
    required this.heroGradientEnd,
    required this.accentSoftColor,
  });

  Color colorForHealth(AttendanceHealthStatus status) => switch (status) {
        AttendanceHealthStatus.safe => safeColor,
        AttendanceHealthStatus.approaching => approachingColor,
        AttendanceHealthStatus.below => belowColor,
        AttendanceHealthStatus.neutral => neutralColor,
      };

  Color bgForHealth(AttendanceHealthStatus status) => switch (status) {
        AttendanceHealthStatus.safe => safeBgColor,
        AttendanceHealthStatus.approaching => approachingBgColor,
        AttendanceHealthStatus.below => belowBgColor,
        AttendanceHealthStatus.neutral => neutralBgColor,
      };

  @override
  SafeBunkThemeExtension copyWith({
    Color? safeColor,
    Color? safeBgColor,
    Color? approachingColor,
    Color? approachingBgColor,
    Color? belowColor,
    Color? belowBgColor,
    Color? neutralColor,
    Color? neutralBgColor,
    Color? proxyColor,
    Color? proxyBgColor,
    Color? cardBorderColor,
    Color? mutedTextColor,
    Color? heroGradientStart,
    Color? heroGradientEnd,
    Color? accentSoftColor,
  }) {
    return SafeBunkThemeExtension(
      safeColor: safeColor ?? this.safeColor,
      safeBgColor: safeBgColor ?? this.safeBgColor,
      approachingColor: approachingColor ?? this.approachingColor,
      approachingBgColor: approachingBgColor ?? this.approachingBgColor,
      belowColor: belowColor ?? this.belowColor,
      belowBgColor: belowBgColor ?? this.belowBgColor,
      neutralColor: neutralColor ?? this.neutralColor,
      neutralBgColor: neutralBgColor ?? this.neutralBgColor,
      proxyColor: proxyColor ?? this.proxyColor,
      proxyBgColor: proxyBgColor ?? this.proxyBgColor,
      cardBorderColor: cardBorderColor ?? this.cardBorderColor,
      mutedTextColor: mutedTextColor ?? this.mutedTextColor,
      heroGradientStart: heroGradientStart ?? this.heroGradientStart,
      heroGradientEnd: heroGradientEnd ?? this.heroGradientEnd,
      accentSoftColor: accentSoftColor ?? this.accentSoftColor,
    );
  }

  @override
  SafeBunkThemeExtension lerp(
    covariant ThemeExtension<SafeBunkThemeExtension>? other,
    double t,
  ) {
    if (other is! SafeBunkThemeExtension) return this;
    return SafeBunkThemeExtension(
      safeColor: Color.lerp(safeColor, other.safeColor, t)!,
      safeBgColor: Color.lerp(safeBgColor, other.safeBgColor, t)!,
      approachingColor: Color.lerp(approachingColor, other.approachingColor, t)!,
      approachingBgColor:
          Color.lerp(approachingBgColor, other.approachingBgColor, t)!,
      belowColor: Color.lerp(belowColor, other.belowColor, t)!,
      belowBgColor: Color.lerp(belowBgColor, other.belowBgColor, t)!,
      neutralColor: Color.lerp(neutralColor, other.neutralColor, t)!,
      neutralBgColor: Color.lerp(neutralBgColor, other.neutralBgColor, t)!,
      proxyColor: Color.lerp(proxyColor, other.proxyColor, t)!,
      proxyBgColor: Color.lerp(proxyBgColor, other.proxyBgColor, t)!,
      cardBorderColor: Color.lerp(cardBorderColor, other.cardBorderColor, t)!,
      mutedTextColor: Color.lerp(mutedTextColor, other.mutedTextColor, t)!,
      heroGradientStart:
          Color.lerp(heroGradientStart, other.heroGradientStart, t)!,
      heroGradientEnd: Color.lerp(heroGradientEnd, other.heroGradientEnd, t)!,
      accentSoftColor: Color.lerp(accentSoftColor, other.accentSoftColor, t)!,
    );
  }
}

class ThemePreviewSpec {
  final SafeBunkThemeId id;
  final String name;
  final String subtitle;
  final List<Color> swatches;
  final bool isDark;

  const ThemePreviewSpec({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.swatches,
    required this.isDark,
  });
}

class SafeBunkThemes {
  static const List<Color> subjectColorPalette = [
    Color(0xFF10B981), // Emerald Mint
    Color(0xFF3B82F6), // Royal Blue
    Color(0xFF8B5CF6), // Violet
    Color(0xFFF97316), // Tangerine
    Color(0xFFEC4899), // Rose Pink
    Color(0xFF06B6D4), // Cyan
    Color(0xFFEAB308), // Amber Gold
    Color(0xFFEF4444), // Coral Red
    Color(0xFF14B8A6), // Teal
    Color(0xFF6366F1), // Indigo
  ];

  static const List<ThemePreviewSpec> allSpecs = [
    ThemePreviewSpec(
      id: SafeBunkThemeId.mintDefault,
      name: 'Mint Fresh',
      subtitle: 'Default SafeBunk crisp mint & forest clarity',
      swatches: [
        Color(0xFFF3FAF7),
        Color(0xFF10B981),
        Color(0xFF059669),
        Color(0xFF0F2922),
      ],
      isDark: false,
    ),
    ThemePreviewSpec(
      id: SafeBunkThemeId.peachyCozy,
      name: 'Peachy Cozy',
      subtitle: 'Warm peach, cream & coral aesthetics',
      swatches: [
        Color(0xFFFFF8F3),
        Color(0xFFF4845F),
        Color(0xFFF25C54),
        Color(0xFF3B231C),
      ],
      isDark: false,
    ),
    ThemePreviewSpec(
      id: SafeBunkThemeId.lavenderDream,
      name: 'Lavender Dream',
      subtitle: 'Soft lavender, pastel lilac & tranquil focus',
      swatches: [
        Color(0xFFF6F3FF),
        Color(0xFF7C5DFA),
        Color(0xFFA78BFA),
        Color(0xFF1E1633),
      ],
      isDark: false,
    ),
    ThemePreviewSpec(
      id: SafeBunkThemeId.midnightMochi,
      name: 'Midnight Mochi',
      subtitle: 'Deep midnight plum surfaces & lavender glow',
      swatches: [
        Color(0xFF130E24),
        Color(0xFF21193B),
        Color(0xFFC084FC),
        Color(0xFFF5F3FF),
      ],
      isDark: true,
    ),
    ThemePreviewSpec(
      id: SafeBunkThemeId.midnightDark,
      name: 'Midnight Dark',
      subtitle: 'High-contrast dark mode & electric blue neon',
      swatches: [
        Color(0xFF080C14),
        Color(0xFF111827),
        Color(0xFF38BDF8),
        Color(0xFF2563EB),
      ],
      isDark: true,
    ),
    ThemePreviewSpec(
      id: SafeBunkThemeId.systemDefault,
      name: 'System Default',
      subtitle: 'Follows Android Light (Mint) / Dark (Midnight)',
      swatches: [
        Color(0xFFF3FAF7),
        Color(0xFF10B981),
        Color(0xFF111827),
        Color(0xFF38BDF8),
      ],
      isDark: false,
    ),
  ];

  static ThemeData buildTheme(
    SafeBunkThemeId id, {
    Brightness platformBrightness = Brightness.light,
  }) {
    final resolved = id == SafeBunkThemeId.systemDefault
        ? (platformBrightness == Brightness.dark
            ? SafeBunkThemeId.midnightDark
            : SafeBunkThemeId.mintDefault)
        : id;

    switch (resolved) {
      case SafeBunkThemeId.mintDefault:
      case SafeBunkThemeId.systemDefault:
        return _createTheme(
          brightness: Brightness.light,
          primary: const Color(0xFF0E9F6E),
          onPrimary: Colors.white,
          secondary: const Color(0xFF059669),
          scaffoldBg: const Color(0xFFF6FBF8),
          surface: Colors.white,
          surfaceVariant: const Color(0xFFEAF6F0),
          textColor: const Color(0xFF102A22),
          mutedText: const Color(0xFF5A756B),
          borderColor: const Color(0xFFDCEBE3),
          heroStart: const Color(0xFF0E9F6E),
          heroEnd: const Color(0xFF047857),
          accentSoft: const Color(0xFFE4F7EF),
        );

      case SafeBunkThemeId.peachyCozy:
        return _createTheme(
          brightness: Brightness.light,
          primary: const Color(0xFFE86A4A),
          onPrimary: Colors.white,
          secondary: const Color(0xFFF4845F),
          scaffoldBg: const Color(0xFFFFF7F2),
          surface: const Color(0xFFFFFFFF),
          surfaceVariant: const Color(0xFFFFEBE0),
          textColor: const Color(0xFF331E18),
          mutedText: const Color(0xFF7A5A50),
          borderColor: const Color(0xFFF6D9CC),
          heroStart: const Color(0xFFF4845F),
          heroEnd: const Color(0xFFE05353),
          accentSoft: const Color(0xFFFFE5D9),
        );

      case SafeBunkThemeId.lavenderDream:
        return _createTheme(
          brightness: Brightness.light,
          primary: const Color(0xFF7C5DFA),
          onPrimary: Colors.white,
          secondary: const Color(0xFF9F85FF),
          scaffoldBg: const Color(0xFFF6F3FF),
          surface: const Color(0xFFFFFFFF),
          surfaceVariant: const Color(0xFFEDE8FF),
          textColor: const Color(0xFF1F1638),
          mutedText: const Color(0xFF635985),
          borderColor: const Color(0xFFDDD5FA),
          heroStart: const Color(0xFF7C5DFA),
          heroEnd: const Color(0xFF5B3FD9),
          accentSoft: const Color(0xFFEAE3FF),
        );

      case SafeBunkThemeId.midnightMochi:
        return _createTheme(
          brightness: Brightness.dark,
          primary: const Color(0xFFC084FC),
          onPrimary: const Color(0xFF1A0F2E),
          secondary: const Color(0xFFA855F7),
          scaffoldBg: const Color(0xFF120D22),
          surface: const Color(0xFF1D1635),
          surfaceVariant: const Color(0xFF2B224A),
          textColor: const Color(0xFFF4EFFA),
          mutedText: const Color(0xFFB4A8D1),
          borderColor: const Color(0xFF342A58),
          heroStart: const Color(0xFF581C87),
          heroEnd: const Color(0xFF3B0764),
          accentSoft: const Color(0xFF2E2252),
        );

      case SafeBunkThemeId.midnightDark:
        return _createTheme(
          brightness: Brightness.dark,
          primary: const Color(0xFF38BDF8),
          onPrimary: const Color(0xFF041423),
          secondary: const Color(0xFF2563EB),
          scaffoldBg: const Color(0xFF080C14),
          surface: const Color(0xFF111827),
          surfaceVariant: const Color(0xFF1E293B),
          textColor: const Color(0xFFF8FAFC),
          mutedText: const Color(0xFF94A3B8),
          borderColor: const Color(0xFF243247),
          heroStart: const Color(0xFF0284C7),
          heroEnd: const Color(0xFF1D4ED8),
          accentSoft: const Color(0xFF0F2942),
        );
    }
  }

  static ThemeData _createTheme({
    required Brightness brightness,
    required Color primary,
    required Color onPrimary,
    required Color secondary,
    required Color scaffoldBg,
    required Color surface,
    required Color surfaceVariant,
    required Color textColor,
    required Color mutedText,
    required Color borderColor,
    required Color heroStart,
    required Color heroEnd,
    required Color accentSoft,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: accentSoft,
      onPrimaryContainer: textColor,
      secondary: secondary,
      onSecondary: onPrimary,
      secondaryContainer: surfaceVariant,
      onSecondaryContainer: textColor,
      tertiary: const Color(0xFF3B82F6),
      onTertiary: Colors.white,
      error: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
      onError: Colors.white,
      surface: surface,
      onSurface: textColor,
      surfaceContainerHighest: surfaceVariant,
      onSurfaceVariant: mutedText,
      outline: borderColor,
      shadow: Colors.black.withValues(alpha: isDark ? 0.45 : 0.08),
    );

    final ext = SafeBunkThemeExtension(
      safeColor: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
      safeBgColor: isDark ? const Color(0xFF0D3326) : const Color(0xFFD1FAE5),
      approachingColor:
          isDark ? const Color(0xFFFACC15) : const Color(0xFFCA8A04),
      approachingBgColor:
          isDark ? const Color(0xFF3B2E08) : const Color(0xFFFEF9C3),
      belowColor: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
      belowBgColor: isDark ? const Color(0xFF3F1519) : const Color(0xFFFEE2E2),
      neutralColor: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
      neutralBgColor:
          isDark ? const Color(0xFF15294A) : const Color(0xFFDBEAFE),
      proxyColor: isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
      proxyBgColor:
          isDark ? const Color(0xFF2E1E59) : const Color(0xFFEDE9FE),
      cardBorderColor: borderColor,
      mutedTextColor: mutedText,
      heroGradientStart: heroStart,
      heroGradientEnd: heroEnd,
      accentSoftColor: accentSoft,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      extensions: [ext],
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: textColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textColor,
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: accentSoft,
        elevation: 0,
        height: 66,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : mutedText,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? primary : mutedText,
            size: 23,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceVariant.withValues(alpha: 0.65),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textColor,
          side: BorderSide(color: borderColor),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        selectedColor: accentSoft,
        side: BorderSide(color: borderColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: TextStyle(color: textColor, fontWeight: FontWeight.w600),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      dividerTheme: DividerThemeData(color: borderColor, thickness: 1),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
        ),
        titleLarge: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: TextStyle(color: textColor),
        bodyMedium: TextStyle(color: textColor),
        bodySmall: TextStyle(color: mutedText),
      ),
    );
  }
}

extension SafeBunkThemeContext on BuildContext {
  SafeBunkThemeExtension get sbTheme =>
      Theme.of(this).extension<SafeBunkThemeExtension>()!;
  ColorScheme get colors => Theme.of(this).colorScheme;
}
