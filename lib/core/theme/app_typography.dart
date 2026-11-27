import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Typography tokens for the **Drafty-Inspired Clean White Minimalist** system.
///
/// Pairs crisp Apple SF-style **Inter** for headlines and body copy with
/// **Pixelify Sans** for pixel-art buttons, numeric counters, status badges,
/// and bottom navbar micro-labels.
abstract final class AppTypography {
  // ── Core Font Builders ───────────────────────────────────────────────────

  /// Primary SF-style geometric sans-serif (`Inter`) for UI headlines & body.
  static TextStyle sans({
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    double? height,
    double? letterSpacing,
    Color? color,
    TextDecoration? decoration,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        fontStyle: fontStyle,
        height: height,
        letterSpacing: letterSpacing,
        color: color ?? AppColors.charcoalInk,
        decoration: decoration,
      );

  /// Pixel-art accent font (`Pixelify Sans`) for buttons, counters, status pills,
  /// and floating bottom navbar labels.
  static TextStyle pixel({
    double? fontSize,
    FontWeight? fontWeight,
    double? height,
    double? letterSpacing,
    Color? color,
    TextDecoration? decoration,
  }) =>
      GoogleFonts.pixelifySans(
        fontSize: fontSize,
        fontWeight: fontWeight ?? FontWeight.w600,
        height: height,
        letterSpacing: letterSpacing ?? 0.2,
        color: color ?? AppColors.charcoalInk,
        decoration: decoration,
      );

  /// Display / Headline builder mapped to crisp `Inter` with tight tracking.
  static TextStyle epilogue({
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    double? height,
    double? letterSpacing,
    Color? color,
    TextDecoration? decoration,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight ?? FontWeight.w700,
        fontStyle: fontStyle,
        height: height,
        letterSpacing: letterSpacing ?? -0.5,
        color: color ?? AppColors.charcoalInk,
        decoration: decoration,
      );

  /// Body / Label builder mapped to crisp `Inter`.
  static TextStyle jakarta({
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    double? height,
    double? letterSpacing,
    Color? color,
    TextDecoration? decoration,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        fontStyle: fontStyle,
        height: height,
        letterSpacing: letterSpacing,
        color: color ?? AppColors.charcoalInk,
        decoration: decoration,
      );

  // ── Display & Headline Tiers (Inter — Tight Display Tracking) ────────────
  static TextStyle get displayHero => GoogleFonts.inter(
        fontSize: 40,
        fontWeight: FontWeight.w700,
        height: 44 / 40,
        letterSpacing: -0.8,
        color: AppColors.charcoalInk,
      );

  static TextStyle get displayHeroMobile => GoogleFonts.inter(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 36 / 32,
        letterSpacing: -0.7,
        color: AppColors.charcoalInk,
      );

  static TextStyle get headlineLg => GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 34 / 28,
        letterSpacing: -0.6,
        color: AppColors.charcoalInk,
      );

  static TextStyle get headlineLgMobile => GoogleFonts.inter(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 28 / 22,
        letterSpacing: -0.5,
        color: AppColors.charcoalInk,
      );

  static TextStyle get sectionHeader => GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 26 / 20,
        letterSpacing: -0.5,
        color: AppColors.charcoalInk,
      );

  static TextStyle get headlineSm => GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 24 / 18,
        letterSpacing: -0.4,
        color: AppColors.charcoalInk,
      );

  static TextStyle get postCardTitle => GoogleFonts.inter(
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
        height: 22 / 16.5,
        letterSpacing: -0.35,
        color: AppColors.charcoalInk,
      );

  // ── Title, Body & Microcopy Tiers (Inter) ────────────────────────────────
  static TextStyle get titleMd => GoogleFonts.inter(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        height: 22 / 17,
        letterSpacing: -0.3,
        color: AppColors.charcoalInk,
      );

  static TextStyle get bodyLg => GoogleFonts.inter(
        fontSize: 15.5,
        fontWeight: FontWeight.w500,
        height: 22 / 15.5,
        color: AppColors.charcoalInk,
      );

  static TextStyle get bodyMd => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
        color: AppColors.charcoalInk,
      );

  static TextStyle get bodyMdBold => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 20 / 14,
        color: AppColors.charcoalInk,
      );

  static TextStyle get hookPreviewItalic => GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 19 / 13,
        color: AppColors.textSecondary,
      );

  static TextStyle get labelMd => GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 16 / 13,
        color: AppColors.charcoalInk,
      );

  static TextStyle get labelSm => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 14 / 11,
        letterSpacing: 0.2,
        color: AppColors.charcoalInk,
      );

  static TextStyle get dataMono => GoogleFonts.pixelifySans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 16 / 12,
        color: AppColors.charcoalInk,
      );

  /// Complete Material [TextTheme] mapped to Clean White Minimalist tiers.
  static TextTheme get textTheme => TextTheme(
        displayLarge: displayHero,
        displayMedium: displayHeroMobile,
        headlineLarge: headlineLg,
        headlineMedium: headlineLgMobile,
        headlineSmall: headlineSm,
        titleLarge: sectionHeader,
        titleMedium: titleMd,
        titleSmall: bodyMdBold,
        bodyLarge: bodyLg,
        bodyMedium: bodyMd,
        bodySmall: hookPreviewItalic,
        labelLarge: labelMd,
        labelMedium: dataMono,
        labelSmall: labelSm,
      );
}
