import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../data/local/local_database.dart';
import '../../domain/enums/content_enums.dart';
import '../../features/auth/account_sheet.dart';
import '../controllers/calendar_controller.dart';
import '../widgets/backlog_section.dart';
import '../widgets/calendar_grid.dart';
import '../widgets/day_agenda_section.dart';
import '../widgets/floating_bottom_dock.dart';
import '../widgets/header_section.dart';
import '../widgets/pipeline_summary_card.dart';
import '../widgets/view_switcher_bar.dart';
import 'post_detail_drawer.dart';
import 'publish_bridge_screen.dart';
import 'radar_screen.dart';

/// Screen 1: **Calendar Dashboard ("Editorial Desk")**.
///
/// Built on the **Drafty-Inspired Clean White Minimalist** canvas (`#FFFFFF`):
/// 1. [HeaderSection] — Pixel brand mark, subtitle, monochrome avatar
/// 2. [ViewSwitcherBar] — Recessed `SoftWell` segmented pill + Month Stepper
/// 3. [PipelineSummaryCard] — Recessed `SoftWell` pipeline metrics strip
/// 4. [CalendarGrid] — Borderless white soft-shadow matrix with brand dots
/// 5. [DayAgendaSection] — Borderless white focus-day cards & Publish Bridge CTA
/// 6. [BacklogSection] — Unscheduled idea staging tray with 1-tap scheduling
/// 7. [FloatingBottomDock] — Crisp white floating pill navbar + central `#111111` `+`
class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewMode = ref.watch(calendarViewModeNotifierProvider);
    final selectedDate = ref.watch(selectedDateProvider);
    final activeTab = ref.watch(activeNavTabProvider);
    final activePostId = ref.watch(activeChecklistPostIdProvider);

    final headerTitle = switch (activeTab) {
      1 => 'Production Tasks',
      2 => 'Trend Radar',
      3 => 'Publish Bridge',
      _ => 'Calendar',
    };
    final topInset =
        MediaQuery.paddingOf(context).top + HeaderSection.contentHeight + 12;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Main Scrollable Crisp White Canvas with smooth fade+slide tab transition
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.02),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey<int>(activeTab),
                child: switch (activeTab) {
                  1 => PostDetailDrawer(
                      postId: activePostId,
                      isModalSheet: false,
                    ),
                  2 => const RadarScreen(),
                  3 => const PublishBridgeScreen(),
                  _ => RefreshIndicator(
                      edgeOffset: topInset,
                      color: AppColors.charcoalInk,
                      backgroundColor: AppColors.white,
                      onRefresh: () =>
                          DraftedRepository.instance.syncWithSupabase(),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: EdgeInsets.fromLTRB(20, topInset, 20, 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. View Switcher & Month Stepper
                          const ViewSwitcherBar(),
                          const SizedBox(height: 14),

                          // 2. SoftWell Pipeline Summary Strip
                          const PipelineSummaryCard(),
                          const SizedBox(height: 18),

                          // 3. Interactive Monthly Matrix Sheet (shown in Month mode)
                          AnimatedCrossFade(
                            duration: const Duration(milliseconds: 220),
                            crossFadeState: viewMode == CalendarViewMode.month
                                ? CrossFadeState.showFirst
                                : CrossFadeState.showSecond,
                            firstChild: const Padding(
                              padding: EdgeInsets.only(bottom: 20),
                              child: CalendarGrid(),
                            ),
                            secondChild: const SizedBox.shrink(),
                          ),

                          // 4. Focus Day Agenda & Slotted Content Timeline
                          DayAgendaSection(
                            onAddSlotTap: () => _openCreationModal(
                              context,
                              isBacklog: false,
                              targetDate: selectedDate,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // 5. Unscheduled Idea Backlog Staging Tray
                          BacklogSection(
                            onQuickCaptureTap: () => _openCreationModal(
                              context,
                              isBacklog: true,
                              targetDate: selectedDate,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                },
              ),
            ),
          ),

          // Pinned Frosted Opaque White Glass Header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: HeaderSection(
              title: headerTitle,
              onAvatarTap: () => showAccountSheet(context, ref),
            ),
          ),

          // Floating Frosted Opaque White Glass Bottom Pill Navigation Dock
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FloatingBottomDock(
              onCenterAddTap: () => _openCreationModal(
                context,
                isBacklog: false,
                targetDate: selectedDate,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openCreationModal(
    BuildContext context, {
    required bool isBacklog,
    required DateTime targetDate,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      builder: (_) => _QuickCreateSheet(
        initialIsBacklog: isBacklog,
        targetDate: targetDate,
      ),
    );
  }
}

/// Minimalist modal sheet for "+ Add Slot", "+ Quick Capture", and Center FAB `+`.
class _QuickCreateSheet extends ConsumerStatefulWidget {
  final bool initialIsBacklog;
  final DateTime targetDate;

  const _QuickCreateSheet({
    required this.initialIsBacklog,
    required this.targetDate,
  });

  @override
  ConsumerState<_QuickCreateSheet> createState() => _QuickCreateSheetState();
}

class _QuickCreateSheetState extends ConsumerState<_QuickCreateSheet> {
  final _titleController = TextEditingController();
  final _hookController = TextEditingController();

  late bool _isBacklog = widget.initialIsBacklog;
  TimeOfDay _selectedTime = const TimeOfDay(hour: 19, minute: 30);
  PlatformType _selectedPlatform = PlatformType.tiktok;
  FormatType _selectedFormat = FormatType.short_form;
  MilestoneStickerType? _initialSticker;
  MilestoneStickerType? _selectedSticker;

  @override
  void initState() {
    super.initState();
    final stickers = ref.read(milestoneStickersControllerProvider);
    _initialSticker = stickers[formatCalendarDateKey(widget.targetDate)];
    _selectedSticker = _initialSticker;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _hookController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
    }
  }

  bool get _stickerChanged => _selectedSticker != _initialSticker;

  void _handleSave() {
    final title = _titleController.text.trim();
    if (title.isEmpty && !_stickerChanged) return;

    if (_stickerChanged) {
      ref
          .read(milestoneStickersControllerProvider.notifier)
          .setSticker(widget.targetDate, _selectedSticker);
    }

    if (title.isNotEmpty) {
      final scheduledDateTime = DateTime(
        widget.targetDate.year,
        widget.targetDate.month,
        widget.targetDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );
      final timeLabel = DateFormat('h:mm a').format(scheduledDateTime);

      ref.read(postsControllerProvider.notifier).createPost(
            title: title,
            platform: _selectedPlatform,
            formatType: _selectedFormat,
            hookPreview: _hookController.text,
            isBacklog: _isBacklog,
            scheduledAt: _isBacklog ? null : scheduledDateTime,
            displayTimeLabel: _isBacklog ? null : timeLabel,
          );
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final dateLabel = DateFormat('EEE, MMM d').format(widget.targetDate);

    final hasTitle = _titleController.text.trim().isNotEmpty;
    final ctaLabel = !hasTitle && _stickerChanged
        ? (_selectedSticker != null
            ? 'Save ${_selectedSticker!.label} Sticker'
            : 'Clear Sticker')
        : (_isBacklog ? 'Stage in Backlog' : 'Add to $dateLabel');

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
      child: SingleChildScrollView(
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
              Expanded(
                child: Text(
                  _isBacklog ? 'Quick Capture Idea' : 'New Slot • $dateLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sans(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoalInk,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              if (!_isBacklog) ...[
                Material(
                  color: AppColors.softWell,
                  borderRadius: AppRadii.pillRadius,
                  child: InkWell(
                    onTap: _pickTime,
                    borderRadius: AppRadii.pillRadius,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Text(
                        DateFormat('h:mm a').format(
                          DateTime(
                            widget.targetDate.year,
                            widget.targetDate.month,
                            widget.targetDate.day,
                            _selectedTime.hour,
                            _selectedTime.minute,
                          ),
                        ),
                        style: AppTypography.pixel(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.charcoalInk,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Switch.adaptive(
                value: !_isBacklog,
                activeTrackColor: AppColors.charcoalInk,
                onChanged: (scheduleNow) =>
                    setState(() => _isBacklog = !scheduleNow),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _titleController,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            style: AppTypography.sans(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.charcoalInk,
            ),
            decoration: InputDecoration(
              hintText: 'Post concept or working title...',
              hintStyle: AppTypography.sans(
                fontSize: 14,
                color: AppColors.textMuted,
              ),
              filled: true,
              fillColor: AppColors.softWell,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.charcoalInk,
                  width: 1.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _hookController,
            style: AppTypography.sans(
              fontSize: 13.5,
              color: AppColors.charcoalInk,
            ),
            decoration: InputDecoration(
              hintText: 'Opening 3-second hook preview (optional)...',
              hintStyle: AppTypography.sans(
                fontSize: 13.5,
                color: AppColors.textMuted,
              ),
              filled: true,
              fillColor: AppColors.softWell,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.charcoalInk,
                  width: 1.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'PLATFORM',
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
              for (final p in PlatformType.values)
                ChoiceChip(
                  label: Text(p.badgeLabel),
                  selected: _selectedPlatform == p,
                  showCheckmark: false,
                  backgroundColor: AppColors.softWell,
                  selectedColor: AppColors.charcoalInk,
                  side: BorderSide.none,
                  labelStyle: AppTypography.sans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _selectedPlatform == p
                        ? AppColors.white
                        : AppColors.charcoalInk,
                  ),
                  onSelected: (_) => setState(() => _selectedPlatform = p),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'FORMAT TEMPLATE (AUTO-INJECTS CHECKLIST)',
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
              for (final f in FormatType.values)
                ChoiceChip(
                  label: Text(f.displayLabel),
                  selected: _selectedFormat == f,
                  showCheckmark: false,
                  backgroundColor: AppColors.softWell,
                  selectedColor: AppColors.charcoalInk,
                  side: BorderSide.none,
                  labelStyle: AppTypography.sans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _selectedFormat == f
                        ? AppColors.white
                        : AppColors.charcoalInk,
                  ),
                  onSelected: (_) => setState(() => _selectedFormat = f),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'MILESTONE STICKER (OPTIONAL)',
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
            runSpacing: 8,
            children: [
              for (final sticker in MilestoneStickerType.values)
                ChoiceChip(
                  showCheckmark: false,
                  selected: _selectedSticker == sticker,
                  backgroundColor: AppColors.softWell,
                  selectedColor: AppColors.charcoalInk,
                  side: BorderSide.none,
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        sticker.icon,
                        size: 14,
                        color: _selectedSticker == sticker
                            ? AppColors.white
                            : AppColors.charcoalInk,
                      ),
                      const SizedBox(width: 5),
                      Text(sticker.label),
                    ],
                  ),
                  labelStyle: AppTypography.sans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _selectedSticker == sticker
                        ? AppColors.white
                        : AppColors.charcoalInk,
                  ),
                  onSelected: (_) => setState(() {
                    _selectedSticker =
                        _selectedSticker == sticker ? null : sticker;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _handleSave,
            icon: const Icon(Icons.add_task_rounded, size: 17),
            label: Text(ctaLabel),
          ),
        ],
      ),
      ),
    );
  }
}
