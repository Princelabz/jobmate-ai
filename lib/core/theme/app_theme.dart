import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// JOBMATE AI Material 3 themes (light + dark).
///
/// Radius: cards 16, buttons 12, chips pill.
/// Typography: Inter throughout.
abstract final class AppTheme {
  static const double cardRadius = 16;
  static const double buttonRadius = 12;

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final bool isLight = brightness == Brightness.light;
    final Color primary =
        isLight ? AppColors.primaryLight : AppColors.primaryDark;
    final Color background =
        isLight ? AppColors.lightBackground : AppColors.darkBackground;
    final Color surface =
        isLight ? AppColors.lightSurface : AppColors.darkSurface;
    final Color surfaceVariant = isLight
        ? AppColors.lightSurfaceVariant
        : AppColors.darkSurfaceVariant;
    final Color outline =
        isLight ? AppColors.lightOutline : AppColors.darkOutline;
    final Color onSurface =
        isLight ? AppColors.lightText : AppColors.darkText;
    final Color onSurfaceVariant =
        isLight ? AppColors.lightTextSecondary : AppColors.darkTextSecondary;

    final ColorScheme scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: isLight
          ? AppColors.primaryContainerLight
          : AppColors.primaryContainerDark,
      onPrimaryContainer:
          isLight ? AppColors.primaryLight : AppColors.primaryDark,
      tertiary: AppColors.warning,
      onTertiary: Colors.white,
      tertiaryContainer: isLight
          ? const Color(0xFFFEF3C7) // amber 100
          : const Color(0xFF451A03), // amber 950
      onTertiaryContainer: isLight
          ? const Color(0xFF92400E) // amber 800
          : const Color(0xFFFDE68A), // amber 200
      secondary: AppColors.info,
      onSecondary: Colors.white,
      error: AppColors.danger,
      onError: Colors.white,
      surface: surface,
      onSurface: onSurface,
      surfaceContainerHighest: surfaceVariant,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: outline,
    );

    // google_fonts still builds on flutter's material TextTheme, while this
    // project uses the material_ui package (Flutter 3.50+). The two
    // TextTheme classes are distinct types, so convert field-by-field
    // (TextStyle itself is shared via dart:ui, so the slots copy cleanly).
    final flutterTextTheme = GoogleFonts.interTextTheme().apply(
      bodyColor: onSurface,
      displayColor: onSurface,
    );
    final TextTheme textTheme = TextTheme(
      displayLarge: flutterTextTheme.displayLarge,
      displayMedium: flutterTextTheme.displayMedium,
      displaySmall: flutterTextTheme.displaySmall,
      headlineLarge: flutterTextTheme.headlineLarge,
      headlineMedium: flutterTextTheme.headlineMedium,
      headlineSmall: flutterTextTheme.headlineSmall,
      titleLarge: flutterTextTheme.titleLarge,
      titleMedium: flutterTextTheme.titleMedium,
      titleSmall: flutterTextTheme.titleSmall,
      bodyLarge: flutterTextTheme.bodyLarge,
      bodyMedium: flutterTextTheme.bodyMedium,
      bodySmall: flutterTextTheme.bodySmall,
      labelLarge: flutterTextTheme.labelLarge,
      labelMedium: flutterTextTheme.labelMedium,
      labelSmall: flutterTextTheme.labelSmall,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: outline),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        labelStyle: GoogleFonts.inter(fontSize: 14, color: onSurfaceVariant),
        hintStyle: GoogleFonts.inter(fontSize: 14, color: onSurfaceVariant),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        labelStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: onSurface,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: const StadiumBorder(),
        side: BorderSide(color: outline),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: isLight
            ? AppColors.primaryContainerLight
            : AppColors.primaryContainerDark,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => GoogleFonts.inter(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? primary
                : onSurfaceVariant,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isLight ? AppColors.lightText : AppColors.darkText,
        contentTextStyle: GoogleFonts.inter(
          fontSize: 14,
          color: isLight ? AppColors.darkText : AppColors.lightText,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : onSurfaceVariant,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primary
              : outline,
        ),
      ),
      dividerTheme: DividerThemeData(color: outline, thickness: 1, space: 1),
    );
  }
}
