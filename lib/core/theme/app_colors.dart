import 'package:flutter/material.dart';

/// Design tokens for the **Drafty-Inspired Clean White Minimalist** system.
///
/// Built around crisp `#FFFFFF` borderless elevated cards, `#F5F5F7` `SoftWell`
/// recessed containers, `#111111` charcoal ink, minimalist semantic status
/// tints, and soft diffuse drop shadows.
abstract final class AppColors {
  // ── Canvas & Surface Hierarchy ───────────────────────────────────────────
  /// Primary canvas background — Pure Crisp White (`#FFFFFF`).
  static const Color background = Color(0xFFFFFFFF);
  static const Color pastelCream = Color(0xFFFFFFFF);

  /// Elevated card surface — Pure White (`#FFFFFF`).
  static const Color surfaceLowest = Color(0xFFFFFFFF);
  static const Color white = Color(0xFFFFFFFF);

  /// Primary recessed `SoftWell` surface (`#F5F5F7`).
  static const Color softWell = Color(0xFFF5F5F7);

  /// Subtle secondary recessed `SoftWell` surface (`#F8F9FA`).
  static const Color softWellSubtle = Color(0xFFF8F9FA);

  /// Frosted translucent white glass surface (`~80%` opacity `#FFFFFF`) for the
  /// Floating Bottom Navbar `BackdropFilter` overlay.
  static const Color glassSurface = Color(0xCCFFFFFF);

  /// Frosted translucent white glass surface (`~85%` opacity `#FFFFFF`) for the
  /// top `HeaderSection` `BackdropFilter` overlay.
  static const Color glassHeaderSurface = Color(0xD9FFFFFF);

  /// Subtle specular white highlight edge for frosted glass pills.
  static const Color glassHighlight = Color(0x99FFFFFF);

  /// Pixel-art icon ink tokens.
  static const Color pixelIconActive = Color(0xFF111111);
  static const Color pixelIconInactive = Color(0xFF98989D);

  static const Color surfaceContainerLow = Color(0xFFF8F9FA);
  static const Color surfaceContainer = Color(0xFFF5F5F7);
  static const Color surfaceContainerHigh = Color(0xFFEEEEF2);
  static const Color surfaceContainerHighest = Color(0xFFE5E5EA);
  static const Color subtleSurfaceTint = Color(0xFFF5F5F7);

  // ── Charcoal Ink & Typography ────────────────────────────────────────────
  /// Primary Ink (`#111111`) — Headlines, active buttons, primary icons.
  static const Color charcoalInk = Color(0xFF111111);
  static const Color primary = Color(0xFF111111);

  /// Secondary editorial copy (`#6E6E73`).
  static const Color textSecondary = Color(0xFF6E6E73);

  /// Muted labels, placeholders, and inactive icons (`#98989D`).
  static const Color textMuted = Color(0xFF98989D);

  /// Drag handle icon tint (`#AEAEB2`).
  static const Color dragHandle = Color(0xFFAEAEB2);

  // ── Hairlines & Recessed Inputs (Zero-Border Minimalism) ─────────────────
  static const Color borderSubtle = Color(0xFFF0F0F3);
  static const Color cardWarmBorder = Color(0xFFF0F0F3);
  static const Color outlineVariant = Color(0xFFE5E5EA);
  static const Color dotSeparator = Color(0xFFD1D1D6);
  static const Color platformDotSeparator = Color(0xFFD1D1D6);

  /// Recessed `SoftWell` form & subtask surfaces.
  static const Color inputPaperFill = Color(0xFFF5F5F7);
  static const Color inputPaperBorder = Color(0xFFEBEBF0);
  static const Color subtaskDoneBorder = Color(0xFFF0F0F3);
  static const Color subtaskPendingBorder = Color(0xFFEBEBF0);
  static const Color checkboxUncheckedBorder = Color(0xFFC7C7CC);

  /// Progress bar track surface & border.
  static const Color progressTrack = Color(0xFFEEEEF2);
  static const Color progressTrackBorder = Color(0xFFE5E5EA);

  // ── Minimalist Semantic Status & Platform Accents ────────────────────────
  /// Status Green (`#22C55E`) + Soft Mint Tint (`#ECFDF5`) for Ready/Published.
  static const Color statusGreen = Color(0xFF22C55E);
  static const Color statusGreenTint = Color(0xFFECFDF5);
  static const Color statusGreenText = Color(0xFF15803D);

  /// Status Amber (`#F59E0B`) + Soft Warm Tint (`#FFFBEB`) for Editing/To Shoot.
  static const Color statusAmber = Color(0xFFF59E0B);
  static const Color statusAmberTint = Color(0xFFFFFBEB);
  static const Color statusAmberText = Color(0xFFB45309);

  /// Platform indicator dots (crisp, authentic brand accents).
  static const Color platformTikTok = Color(0xFF111111);
  static const Color platformTikTokCyan = Color(0xFF00F2FE);
  static const Color platformInstagram = Color(0xFFE1306C);
  static const Color platformYouTube = Color(0xFFFF0000);
  static const Color platformLinkedIn = Color(0xFF0A66C2);

