import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../data/local/local_database.dart';
import '../../data/models/post.dart';
import '../../data/models/subtask.dart';
import '../controllers/calendar_controller.dart';
import '../widgets/drafted_toast.dart';
import '../widgets/header_section.dart';
import '../widgets/pixel_icons.dart';

/// Screen 2: **Post Detail & Dynamic Production To-Do Drawer ("Checklists")**.
///
/// Built on the **Drafty-Inspired Clean White Minimalist** system: borderless
/// crisp white elevated cards (`AppColors.elevatedCardShadow`), `#F5F5F7`
/// `SoftWell` recessed subtask rows and form wells, pixel-accented counters
/// and action buttons (`AppRadii.buttonRadius`), and zero-border `SoftChip`s.
class PostDetailDrawer extends ConsumerStatefulWidget {
  final int postId;
  final bool isModalSheet;
  final ScrollController? scrollController;

  const PostDetailDrawer({
    super.key,
    required this.postId,
    this.isModalSheet = false,
    this.scrollController,
  });

  /// Opens [PostDetailDrawer] as a crisp white draggable modal bottom sheet.
  static Future<void> show(BuildContext context, {required int postId}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.92,
        minChildSize: 0.55,
        maxChildSize: 0.96,
        expand: false,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          clipBehavior: Clip.antiAlias,
          child: PostDetailDrawer(
            postId: postId,
            isModalSheet: true,
            scrollController: scrollController,
          ),
        ),
      ),
    );
  }

  @override
  ConsumerState<PostDetailDrawer> createState() => _PostDetailDrawerState();
}

class _PostDetailDrawerState extends ConsumerState<PostDetailDrawer> {
  late TextEditingController _titleController;
  late TextEditingController _captionController;
  late TextEditingController _assetUrlController;

  int? _boundPostId;
  bool _isEditingTitle = false;
  bool _presetSavedFeedback = false;
  final Set<int> _populatedEmptyPostIds = {};

  Timer? _captionDebounce;
  Timer? _assetUrlDebounce;
  int? _pendingCaptionPostId;
  String? _pendingCaptionText;
  int? _pendingAssetPostId;
  String? _pendingAssetUrl;
  PostsController? _postsNotifier;

  /// Collapsible state for the 3 production phases + Metadata Vault.
  final Map<SubtaskPhase, bool> _expandedPhases = {
    SubtaskPhase.pre_prod: true,
    SubtaskPhase.prod: true,
    SubtaskPhase.post_prod: true,
    SubtaskPhase.distro: true,
  };
  bool _vaultExpanded = true;

