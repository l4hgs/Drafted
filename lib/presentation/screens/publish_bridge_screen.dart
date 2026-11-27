import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/post.dart';
import '../../widgets/drafted_logo.dart';
import '../controllers/calendar_controller.dart';
import '../widgets/header_section.dart';
import '../widgets/pixel_icons.dart';

/// Launches the native social app via [PlatformType.deepLinkUri], automatically
/// falling back to [PlatformType.webFallbackUrl] if the native app is unavailable.
Future<void> launchPlatformPublishApp(
  BuildContext context,
  PlatformType platform,
) async {
  final nativeUri = Uri.parse(platform.deepLinkUri);
  final webUri = Uri.parse(platform.webFallbackUrl);

  var launchedNative = false;
  try {
    if (await canLaunchUrl(nativeUri)) {
      launchedNative = await launchUrl(
        nativeUri,
        mode: LaunchMode.externalApplication,
      );
    }
  } catch (_) {
    launchedNative = false;
  }

  if (launchedNative) return;

  var launchedWeb = false;
  try {
    launchedWeb = await launchUrl(
      webUri,
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    launchedWeb = false;
  }

  if (!launchedWeb && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.charcoalInk,
        behavior: SnackBarBehavior.floating,
        shape:
            const RoundedRectangleBorder(borderRadius: AppRadii.buttonRadius),
        content: Text(
          'Open ${platform.badgeLabel}: ${platform.webFallbackUrl}',
          style: AppTypography.sans(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.white,
          ),
        ),
      ),
    );
  }
}

/// Screen 4: **Native Publish Bridge ("PUB-04")**.
///
/// Minimalist distraction-free execution hub for `Ready` posts featuring
/// borderless crisp white elevated cards, `#F5F5F7` `SoftWell` payload blocks,
/// pixel-styled `PUB-04` badges, 1-tap clipboard copy, native deep-link
/// dispatchers, and `Mark as Published` milestone fulfillment.
class PublishBridgeScreen extends ConsumerStatefulWidget {
  const PublishBridgeScreen({super.key});

  @override
  ConsumerState<PublishBridgeScreen> createState() =>
      _PublishBridgeScreenState();
}