  // ── Backward-Compatible Semantic Aliases (Mapped to Clean White Minimalism)
  static const Color butterYellow = Color(0xFFFFFBEB);
  static const Color butterYellowTone = Color(0xFFFEF3C7);
  static const Color butterYellowBorder = Color(0xFFFDE68A);
  static const Color butterYellowDot = Color(0xFFD1D1D6);
  static const Color instagramCalendarDot = Color(0xFFE1306C);
  static const Color instagramDotBorder = Color(0xFFE1306C);
  static const Color onButterYellow = Color(0xFFB45309);
  static const Color onButterYellowDeep = Color(0xFF111111);
  static const Color reelsPillText = Color(0xFFBE185D);
  static const Color reelsPillBorder = Color(0xFFFCE7F3);

  /// Scheduled post cards are crisp borderless white (`#FFFFFF`) with soft shadow.
  static const Color cardWarmYellow = Color(0xFFFFFFFF);
  static const Color cardWarmYellowBorder = Color(0xFFF0F0F3);
  static const Color cardWarmYellowDivider = Color(0xFFF2F2F7);

  static const Color dustyBlush = Color(0xFFFFF1F2);
  static const Color dustyBlushTone = Color(0xFFFFE4E6);
  static const Color onDustyBlush = Color(0xFFBE123C);
  static const Color dustyBlushBorder = Color(0xFFFECDD3);
  static const Color youtubeDotBorder = Color(0xFFFF0000);
  static const Color berryAccent = Color(0xFFBE123C);
  static const Color calendarAlertPinkText = Color(0xFFE1306C);
  static const Color cardSoftBlush = Color(0xFFFFFFFF);
  static const Color cardSoftBlushBorder = Color(0xFFF0F0F3);
  static const Color cardSoftBlushDivider = Color(0xFFF2F2F7);

  static const Color sageMatcha = Color(0xFF22C55E);
  static const Color sageMatchaDeep = Color(0xFF16A34A);
  static const Color sageMatchaSoft = Color(0xFFECFDF5);
  static const Color sageMatchaSoftBorder = Color(0xFFBBF7D0);
  static const Color tiktokDotBorder = Color(0xFF111111);
  static const Color onSageMatcha = Color(0xFF15803D);
  static const Color sageStatusDeep = Color(0xFF15803D);
  static const Color sagePhaseSubtitle = Color(0xFF15803D);
  static const Color readyGreenText = Color(0xFF15803D);
  static const Color calendarHighlightGreenText = Color(0xFF15803D);

  static const Color publishMatchaCard = Color(0xFFECFDF5);
  static const Color publishMatchaBorder = Color(0xFFD1FAE5);
  static const Color publishMatchaSubtext = Color(0xFF166534);
  static const Color publishOnlineGreen = Color(0xFF22C55E);
  static const Color countdownAlertDot = Color(0xFFF59E0B);
  static const Color countdownUrgentText = Color(0xFFB45309);
  static const Color tiktokCyanDot = Color(0xFF00F2FE);
  static const Color instagramBerryDot = Color(0xFFE1306C);

  static const Color periwinkleSky = Color(0xFFEFF6FF);
  static const Color periwinkleTone = Color(0xFFDBEAFE);
  static const Color linkedinDotBorder = Color(0xFF0A66C2);
  static const Color onPeriwinkleSky = Color(0xFF1D4ED8);

  /// Error semantic colors.
  static const Color error = Color(0xFFDC2626);
  static const Color errorContainer = Color(0xFFFEF2F2);

  // ── Diffuse Soft Shadows (Borderless Elevation System) ───────────────────
  /// Standard elevated white card shadow (`0 8px 24px rgba(0, 0, 0, 0.05)`).
  static const List<BoxShadow> elevatedCardShadow = [
    BoxShadow(
      color: Color(0x0D000000),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];

  /// Subtle card contact shadow for secondary white cards.
  static const List<BoxShadow> subtleCardShadow = [
    BoxShadow(
      color: Color(0x0D000000),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> paperContactShadow = [
    BoxShadow(
      color: Color(0x12000000),
      blurRadius: 24,
      offset: Offset(0, 8),
      spreadRadius: -2,
    ),
  ];

  /// Selected calendar day pill shadow.
  static const List<BoxShadow> selectedDayShadow = [
    BoxShadow(
      color: Color(0x1F000000),
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];

  /// Crisp white frosted glass header diffuse shadow (zero border).
  static const List<BoxShadow> glassHeaderShadow = [
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 20,
      offset: Offset(0, 6),
    ),
  ];

  /// Crisp white floating bottom navigation bar shadow.
  static const List<BoxShadow> floatingDockShadow = [
    BoxShadow(
      color: Color(0x18000000),
      blurRadius: 28,
      offset: Offset(0, 10),
    ),
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ];

  /// Alias for frosted glass floating dock elevation.
  static const List<BoxShadow> glassDockShadow = floatingDockShadow;

  /// Central `#111111` pixel-accented Quick Capture FAB shadow.
  static const List<BoxShadow> fabShadow = [
    BoxShadow(
      color: Color(0x2E000000),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  /// Avatar ring shadow & minimalist monochrome illustration tones.
  static const List<BoxShadow> avatarShadow = [
    BoxShadow(
      color: Color(0x0F000000),
      blurRadius: 10,
      offset: Offset(0, 3),
    ),
  ];
  static const Color avatarBackdrop = Color(0xFFF5F5F7);
  static const Color avatarShoulder = Color(0xFF111111);
  static const Color avatarHair = Color(0xFF2C2C2E);
  static const Color avatarSkin = Color(0xFFE5E5EA);
}
