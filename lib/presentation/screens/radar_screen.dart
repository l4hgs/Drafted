import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/radar_event.dart';
import '../../domain/enums/content_enums.dart';
import '../controllers/calendar_controller.dart';
import '../widgets/drafted_toast.dart';
import '../widgets/header_section.dart';
import '../widgets/pixel_icons.dart';

/// Lead-time filter options for the Creative Radar segmented bar.
enum RadarLeadWindow {
  all(null, 'All', 'All Windows'),
  days14(14, '14D', '14 Days'),
  days7(7, '7D', '7 Days'),
  days3(3, '3D', '3 Days');

  final int? maxDays;
  final String shortLabel;
  final String badgeLabel;

  const RadarLeadWindow(this.maxDays, this.shortLabel, this.badgeLabel);
}

/// Category filter metadata aligned with `RadarEvent.category` (single source
/// of truth shared by both filter chips and opportunity card badges).
enum RadarCategoryFilter {
  all('all', 'All', Icons.radar_rounded),
  retail('retail', 'Retail & Shopping', Icons.shopping_bag_outlined),
  tech('tech', 'Tech Launches', Icons.memory_rounded),
  popCulture('pop_culture', 'Pop Culture', Icons.auto_awesome_outlined),
  gaming('gaming', 'Gaming', Icons.sports_esports_outlined);

  final String key;
  final String label;
  final IconData icon;

  const RadarCategoryFilter(
    this.key,
    this.label,
    this.icon,
  );

  String get chipLabel => label;
  String get cardBadgeLabel => label;

  static RadarCategoryFilter fromKey(String key) {
    return RadarCategoryFilter.values.firstWhere(
      (c) => c.key == key,
      orElse: () => RadarCategoryFilter.tech,
    );
  }

  Color get accentDot => switch (this) {
        RadarCategoryFilter.all => AppColors.charcoalInk,
        RadarCategoryFilter.retail => AppColors.platformInstagram,
        RadarCategoryFilter.tech => AppColors.platformLinkedIn,
        RadarCategoryFilter.popCulture => AppColors.statusGreen,
        RadarCategoryFilter.gaming => AppColors.statusAmber,
      };
}

/// Screen 3: **Creative Trend & Holiday Radar**.
///
/// Built on borderless crisp white elevated cards with soft diffuse drop
/// shadows, a `#F5F5F7` `SoftWell` lead-window segmented control, `SoftChip`
/// category pills, and `#111111` pixel-styled `Convert to Draft` CTAs.
class RadarScreen extends ConsumerStatefulWidget {
  const RadarScreen({super.key});

  @override
  ConsumerState<RadarScreen> createState() => _RadarScreenState();
}

