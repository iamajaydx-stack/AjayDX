import 'package:material_ui/material_ui.dart';

/// Matte Dark + Artificial Neon AI Mix visual tokens inspired by AI Fiesta.
class AppColors {
  AppColors._();

  // Foundations
  static const Color bg = Color(0xFF0B0D14); // Matte Obsidian Dark
  static const Color drawerBg = Color(0xFF0E111B);
  static const Color surface = Color(0xFF131622); // Cards / Bars
  static const Color surfaceElevated = Color(0xFF191D2D);
  static const Color border = Color(0xFF24293D); // Crisp 1px subtle border
  static const Color textPrimary = Color(0xFFF5F7FF);
  static const Color textSecondary = Color(0xFF96A0B5);

  // Artificial Neon AI Mix Accents
  static const Color electricBlue = Color(0xFF00A3FF);
  static const Color cyberPurple = Color(0xFF8B5CF6);
  static const Color brightCyan = Color(0xFF00F5D4);
  static const Color hotPink = Color(0xFFFF2E97);

  // Semantic status colors
  static const Color statusFilled = Color(0xFF00F5D4);
  static const Color statusSent = Color(0xFF00E5A3);
  static const Color statusQueued = Color(0xFFFFB020);
  static const Color statusCopied = Color(0xFF8B5CF6);
  static const Color error = Color(0xFFFF4D6D);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[brightCyan, electricBlue, cyberPurple, hotPink],
  );

  static const LinearGradient sendGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[electricBlue, cyberPurple, hotPink],
  );

  static const LinearGradient micActiveGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[hotPink, cyberPurple, brightCyan],
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme {
    final colorScheme = const ColorScheme.dark(
      brightness: Brightness.dark,
      primary: AppColors.electricBlue,
      onPrimary: AppColors.bg,
      secondary: AppColors.cyberPurple,
      onSecondary: AppColors.textPrimary,
      tertiary: AppColors.brightCyan,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      error: AppColors.error,
      onError: AppColors.textPrimary,
      outline: AppColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.bg,
      canvasColor: AppColors.surface,
      colorScheme: colorScheme,
      dividerColor: AppColors.border,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surfaceElevated,
        elevation: 10,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        textStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        titleTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 14,
          height: 1.45,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        modalBackgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          side: BorderSide(color: AppColors.border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceElevated,
        contentTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }
}
