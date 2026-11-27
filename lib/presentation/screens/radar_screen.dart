import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/radar_event.dart';
import '../controllers/calendar_controller.dart';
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

/// Category filter metadata aligned with `RadarEvent.category`.
enum RadarCategoryFilter {
  all('all', 'All', 'All', Icons.auto_awesome_outlined),
  retail('retail', 'Retail & Shopping', 'Retail & Commerce',
      Icons.shopping_bag_outlined),
  tech('tech', 'Tech Launches', 'Tech Milestone', Icons.memory_rounded),
  popCulture(
      'pop_culture', 'Pop Culture', 'Pop Culture', Icons.celebration_outlined),
  gaming('gaming', 'Gaming', 'Gaming', Icons.sports_esports_outlined);

  final String key;
  final String chipLabel;
  final String cardBadgeLabel;
  final IconData icon;

  const RadarCategoryFilter(
    this.key,
    this.chipLabel,
    this.cardBadgeLabel,
    this.icon,
  );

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

  List<RadarEvent> _applyFilters(List<RadarEvent> events) {
    return events.where((event) {
      final matchesLead = _selectedLead.maxDays == null ||
          event.defaultLeadDays <= _selectedLead.maxDays!;
      final matchesCategory = _selectedCategory == RadarCategoryFilter.all ||
          event.category == _selectedCategory.key;
      return matchesLead && matchesCategory;
    }).toList();
  }

  void _handleConvertToDraft(BuildContext context, RadarEvent event) {
    ref.read(radarControllerProvider.notifier).convertToDraft(event.id);

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.charcoalInk,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.buttonRadius,
        ),
        content: Text(
          'Draft queued for ${DateFormat('MMM d').format(event.date)}',
          style: AppTypography.sans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.white,
          ),
        ),
        action: SnackBarAction(
          label: 'View on Calendar',
          textColor: AppColors.statusGreen,
          onPressed: () {
            ref.read(selectedDateProvider.notifier).selectDate(event.date);
            ref
                .read(focusedMonthProvider.notifier)
                .setFocusedMonth(event.date);
            ref.read(activeNavTabProvider.notifier).selectTab(0);
          },
        ),
      ),
    );
  }

  void _openAddCustomModal(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      builder: (_) => const _AddCustomRadarSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allEvents = ref.watch(radarControllerProvider);
    final filteredEvents = _applyFilters(allEvents);

    final topInset =
        MediaQuery.paddingOf(context).top + HeaderSection.contentHeight + 12;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20, topInset, 20, 120),
      children: [
        // ── 1. RADAR CONTROL CANVAS HEADER ──────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: AppRadii.cardRadius,
            boxShadow: AppColors.elevatedCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title & Bolt Icon
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppColors.charcoalInk,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: const PixelIcon(
                                PixelGlyph.radar,
                                size: 17,
                                color: AppColors.white,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                'Creative Radar',
                                style: AppTypography.sans(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.charcoalInk,
                                  letterSpacing: -0.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.only(left: 42),
                          child: Text(
                            'Curated trends & upcoming content milestones',
                            style: AppTypography.sans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: AppColors.softWell,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.bolt_rounded,
                      size: 18,
                      color: AppColors.charcoalInk,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Lead Window Segmented Control
              Container(
                padding: const EdgeInsets.only(top: 10),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: AppColors.softWell),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                            _selectedLead.badgeLabel,
                            style: AppTypography.pixel(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.charcoalInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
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
                                onTap: () =>
                                    setState(() => _selectedLead = window),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Category Filter Chips (Horizontal Scrollable Row)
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
                              ? allEvents.length
                              : allEvents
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
        const SizedBox(height: 14),

        // ── 2. SECTION STAGE CALLOUT ────────────────────────────────────────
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

        // ── 3. UPCOMING EVENT FEED ──────────────────────────────────────────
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
                  _handleConvertToDraft(context, filteredEvents[i]),
            ),
          ],
        const SizedBox(height: 16),

        // ── 4. ADD CUSTOM TREND OPPORTUNITY BAR ─────────────────────────────
        Material(
          color: AppColors.softWell,
          borderRadius: AppRadii.cardRadius,
          child: InkWell(
            onTap: () => _openAddCustomModal(context),
            borderRadius: AppRadii.cardRadius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.white : category.accentDot,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              category.chipLabel,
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

  const _RadarEventCard({
    required this.event,
    required this.onConvertTap,
  });

  @override
  Widget build(BuildContext context) {
    final categoryMeta = RadarCategoryFilter.fromKey(event.category);
    final isUrgent = event.defaultLeadDays <= 14;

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
          // Top Row: SoftChip Category Pill + Lead Countdown Pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: const BoxDecoration(
                  color: AppColors.softWell,
                  borderRadius: AppRadii.pillRadius,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      categoryMeta.icon,
                      size: 13.5,
                      color: categoryMeta.accentDot,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      categoryMeta.cardBadgeLabel,
                      style: AppTypography.sans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.charcoalInk,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isUrgent
                            ? AppColors.statusAmber
                            : AppColors.textMuted,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${event.defaultLeadDays}D LEAD • ${event.countdownLabel}',
                      style: AppTypography.pixel(
                        fontSize: 11,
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

/// Minimalist bottom sheet modal for adding a custom trend signal (`Task 2.2`).
class _AddCustomRadarSheet extends ConsumerStatefulWidget {
  const _AddCustomRadarSheet();

  @override
  ConsumerState<_AddCustomRadarSheet> createState() =>
      _AddCustomRadarSheetState();
}

class _AddCustomRadarSheetState extends ConsumerState<_AddCustomRadarSheet> {
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();

  RadarCategoryFilter _category = RadarCategoryFilter.tech;
  DateTime _targetDate = DateTime.now().add(const Duration(days: 14));
  int _leadDays = 14;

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

    ref.read(radarControllerProvider.notifier).addCustomEvent(
          title: title,
          targetDate: _targetDate,
          leadDays: _leadDays,
          notes: _notesController.text,
          category: _category.key,
        );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.charcoalInk,
        behavior: SnackBarBehavior.floating,
        shape:
            const RoundedRectangleBorder(borderRadius: AppRadii.buttonRadius),
        content: Text(
          'Pinned "$title" to Creative Radar',
          style: AppTypography.sans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.white,
          ),
        ),
      ),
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
                      'New Radar Signal',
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
              label: const Text('Pin to Radar Engine'),
            ),
          ],
        ),
      ),
    );
  }
}
