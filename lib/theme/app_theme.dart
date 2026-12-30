import 'package:material_ui/material_ui.dart';

/// Matte Dark + Neon AI Mix palette (ChatGPT + Gemini + Perplexity).
/// Uses solid matte fills and crisp 1px borders — zero BackdropFilter blurs.
class AppColors {
  AppColors._();

  // Foundations
  static const Color bg = Color(0xFF0B0D12);
  static const Color surface = Color(0xFF141821);
  static const Color input = Color(0xFF1B202C);
  static const Color border = Color(0xFF252B3B);
  static const Color textPrimary = Color(0xFFF3F6FC);
  static const Color textSecondary = Color(0xFF98A2B8);

  // Bot Brand Neon Accents
  static const Color chatgpt = Color(0xFF10A37F);
  static const Color geminiBlue = Color(0xFF4F8CFF);
  static const Color geminiPurple = Color(0xFF8B5CF6);
  static const Color perplexity = Color(0xFF20B8CD);

  // Semantic Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFFF4D6D);
  static const Color info = Color(0xFF4F8CFF);

  static const LinearGradient neonMixGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[chatgpt, geminiBlue, geminiPurple, perplexity],
  );

  static const LinearGradient sendGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[geminiBlue, geminiPurple, perplexity],
  );

  static const LinearGradient smartMixGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[chatgpt, geminiBlue, geminiPurple],
  );

  static const LinearGradient micActiveGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[error, geminiPurple],
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme {
    const colorScheme = ColorScheme.dark(
      brightness: Brightness.dark,
      primary: AppColors.geminiBlue,
      onPrimary: AppColors.bg,
      secondary: AppColors.geminiPurple,
      onSecondary: AppColors.textPrimary,
      tertiary: AppColors.perplexity,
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
      splashFactory: InkRipple.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
        titleTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13.5,
          height: 1.45,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        modalBackgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          side: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.input,
        contentTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
    );
  }
}