class _PublishBridgeScreenState extends ConsumerState<PublishBridgeScreen> {
  Timer? _countdownTimer;
  DateTime _now = DateTime.now();
  bool _copiedFeedback = false;

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      final current = DateTime.now();
      if (mounted && current.minute != _now.minute) {
        setState(() => _now = current);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _formatLiveCountdown(DateTime? scheduledAt) {
    if (scheduledAt == null) return 'Ready to Publish Now';
    final diff = scheduledAt.difference(_now);
    if (diff.isNegative || diff.inMinutes <= 0) {
      return 'Ready to Publish Now';
    }
    if (diff.inDays >= 1) {
      final remHours = diff.inHours % 24;
      return 'Scheduled in ${diff.inDays}d ${remHours}h';
    }
    if (diff.inHours >= 1) {
      final remMins = diff.inMinutes % 60;
      return 'Scheduled in ${diff.inHours}h ${remMins}m';
    }
    return 'Scheduled in ${diff.inMinutes}m';
  }

  String _buildFormattedPayload(Post post) {
    final parts = <String>[
      if (post.captionText != null && post.captionText!.trim().isNotEmpty)
        post.captionText!.trim()
      else
        post.title,
      if (post.hashtags != null && post.hashtags!.trim().isNotEmpty)
        post.hashtags!.trim(),
    ];
    return parts.join('\n\n');
  }

  Future<void> _copyPayload(BuildContext context, Post post) async {
    final payload = _buildFormattedPayload(post);
    unawaited(Clipboard.setData(ClipboardData(text: payload)));
    if (!mounted) return;

    setState(() => _copiedFeedback = true);
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiedFeedback = false);
    });

    if (context.mounted) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppColors.charcoalInk,
          behavior: SnackBarBehavior.floating,
          shape:
              const RoundedRectangleBorder(borderRadius: AppRadii.buttonRadius),
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: AppColors.statusGreen,
              ),
              const SizedBox(width: 8),
              Text(
                'Copied to Clipboard ✓',
                style: AppTypography.sans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  Future<void> _openExternalAsset(BuildContext context, String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || !uri.hasScheme) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.charcoalInk,
            behavior: SnackBarBehavior.floating,
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadii.buttonRadius,
            ),
            content: Text(
              'Asset link: $rawUrl',
              style: AppTypography.sans(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.white,
              ),
            ),
          ),
        );
      }
    }
  }

  void _handleMarkPublished(BuildContext context, Post post) {
    ref.read(postsControllerProvider.notifier).markAsPublished(post.id);
    ref.read(activePublishPostIdProvider.notifier).selectPost(null);

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.charcoalInk,
        behavior: SnackBarBehavior.floating,
        shape:
            const RoundedRectangleBorder(borderRadius: AppRadii.buttonRadius),
        content: Row(
          children: [
            const Icon(
              Icons.verified_rounded,
              size: 18,
              color: AppColors.statusGreen,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Published "${post.title}" • Alerts archived!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allPosts = ref.watch(postsControllerProvider);
    final selectedId = ref.watch(activePublishPostIdProvider);
    final readyPosts =
        allPosts.where((p) => p.status == PostStatus.ready).toList();

    final explicitPost = selectedId != null
        ? allPosts.where((p) => p.id == selectedId).firstOrNull
        : null;

    if (readyPosts.isEmpty && explicitPost == null) {
      return _EmptyPublishQueueState(
        onViewActiveDrafts: () =>
            ref.read(activeNavTabProvider.notifier).selectTab(0),
      );
    }

    final activePost = explicitPost ?? readyPosts.first;
    final formattedPayload = _buildFormattedPayload(activePost);
    final isAlreadyPublished = activePost.status == PostStatus.published;
    final countdownText = _formatLiveCountdown(activePost.scheduledAt);
    final scheduledSummary = activePost.scheduledAt != null
        ? '${DateFormat('MMM d').format(activePost.scheduledAt!)} • ${activePost.displayTimeLabel ?? DateFormat('h:mm a').format(activePost.scheduledAt!)}'
        : 'Flexible Slot';

    final topInset =
        MediaQuery.paddingOf(context).top + HeaderSection.contentHeight + 12;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20, topInset, 20, 120),
      children: [
        // ── 1. READY QUEUE SELECTOR STRIP ───────────────────────────────────
        if (readyPosts.isNotEmpty) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in readyPosts) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _ReadyQueueChip(
                      post: item,
                      isSelected: item.id == activePost.id,
                      onTap: () {
                        setState(() => _copiedFeedback = false);
                        ref
                            .read(activePublishPostIdProvider.notifier)
                            .selectPost(item.id);
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // ── 2. LIVE COUNTDOWN BANNER (BORDERLESS SOFT TINT) ─────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isAlreadyPublished
                ? AppColors.statusGreenTint
                : AppColors.statusAmberTint,
            borderRadius: AppRadii.cardRadius,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.charcoalInk,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            isAlreadyPublished
                                ? Icons.verified_rounded
                                : Icons.bolt_rounded,
                            size: 19,
                            color: AppColors.white,
                          ),
                        ),
                        if (!isAlreadyPublished)
                          Positioned(
                            top: -2,
                            right: -2,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: AppColors.statusAmber,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.statusAmberTint,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAlreadyPublished
                                ? 'PUBLISHED & ARCHIVED'
                                : 'T-MINUS 0: READY FOR NATIVE EXPORT',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.pixel(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.charcoalInk,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text.rich(
                            TextSpan(
                              text: '$scheduledSummary • ',
                              style: AppTypography.sans(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                              children: [
                                TextSpan(
                                  text: isAlreadyPublished
                                      ? 'Completed'
                                      : countdownText,
                                  style: AppTypography.sans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: isAlreadyPublished
                                        ? AppColors.statusGreenText
                                        : AppColors.statusAmberText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  borderRadius: AppRadii.pillRadius,
                ),
                child: Text(
                  'PUB-04',
                  style: AppTypography.pixel(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoalInk,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ── 2B. DRAFTY SYNC HANDOFF BANNER (WHEN PUSHED FROM DRAFTY) ───────
        if (activePost.isPushedToDrafted) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: AppColors.softWell,
              borderRadius: AppRadii.subCardRadius,
            ),
            child: Row(
              children: [
                const DraftedPixelLogo(
                  size: 20.0,
                  fillColor: AppColors.white,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Synced from Drafty • Ready for Publish Bridge',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.charcoalInk,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    borderRadius: AppRadii.pillRadius,
                  ),
                  child: Text(
                    'DRAFTY SYNC',
                    style: AppTypography.pixel(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // ── 3. ACTIVE POST & LINKED ASSET CARD (BORDERLESS ELEVATED WHITE) ──
        Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: AppRadii.cardRadius,
            boxShadow: AppColors.elevatedCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Platform Pills + Format Pill
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final p in activePost.effectivePlatforms)
                          _PublishPlatformChip(platform: p),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: const BoxDecoration(
                      color: AppColors.softWell,
                      borderRadius: AppRadii.pillRadius,
                    ),
                    child: Text(
                      activePost.formatType.displayLabel,
                      style: AppTypography.pixel(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Post Title
              Text(
                activePost.title,
                style: AppTypography.sans(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.charcoalInk,
                  height: 1.25,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 14),

              // Recessed SoftWell Production Readiness Strip
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.softWell,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: AppColors.statusGreenTint,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.verified_user_rounded,
                        size: 18,
                        color: AppColors.statusGreenText,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'All Production Checklists Complete',
                            style: AppTypography.sans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.charcoalInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${(activePost.progress * 100).round()}% Ready • Scripts, Captions & B-Roll Passed',
                            style: AppTypography.sans(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // External Cloud Asset Row (if attached)
              if (activePost.externalAssetUrl != null &&
                  activePost.externalAssetUrl!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.softWell,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.play_circle_outline_rounded,
                          size: 20,
                          color: AppColors.charcoalInk,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Linked Cloud Asset',
                              style: AppTypography.sans(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.charcoalInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              activePost.externalAssetUrl!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.sans(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: AppColors.white,
                        borderRadius: AppRadii.buttonRadius,
                        child: InkWell(
                          onTap: () => _openExternalAsset(
                            context,
                            activePost.externalAssetUrl!,
                          ),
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
                                  PixelGlyph.externalLink,
                                  size: 12.5,
                                  color: AppColors.charcoalInk,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Open Asset',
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
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ── 4. HOOK & METADATA PAYLOAD + 1-TAP CLIPBOARD COPY ───────────────
        Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: AppRadii.cardRadius,
            boxShadow: AppColors.elevatedCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'HOOK & METADATA PAYLOAD',
                    style: AppTypography.pixel(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text(
                    '${formattedPayload.length} chars',
                    style: AppTypography.pixel(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.softWell,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SelectableText(
                  formattedPayload,
                  style: AppTypography.sans(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.charcoalInk,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Material(
                color: _copiedFeedback
                    ? AppColors.statusGreenTint
                    : AppColors.charcoalInk,
                borderRadius: AppRadii.buttonRadius,
                child: InkWell(
                  onTap: () => _copyPayload(context, activePost),
                  borderRadius: AppRadii.buttonRadius,
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PixelIcon(
                          _copiedFeedback
                              ? PixelGlyph.check
                              : PixelGlyph.copy,
                          size: 15,
                          color: _copiedFeedback
                              ? AppColors.statusGreenText
                              : AppColors.white,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _copiedFeedback
                              ? 'Copied to Clipboard ✓'
                              : 'Copy Caption & Hashtags',
                          style: AppTypography.pixel(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _copiedFeedback
                                ? AppColors.statusGreenText
                                : AppColors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── 5. 1-TAP DIRECT PUBLISHING DEEP-LINK DISPATCHERS ────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '1-Tap Direct Publishing',
                style: AppTypography.sans(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.charcoalInk,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                'Native Handshake',
                style: AppTypography.pixel(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < activePost.effectivePlatforms.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _DeepLinkLauncherButton(
            platform: activePost.effectivePlatforms[i],
            isPrimary: true,
            onTap: () => launchPlatformPublishApp(
              context,
              activePost.effectivePlatforms[i],
            ),
          ),
        ],
        const SizedBox(height: 18),

        // ── 6. MILESTONE FULFILLMENT ("MARK AS PUBLISHED") ──────────────────
        Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: AppColors.statusGreenTint,
            borderRadius: AppRadii.cardRadius,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.charcoalInk,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.task_alt_rounded,
                      size: 18,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Publishing Completed?',
                          style: AppTypography.sans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.charcoalInk,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Marking as Published updates your calendar badge, records 100% velocity, and clears pending reminders.',
                          style: AppTypography.sans(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.statusGreenText,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Material(
                color: isAlreadyPublished
                    ? AppColors.white
                    : AppColors.charcoalInk,
                borderRadius: AppRadii.buttonRadius,
                child: InkWell(
                  onTap: isAlreadyPublished
                      ? null
                      : () => _handleMarkPublished(context, activePost),
                  borderRadius: AppRadii.buttonRadius,
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PixelIcon(
                          PixelGlyph.check,
                          size: 15,
                          color: isAlreadyPublished
                              ? AppColors.statusGreenText
                              : AppColors.white,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isAlreadyPublished
                              ? 'Published & Alerts Archived ✓'
                              : 'Mark as Published',
                          style: AppTypography.pixel(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isAlreadyPublished
                                ? AppColors.statusGreenText
                                : AppColors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReadyQueueChip extends StatelessWidget {
  final Post post;
  final bool isSelected;
  final VoidCallback onTap;

  const _ReadyQueueChip({
    required this.post,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dotColor = isSelected && post.platform == PlatformType.tiktok
        ? AppColors.platformTikTokCyan
        : post.platform.calendarDotColor;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: const BoxConstraints(maxWidth: 210),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.charcoalInk : AppColors.softWell,
          borderRadius: AppRadii.pillRadius,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                post.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? AppColors.white : AppColors.charcoalInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PublishPlatformChip extends StatelessWidget {
  final PlatformType platform;

  const _PublishPlatformChip({required this.platform});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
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
          const SizedBox(width: 6),
          Text(
            platform.badgeLabel,
            style: AppTypography.sans(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: platform.pillTextColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeepLinkLauncherButton extends StatelessWidget {
  final PlatformType platform;
  final bool isPrimary;
  final VoidCallback onTap;

  const _DeepLinkLauncherButton({
    required this.platform,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconData = switch (platform) {
      PlatformType.tiktok => Icons.video_library_outlined,
      PlatformType.instagram => Icons.photo_camera_outlined,
      PlatformType.youtube => Icons.smart_display_outlined,
      PlatformType.linkedin => Icons.work_outline_rounded,
    };

    return Material(
      color: isPrimary ? AppColors.charcoalInk : AppColors.white,
      borderRadius: AppRadii.buttonRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.buttonRadius,
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      iconData,
                      size: 16,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    platform.launcherButtonLabel,
                    style: AppTypography.pixel(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color:
                          isPrimary ? AppColors.white : AppColors.charcoalInk,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    platform.deepLinkUri,
                    style: AppTypography.pixel(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_outward_rounded,
                    size: 15,
                    color: AppColors.white,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyPublishQueueState extends StatelessWidget {
  final VoidCallback onViewActiveDrafts;

  const _EmptyPublishQueueState({required this.onViewActiveDrafts});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: AppRadii.cardRadius,
            boxShadow: AppColors.elevatedCardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DraftedPixelLogo(
                size: 48.0,
                fillColor: AppColors.white,
              ),
              const SizedBox(height: 16),
              Text(
                'Publish Queue Clear',
                style: AppTypography.sans(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.charcoalInk,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Complete all checklist phases on an active draft to stage it here for 1-tap native publishing.',
                textAlign: TextAlign.center,
                style: AppTypography.sans(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: onViewActiveDrafts,
                child: const Text('View Active Drafts'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
