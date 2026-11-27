import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/post.dart';
import '../controllers/calendar_controller.dart';
import '../screens/post_detail_drawer.dart';
import '../../widgets/drafted_logo.dart';
import 'pixel_icons.dart';

/// Focus Day Agenda & Slotted Content Timeline section on Screen 1.
///
/// Renders the selected date header ("Saturday, Oct 24"), pixel post count
/// badge, `+ Sticker` / `+ Add Slot` actions, and borderless crisp white
/// [PostAgendaCard]s with soft diffuse drop shadows and recessed `SoftWell`
/// metadata elements.
class DayAgendaSection extends ConsumerWidget {
  final VoidCallback onAddSlotTap;

  const DayAgendaSection({
    super.key,
    required this.onAddSlotTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDateProvider);
    final viewMode = ref.watch(calendarViewModeNotifierProvider);
    final stickers = ref.watch(milestoneStickersControllerProvider);
    final activeSticker = stickers[formatCalendarDateKey(selectedDate)];
    final posts = viewMode == CalendarViewMode.agenda
        ? ref.watch(focusedMonthPostsProvider)
        : ref.watch(selectedDatePostsProvider);

    final headerTitle = viewMode == CalendarViewMode.agenda
        ? '${DateFormat('MMMM yyyy').format(ref.watch(focusedMonthProvider))} Agenda'
        : DateFormat('EEEE, MMM d').format(selectedDate);

    final countLabel =
        '${posts.length} ${posts.length == 1 ? 'post' : 'posts'}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Focus Day Header Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        headerTitle,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.sans(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.charcoalInk,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.softWell,
                        borderRadius: AppRadii.pillRadius,
                      ),
                      child: Text(
                        countLabel,
                        style: AppTypography.pixel(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // "+ Sticker" & "+ Add Slot" Pills
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Material(
                    color: activeSticker != null
                        ? activeSticker.pillBackground
                        : AppColors.softWell,
                    borderRadius: AppRadii.buttonRadius,
                    child: InkWell(
                      onTap: () => _openStickerPicker(
                        context,
                        selectedDate,
                        activeSticker,
                      ),
                      borderRadius: AppRadii.buttonRadius,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (activeSticker != null)
                              Icon(
                                activeSticker.icon,
                                size: 13.5,
                                color: activeSticker.pillForeground,
                              )
                            else
                              const PixelIcon(
                                PixelGlyph.sticker,
                                size: 13,
                                color: AppColors.charcoalInk,
                              ),
                            const SizedBox(width: 4),
                            Text(
                              activeSticker?.label ?? '+ Sticker',
                              style: AppTypography.pixel(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: activeSticker != null
                                    ? activeSticker.pillForeground
                                    : AppColors.charcoalInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Material(
                    color: AppColors.charcoalInk,
                    borderRadius: AppRadii.buttonRadius,
                    child: InkWell(
                      onTap: onAddSlotTap,
                      borderRadius: AppRadii.buttonRadius,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const PixelIcon(
                              PixelGlyph.plus,
                              size: 12.5,
                              color: AppColors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Add Slot',
                              style: AppTypography.pixel(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Slotted Post Cards
        if (posts.isEmpty)
          _EmptyDayPlaceholder(
            selectedDate: selectedDate,
            onAddSlotTap: onAddSlotTap,
          )
        else
          for (var i = 0; i < posts.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            PostAgendaCard(
              post: posts[i],
              onCardTap: () {
                ref
                    .read(activeChecklistPostIdProvider.notifier)
                    .selectPost(posts[i].id);
                PostDetailDrawer.show(context, postId: posts[i].id);
              },
              onPublishBridgeTap: () {
                ref
                    .read(activePublishPostIdProvider.notifier)
                    .selectPost(posts[i].id);
                ref.read(activeNavTabProvider.notifier).selectTab(3);
              },
            ),
          ],
      ],
    );
  }

  void _openStickerPicker(
    BuildContext context,
    DateTime date,
    MilestoneStickerType? currentSticker,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      builder: (_) => _MilestoneStickerPickerSheet(
        date: date,
        currentSticker: currentSticker,
      ),
    );
  }
}

/// Borderless Crisp White Post Card with Soft Diffuse Shadow & SoftWell Hook.
class PostAgendaCard extends StatelessWidget {
  final Post post;
  final VoidCallback onCardTap;
  final VoidCallback onPublishBridgeTap;

  const PostAgendaCard({
    super.key,
    required this.post,
    required this.onCardTap,
    required this.onPublishBridgeTap,
  });

  @override
  Widget build(BuildContext context) {
    final isReadyOrPublished =
        post.status == PostStatus.ready || post.status == PostStatus.published;
    final percentInt = (post.progress * 100).round().clamp(0, 100);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadii.cardRadius,
        boxShadow: AppColors.elevatedCardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadii.cardRadius,
        child: InkWell(
          onTap: onCardTap,
          borderRadius: AppRadii.cardRadius,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Row 1: SoftChip Platform Pills + Scheduled Time
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final platform in post.effectivePlatforms)
                            _PlatformBadgePill(platform: platform),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      post.displayTimeLabel ?? '4:30 PM',
                      style: AppTypography.pixel(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Row 2: Crisp SF-Style Title
                Text(
                  post.title,
                  style: AppTypography.sans(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoalInk,
                    height: 1.3,
                    letterSpacing: -0.4,
                  ),
                ),

                // Recessed SoftWell Hook Preview
                if (post.hookPreview != null &&
                    post.hookPreview!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.softWell,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      post.hookPreview!,
                      style: AppTypography.sans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // Row 3: Status, Minimal Progress Bar, Quick Chips or Publish Bridge
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.only(top: 12),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: AppColors.softWell, width: 1),
                    ),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      // Left: Pixel Stage Status + Progress Bar + Percentage
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isReadyOrPublished
                                  ? AppColors.statusGreenTint
                                  : AppColors.statusAmberTint,
                              borderRadius: AppRadii.pillRadius,
                            ),
                            child: Text(
                              post.status.uppercaseLabel,
                              style: AppTypography.pixel(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: isReadyOrPublished
                                    ? AppColors.statusGreenText
                                    : AppColors.statusAmberText,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Container(
                            width: 68,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: AppColors.softWell,
                              borderRadius: AppRadii.pillRadius,
                            ),
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: post.progress.clamp(0.0, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isReadyOrPublished
                                      ? AppColors.statusGreen
                                      : AppColors.charcoalInk,
                                  borderRadius: AppRadii.pillRadius,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$percentInt%',
                            style: AppTypography.pixel(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isReadyOrPublished
                                  ? AppColors.statusGreenText
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),

                      // Right: Publish Bridge button OR wrapping SoftWell Quick Chips
                      if (isReadyOrPublished)
                        Material(
                          color: AppColors.charcoalInk,
                          borderRadius: AppRadii.buttonRadius,
                          child: InkWell(
                            onTap: onPublishBridgeTap,
                            borderRadius: AppRadii.buttonRadius,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6.5,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const PixelIcon(
                                    PixelGlyph.send,
                                    size: 12.5,
                                    color: AppColors.white,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    post.status == PostStatus.published
                                        ? 'Published'
                                        : 'Publish Bridge',
                                    style: AppTypography.pixel(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else if (post.quickChips.isNotEmpty)
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final chip in post.quickChips)
                              _QuickMetadataChip(label: chip),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlatformBadgePill extends StatelessWidget {
  final PlatformType platform;

  const _PlatformBadgePill({required this.platform});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: platform.pillBackground,
        borderRadius: AppRadii.pillRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: platform.calendarDotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            platform.badgeLabel,
            style: AppTypography.sans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: platform.pillTextColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickMetadataChip extends StatelessWidget {
  final String label;

  const _QuickMetadataChip({required this.label});

  @override
  Widget build(BuildContext context) {
    final isAudio = label.toLowerCase().contains('audio');
    final icon = isAudio ? Icons.mic_none_rounded : Icons.movie_outlined;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: const BoxDecoration(
        color: AppColors.softWell,
        borderRadius: AppRadii.pillRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.sans(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyDayPlaceholder extends StatelessWidget {
  final DateTime selectedDate;
  final VoidCallback onAddSlotTap;

  const _EmptyDayPlaceholder({
    required this.selectedDate,
    required this.onAddSlotTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: const BoxDecoration(
        color: AppColors.softWell,
        borderRadius: AppRadii.cardRadius,
      ),
      child: Column(
        children: [
          const DraftedPixelLogo(
            size: 48.0,
            fillColor: AppColors.white,
          ),
          const SizedBox(height: 12),
          Text(
            'No slots scheduled for ${DateFormat('MMM d').format(selectedDate)}',
            style: AppTypography.sans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoalInk,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tap "+ Add Slot" or assign an idea from Backlog Staging below.',
            textAlign: TextAlign.center,
            style: AppTypography.sans(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Minimalist Milestone Sticker Picker Sheet (CAL-04).
class _MilestoneStickerPickerSheet extends ConsumerWidget {
  final DateTime date;
  final MilestoneStickerType? currentSticker;

  const _MilestoneStickerPickerSheet({
    required this.date,
    required this.currentSticker,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: const BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: AppRadii.pillRadius,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pin Milestone Sticker',
                style: AppTypography.sans(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.charcoalInk,
                  letterSpacing: -0.4,
                ),
              ),
              Text(
                DateFormat('EEE, MMM d').format(date),
                style: AppTypography.pixel(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final sticker in MilestoneStickerType.values)
                Material(
                  color: currentSticker == sticker
                      ? AppColors.charcoalInk
                      : AppColors.softWell,
                  borderRadius: AppRadii.buttonRadius,
                  child: InkWell(
                    onTap: () {
                      ref
                          .read(milestoneStickersControllerProvider.notifier)
                          .setSticker(date, sticker);
                      Navigator.of(context).pop();
                    },
                    borderRadius: AppRadii.buttonRadius,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            sticker.icon,
                            size: 16,
                            color: currentSticker == sticker
                                ? AppColors.white
                                : AppColors.charcoalInk,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            sticker.label,
                            style: AppTypography.sans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: currentSticker == sticker
                                  ? AppColors.white
                                  : AppColors.charcoalInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (currentSticker != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                ref
                    .read(milestoneStickersControllerProvider.notifier)
                    .setSticker(date, null);
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.close_rounded, size: 16),
              label: const Text('Clear Sticker'),
            ),
          ],
        ],
      ),
    );
  }
}
