import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../utils/hive_helper.dart';

// Color Schemes
enum AppColorScheme {
  blue('Blue', Color(0xFF3B82F6), Color(0xFF2563EB)),
  green('Green', Color(0xFF10B981), Color(0xFF059669)),
  purple('Purple', Color(0xFF8B5CF6), Color(0xFF7C3AED)),
  orange('Orange', Color(0xFFF59E0B), Color(0xFFD97706)),
  red('Red', Color(0xFFEF4444), Color(0xFFDC2626)),
  teal('Teal', Color(0xFF14B8A6), Color(0xFF0D9488)),
  pink('Pink', Color(0xFFEC4899), Color(0xFFDB2777)),
  indigo('Indigo', Color(0xFF6366F1), Color(0xFF4F46E5)),
  cyan('Cyan', Color(0xFF06B6D4), Color(0xFF0891B2)),
  amber('Amber', Color(0xFFF59E0B), Color(0xFFD97706)),
  emerald('Emerald', Color(0xFF10B981), Color(0xFF059669)),
  violet('Violet', Color(0xFF8B5CF6), Color(0xFF7C3AED)),
  rose('Rose', Color(0xFFF43F5E), Color(0xFFE11D48)),
  sky('Sky', Color(0xFF0EA5E9), Color(0xFF0284C7));

  final String name;
  final Color primary;
  final Color primaryDark;

  const AppColorScheme(this.name, this.primary, this.primaryDark);
}

class ThemeNotifier extends StateNotifier<ThemeData> {
  ThemeNotifier() : super(_buildTheme(AppColorScheme.blue, ThemeMode.light)) {
    _loadTheme();
  }

  AppColorScheme _currentScheme = AppColorScheme.blue;
  ThemeMode _themeMode = ThemeMode.light; // Default to light/white theme

  AppColorScheme get currentScheme => _currentScheme;
  ThemeMode get themeMode => _themeMode;

  Future<void> _loadTheme() async {
    try {
      // Ensure boxes are open
      await HiveHelper.openBoxes();
      final prefs = HiveHelper.box;
      final schemeIndex = prefs.get('color_scheme', defaultValue: 0) as int;
      final modeIndex = prefs.get('theme_mode', defaultValue: 1) as int; // Default to light mode (1)

      _currentScheme = AppColorScheme.values[schemeIndex.clamp(0, AppColorScheme.values.length - 1)];
      _themeMode = ThemeMode.values[modeIndex.clamp(0, ThemeMode.values.length - 1)];

      state = _buildTheme(_currentScheme, _themeMode);
    } catch (e) {
      // Use defaults
    }
  }

  Future<void> setColorScheme(AppColorScheme scheme) async {
    _currentScheme = scheme;
    try {
      await HiveHelper.openBoxes();
      await HiveHelper.box.put('color_scheme', scheme.index);
    } catch (e) {
      // Ignore
    }
    state = _buildTheme(_currentScheme, _themeMode);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    try {
      await HiveHelper.openBoxes();
      await HiveHelper.box.put('theme_mode', mode.index);
    } catch (e) {
      // Ignore
    }
    state = _buildTheme(_currentScheme, _themeMode);
  }

  static ThemeData _buildTheme(AppColorScheme scheme, ThemeMode mode) {
    final isDark = mode == ThemeMode.dark ||
        (mode == ThemeMode.system && WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark);

    final primary = scheme.primary;
    final secondary = scheme.primary;

    // Light Theme Colors
    const lightBackground = Color(0xFFFFFFFF);
    const lightSurface = Color(0xFFF9FAFB);
    const lightCard = Color(0xFFFFFFFF);
    const lightTextPrimary = Color(0xFF111827);
    const lightBorder = Color(0xFFE5E7EB);

    // Dark Theme Colors
    const darkBackground = Color(0xFF111827);
    const darkSurface = Color(0xFF1F2937);
    const darkCard = Color(0xFF374151);
    const darkTextPrimary = Color(0xFFF9FAFB);
    const darkBorder = Color(0xFF4B5563);

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      primaryColor: primary,
      scaffoldBackgroundColor: isDark ? darkBackground : lightBackground,
      colorScheme: isDark
          ? ColorScheme.dark(
              primary: primary,
              secondary: secondary,
              error: const Color(0xFFEF4444),
              surface: darkSurface,
              onPrimary: Colors.white,
              onSecondary: Colors.white,
              onSurface: darkTextPrimary,
              onError: Colors.white,
            )
          : ColorScheme.light(
              primary: primary,
              secondary: secondary,
              error: const Color(0xFFEF4444),
              surface: lightSurface,
              onPrimary: Colors.white,
              onSecondary: Colors.white,
              onSurface: lightTextPrimary,
              onError: Colors.white,
            ),
      cardTheme: CardThemeData(
        color: isDark ? darkCard : lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isDark ? darkBorder : lightBorder,
            width: 1,
          ),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? darkSurface : lightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: isDark ? darkBorder : lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: isDark ? darkBorder : lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFEF4444)),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: isDark ? darkBackground : lightBackground,
        foregroundColor: isDark ? darkTextPrimary : lightTextPrimary,
        titleTextStyle: TextStyle(
          color: isDark ? darkTextPrimary : lightTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark ? darkSurface : lightSurface,
        selectedColor: primary.withOpacity(0.2),
        labelStyle: TextStyle(
          color: isDark ? darkTextPrimary : lightTextPrimary,
        ),
        secondaryLabelStyle: TextStyle(
          color: primary,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}

final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeData>((ref) {
  return ThemeNotifier();
});

// Access current color scheme via themeProvider.notifier.currentScheme

