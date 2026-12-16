import 'package:material_ui/material_ui.dart';

/// Luxury 3D Claymorphism palette: Midnight Velvet, Burnished Champagne Gold,
/// Electric Sapphire, Jade Mint, Imperial Amethyst, and Velvet Crimson.
class AppTheme {
  AppTheme._();

  // Deep canvas gradient layers
  static const Color bgDark = Color(0xFF0C0E1A);
  static const Color bgMid = Color(0xFF15192D);
  static const Color bgGlow = Color(0xFF1F2544);

  // 3D Clay surface tones
  static const Color surfaceDark = Color(0xFF171C30);
  static const Color cardDark = Color(0xFF1F2540);
  static const Color clayHighlight = Color(0xFF2D3558);
  static const Color clayShadowDark = Color(0xFF06070F);
  static const Color cardBorder = Color(0xFF313B61);

  // Premium jewel accents
  static const Color royalGold = Color(0xFFF7C65E);
  static const Color royalGoldDeep = Color(0xFFC98B1E);
  static const Color royalGoldSoft = Color(0x33F7C65E);

  static const Color policeBlue = Color(0xFF4F8BFF);
  static const Color policeBlueDeep = Color(0xFF2559C9);

  static const Color kallanCrimson = Color(0xFFFB5A68);
  static const Color kallanCrimsonDeep = Color(0xFFC62838);

  static const Color emerald = Color(0xFF2EE59D);
  static const Color emeraldDeep = Color(0xFF0D9F66);

  static const Color manthriPurple = Color(0xFFBA7BFF);
  static const Color manthriPurpleDeep = Color(0xFF7B3AED);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFA3B1CC);

  static ThemeData get darkTheme {
    const colorScheme = ColorScheme.dark(
      primary: royalGold,
      onPrimary: Color(0xFF1D1300),
      secondary: policeBlue,
      onSecondary: Colors.white,
      tertiary: emerald,
      error: kallanCrimson,
      surface: surfaceDark,
      onSurface: textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bgDark,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: textPrimary,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: textPrimary,
          letterSpacing: 0.25,
          height: 1.35,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardDark,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.08),
            width: 1.2,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: royalGold,
          foregroundColor: const Color(0xFF1D1300),
          elevation: 6,
          shadowColor: royalGoldDeep.withValues(alpha: 0.55),
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            height: 1.35,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          backgroundColor: cardDark.withValues(alpha: 0.65),
          minimumSize: const Size(double.infinity, 54),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.14),
            width: 1.4,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            height: 1.35,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF131729),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.09)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.09)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: royalGold, width: 1.6),
        ),
        labelStyle: const TextStyle(color: textSecondary, height: 1.35),
        hintStyle: const TextStyle(color: Color(0xFF6B7897), height: 1.35),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          color: textPrimary,
          height: 1.35,
        ),
        headlineMedium: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.w800,
          color: textPrimary,
          height: 1.35,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: textPrimary,
          height: 1.35,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: textPrimary,
          height: 1.35,
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          color: textPrimary,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: textSecondary,
          height: 1.45,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: cardDark,
        contentTextStyle: const TextStyle(color: textPrimary, height: 1.35),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
      ),
    );
  }
}
