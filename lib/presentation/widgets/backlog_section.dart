import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/post.dart';
import '../../widgets/drafted_logo.dart';
import '../controllers/calendar_controller.dart';
import '../screens/post_detail_drawer.dart';
import 'drafted_toast.dart';

/// Borderless White Backlog Staging Card with `#F5F5F7` `SoftWell` rows,
/// expandable list when >3 items exist, tap-to-inspect details, and 1-tap
/// calendar scheduling shortcuts.
class BacklogSection extends ConsumerStatefulWidget {
  final VoidCallback onQuickCaptureTap;

  const BacklogSection({
    super.key,
    required this.onQuickCaptureTap,
  });

  @override
  ConsumerState<BacklogSection> createState() => _BacklogSectionState();
}

class _BacklogSectionState extends ConsumerState<BacklogSection> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final backlogPosts = ref.watch(backlogPostsProvider);
    final selectedDate = ref.watch(selectedDateProvider);
    final visibleItems =
        _showAll ? backlogPosts : backlogPosts.take(3).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadii.cardRadius,
        boxShadow: AppColors.elevatedCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row: "Backlog Staging" + "4 ideas" SoftChip + "+ Quick Capture"
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        'Backlog Staging',
                        style: AppTypography.epilogue(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.charcoalInk,
                          letterSpacing: -0.4,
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
                        '${backlogPosts.length} ${backlogPosts.length == 1 ? 'idea' : 'ideas'}',
                        style: AppTypography.pixel(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // "+ Quick Capture" SoftWell Button
              Material(
                color: AppColors.softWell,
                borderRadius: AppRadii.buttonRadius,
                child: InkWell(
                  onTap: widget.onQuickCaptureTap,
                  borderRadius: AppRadii.buttonRadius,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.add_rounded,
                          size: 14,
                          color: AppColors.charcoalInk,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Quick Capture',
                          style: AppTypography.pixel(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.charcoalInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Recessed SoftWell Backlog Item Rows
          if (visibleItems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  const DraftedPixelLogo(
                    size: 48.0,
                    fillColor: AppColors.white,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'All backlog ideas have been scheduled! Tap "+ Quick Capture" to brain-dump more.',
                    textAlign: TextAlign.center,
                    style: AppTypography.jakarta(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < visibleItems.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _BacklogItemTile(
                post: visibleItems[i],
                selectedDate: selectedDate,
                onTileTap: () {
                  ref
                      .read(activeChecklistPostIdProvider.notifier)
                      .selectPost(visibleItems[i].id);
                  PostDetailDrawer.show(context, postId: visibleItems[i].id);
                },
                onScheduleTap: () {
                  final target = selectedDate;
                  ref
                      .read(postsControllerProvider.notifier)
                      .scheduleBacklogPost(visibleItems[i].id, target);
                  DraftedToast.show(
                    context,
                    message:
                        'Scheduled "${visibleItems[i].title}" onto ${DateFormat('MMM d').format(target)}',
                    isSuccess: true,
                  );
                },
              ),
            ],
          if (backlogPosts.length > 3) ...[
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => setState(() => _showAll = !_showAll),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.charcoalInk,
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadii.buttonRadius,
                ),
              ),
              child: Text(
                _showAll ? 'Show less' : 'Show all (${backlogPosts.length})',
                style: AppTypography.pixel(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BacklogItemTile extends StatelessWidget {
  final Post post;
  final DateTime selectedDate;
  final VoidCallback onTileTap;
  final VoidCallback onScheduleTap;

  const _BacklogItemTile({
    required this.post,
    required this.selectedDate,
    required this.onTileTap,
    required this.onScheduleTap,
  });

  @override
  Widget build(BuildContext context) {
    final stageText = post.backlogStageLabel ?? post.status.displayLabel;

    return Material(
      color: AppColors.softWell,
      borderRadius: AppRadii.subCardRadius,
      child: InkWell(
        onTap: onTileTap,
        borderRadius: AppRadii.subCardRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.jakarta(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.charcoalInk,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            post.formatType.displayLabel,
                            style: AppTypography.pixel(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.charcoalInk,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 3.5,
                          height: 3.5,
                          decoration: const BoxDecoration(
                            color: AppColors.dotSeparator,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          stageText,
                          style: AppTypography.jakarta(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message:
                    'Schedule onto ${DateFormat('MMM d').format(selectedDate)}',
                child: Material(
                  color: AppColors.white,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: onScheduleTap,
                    customBorder: const CircleBorder(),
                    child: const SizedBox(
                      width: 34,
                      height: 34,
                      child: Icon(
                        Icons.edit_calendar_outlined,
                        size: 17,
                        color: AppColors.charcoalInk,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
