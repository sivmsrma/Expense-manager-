import 'package:material_ui/material_ui.dart';

class FinzyThemePreset {
  final String key;
  final String name;
  final Color primary;
  final Color secondary;

  const FinzyThemePreset({
    required this.key,
    required this.name,
    required this.primary,
    required this.secondary,
  });

  LinearGradient get gradient => LinearGradient(
        colors: [primary, secondary],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
}

class AppTheme {
  static const Color primaryCoral = Color(0xFFFF6B6B);
  static const Color primaryPurple = Color(0xFF9B51E0);
  static const Color incomeGreen = Color(0xFF2ECC71);
  static const Color expenseRed = Color(0xFFFF5252);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color bgLight = Color(0xFFF8F9FE);
  static const Color cardWhite = Colors.white;
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);

  static const List<FinzyThemePreset> presets = [
    FinzyThemePreset(
      key: 'coral_purple',
      name: 'Coral Purple',
      primary: Color(0xFFFF6B6B),
      secondary: Color(0xFF9B51E0),
    ),
    FinzyThemePreset(
      key: 'ocean_teal',
      name: 'Ocean Teal',
      primary: Color(0xFF00B4D8),
      secondary: Color(0xFF2563EB),
    ),
    FinzyThemePreset(
      key: 'sunset_orange',
      name: 'Sunset Glow',
      primary: Color(0xFFFF7A18),
      secondary: Color(0xFFAF002D),
    ),
    FinzyThemePreset(
      key: 'emerald_mint',
      name: 'Emerald Mint',
      primary: Color(0xFF10B981),
      secondary: Color(0xFF0D9488),
    ),
  ];

  static FinzyThemePreset presetFor(String key) => presets.firstWhere(
        (p) => p.key == key,
        orElse: () => presets.first,
      );

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryCoral, primaryPurple],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient incomeGradient = LinearGradient(
    colors: [Color(0xFF2ECC71), Color(0xFF1ABC9C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient expenseGradient = LinearGradient(
    colors: [Color(0xFFFF5252), Color(0xFFFF7B7B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static List<BoxShadow> get softCardShadow => [
        BoxShadow(
          color: const Color(0xFF1E293B).withValues(alpha: 0.04),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];

  static ThemeData buildLightTheme([String themeKey = 'coral_purple']) {
    final preset = presetFor(themeKey);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: bgLight,
      colorScheme: ColorScheme.fromSeed(
        seedColor: preset.primary,
        primary: preset.primary,
        secondary: preset.secondary,
        surface: cardWhite,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bgLight,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textDark,
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(color: textDark),
      ),
      cardTheme: CardThemeData(
        color: cardWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: preset.secondary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  static ThemeData get lightTheme => buildLightTheme();
}
