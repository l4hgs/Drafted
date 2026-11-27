import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/enums/content_enums.dart';
import '../controllers/calendar_controller.dart';

/// Borderless Crisp White Monthly Matrix Sheet with diffuse soft-shadow
/// elevation, brand-accent platform dots, and Milestone Sticker badges.
class CalendarGrid extends ConsumerWidget {
  const CalendarGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final focusedMonth = ref.watch(focusedMonthProvider);
    final selectedDate = ref.watch(selectedDateProvider);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadii.cardRadius,
        boxShadow: AppColors.elevatedCardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Weekday Header Row (M T W T F S S)
          Container(
            padding: const EdgeInsets.only(bottom: 10),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.softWell, width: 1),
              ),
            ),
            child: const Row(
              children: [
                _WeekdayCell('M', isWeekend: false),
                _WeekdayCell('T', isWeekend: false),
                _WeekdayCell('W', isWeekend: false),
                _WeekdayCell('T', isWeekend: false),
                _WeekdayCell('F', isWeekend: false),
                _WeekdayCell('S', isWeekend: true),
                _WeekdayCell('S', isWeekend: true),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // TableCalendar 7-Column Matrix
          TableCalendar<PlatformType>(
            firstDay: DateTime.utc(2024, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: focusedMonth,
            currentDay: DateTime.now(),
            startingDayOfWeek: StartingDayOfWeek.monday,
            headerVisible: false,
            daysOfWeekVisible: false,
            sixWeekMonthsEnforced: false,
            rowHeight: 50,
            availableGestures: AvailableGestures.horizontalSwipe,
            selectedDayPredicate: (day) => isSameCalendarDay(day, selectedDate),
            onDaySelected: (selected, focused) {
              ref.read(selectedDateProvider.notifier).selectDate(selected);
              if (selected.month != focusedMonth.month ||
                  selected.year != focusedMonth.year) {
                ref.read(focusedMonthProvider.notifier).setFocusedMonth(selected);
              }
            },
            onPageChanged: (focused) {
              ref.read(focusedMonthProvider.notifier).setFocusedMonth(focused);
            },
            calendarBuilders: CalendarBuilders<PlatformType>(
              defaultBuilder: (context, day, focusedDay) => _CalendarDayCell(
                day: day,
                isSelected: false,
                isOutside: false,
              ),
              todayBuilder: (context, day, focusedDay) => _CalendarDayCell(
                day: day,
                isSelected: isSameCalendarDay(day, selectedDate),
                isOutside: false,
              ),
              selectedBuilder: (context, day, focusedDay) => _CalendarDayCell(
                day: day,
                isSelected: true,
                isOutside: false,
              ),
              outsideBuilder: (context, day, focusedDay) => _CalendarDayCell(
                day: day,
                isSelected: false,
                isOutside: true,
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Platform Dot Legend at the Base
          Container(
            padding: const EdgeInsets.only(top: 14, left: 4, right: 4),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.softWell, width: 1),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final platform in PlatformType.values)
                  _PlatformLegendItem(platform: platform),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekdayCell extends StatelessWidget {
  final String label;
  final bool isWeekend;

  const _WeekdayCell(this.label, {required this.isWeekend});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: AppTypography.pixel(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: isWeekend ? AppColors.charcoalInk : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _CalendarDayCell extends ConsumerWidget {
  final DateTime day;
  final bool isSelected;
  final bool isOutside;

  const _CalendarDayCell({
    required this.day,
    required this.isSelected,
    required this.isOutside,
  });

  Color _resolveDayTextColor(MilestoneStickerType? sticker) {
    if (isSelected) return AppColors.white;
    if (isOutside) return AppColors.textMuted.withValues(alpha: 0.35);
    if (sticker != null) return sticker.cellAccentColor;
    return AppColors.charcoalInk;
  }

  FontWeight _resolveFontWeight(MilestoneStickerType? sticker) {
    if (isSelected || sticker != null) return FontWeight.w700;
    if (isOutside) return FontWeight.w400;
    return FontWeight.w600;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dots = isOutside
        ? const <PlatformType>[]
        : ref.watch(calendarDayPlatformDotsProvider(day));
    final stickers = ref.watch(milestoneStickersControllerProvider);
    final sticker = isOutside ? null : stickers[formatCalendarDateKey(day)];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.charcoalInk
            : sticker != null
                ? AppColors.softWell
                : Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        boxShadow: isSelected ? AppColors.selectedDayShadow : null,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${day.day}',
                  style: AppTypography.jakarta(
                    fontSize: 12.5,
                    fontWeight: _resolveFontWeight(sticker),
                    color: _resolveDayTextColor(sticker),
                    letterSpacing: -0.2,
                  ),
                ),
                if (dots.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < dots.take(3).length; i++) ...[
                          if (i > 0) SizedBox(width: isSelected ? 4 : 2.5),
                          Container(
                            width: 5.5,
                            height: 5.5,
                            decoration: BoxDecoration(
                              color: isSelected &&
                                      dots[i] == PlatformType.tiktok
                                  ? AppColors.platformTikTokCyan
                                  : dots[i].calendarDotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                else
                  const SizedBox(height: 5.5),
              ],
            ),
          ),
          if (sticker != null)
            Positioned(
              top: -2,
              right: -1,
              child: Icon(
                sticker.icon,
                size: 10,
                color:
                    isSelected ? AppColors.white : sticker.cellAccentColor,
              ),
            ),
        ],
      ),
    );
  }
}

class _PlatformLegendItem extends StatelessWidget {
  final PlatformType platform;

  const _PlatformLegendItem({required this.platform});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: platform.legendDotFill,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          platform.legendLabel,
          style: AppTypography.jakarta(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