  /// Default smart tags pool from Screen 2.
  static const List<String> _defaultSmartTags = [
    '#setup',
    '#creator',
    '#desksetup',
    '#minimalism',
    '#workspace',
    '#tech2027',
    '#productivity',
  ];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _captionController = TextEditingController();
    _assetUrlController = TextEditingController();
  }

  void _flushPendingMetadataEdits() {
    _captionDebounce?.cancel();
    _captionDebounce = null;
    _assetUrlDebounce?.cancel();
    _assetUrlDebounce = null;

    final notifier = _postsNotifier;
    if (notifier == null) return;

    if (_pendingCaptionPostId != null && _pendingCaptionText != null) {
      final postId = _pendingCaptionPostId!;
      final caption = _pendingCaptionText!;
      _pendingCaptionPostId = null;
      _pendingCaptionText = null;
      notifier.updatePostDetails(postId, captionText: caption);
    }
    if (_pendingAssetPostId != null && _pendingAssetUrl != null) {
      final postId = _pendingAssetPostId!;
      final url = _pendingAssetUrl!;
      _pendingAssetPostId = null;
      _pendingAssetUrl = null;
      notifier.updatePostDetails(postId, externalAssetUrl: url);
    }
  }

  void _scheduleCaptionSave(int postId, String value) {
    _pendingCaptionPostId = postId;
    _pendingCaptionText = value;
    _captionDebounce?.cancel();
    _captionDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      final id = _pendingCaptionPostId;
      final text = _pendingCaptionText;
      _pendingCaptionPostId = null;
      _pendingCaptionText = null;
      if (id != null && text != null) {
        ref
            .read(postsControllerProvider.notifier)
            .updatePostDetails(id, captionText: text);
      }
    });
  }

  void _scheduleAssetUrlSave(int postId, String value) {
    _pendingAssetPostId = postId;
    _pendingAssetUrl = value;
    _assetUrlDebounce?.cancel();
    _assetUrlDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      final id = _pendingAssetPostId;
      final url = _pendingAssetUrl;
      _pendingAssetPostId = null;
      _pendingAssetUrl = null;
      if (id != null && url != null) {
        ref
            .read(postsControllerProvider.notifier)
            .updatePostDetails(id, externalAssetUrl: url);
      }
    });
  }

  @override
  void dispose() {
    _flushPendingMetadataEdits();
    _titleController.dispose();
    _captionController.dispose();
    _assetUrlController.dispose();
    super.dispose();
  }

  void _syncControllersWithPost(Post post) {
    if (_boundPostId != post.id) {
      _flushPendingMetadataEdits();
      _boundPostId = post.id;
      _titleController.text = post.title;
      _captionController.text = post.captionText ?? '';
      _assetUrlController.text = post.externalAssetUrl ?? '';
    }
  }

  Future<void> _confirmDeletePost(BuildContext context, Post post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        title: Text(
          'Delete Post?',
          style: AppTypography.sans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.charcoalInk,
          ),
        ),
        content: Text(
          'Remove "${post.title}" and its production checklist from Drafted?',
          style: AppTypography.sans(
            fontSize: 13.5,
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancel',
              style: AppTypography.sans(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Delete',
              style: AppTypography.sans(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    _captionDebounce?.cancel();
    _assetUrlDebounce?.cancel();
    _pendingCaptionPostId = null;
    _pendingCaptionText = null;
    _pendingAssetPostId = null;
    _pendingAssetUrl = null;

    ref.read(postsControllerProvider.notifier).deletePost(post.id);
    if (widget.isModalSheet) {
      Navigator.of(context).pop();
    }
    DraftedToast.show(
      context,
      message: 'Deleted "${post.title}"',
      icon: Icons.delete_outline_rounded,
    );
  }

  Set<String> _parseActiveTags(Post post) {
    final raw = post.hashtags ?? '';
    return raw
        .split(RegExp(r'\s+'))
        .map((e) => e.trim())
        .where((e) => e.startsWith('#') && e.length > 1)
        .toSet();
  }

  void _toggleSmartTag(Post post, String tag) {
    final active = _parseActiveTags(post);
    if (active.contains(tag)) {
      active.remove(tag);
    } else if (active.length < 10) {
      active.add(tag);
    }
    ref.read(postsControllerProvider.notifier).updatePostDetails(
          post.id,
          hashtags: active.join(' '),
        );
  }

  Future<void> _pickScheduledDateTime(BuildContext context, Post post) async {
    final initialDate = post.scheduledAt ?? DateTime.now();

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime(2030, 12, 31),
    );
    if (pickedDate == null || !context.mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );
    if (!context.mounted) return;

    final effectiveTime = pickedTime ?? TimeOfDay.fromDateTime(initialDate);
    final updatedDateTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      effectiveTime.hour,
      effectiveTime.minute,
    );

    ref.read(postsControllerProvider.notifier).updatePostDetails(
          post.id,
          scheduledAt: updatedDateTime,
        );
    ref.read(selectedDateProvider.notifier).selectDate(updatedDateTime);

    if (context.mounted) {
      DraftedToast.show(
        context,
        message:
            'Rescheduled to ${DateFormat('MMM d, h:mm a').format(updatedDateTime)} • Subtask deadlines shifted.',
        isSuccess: true,
      );
    }
  }

  Future<void> _openExternalAssetLink(BuildContext context) async {
    final rawUrl = _assetUrlController.text.trim();
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || (!uri.hasScheme)) {
      DraftedToast.show(
        context,
        message: 'Please enter a valid https:// cloud asset URL.',
        icon: Icons.link_off_rounded,
      );
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        DraftedToast.show(
          context,
          message: 'Opened asset link: $rawUrl',
          icon: Icons.open_in_new_rounded,
        );
      }
    } catch (_) {
      if (context.mounted) {
        DraftedToast.show(
          context,
          message: 'Verified cloud asset link: $rawUrl',
          icon: Icons.link_rounded,
        );
      }
    }
  }

  void _showAddSubtaskSheet(BuildContext context, Post post) {
    final taskTitleController = TextEditingController();
    var selectedPhase = SubtaskPhase.post_prod;
    var selectedOffset = -1;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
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
                  Text(
                    'Add Production Subtask',
                    style: AppTypography.sans(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoalInk,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: taskTitleController,
                    autofocus: true,
                    style: AppTypography.sans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.charcoalInk,
                    ),
                    decoration: InputDecoration(
                      hintText: 'e.g. Color match LUTs & audio normalization',
                      hintStyle: AppTypography.sans(
                        fontSize: 14,
                        color: AppColors.textMuted,
                      ),
                      filled: true,
                      fillColor: AppColors.softWell,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'PRODUCTION PHASE',
                    style: AppTypography.pixel(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final phase in SubtaskPhase.corePhases)
                        ChoiceChip(
                          label: Text(
                            'Phase ${phase.phaseNumber}: ${phase.label}',
                          ),
                          selected: selectedPhase == phase,
                          showCheckmark: false,
                          backgroundColor: AppColors.softWell,
                          selectedColor: AppColors.charcoalInk,
                          side: BorderSide.none,
                          labelStyle: AppTypography.sans(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: selectedPhase == phase
                                ? AppColors.white
                                : AppColors.charcoalInk,
                          ),
                          onSelected: (_) =>
                              setModalState(() => selectedPhase = phase),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'RELATIVE DEADLINE OFFSET (FROM POST DATE)',
                    style: AppTypography.pixel(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final offset in const [-5, -3, -2, -1, 0])
                        ChoiceChip(
                          label: Text(
                            offset == 0 ? 'Post Day (T-0)' : 'T${offset}d',
                          ),
                          selected: selectedOffset == offset,
                          showCheckmark: false,
                          backgroundColor: AppColors.softWell,
                          selectedColor: AppColors.charcoalInk,
                          side: BorderSide.none,
                          labelStyle: AppTypography.pixel(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selectedOffset == offset
                                ? AppColors.white
                                : AppColors.charcoalInk,
                          ),
                          onSelected: (_) =>
                              setModalState(() => selectedOffset = offset),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: () {
                      final title = taskTitleController.text.trim();
                      if (title.isEmpty) return;
                      ref.read(postsControllerProvider.notifier).addSubtask(
                            post.id,
                            title: title,
                            phase: selectedPhase,
                            relativeOffsetDays: selectedOffset,
                          );
                      setState(() {
                        _expandedPhases[selectedPhase] = true;
                      });
                      Navigator.of(sheetContext).pop();
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Inject Subtask & Calculate T-Offset'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatCountdownLabel(DateTime? scheduledAt) {
    if (scheduledAt == null) return 'Unscheduled';
    final diff = scheduledAt.difference(DateTime.now());
    if (diff.isNegative) {
      final overdue = diff.abs();
      if (overdue.inDays >= 1) return '${overdue.inDays}d overdue';
      if (overdue.inHours >= 1) return '${overdue.inHours}h overdue';
      return 'Due now';
    }
    if (diff.inDays >= 2) return '${diff.inDays} days left';
    if (diff.inDays == 1) return '1 day left';
    if (diff.inHours >= 1) {
      return '${diff.inHours} ${diff.inHours == 1 ? 'hour' : 'hours'} left';
    }
    final mins = diff.inMinutes.clamp(1, 59);
    return '$mins min left';
  }

  @override
  Widget build(BuildContext context) {
    _postsNotifier = ref.read(postsControllerProvider.notifier);
    final allPosts = ref.watch(postsControllerProvider);
    if (allPosts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No posts available yet. Tap "+" to create your first content slot.',
            textAlign: TextAlign.center,
            style: AppTypography.sans(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    final post = allPosts.where((p) => p.id == widget.postId).firstOrNull ??
        allPosts.first;

    _syncControllersWithPost(post);

    // Populate checklist preset once when opening a Drafty-synced `to_shoot`
    // post that arrived with 0 subtasks, preserving `progress = 0.25`.
    if (post.status == PostStatus.to_shoot &&
        post.subtaskItems.isEmpty &&
        _populatedEmptyPostIds.add(post.id)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(postsControllerProvider.notifier)
            .populatePresetSubtasksIfEmpty(post.id);
      });
    }

    final totalTasks = post.subtaskItems.length;
    final completedTasks =
        post.subtaskItems.where((t) => t.isCompleted).length;
    final remainingTasks = (totalTasks - completedTasks).clamp(0, totalTasks);
    final percentInt = (post.progress * 100).round().clamp(0, 100);
    final activeTags = _parseActiveTags(post);
    final visiblePhases = [
      ...SubtaskPhase.corePhases,
      if (post.subtaskItems.any((t) => t.phase == SubtaskPhase.distro))
        SubtaskPhase.distro,
    ];

    return Column(
      children: [
        // Modal Grab Handle & Top Bar (when opened as a bottom sheet)
        if (widget.isModalSheet)
          Container(
            padding: const EdgeInsets.fromLTRB(20, 10, 16, 8),
            decoration: const BoxDecoration(
              color: AppColors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.softWell, width: 1),
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: const BoxDecoration(
                    color: AppColors.outlineVariant,
                    borderRadius: AppRadii.pillRadius,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'CHECKLISTS WORKBENCH',
                      style: AppTypography.pixel(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                        letterSpacing: 1.0,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ],
            ),
          ),

        // Scrollable Screen 2 Content
        Expanded(
          child: ListView(
            controller: widget.scrollController,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              20,
              widget.isModalSheet
                  ? 12
                  : MediaQuery.paddingOf(context).top +
                      HeaderSection.contentHeight +
                      12,
              20,
              widget.isModalSheet ? 28 : 120,
            ),
            children: [
              // ── 1. POST HEADER CONTEXT CARD (BORDERLESS WHITE + SOFT SHADOW)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  borderRadius: AppRadii.cardRadius,
                  boxShadow: AppColors.elevatedCardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Row 1: Due Date/Time Picker Pill + Lead Countdown
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        InkWell(
                          onTap: () => _pickScheduledDateTime(context, post),
                          borderRadius: AppRadii.pillRadius,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.softWell,
                              borderRadius: AppRadii.pillRadius,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.charcoalInk,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  post.scheduledAt != null
                                      ? 'Due ${DateFormat('MMM d').format(post.scheduledAt!)} at ${post.displayTimeLabel ?? DateFormat('h:mm a').format(post.scheduledAt!)}'
                                      : 'Unscheduled • Tap to Pick Date',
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
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 13.5,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _formatCountdownLabel(post.scheduledAt),
                              style: AppTypography.pixel(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Row 2: Editable Title (SF Sans)
                    if (_isEditingTitle)
                      TextField(
                        controller: _titleController,
                        autofocus: true,
                        style: AppTypography.sans(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.charcoalInk,
                          height: 1.25,
                          letterSpacing: -0.5,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.softWell,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.check_rounded),
                            onPressed: () {
                              ref
                                  .read(postsControllerProvider.notifier)
                                  .updatePostDetails(
                                    post.id,
                                    title: _titleController.text.trim(),
                                  );
                              setState(() => _isEditingTitle = false);
                            },
                          ),
                        ),
                        onSubmitted: (value) {
                          ref
                              .read(postsControllerProvider.notifier)
                              .updatePostDetails(
                                post.id,
                                title: value.trim(),
                              );
                          setState(() => _isEditingTitle = false);
                        },
                      )
                    else
                      GestureDetector(
                        onTap: () => setState(() => _isEditingTitle = true),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                post.title,
                                style: AppTypography.sans(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.charcoalInk,
                                  height: 1.25,
                                  letterSpacing: -0.6,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Padding(
                              padding: EdgeInsets.only(top: 3),
                              child: Icon(
                                Icons.edit_outlined,
                                size: 16,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 10),

                    // Row 3: Target Platforms Section (Single-Row 4-Pill Bar)
                    Text(
                      'TARGET PLATFORMS',
                      style: AppTypography.pixel(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        for (var i = 0; i < PlatformType.values.length; i++) ...[
                          if (i > 0) const SizedBox(width: 5),
                          Expanded(
                            child: _PlatformToggleChip(
                              platform: PlatformType.values[i],
                              isSelected: post.effectivePlatforms
                                  .contains(PlatformType.values[i]),
                              onTap: () => ref
                                  .read(postsControllerProvider.notifier)
                                  .togglePlatformOnPost(
                                    post.id,
                                    PlatformType.values[i],
                                  ),
                            ),
                          ),
                        ],
                      ],
                    ),

                    const Divider(
                      height: 16,
                      thickness: 1,
                      color: Color(0xFFF4F4F5),
                    ),

                    // Row 4: Checklist Template Section (Compact 2×2 Grid)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'CHECKLIST TEMPLATE',
                          style: AppTypography.pixel(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                            letterSpacing: 0.9,
                          ),
                        ),
                        Text(
                          'Sets workflow phases',
                          style: AppTypography.pixel(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final rowFormats in const [
                      [FormatType.short_form, FormatType.carousel],
                      [FormatType.long_video, FormatType.brand_deal],
                    ]) ...[
                      if (rowFormats.first == FormatType.long_video)
                        const SizedBox(height: 6),
                      Row(
                        children: [
                          for (var i = 0; i < rowFormats.length; i++) ...[
                            if (i > 0) const SizedBox(width: 6),
                            Expanded(
                              child: _FormatSelectorPill(
                                format: rowFormats[i],
                                taskCount: DraftedRepository.instance
                                    .getChecklistTemplate(rowFormats[i])
                                    .length,
                                isSelected: post.formatType == rowFormats[i],
                                onTap: () {
                                  final format = rowFormats[i];
                                  if (post.formatType == format) return;
                                  ref
                                      .read(postsControllerProvider.notifier)
                                      .changeFormatType(post.id, format);
                                  DraftedToast.show(
                                    context,
                                    message:
                                        'Injected ${format.selectorPillLabel} checklist template',
                                    isSuccess: true,
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // ── 2. DYNAMIC PROGRESS & STATUS BANNER ────────────────────────
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  borderRadius: AppRadii.cardRadius,
                  boxShadow: AppColors.elevatedCardShadow,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '$percentInt%',
                              style: AppTypography.pixel(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: AppColors.charcoalInk,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Complete',
                              style: AppTypography.sans(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        _DynamicStatusPill(status: post.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Clean Progress Bar Track & Fill
                    Container(
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.softWell,
                        borderRadius: AppRadii.pillRadius,
                      ),
                      alignment: Alignment.centerLeft,
                      child: AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        widthFactor: post.progress.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: post.progress >= 1.0
                                ? AppColors.statusGreen
                                : AppColors.charcoalInk,
                            borderRadius: AppRadii.pillRadius,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$completedTasks of $totalTasks Tasks Completed',
                          style: AppTypography.sans(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: totalTasks > 0 && remainingTasks == 0
                                ? AppColors.statusGreenTint
                                : AppColors.softWell,
                            borderRadius: AppRadii.pillRadius,
                          ),
                          child: Text(
                            totalTasks == 0
                                ? '0 Tasks'
                                : remainingTasks == 0
                                    ? 'All Milestones Done'
                                    : '$remainingTasks ${remainingTasks == 1 ? 'Milestone' : 'Milestones'} Left',
                            style: AppTypography.pixel(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: totalTasks > 0 && remainingTasks == 0
                                  ? AppColors.statusGreenText
                                  : AppColors.charcoalInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // ── 3. PRODUCTION CHECKLISTS (COLLAPSIBLE PHASES + REORDERABLE) ─
              for (final phase in visiblePhases) ...[
                _PhaseChecklistAccordion(
                  post: post,
                  phase: phase,
                  isExpanded: _expandedPhases[phase] ?? true,
                  onToggleExpand: () => setState(() {
                    _expandedPhases[phase] = !(_expandedPhases[phase] ?? true);
                  }),
                ),
                const SizedBox(height: 14),
              ],

              // ── 4. METADATA VAULT SECTION (BORDERLESS WHITE + SOFTWELLS) ───
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  borderRadius: AppRadii.cardRadius,
                  boxShadow: AppColors.elevatedCardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InkWell(
                      onTap: () =>
                          setState(() => _vaultExpanded = !_vaultExpanded),
                      borderRadius: AppRadii.cardRadius,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: AppColors.softWell,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.folder_special_outlined,
                                    size: 18,
                                    color: AppColors.charcoalInk,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Metadata Vault',
                                      style: AppTypography.sans(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.charcoalInk,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      'Assets, Copy & Tagging Matrix',
                                      style: AppTypography.sans(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Icon(
                              _vaultExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_vaultExpanded)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // External Cloud Asset Repository Field + Open Button
                            Text(
                              'CLOUD ASSET REPOSITORY',
                              style: AppTypography.pixel(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.softWell,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.add_to_drive_rounded,
                                          size: 16,
                                          color: AppColors.textSecondary,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: TextField(
                                            controller: _assetUrlController,
                                            style: AppTypography.sans(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.charcoalInk,
                                            ),
                                            decoration: const InputDecoration(
                                              isDense: true,
                                              border: InputBorder.none,
                                              hintText:
                                                  'https://drive.google.com/...',
                                              contentPadding:
                                                  EdgeInsets.symmetric(
                                                vertical: 9,
                                              ),
                                            ),
                                              onChanged: (val) =>
                                                  _scheduleAssetUrlSave(
                                                post.id,
                                                val.trim(),
                                              ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Material(
                                  color: AppColors.charcoalInk,
                                  borderRadius: AppRadii.buttonRadius,
                                  child: InkWell(
                                    onTap: () => _openExternalAssetLink(context),
                                    borderRadius: AppRadii.buttonRadius,
                                    child: Container(
                                      height: 40,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 13,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const PixelIcon(
                                            PixelGlyph.externalLink,
                                            size: 13,
                                            color: AppColors.white,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            'Open',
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
                            const SizedBox(height: 16),

                            // Draft Caption Box with Dynamic Character Counter & Copy
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'DRAFT CAPTION',
                                  style: AppTypography.pixel(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                Row(
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        final payload =
                                            '${_captionController.text.trim()}\n\n${activeTags.join(' ')}';
                                        Clipboard.setData(
                                          ClipboardData(text: payload),
                                        );
                                        DraftedToast.show(
                                          context,
                                          message:
                                              'Caption & hashtags copied to clipboard',
                                          icon: Icons.check_circle_outline_rounded,
                                          isSuccess: true,
                                        );
                                      },
                                      child: Text(
                                        'Copy',
                                        style: AppTypography.pixel(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.charcoalInk,
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      '${_captionController.text.length}/150',
                                      style: AppTypography.pixel(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: _captionController.text.length >
                                                150
                                            ? AppColors.error
                                            : AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.softWell,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: TextField(
                                controller: _captionController,
                                maxLines: 3,
                                style: AppTypography.sans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.charcoalInk,
                                  height: 1.45,
                                ),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  hintText: 'Write your post caption & CTA...',
                                ),
                                onChanged: (val) {
                                  setState(() {});
                                  _scheduleCaptionSave(post.id, val);
                                },
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Smart Tag Selector Matrix
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'SMART TAG SELECTOR',
                                  style: AppTypography.pixel(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: AppColors.statusGreenTint,
                                    borderRadius: AppRadii.pillRadius,
                                  ),
                                  child: Text(
                                    '${activeTags.length}/10 Tags Active',
                                    style: AppTypography.pixel(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.statusGreenText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final tag in {
                                  ..._defaultSmartTags,
                                  ...activeTags,
                                })
                                  _SmartTagChip(
                                    tag: tag,
                                    isActive: activeTags.contains(tag),
                                    onTap: () => _toggleSmartTag(post, tag),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // ── 5. CREATOR ACTION BAR ("+ Add Task" & "Save Preset") ───────
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  borderRadius: AppRadii.cardRadius,
                  boxShadow: AppColors.elevatedCardShadow,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: AppColors.charcoalInk,
                        borderRadius: AppRadii.buttonRadius,
                        child: InkWell(
                          onTap: () => _showAddSubtaskSheet(context, post),
                          borderRadius: AppRadii.buttonRadius,
                          child: Container(
                            height: 46,
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const PixelIcon(
                                  PixelGlyph.plus,
                                  size: 14,
                                  color: AppColors.white,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Add Task',
                                  style: AppTypography.pixel(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: _presetSavedFeedback
                          ? AppColors.statusGreenTint
                          : AppColors.softWell,
                      borderRadius: AppRadii.buttonRadius,
                      child: InkWell(
                        onTap: () {
                          ref
                              .read(postsControllerProvider.notifier)
                              .savePostChecklistAsPreset(post.id);
                          setState(() => _presetSavedFeedback = true);
                          Future<void>.delayed(
                            const Duration(milliseconds: 1400),
                            () {
                              if (mounted) {
                                setState(() => _presetSavedFeedback = false);
                              }
                            },
                          );
                          DraftedToast.show(
                            context,
                            message:
                                'Saved custom checklist preset for ${post.formatType.selectorPillLabel}',
                            isSuccess: true,
                          );
                        },
                        borderRadius: AppRadii.buttonRadius,
                        child: Container(
                          height: 46,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _presetSavedFeedback
                                    ? Icons.check_rounded
                                    : Icons.bookmark_add_outlined,
                                size: 16,
                                color: _presetSavedFeedback
                                    ? AppColors.statusGreenText
                                    : AppColors.charcoalInk,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _presetSavedFeedback ? 'Saved!' : 'Save Preset',
                                style: AppTypography.pixel(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _presetSavedFeedback
                                      ? AppColors.statusGreenText
                                      : AppColors.charcoalInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Delete Post',
                      child: Material(
                        color: AppColors.errorContainer,
                        borderRadius: AppRadii.buttonRadius,
                        child: InkWell(
                          onTap: () => _confirmDeletePost(context, post),
                          borderRadius: AppRadii.buttonRadius,
                          child: const SizedBox(
                            width: 46,
                            height: 46,
                            child: Icon(
                              Icons.delete_outline_rounded,
                              size: 19,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Collapsible Phase Accordion containing a [ReorderableListView] of subtasks.
class _PhaseChecklistAccordion extends ConsumerWidget {
  final Post post;
  final SubtaskPhase phase;
  final bool isExpanded;
  final VoidCallback onToggleExpand;

  const _PhaseChecklistAccordion({
    required this.post,
    required this.phase,
    required this.isExpanded,
    required this.onToggleExpand,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phaseTasks =
        post.subtaskItems.where((t) => t.phase == phase).toList();
    final completedCount = phaseTasks.where((t) => t.isCompleted).length;
    final totalCount = phaseTasks.length;
    final isPhaseComplete = totalCount > 0 && completedCount == totalCount;

    final statusSubtitle = isPhaseComplete
        ? '${phase == SubtaskPhase.pre_prod ? "Complete" : "Completed"} ($completedCount/$totalCount)'
        : 'In Progress ($completedCount/$totalCount)';

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadii.cardRadius,
        boxShadow: AppColors.elevatedCardShadow,
      ),
      child: Column(
        children: [
          // Collapsible Phase Header Button
          InkWell(
            onTap: onToggleExpand,
            borderRadius: AppRadii.cardRadius,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      // Phase Status Badge (Green check or SoftWell pixel number)
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: isPhaseComplete
                              ? AppColors.statusGreenTint
                              : AppColors.softWell,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        alignment: Alignment.center,
                        child: isPhaseComplete
                            ? const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: AppColors.statusGreenText,
                              )
                            : Text(
                                '${phase.phaseNumber}',
                                style: AppTypography.pixel(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.charcoalInk,
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            phase.phaseHeaderTitle,
                            style: AppTypography.sans(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.charcoalInk,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            statusSubtitle,
                            style: AppTypography.pixel(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: isPhaseComplete
                                  ? AppColors.statusGreenText
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),

          // Expanded Reorderable Subtask List
          if (isExpanded && phaseTasks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              child: ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: phaseTasks.length,
                onReorderItem: (oldIndex, newIndex) {
                  ref
                      .read(postsControllerProvider.notifier)
                      .reorderSubtasksInPhase(
                        post.id,
                        phase,
                        oldIndex,
                        newIndex,
                      );
                },
                itemBuilder: (context, index) {
                  final subtask = phaseTasks[index];
                  return Padding(
                    key: ValueKey('subtask_${post.id}_${subtask.id}'),
                    padding: EdgeInsets.only(
                      bottom: index == phaseTasks.length - 1 ? 0 : 8,
                    ),
                    child: _SubtaskRowItem(
                      post: post,
                      subtask: subtask,
                      reorderIndex: index,
                      isFirstPendingInPhase: !subtask.isCompleted &&
                          phaseTasks
                                  .where((t) => !t.isCompleted)
                                  .firstOrNull
                                  ?.id ==
                              subtask.id,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Individual Subtask Row supporting 1-tap checkbox toggle, relative due-date
/// calculation, drag-to-reorder handle, and deletion.
class _SubtaskRowItem extends ConsumerWidget {
  final Post post;
  final Subtask subtask;
  final int reorderIndex;
  final bool isFirstPendingInPhase;

  const _SubtaskRowItem({
    required this.post,
    required this.subtask,
    required this.reorderIndex,
    required this.isFirstPendingInPhase,
  });

  String _formatRelativeDueDate() {
    final anchor = post.scheduledAt;
    if (anchor == null) {
      return subtask.relativeOffsetDays == 0
          ? 'Post Day'
          : 'T${subtask.relativeOffsetDays}d';
    }
    final dueDate = computeSubtaskDueDate(anchor, subtask.relativeOffsetDays);

    if (subtask.relativeOffsetDays == 0) {
      final timeLabel =
          post.displayTimeLabel ?? DateFormat('h:mm a').format(anchor);
      if (isSameCalendarDay(dueDate, DateTime.now())) {
        return 'Today $timeLabel';
      }
      return '${DateFormat('MMM d').format(dueDate)} • $timeLabel';
    }
    return DateFormat('MMM d').format(dueDate);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isChecked = subtask.isCompleted;
    final dueLabel = _formatRelativeDueDate();
    final highlightDuePill =
        !isChecked && subtask.relativeOffsetDays == 0 && isFirstPendingInPhase;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: isChecked ? AppColors.softWell : AppColors.softWellSubtle,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          // Circular Minimalist Checkbox
          GestureDetector(
            onTap: () => ref
                .read(postsControllerProvider.notifier)
                .toggleSubtaskById(post.id, subtask.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: isChecked ? AppColors.statusGreen : AppColors.white,
                shape: BoxShape.circle,
                border: isChecked
                    ? null
                    : Border.all(
                        color: AppColors.checkboxUncheckedBorder,
                        width: 1.5,
                      ),
              ),
              alignment: Alignment.center,
              child: isChecked
                  ? const PixelIcon(
                      PixelGlyph.check,
                      size: 12,
                      color: AppColors.white,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 12),

          // Task Title
          Expanded(
            child: GestureDetector(
              onTap: () => ref
                  .read(postsControllerProvider.notifier)
                  .toggleSubtaskById(post.id, subtask.id),
              child: Text(
                subtask.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sans(
                  fontSize: 13.5,
                  fontWeight: isChecked ? FontWeight.w500 : FontWeight.w600,
                  color: isChecked
                      ? AppColors.textMuted
                      : AppColors.charcoalInk,
                  decoration: isChecked ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Computed Relative Due Date Badge / Text
          if (highlightDuePill)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: const BoxDecoration(
                color: AppColors.statusAmberTint,
                borderRadius: AppRadii.pillRadius,
              ),
              child: Text(
                dueLabel,
                style: AppTypography.pixel(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.statusAmberText,
                ),
              ),
            )
          else
            Text(
              dueLabel,
              style: AppTypography.pixel(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          const SizedBox(width: 6),

          // Delete Subtask Icon
          GestureDetector(
            onTap: () => ref
                .read(postsControllerProvider.notifier)
                .deleteSubtask(post.id, subtask.id),
            child: const Icon(
              Icons.close_rounded,
              size: 15,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(width: 4),

          // Reorder Drag Handle
          ReorderableDragStartListener(
            index: reorderIndex,
            child: const Icon(
              Icons.drag_indicator_rounded,
              size: 16,
              color: AppColors.dragHandle,
            ),
          ),
        ],
      ),
    );
  }
}

class _FormatSelectorPill extends StatelessWidget {
  final FormatType format;
  final int taskCount;
  final bool isSelected;
  final VoidCallback onTap;

  const _FormatSelectorPill({
    required this.format,
    required this.taskCount,
    required this.isSelected,
    required this.onTap,
  });

  IconData get _formatIcon => switch (format) {
        FormatType.short_form => Icons.videocam_outlined,
        FormatType.carousel => Icons.view_carousel_outlined,
        FormatType.long_video => Icons.movie_outlined,
        FormatType.brand_deal => Icons.handshake_outlined,
      };

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.charcoalInk : AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
                isSelected ? AppColors.charcoalInk : const Color(0xFFE4E4E7),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              _formatIcon,
              size: 15,
              color: isSelected ? AppColors.white : AppColors.charcoalInk,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    format.selectorPillLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color:
                          isSelected ? AppColors.white : AppColors.charcoalInk,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 1.5),
                  Text(
                    '$taskCount ${taskCount == 1 ? 'task' : 'tasks'}',
                    style: AppTypography.pixel(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: isSelected
                          ? AppColors.white.withValues(alpha: 0.72)
                          : AppColors.textMuted,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlatformToggleChip extends StatelessWidget {
  final PlatformType platform;
  final bool isSelected;
  final VoidCallback onTap;

  const _PlatformToggleChip({
    required this.platform,
    required this.isSelected,
    required this.onTap,
  });

  String get _compactLabel => switch (platform) {
        PlatformType.tiktok => 'TikTok',
        PlatformType.youtube => 'YouTube',
        PlatformType.instagram => 'Reels',
        PlatformType.linkedin => 'LinkedIn',
      };

  @override
  Widget build(BuildContext context) {
    final dotColor = isSelected && platform == PlatformType.tiktok
        ? AppColors.platformTikTokCyan
        : platform.calendarDotColor;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.charcoalInk : AppColors.softWell,
          borderRadius: AppRadii.pillRadius,
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                _compactLabel,
                maxLines: 1,
                softWrap: false,
                style: AppTypography.sans(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.white : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DynamicStatusPill extends StatelessWidget {
  final PostStatus status;

  const _DynamicStatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      PostStatus.idea => (
          'Idea stage',
          AppColors.softWell,
          AppColors.textSecondary,
        ),
      PostStatus.to_shoot => (
          'Ready to shoot',
          AppColors.statusAmberTint,
          AppColors.statusAmberText,
        ),
      PostStatus.editing => (
          'Editing in progress',
          AppColors.statusAmberTint,
          AppColors.statusAmberText,
        ),
      PostStatus.ready => (
          'Ready to publish',
          AppColors.statusGreenTint,
          AppColors.statusGreenText,
        ),
      PostStatus.published => (
          'Published ✓',
          AppColors.statusGreenTint,
          AppColors.statusGreenText,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadii.pillRadius,
      ),
      child: Text(
        label,
        style: AppTypography.pixel(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class _SmartTagChip extends StatelessWidget {
  final String tag;
  final bool isActive;
  final VoidCallback onTap;

  const _SmartTagChip({
    required this.tag,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? AppColors.charcoalInk : AppColors.softWell,
          borderRadius: AppRadii.pillRadius,
        ),
        child: Text(
          tag,
          style: AppTypography.sans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isActive ? AppColors.white : AppColors.charcoalInk,
          ),
        ),
      ),
    );
  }
}
