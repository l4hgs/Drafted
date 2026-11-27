import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Supported creator publishing platforms.
enum PlatformType {
  tiktok,
  youtube,
  instagram,
  linkedin;

  /// Human-readable platform name used in the calendar legend.
  String get legendLabel => switch (this) {
        PlatformType.tiktok => 'TikTok',
        PlatformType.youtube => 'YouTube',
        PlatformType.instagram => 'Instagram',
        PlatformType.linkedin => 'LinkedIn',
      };

  /// Format-specific pill badge label shown on Post Cards (Screen 1).
  String get badgeLabel => switch (this) {
        PlatformType.tiktok => 'TikTok',
        PlatformType.youtube => 'YouTube Shorts',
        PlatformType.instagram => 'Reels',
        PlatformType.linkedin => 'LinkedIn',
      };

  /// Indicator dot color inside calendar cells.
  Color get calendarDotColor => switch (this) {
        PlatformType.tiktok => AppColors.platformTikTok,
        PlatformType.youtube => AppColors.platformYouTube,
        PlatformType.instagram => AppColors.platformInstagram,
        PlatformType.linkedin => AppColors.platformLinkedIn,
      };

  /// Legend dot fill color at the base of the calendar matrix.
  Color get legendDotFill => switch (this) {
        PlatformType.tiktok => AppColors.platformTikTok,
        PlatformType.youtube => AppColors.platformYouTube,
        PlatformType.instagram => AppColors.platformInstagram,
        PlatformType.linkedin => AppColors.platformLinkedIn,
      };

  /// Legend dot border color at the base of the calendar matrix.
  Color get legendDotBorder => switch (this) {
        PlatformType.tiktok => AppColors.platformTikTok,
        PlatformType.youtube => AppColors.platformYouTube,
        PlatformType.instagram => AppColors.platformInstagram,
        PlatformType.linkedin => AppColors.platformLinkedIn,
      };

  /// Pill background fill on scheduled Post Cards (`SoftChip` minimalist style).
  Color get pillBackground => switch (this) {
        PlatformType.tiktok => AppColors.softWell,
        PlatformType.youtube => AppColors.dustyBlush,
        PlatformType.instagram => AppColors.dustyBlush,
        PlatformType.linkedin => AppColors.periwinkleSky,
      };

  /// Pill text color on scheduled Post Cards.
  Color get pillTextColor => switch (this) {
        PlatformType.tiktok => AppColors.charcoalInk,
        PlatformType.youtube => AppColors.onDustyBlush,
        PlatformType.instagram => AppColors.reelsPillText,
        PlatformType.linkedin => AppColors.onPeriwinkleSky,
      };

  /// Optional pill border color on scheduled Post Cards (zero-border minimalism).
  Color? get pillBorderColor => null;

  /// Native app deep-link scheme for the 1-tap Publish Bridge.
  String get deepLinkUri => switch (this) {
        PlatformType.tiktok => 'tiktok://',
        PlatformType.youtube => 'vnd.youtube://',
        PlatformType.instagram => 'instagram://app',
        PlatformType.linkedin => 'linkedin://',
      };

  /// Web browser fallback URL when the native social app is not installed.
  String get webFallbackUrl => switch (this) {
        PlatformType.tiktok => 'https://www.tiktok.com/upload',
        PlatformType.youtube => 'https://studio.youtube.com/',
        PlatformType.instagram => 'https://www.instagram.com/',
        PlatformType.linkedin => 'https://www.linkedin.com/feed/',
      };

  /// Action label shown on the 1-Tap Direct Publishing button.
  String get launcherButtonLabel => switch (this) {
        PlatformType.tiktok => 'Launch TikTok App',
        PlatformType.youtube => 'Launch YouTube Studio',
        PlatformType.instagram => 'Launch Instagram Reels',
        PlatformType.linkedin => 'Launch LinkedIn App',
      };
}

/// Lifecycle stage of a creator post card.
enum PostStatus {
  idea,
  // ignore: constant_identifier_names
  to_shoot,
  editing,
  ready,
  published;

  String get uppercaseLabel => switch (this) {
        PostStatus.idea => 'IDEA',
        PostStatus.to_shoot => 'TO SHOOT',
        PostStatus.editing => 'EDITING',
        PostStatus.ready => 'READY',
        PostStatus.published => 'PUBLISHED',
      };

  String get displayLabel => switch (this) {
        PostStatus.idea => 'Idea',
        PostStatus.to_shoot => 'To Shoot',
        PostStatus.editing => 'Editing',
        PostStatus.ready => 'Ready',
        PostStatus.published => 'Published',
      };

  Color get statusTextColor => switch (this) {
        PostStatus.idea => AppColors.textSecondary,
        PostStatus.to_shoot => AppColors.onButterYellow,
        PostStatus.editing => AppColors.charcoalInk,
        PostStatus.ready => AppColors.readyGreenText,
        PostStatus.published => AppColors.berryAccent,
      };

  Color get progressBarFillColor => switch (this) {
        PostStatus.ready || PostStatus.published => AppColors.sageMatcha,
        _ => AppColors.charcoalInk,
      };
}

/// Content format archetype driving smart checklist templates.
enum FormatType {
  // ignore: constant_identifier_names
  short_form,
  carousel,
  // ignore: constant_identifier_names
  long_video,
  // ignore: constant_identifier_names
  brand_deal;

