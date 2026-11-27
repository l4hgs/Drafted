import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/enums/content_enums.dart';
import '../controllers/calendar_controller.dart';

/// Minimalist `SoftWell` segmented pill toggle ("Month" vs "Agenda") paired
/// with a borderless white soft-shadow month stepper ("Oct 2026").
class ViewSwitcherBar extends ConsumerWidget {
  const ViewSwitcherBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewMode = ref.watch(calendarViewModeNotifierProvider);
    final focusedMonth = ref.watch(focusedMonthProvider);
    final monthLabel = DateFormat('MMM yyyy').format(focusedMonth);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Left: Recessed SoftWell Segmented Switcher
        Container(
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(
            color: AppColors.softWell,
            borderRadius: AppRadii.buttonRadius,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SegmentOption(
                label: 'Month',
                icon: Icons.calendar_view_month_rounded,
                isSelected: viewMode == CalendarViewMode.month,
                onTap: () => ref
                    .read(calendarViewModeNotifierProvider.notifier)
                    .setViewMode(CalendarViewMode.month),
              ),
              _SegmentOption(
                label: 'Agenda',
                icon: Icons.view_agenda_outlined,
                isSelected: viewMode == CalendarViewMode.agenda,
                onTap: () => ref
                    .read(calendarViewModeNotifierProvider.notifier)
                    .setViewMode(CalendarViewMode.agenda),
              ),
            ],
          ),
        ),

        // Right: Borderless White Soft-Shadow Month Stepper ("< Oct 2026 >")
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: AppRadii.buttonRadius,
            boxShadow: AppColors.elevatedCardShadow,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StepperArrowButton(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Previous month',
                onTap: () =>
                    ref.read(focusedMonthProvider.notifier).previousMonth(),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  monthLabel,
                  style: AppTypography.pixel(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.charcoalInk,
                  ),
                ),
              ),
              _StepperArrowButton(
                icon: Icons.chevron_right_rounded,
                tooltip: 'Next month',
                onTap: () =>
                    ref.read(focusedMonthProvider.notifier).nextMonth(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SegmentOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SegmentOption({
    required this.label,
    required this.icon,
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
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.charcoalInk : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? AppColors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTypography.pixel(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isSelected ? AppColors.white : AppColors.textSecondary,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperArrowButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _StepperArrowButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(
              icon,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
