import 'package:flutter/material.dart';

class AppTheme {
  // Core slate & deep-navy surfaces
  static const Color bgDark = Color(0xFF070E1A);
  static const Color bgAccent = Color(0xFF10203B);
  static const Color surfaceCard = Color(0xFF101B2E);
  static const Color surfaceElevated = Color(0xFF182742);
  static const Color surfaceGlass = Color(0xFF1F3252);

  // Brand & semantic accents
  static const Color gold = Color(0xFF38BDF8); // Sky cyan primary
  static const Color goldLight = Color(0xFF7DD3FC);
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldLight = Color(0xFF34D399);
  static const Color amber = Color(0xFFF59E0B);
  static const Color amberLight = Color(0xFFFBBF24);
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerLight = Color(0xFFF87171);

  // Typography colors
  static const Color ivory = Color(0xFFF8FAFC);
  static const Color mutedText = Color(0xFF94A3B8);
  static const Color subtleBorder = Color(0x337DD3FC);

  static const BoxDecoration screenBackdropDecoration = BoxDecoration(
    gradient: RadialGradient(
      center: Alignment(0, -0.55),
      radius: 1.35,
      colors: <Color>[
        Color(0xFF173058),
        Color(0xFF0C172B),
        bgDark,
      ],
      stops: <double>[0.0, 0.55, 1.0],
    ),
  );

  static ButtonStyle primaryPillButtonStyle({
    Color background = gold,
    Color foreground = const Color(0xFF04111F),
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 20,
      vertical: 14,
    ),
    double radius = 16,
  }) {
    return FilledButton.styleFrom(
      backgroundColor: background,
      foregroundColor: foreground,
      disabledBackgroundColor: const Color(0xFF1E2D45),
      disabledForegroundColor: const Color(0xFF64748B),
      elevation: 3,
      shadowColor: background.withValues(alpha: 0.45),
      padding: padding,
      textStyle: const TextStyle(
        fontWeight: FontWeight.w900,
        fontSize: 15,
        letterSpacing: 0.2,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  static ButtonStyle tonalSecondaryButtonStyle({
    Color accent = gold,
    Color background = surfaceElevated,
    Color foreground = ivory,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 13,
    ),
    double radius = 16,
  }) {
    return OutlinedButton.styleFrom(
      backgroundColor: background.withValues(alpha: 0.88),
      foregroundColor: foreground,
      disabledBackgroundColor: const Color(0x66131F33),
      disabledForegroundColor: const Color(0xFF475569),
      side: BorderSide(color: accent.withValues(alpha: 0.42), width: 1.3),
      padding: padding,
      textStyle: const TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 14,
        letterSpacing: 0.15,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  static ThemeData buildTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: gold,
      brightness: Brightness.dark,
      primary: gold,
      onPrimary: const Color(0xFF04111F),
      secondary: emeraldLight,
      surface: surfaceCard,
      onSurface: ivory,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgDark,
      colorScheme: colorScheme,
      cardTheme: CardThemeData(
        color: surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: subtleBorder, width: 1.1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: primaryPillButtonStyle(),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: tonalSecondaryButtonStyle(),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: goldLight,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return gold;
            }
            return surfaceElevated;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFF04111F);
            }
            return ivory;
          }),
          side: const WidgetStatePropertyAll(
            BorderSide(color: Color(0x407DD3FC)),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceElevated,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0x387DD3FC)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0x387DD3FC)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: gold, width: 1.8),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceElevated,
        selectedColor: gold.withValues(alpha: 0.24),
        side: const BorderSide(color: Color(0x387DD3FC)),
        labelStyle: const TextStyle(
          color: ivory,
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceElevated,
        contentTextStyle: const TextStyle(
          color: ivory,
          fontWeight: FontWeight.w700,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: subtleBorder),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
    );
  }
}