  String get displayLabel => switch (this) {
        FormatType.short_form => 'Short-Form',
        FormatType.carousel => 'Carousel',
        FormatType.long_video => 'Long Video',
        FormatType.brand_deal => 'Brand Deal',
      };

  /// Full editorial pill label shown in the Screen 2 Format Selector.
  String get selectorPillLabel => switch (this) {
        FormatType.short_form => 'Short-Form Video',
        FormatType.carousel => 'Carousel',
        FormatType.long_video => 'Long Video',
        FormatType.brand_deal => 'Brand Deal Integration',
      };

  /// Inactive pill fill in the Screen 2 Format Selector.
  Color get selectorInactiveFill => switch (this) {
        FormatType.short_form => AppColors.sageMatcha.withValues(alpha: 0.75),
        FormatType.carousel => AppColors.butterYellow,
        FormatType.long_video => AppColors.periwinkleSky.withValues(alpha: 0.75),
        FormatType.brand_deal => AppColors.dustyBlush,
      };

  /// Inactive pill border in the Screen 2 Format Selector.
  Color get selectorInactiveBorder => switch (this) {
        FormatType.short_form => AppColors.tiktokDotBorder,
        FormatType.carousel => AppColors.butterYellowBorder,
        FormatType.long_video => AppColors.linkedinDotBorder,
        FormatType.brand_deal => AppColors.dustyBlushBorder,
      };

  Color get badgeBackground => switch (this) {
        FormatType.short_form => AppColors.sageMatcha.withValues(alpha: 0.65),
        FormatType.carousel => AppColors.periwinkleSky.withValues(alpha: 0.65),
        FormatType.long_video => AppColors.butterYellow,
        FormatType.brand_deal => AppColors.dustyBlush.withValues(alpha: 0.75),
      };

  Color get badgeTextColor => switch (this) {
        FormatType.short_form => AppColors.onSageMatcha,
        FormatType.carousel => AppColors.onPeriwinkleSky,
        FormatType.long_video => AppColors.onButterYellow,
        FormatType.brand_deal => AppColors.onDustyBlush,
      };
}

/// Production phases for format-aware subtasks.
enum SubtaskPhase {
  // ignore: constant_identifier_names
  pre_prod,
  prod,
  // ignore: constant_identifier_names
  post_prod,
  distro;

  String get label => switch (this) {
        SubtaskPhase.pre_prod => 'Pre-Production',
        SubtaskPhase.prod => 'Production & Filming',
        SubtaskPhase.post_prod => 'Post-Production & Polish',
        SubtaskPhase.distro => 'Distribution',
      };

  String get phaseHeaderTitle => switch (this) {
        SubtaskPhase.pre_prod => 'Phase 1: Pre-Production',
        SubtaskPhase.prod => 'Phase 2: Production & Filming',
        SubtaskPhase.post_prod => 'Phase 3: Post-Production & Polish',
        SubtaskPhase.distro => 'Phase 4: Distribution',
      };

  int get phaseNumber => switch (this) {
        SubtaskPhase.pre_prod => 1,
        SubtaskPhase.prod => 2,
        SubtaskPhase.post_prod => 3,
        SubtaskPhase.distro => 4,
      };

  /// Core 3 collapsible production phases displayed in Screen 2.
  static const List<SubtaskPhase> corePhases = [
    SubtaskPhase.pre_prod,
    SubtaskPhase.prod,
    SubtaskPhase.post_prod,
  ];
}

/// Segmented calendar view mode on Screen 1.
enum CalendarViewMode {
  month,
  agenda,
}

/// Editorial Milestone Stickers pinnable onto calendar dates (CAL-04).
enum MilestoneStickerType {
  brandDeal,
  trendJack,
  series,
  collab;

  String get label => switch (this) {
        MilestoneStickerType.brandDeal => 'Brand Deal',
        MilestoneStickerType.trendJack => 'Trend Jack',
        MilestoneStickerType.series => 'Series',
        MilestoneStickerType.collab => 'Collab',
      };

  IconData get icon => switch (this) {
        MilestoneStickerType.brandDeal => Icons.workspace_premium_outlined,
        MilestoneStickerType.trendJack => Icons.bolt_rounded,
        MilestoneStickerType.series => Icons.layers_outlined,
        MilestoneStickerType.collab => Icons.people_outline_rounded,
      };

  Color get pillBackground => switch (this) {
        MilestoneStickerType.brandDeal => AppColors.butterYellow,
        MilestoneStickerType.trendJack => AppColors.dustyBlush,
        MilestoneStickerType.series => AppColors.sageMatchaSoft,
        MilestoneStickerType.collab => AppColors.periwinkleSky,
      };

  Color get pillForeground => switch (this) {
        MilestoneStickerType.brandDeal => AppColors.onButterYellow,
        MilestoneStickerType.trendJack => AppColors.onDustyBlush,
        MilestoneStickerType.series => AppColors.onSageMatcha,
        MilestoneStickerType.collab => AppColors.onPeriwinkleSky,
      };

  Color get cellAccentColor => switch (this) {
        MilestoneStickerType.brandDeal => AppColors.instagramCalendarDot,
        MilestoneStickerType.trendJack => AppColors.calendarAlertPinkText,
        MilestoneStickerType.series => AppColors.calendarHighlightGreenText,
        MilestoneStickerType.collab => AppColors.onPeriwinkleSky,
      };
}

