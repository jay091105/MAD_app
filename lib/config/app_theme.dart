import 'package:flutter/material.dart';

class AppTheme {
  // ─── Brand / Primary ───────────────────────────────────────────────
  static const Color primaryEmerald     = Color(0xFF6366F1); // Indigo-500
  static const Color primaryEmeraldDark = Color(0xFF4F46E5); // Indigo-600
  static const Color accentGreen        = Color(0xFF10B981); // Emerald-500

  // ─── Light Mode ────────────────────────────────────────────────────
  static const Color primaryBackground  = Color(0xFFF8FAFC); // Slate-50
  static const Color scaffoldBackground = Color(0xFFF8FAFC);
  static const Color surfaceColor       = Color(0xFFFFFFFF);

  // ─── Dark Mode ─────────────────────────────────────────────────────
  static const Color darkBackground = Color(0xFF0A0C10);
  static const Color darkSurface    = Color(0xFF13161C);
  static const Color darkCard       = Color(0xFF1A1E27);

  // ─── Status ────────────────────────────────────────────────────────
  static const Color errorRed     = Color(0xFFEF4444);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color successGreen = Color(0xFF10B981);

  // ─── Text ──────────────────────────────────────────────────────────
  static const Color textPrimary       = Color(0xFF0F172A); // Slate-900
  static const Color textSecondary     = Color(0xFF64748B); // Slate-500
  static const Color darkTextPrimary   = Color(0xFFF1F5F9); // Slate-100
  static const Color darkTextSecondary = Color(0xFF94A3B8); // Slate-400

  // ─── Borders ───────────────────────────────────────────────────────
  static const Color borderColor = Color(0xFFE2E8F0); // Slate-200
  static const Color darkBorder  = Color(0xFF1E2530); // Raised dark

  // ─── Legacy aliases (for files using old names) ───────────────────
  static const Color primaryGreen      = primaryEmerald;
  static const Color primaryGreenLight = Color(0xFFA5B4FC); // Indigo-300
  static const Color primaryGreenDark  = primaryEmeraldDark;
  static const Color accentGreenAlias  = accentGreen;
  static const Color lightGreen        = Color(0xFFEEF2FF); // Indigo-50

  // ─── Shared shadow ────────────────────────────────────────────────
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.06),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  // ═══════════════════════════════════════════════════════════════════
  //  LIGHT THEME
  // ═══════════════════════════════════════════════════════════════════
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: scaffoldBackground,
    colorScheme: const ColorScheme.light(
      primary: primaryEmerald,
      secondary: accentGreen,
      surface: surfaceColor,
      onPrimary: Colors.white,
      onSurface: textPrimary,
      onSurfaceVariant: textSecondary,
      outline: borderColor,
      error: errorRed,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: scaffoldBackground,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      foregroundColor: textPrimary,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        letterSpacing: -0.3,
      ),
      iconTheme: IconThemeData(color: textPrimary, size: 22),
    ),
    textTheme: const TextTheme(
      displaySmall:  TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: textPrimary, letterSpacing: -1.2, height: 1.1),
      headlineLarge: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: textPrimary, letterSpacing: -0.8),
      headlineMedium:TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: textPrimary, letterSpacing: -0.5),
      titleLarge:    TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: textPrimary),
      titleMedium:   TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary),
      bodyLarge:     TextStyle(fontSize: 16, color: textPrimary, height: 1.6),
      bodyMedium:    TextStyle(fontSize: 14, color: textSecondary, height: 1.5),
      bodySmall:     TextStyle(fontSize: 12, color: textSecondary),
      labelLarge:    TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.1),
    ),
    cardTheme: CardThemeData(
      color: surfaceColor,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: borderColor, width: 1),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryEmerald, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorRed, width: 1.8),
      ),
      hintStyle: const TextStyle(color: textSecondary, fontSize: 14, fontWeight: FontWeight.w400),
      labelStyle: const TextStyle(color: textSecondary, fontSize: 14),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryEmerald,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 52),
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.1),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primaryEmerald,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primaryEmerald,
        minimumSize: const Size(double.infinity, 52),
        side: const BorderSide(color: primaryEmerald, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: borderColor,
      thickness: 1,
      space: 1,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFFEEF2FF),
      labelStyle: const TextStyle(color: primaryEmerald, fontSize: 13, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: textPrimary,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      behavior: SnackBarBehavior.floating,
    ),
  );

  // ═══════════════════════════════════════════════════════════════════
  //  DARK THEME
  // ═══════════════════════════════════════════════════════════════════
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: darkBackground,
    colorScheme: const ColorScheme.dark(
      primary: primaryEmerald,
      secondary: accentGreen,
      surface: darkSurface,
      onPrimary: Colors.white,
      onSurface: darkTextPrimary,
      onSurfaceVariant: darkTextSecondary,
      outline: darkBorder,
      error: errorRed,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: darkBackground,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      foregroundColor: darkTextPrimary,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: darkTextPrimary,
        letterSpacing: -0.3,
      ),
      iconTheme: IconThemeData(color: darkTextPrimary, size: 22),
    ),
    textTheme: const TextTheme(
      displaySmall:  TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: darkTextPrimary, letterSpacing: -1.2, height: 1.1),
      headlineLarge: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: darkTextPrimary, letterSpacing: -0.8),
      headlineMedium:TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: darkTextPrimary, letterSpacing: -0.5),
      titleLarge:    TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: darkTextPrimary),
      titleMedium:   TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: darkTextPrimary),
      bodyLarge:     TextStyle(fontSize: 16, color: darkTextPrimary, height: 1.6),
      bodyMedium:    TextStyle(fontSize: 14, color: darkTextSecondary, height: 1.5),
      bodySmall:     TextStyle(fontSize: 12, color: darkTextSecondary),
      labelLarge:    TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.1),
    ),
    cardTheme: CardThemeData(
      color: darkCard,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: darkBorder, width: 1),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: darkSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: darkBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: darkBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryEmerald, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorRed, width: 1.8),
      ),
      hintStyle: const TextStyle(color: darkTextSecondary, fontSize: 14, fontWeight: FontWeight.w400),
      labelStyle: const TextStyle(color: darkTextSecondary, fontSize: 14),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryEmerald,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 52),
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.1),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primaryEmerald,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primaryEmerald,
        minimumSize: const Size(double.infinity, 52),
        side: const BorderSide(color: primaryEmerald, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: darkBorder,
      thickness: 1,
      space: 1,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFF1E2032),
      labelStyle: const TextStyle(color: primaryEmerald, fontSize: 13, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: darkCard,
      contentTextStyle: const TextStyle(color: darkTextPrimary, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
