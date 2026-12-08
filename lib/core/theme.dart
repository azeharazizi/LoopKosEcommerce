import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  /// Global theme flag toggled via [EcommerceStoreProvider]. Default is dark mode.
  static bool isLight = false;

  static Color get background =>
      isLight ? const Color(0xFFF1F5F9) : const Color(0xFF060B14);
  static Color get card =>
      isLight ? const Color(0xFFFFFFFF) : const Color(0xFF0E1729);
  static Color get cardGlass =>
      isLight ? const Color(0xF2FFFFFF) : const Color(0xC7091326);
  static Color get surface =>
      isLight ? const Color(0xFFFFFFFF) : const Color(0xFF0E1729);
  static Color get secondary =>
      isLight ? const Color(0xFFE2E8F0) : const Color(0xFF14223B);
  static Color get surfaceElevated =>
      isLight ? const Color(0xFFE2E8F0) : const Color(0xFF14223B);
  static Color get border =>
      isLight ? const Color(0xFFCBD5E1) : const Color(0xFF1E3252);
  static Color get borderGlass =>
      isLight ? const Color(0x260F172A) : const Color(0x4760A5FA);
  static Color get inputBorder =>
      isLight ? const Color(0xFF94A3B8) : const Color(0xFF284166);
  static Color get textPrimary =>
      isLight ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
  static Color get textSecondary =>
      isLight ? const Color(0xFF334155) : const Color(0xFFCBD5E1);
  static Color get mutedForeground =>
      isLight ? const Color(0xFF64748B) : const Color(0xFF94A3B8);
  static Color get primaryText =>
      isLight ? const Color(0xFF1D4ED8) : const Color(0xFF60A5FA);
  static Color get priceGreen =>
      isLight ? const Color(0xFF059669) : const Color(0xFF34D399);
  static Color get navBarBg =>
      isLight ? const Color(0xF5FFFFFF) : const Color(0xCC060E1D);
  static Color get destructiveText =>
      isLight ? const Color(0xFFDC2626) : const Color(0xFFF87171);
  static List<Color> get heroGradient => isLight
      ? const [Color(0xFFEFF6FF), Color(0xFFDBEAFE), Color(0xFFECFDF5)]
      : const [Color(0xFF0E1D38), Color(0xFF16325C), Color(0xFF0E2936)];
  static List<Color> get cardGradient => isLight
      ? const [Color(0xFFFFFFFF), Color(0xFFEFF6FF)]
      : const [Color(0xFF0E1A30), Color(0xFF162749)];

  static const Color primary = Color(0xFF2563EB);
  static const Color primaryBright = Color(0xFF3B82F6);
  static const Color primaryBrightHover = Color(0xFF1D4ED8);
  static const Color primaryMid = Color(0xFF1D4ED8);
  static const Color lightBlue = Color(0xFF93C5FD);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color destructive = Color(0xFFEF4444);
  static const Color whatsapp = Color(0xFF25D366);

  // Legacy aliases to preserve untouched screen compatibility
  static Color get accent => surfaceElevated;
  static const Color textDark = Color(0xFF131B2E);
  static const Color textSubtle = Color(0xFF737686);
}

class AppTheme {
  static ThemeData darkTheme() => _buildTheme(light: false);

  static ThemeData lightTheme() => _buildTheme(light: true);

  static ThemeData _buildTheme({required bool light}) {
    final prev = AppColors.isLight;
    AppColors.isLight = light;
    final base = light
        ? ThemeData.light(useMaterial3: true)
        : ThemeData.dark(useMaterial3: true);

    final bg = AppColors.background;
    final card = AppColors.card;
    final secondary = AppColors.secondary;
    final surfaceElevated = AppColors.surfaceElevated;
    final border = AppColors.border;
    final inputBorder = AppColors.inputBorder;
    final textPrimary = AppColors.textPrimary;
    final textSecondary = AppColors.textSecondary;
    final muted = AppColors.mutedForeground;
    final primaryText = AppColors.primaryText;
    final navBg = AppColors.navBarBg;

    // Restore if called directly in a test without changing active global mode
    AppColors.isLight = prev;

    return base.copyWith(
      scaffoldBackgroundColor: bg,
      colorScheme: light
          ? ColorScheme.light(
              primary: AppColors.primary,
              secondary: secondary,
              surface: card,
              error: AppColors.destructive,
              onPrimary: Colors.white,
              onSecondary: textPrimary,
              onSurface: textPrimary,
              onError: Colors.white,
            )
          : ColorScheme.dark(
              primary: AppColors.primary,
              secondary: secondary,
              surface: card,
              error: AppColors.destructive,
              onPrimary: Colors.white,
              onSecondary: textPrimary,
              onSurface: textPrimary,
              onError: Colors.white,
            ),
      textTheme: GoogleFonts.outfitTextTheme(base.textTheme).apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: light ? Colors.white : surfaceElevated.withValues(alpha: 0.78),
        hintStyle: TextStyle(color: muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryText, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.destructive),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.destructive, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: textPrimary,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: primaryText,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: light ? const Color(0xFF0F172A) : surfaceElevated,
        contentTextStyle: TextStyle(
          color: light ? Colors.white : textPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: TextStyle(
          color: textSecondary,
          fontSize: 14,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBg,
        indicatorColor: AppColors.primary.withValues(alpha: light ? 0.14 : 0.24),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              color: primaryText,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            );
          }
          return TextStyle(
            color: muted,
            fontSize: 12,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: primaryText);
          }
          return IconThemeData(color: muted);
        }),
      ),
    );
  }
}