class _RadarScreenState extends ConsumerState<RadarScreen> {
  RadarLeadWindow _selectedLead = RadarLeadWindow.all;
  RadarCategoryFilter _selectedCategory = RadarCategoryFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(radarControllerProvider.notifier).markAllRead();
    });
  }

  /// Filters out expired past events (`daysRemaining < 0`) and applies the
  /// active Lead Window filter (`3D`, `7D`, `14D`, `All`) using real calendar
  /// days remaining, sorted chronologically ascending.
  List<RadarEvent> _applyLeadWindow(List<RadarEvent> events) {
    final filtered = events.where((event) {
      final days = event.daysRemaining();
      if (days < 0) return false;
      return _selectedLead.maxDays == null || days <= _selectedLead.maxDays!;
    }).toList();
    filtered.sort((a, b) => a.date.compareTo(b.date));
    return filtered;
  }

  List<RadarEvent> _applyCategory(List<RadarEvent> leadFiltered) {
    if (_selectedCategory == RadarCategoryFilter.all) return leadFiltered;
    return leadFiltered
        .where((event) => event.category == _selectedCategory.key)
        .toList();
  }

  void _openConvertToDraftModal(BuildContext context, RadarEvent event) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      builder: (_) => _ConvertToDraftSheet(
        event: event,
        onConfirm: (platform, format, time) {
          ref.read(radarControllerProvider.notifier).convertToDraft(
                event.id,
                platform: platform,
                formatType: format,
                targetTime: time,
              );

          if (!context.mounted) return;
          DraftedToast.show(
            context,
            message: 'Draft queued for ${DateFormat('MMM d').format(event.date)}',
            isSuccess: true,
            actionLabel: 'View on Calendar',
            onAction: () {
              ref.read(selectedDateProvider.notifier).selectDate(event.date);
              ref
                  .read(focusedMonthProvider.notifier)
                  .setFocusedMonth(event.date);
              ref.read(activeNavTabProvider.notifier).selectTab(0);
            },
          );
        },
      ),
    );
  }

  void _handleDismissEvent(BuildContext context, RadarEvent event) {
    ref.read(radarControllerProvider.notifier).deleteEvent(event.id);
    DraftedToast.show(
      context,
      message: 'Dismissed "${event.title}"',
      actionLabel: 'Undo',
      onAction: () =>
          ref.read(radarControllerProvider.notifier).restoreEvent(event),
    );
  }

  void _openAddOrEditModal(BuildContext context, {RadarEvent? initialEvent}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      builder: (_) => _AddCustomRadarSheet(initialEvent: initialEvent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allEvents = ref.watch(radarControllerProvider);
    final leadFilteredEvents = _applyLeadWindow(allEvents);
    final filteredEvents = _applyCategory(leadFilteredEvents);

    final headerBottom =
        MediaQuery.paddingOf(context).top + HeaderSection.contentHeight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── 1. ANCHORED FILTER BAR (PINNED BENEATH "TREND RADAR" HEADER) ────
        Container(
          padding: EdgeInsets.fromLTRB(20, headerBottom + 8, 20, 12),
          decoration: const BoxDecoration(
            color: AppColors.white,
            border: Border(
              bottom: BorderSide(color: Color(0xFFE4E4E7), width: 1),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Row 1: LEAD WINDOW + Active Window Pill + Compact "+ Custom" CTA
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'LEAD WINDOW',
                        style: AppTypography.pixel(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                          letterSpacing: 0.9,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.softWell,
                          borderRadius: AppRadii.pillRadius,
                        ),
                        child: Text(
                          _selectedLead.badgeLabel,
                          style: AppTypography.pixel(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.charcoalInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Material(
                    color: AppColors.charcoalInk,
                    borderRadius: AppRadii.pillRadius,
                    child: InkWell(
                      onTap: () => _openAddOrEditModal(context),
                      borderRadius: AppRadii.pillRadius,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const PixelIcon(
                              PixelGlyph.plus,
                              size: 11,
                              color: AppColors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Custom',
                              style: AppTypography.pixel(
                                fontSize: 11,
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
              const SizedBox(height: 8),

              // Row 2: Lead Window Segmented Pill Bar
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppColors.softWell,
                  borderRadius: AppRadii.pillRadius,
                ),
                child: Row(
                  children: [
                    for (final window in const [
                      RadarLeadWindow.days14,
                      RadarLeadWindow.days7,
                      RadarLeadWindow.days3,
                      RadarLeadWindow.all,
                    ])
                      Expanded(
                        child: _LeadWindowPill(
                          label: window.shortLabel,
                          isSelected: _selectedLead == window,
                          onTap: () => setState(() => _selectedLead = window),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Row 3: Category Filter Chips (Horizontal Scrollable Row)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final category in RadarCategoryFilter.values) ...[
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _CategoryFilterPill(
                          category: category,
                          count: category == RadarCategoryFilter.all
                              ? leadFilteredEvents.length
                              : leadFilteredEvents
                                  .where((e) => e.category == category.key)
                                  .length,
                          isSelected: _selectedCategory == category,
                          onTap: () =>
                              setState(() => _selectedCategory = category),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── 2. SCROLLABLE OPPORTUNITY FEED (SLIDES UNDER ANCHORED BAR) ──────
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
            children: [
              // Section Stage Callout
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.statusGreen,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'UPCOMING OPPORTUNITIES',
                          style: AppTypography.pixel(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${filteredEvents.length} ${filteredEvents.length == 1 ? 'signal' : 'signals'}',
                      style: AppTypography.pixel(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Upcoming Event Feed
              if (filteredEvents.isEmpty)
                _EmptyRadarState(
                  onResetFilters: () => setState(() {
                    _selectedLead = RadarLeadWindow.all;
                    _selectedCategory = RadarCategoryFilter.all;
                  }),
                )
              else
                for (var i = 0; i < filteredEvents.length; i++) ...[
                  if (i > 0) const SizedBox(height: 14),
                  _RadarEventCard(
                    event: filteredEvents[i],
                    onConvertTap: () =>
                        _openConvertToDraftModal(context, filteredEvents[i]),
                    onEditTap: () => _openAddOrEditModal(
                      context,
                      initialEvent: filteredEvents[i],
                    ),
                    onDismissTap: () =>
                        _handleDismissEvent(context, filteredEvents[i]),
                  ),
                ],
              const SizedBox(height: 16),

              // Add Custom Trend Opportunity Bar
              Material(
                color: AppColors.softWell,
                borderRadius: AppRadii.cardRadius,
                child: InkWell(
                  onTap: () => _openAddOrEditModal(context),
                  borderRadius: AppRadii.cardRadius,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: AppColors.charcoalInk,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: const PixelIcon(
                            PixelGlyph.plus,
                            size: 14,
                            color: AppColors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '+ Add Custom Trend Opportunity',
                          style: AppTypography.pixel(
                            fontSize: 14,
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
    );
  }
}

class _LeadWindowPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _LeadWindowPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.charcoalInk : Colors.transparent,
          borderRadius: AppRadii.pillRadius,
          boxShadow: isSelected ? AppColors.selectedDayShadow : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTypography.pixel(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color:
                    isSelected ? AppColors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryFilterPill extends StatelessWidget {
  final RadarCategoryFilter category;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryFilterPill({
    required this.category,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isSelected ? AppColors.charcoalInk : AppColors.softWell;
    final fgColor = isSelected ? AppColors.white : AppColors.textSecondary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: AppRadii.pillRadius,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              category.icon,
              size: 14,
              color: isSelected ? AppColors.white : category.accentDot,
            ),
            const SizedBox(width: 6),
            Text(
              category.label,
              style: AppTypography.sans(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: fgColor,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.white.withValues(alpha: 0.18)
                    : AppColors.white,
                borderRadius: AppRadii.pillRadius,
              ),
              child: Text(
                '$count',
                style: AppTypography.pixel(
                  fontSize: 10.5,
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

class _RadarEventCard extends StatelessWidget {
  final RadarEvent event;
  final VoidCallback onConvertTap;
  final VoidCallback onEditTap;
  final VoidCallback onDismissTap;

  const _RadarEventCard({
    required this.event,
    required this.onConvertTap,
    required this.onEditTap,
    required this.onDismissTap,
  });

  @override
  Widget build(BuildContext context) {
    final categoryMeta = RadarCategoryFilter.fromKey(event.category);
    final daysLeft = event.daysRemaining();
    final isUrgent = daysLeft <= 7;
    final countdownText = event.dynamicCountdownLabel();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadii.cardRadius,
        boxShadow: AppColors.elevatedCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Row: Single-line Category Pill + Lead Countdown Pill + Edit/Dismiss
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4.5,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.softWell,
                          borderRadius: AppRadii.pillRadius,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              categoryMeta.icon,
                              size: 13,
                              color: categoryMeta.accentDot,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                categoryMeta.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.sans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.charcoalInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4.5,
                      ),
                      decoration: BoxDecoration(
                        color: isUrgent
                            ? AppColors.statusAmberTint
                            : AppColors.softWell,
                        borderRadius: AppRadii.pillRadius,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5.5,
                            height: 5.5,
                            decoration: BoxDecoration(
                              color: isUrgent
                                  ? AppColors.statusAmber
                                  : AppColors.textMuted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${event.defaultLeadDays}D LEAD • $countdownText',
                            maxLines: 1,
                            style: AppTypography.pixel(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: isUrgent
                                  ? AppColors.statusAmberText
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Tooltip(
                    message: 'Edit signal',
                    child: InkWell(
                      onTap: onEditTap,
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.edit_outlined,
                          size: 15.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  Tooltip(
                    message: 'Dismiss signal',
                    child: InkWell(
                      onTap: onDismissTap,
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_rounded,
                          size: 15.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Title, Target Date & Description
          Text(
            event.title,
            style: AppTypography.sans(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoalInk,
              height: 1.25,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Target Date: ${DateFormat('MMM d, yyyy').format(event.date)}',
            style: AppTypography.pixel(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          if (event.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.softWell,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                event.description,
                style: AppTypography.sans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Primary Pixel CTA: "Convert to Draft" or "Drafted ✓"
          Material(
            color: event.isConvertedToDraft
                ? AppColors.statusGreenTint
                : AppColors.charcoalInk,
            borderRadius: AppRadii.buttonRadius,
            child: InkWell(
              onTap: event.isConvertedToDraft ? null : onConvertTap,
              borderRadius: AppRadii.buttonRadius,
              child: Container(
                height: 46,
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PixelIcon(
                      event.isConvertedToDraft
                          ? PixelGlyph.check
                          : PixelGlyph.bolt,
                      size: 15,
                      color: event.isConvertedToDraft
                          ? AppColors.statusGreenText
                          : AppColors.white,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      event.isConvertedToDraft
                          ? 'Drafted ✓'
                          : 'Convert to Draft',
                      style: AppTypography.pixel(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: event.isConvertedToDraft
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
    );
  }
}

class _EmptyRadarState extends StatelessWidget {
  final VoidCallback onResetFilters;

  const _EmptyRadarState({required this.onResetFilters});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: const BoxDecoration(
        color: AppColors.softWell,
        borderRadius: AppRadii.cardRadius,
      ),
      child: Column(
        children: [
          Text(
            'No radar signals match this filter',
            style: AppTypography.sans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoalInk,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Try widening the lead window or add a custom trend opportunity below.',
            textAlign: TextAlign.center,
            style: AppTypography.sans(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: onResetFilters,
            child: const Text('Reset Filters'),
          ),
        ],
      ),
    );
  }
}

/// Minimalist bottom sheet modal for adding or editing a Radar signal.
class _AddCustomRadarSheet extends ConsumerStatefulWidget {
  final RadarEvent? initialEvent;

  const _AddCustomRadarSheet({this.initialEvent});

  @override
  ConsumerState<_AddCustomRadarSheet> createState() =>
      _AddCustomRadarSheetState();
}

class _AddCustomRadarSheetState extends ConsumerState<_AddCustomRadarSheet> {
  late final TextEditingController _titleController =
      TextEditingController(text: widget.initialEvent?.title ?? '');
  late final TextEditingController _notesController =
      TextEditingController(text: widget.initialEvent?.description ?? '');

  late RadarCategoryFilter _category = widget.initialEvent != null
      ? RadarCategoryFilter.fromKey(widget.initialEvent!.category)
      : RadarCategoryFilter.tech;
  late DateTime _targetDate = widget.initialEvent?.date ??
      DateTime.now().add(const Duration(days: 14));
  late int _leadDays = widget.initialEvent?.defaultLeadDays ?? 14;

  bool get _isEditing => widget.initialEvent != null;

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime(2030, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() => _targetDate = picked);
    }
  }

  void _saveSignal() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    final notifier = ref.read(radarControllerProvider.notifier);
    if (_isEditing) {
      notifier.updateEvent(
        id: widget.initialEvent!.id,
        title: title,
        targetDate: _targetDate,
        leadDays: _leadDays,
        notes: _notesController.text,
        category: _category.key,
      );
    } else {
      notifier.addCustomEvent(
        title: title,
        targetDate: _targetDate,
        leadDays: _leadDays,
        notes: _notesController.text,
        category: _category.key,
      );
    }

    Navigator.of(context).pop();
    DraftedToast.show(
      context,
      message: _isEditing
          ? 'Updated "$title"'
          : 'Pinned "$title" to Creative Radar',
      isSuccess: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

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
                Row(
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
                        Icons.event_available_rounded,
                        size: 18,
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _isEditing ? 'Edit Radar Signal' : 'New Radar Signal',
                      style: AppTypography.sans(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.charcoalInk,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.softWell,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Event Title
            Text(
              'EVENT TITLE',
              style: AppTypography.pixel(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              autofocus: true,
              style: AppTypography.sans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.charcoalInk,
              ),
              decoration: InputDecoration(
                hintText: 'e.g. Midjourney v8 Architecture Drop',
                hintStyle: AppTypography.sans(
                  fontSize: 13.5,
                  color: AppColors.textMuted,
                ),
                filled: true,
                fillColor: AppColors.softWell,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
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

            // Category Pills
            Text(
              'CATEGORY',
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
                for (final cat in const [
                  RadarCategoryFilter.retail,
                  RadarCategoryFilter.tech,
                  RadarCategoryFilter.popCulture,
                  RadarCategoryFilter.gaming,
                ])
                  ChoiceChip(
                    label: Text(cat.chipLabel),
                    selected: _category == cat,
                    showCheckmark: false,
                    backgroundColor: AppColors.softWell,
                    selectedColor: AppColors.charcoalInk,
                    side: BorderSide.none,
                    labelStyle: AppTypography.sans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _category == cat
                          ? AppColors.white
                          : AppColors.charcoalInk,
                    ),
                    onSelected: (_) => setState(() => _category = cat),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Target Date & Lead-Time Offset
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TARGET DATE',
                        style: AppTypography.pixel(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: AppRadii.buttonRadius,
                        child: Container(
                          height: 46,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: const BoxDecoration(
                            color: AppColors.softWell,
                            borderRadius: AppRadii.buttonRadius,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                DateFormat('MMM d, yyyy').format(_targetDate),
                                style: AppTypography.sans(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.charcoalInk,
                                ),
                              ),
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 15,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LEAD ALERT',
                        style: AppTypography.pixel(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final days in const [3, 7, 14])
                            ChoiceChip(
                              label: Text('${days}d'),
                              selected: _leadDays == days,
                              showCheckmark: false,
                              backgroundColor: AppColors.softWell,
                              selectedColor: AppColors.charcoalInk,
                              side: BorderSide.none,
                              labelStyle: AppTypography.pixel(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _leadDays == days
                                    ? AppColors.white
                                    : AppColors.charcoalInk,
                              ),
                              onSelected: (_) =>
                                  setState(() => _leadDays = days),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Strategic Hook / Notes
            Text(
              'STRATEGIC HOOK / NOTES',
              style: AppTypography.pixel(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _notesController,
              maxLines: 2,
              style: AppTypography.sans(
                fontSize: 13,
                color: AppColors.charcoalInk,
              ),
              decoration: InputDecoration(
                hintText: 'Angle idea, B-roll prep needs, product embargo...',
                hintStyle: AppTypography.sans(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
                filled: true,
                fillColor: AppColors.softWell,
                contentPadding: const EdgeInsets.all(14),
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
            const SizedBox(height: 18),

            // Save Button
            FilledButton.icon(
              onPressed: _saveSignal,
              icon: const Icon(
                Icons.bookmark_add_outlined,
                size: 17,
                color: AppColors.white,
              ),
              label: Text(
                _isEditing ? 'Save Signal Changes' : 'Pin to Radar Engine',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lightweight 1-tap Platform, Format & Time confirmation sheet shown before
/// converting a [RadarEvent] into a scheduled calendar draft.
class _ConvertToDraftSheet extends StatefulWidget {
  final RadarEvent event;
  final void Function(
    PlatformType platform,
    FormatType format,
    TimeOfDay targetTime,
  ) onConfirm;

  const _ConvertToDraftSheet({
    required this.event,
    required this.onConfirm,
  });

  @override
  State<_ConvertToDraftSheet> createState() => _ConvertToDraftSheetState();
}

class _ConvertToDraftSheetState extends State<_ConvertToDraftSheet> {
  late PlatformType _platform =
      RadarController.suggestedPlatformForCategory(widget.event.category);
  late FormatType _format =
      RadarController.suggestedFormatForCategory(widget.event.category);
  TimeOfDay _targetTime = const TimeOfDay(hour: 15, minute: 0);

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _targetTime,
    );
    if (picked != null && mounted) {
      setState(() => _targetTime = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('EEE, MMM d').format(widget.event.date);
    final timeLabel = DateFormat('h:mm a').format(
      DateTime(
        widget.event.date.year,
        widget.event.date.month,
        widget.event.date.day,
        _targetTime.hour,
        _targetTime.minute,
      ),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Queue to Calendar',
                        style: AppTypography.sans(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.charcoalInk,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.event.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.sans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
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
                        '$dateLabel • $timeLabel',
                        style: AppTypography.pixel(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.charcoalInk,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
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
              runSpacing: 8,
              children: [
                for (final p in PlatformType.values)
                  ChoiceChip(
                    label: Text(p.badgeLabel),
                    selected: _platform == p,
                    showCheckmark: false,
                    backgroundColor: AppColors.softWell,
                    selectedColor: AppColors.charcoalInk,
                    side: BorderSide.none,
                    labelStyle: AppTypography.sans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color:
                          _platform == p ? AppColors.white : AppColors.charcoalInk,
                    ),
                    onSelected: (_) => setState(() => _platform = p),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'FORMAT TEMPLATE',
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
                for (final f in FormatType.values)
                  ChoiceChip(
                    label: Text(f.displayLabel),
                    selected: _format == f,
                    showCheckmark: false,
                    backgroundColor: AppColors.softWell,
                    selectedColor: AppColors.charcoalInk,
                    side: BorderSide.none,
                    labelStyle: AppTypography.sans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color:
                          _format == f ? AppColors.white : AppColors.charcoalInk,
                    ),
                    onSelected: (_) => setState(() => _format = f),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                widget.onConfirm(_platform, _format, _targetTime);
              },
              icon: const Icon(Icons.add_task_rounded, size: 17),
              label: Text('Add Draft to $dateLabel'),
            ),
          ],
        ),
      ),
    );
  }
}
