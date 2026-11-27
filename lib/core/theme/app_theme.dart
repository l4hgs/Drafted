import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_typography.dart';

/// Shape & radius constants for the Drafty-inspired minimalist system.
abstract final class AppRadii {
  static const double sm = 8.0;
  static const double md = 14.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 28.0;
  static const double pill = 9999.0;

  static const BorderRadius pillRadius = BorderRadius.all(Radius.circular(pill));
  static const BorderRadius buttonRadius =
      BorderRadius.all(Radius.circular(md));
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(xxl));
  static const BorderRadius subCardRadius =
      BorderRadius.all(Radius.circular(lg));
}

/// Global ThemeData enforcing crisp `#FFFFFF` canvas, zero-border elevated
/// white cards, `#F5F5F7` `SoftWell` containers, and `#111111` pixel-accented CTAs.
abstract final class AppTheme {
  static ThemeData get lightTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.charcoalInk,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.charcoalInk,
      onPrimaryContainer: AppColors.white,
      secondary: AppColors.textSecondary,
      onSecondary: AppColors.white,
      secondaryContainer: AppColors.softWell,
      onSecondaryContainer: AppColors.charcoalInk,
      tertiary: AppColors.statusGreen,
      onTertiary: AppColors.white,
      tertiaryContainer: AppColors.statusGreenTint,
      onTertiaryContainer: AppColors.statusGreenText,
      error: AppColors.error,
      onError: AppColors.white,
      errorContainer: AppColors.errorContainer,
      onErrorContainer: AppColors.error,
      surface: AppColors.background,
      onSurface: AppColors.charcoalInk,
      surfaceContainerLowest: AppColors.surfaceLowest,
      surfaceContainerLow: AppColors.softWellSubtle,
      surfaceContainer: AppColors.softWell,
      surfaceContainerHigh: AppColors.surfaceContainerHigh,
      surfaceContainerHighest: AppColors.surfaceContainerHighest,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.textMuted,
      outlineVariant: AppColors.outlineVariant,
      surfaceTint: Colors.transparent,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      textTheme: AppTypography.textTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.white.withValues(alpha: 0.94),
        foregroundColor: AppColors.charcoalInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: AppColors.white,
        ),
        titleTextStyle: AppTypography.headlineSm,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.cardRadius,
          side: BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.charcoalInk,
          foregroundColor: AppColors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadii.buttonRadius,
          ),
          textStyle: AppTypography.pixel(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AppColors.white,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.charcoalInk,
          backgroundColor: AppColors.softWell,
          elevation: 0,
          side: BorderSide.none,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadii.buttonRadius,
          ),
          textStyle: AppTypography.pixel(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.charcoalInk,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.softWell,
        selectedColor: AppColors.charcoalInk,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        labelStyle: AppTypography.labelSm,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.softWell,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xxxl)),
        ),
      ),
    );
  }
}
