import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../controllers/calendar_controller.dart';

/// Minimalist `SoftWell` Pipeline Summary Strip displaying pixel-font counts
/// for `Scheduled`, `Ready`, and `Published`.
class PipelineSummaryCard extends ConsumerWidget {
  const PipelineSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(pipelineSummaryProvider);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: const BoxDecoration(
        color: AppColors.softWell,
        borderRadius: AppRadii.subCardRadius,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _MetricItem(
            count: summary.scheduled,
            label: 'SCHEDULED',
            countColor: AppColors.charcoalInk,
          ),
          const _DotDivider(),
          _MetricItem(
            count: summary.ready,
            label: 'READY',
            countColor: AppColors.statusGreenText,
          ),
          const _DotDivider(),
          _MetricItem(
            count: summary.published,
            label: 'PUBLISHED',
            countColor: AppColors.statusAmberText,
          ),
        ],
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  final int count;
  final String label;
  final Color countColor;

  const _MetricItem({
    required this.count,
    required this.label,
    required this.countColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
          style: AppTypography.pixel(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: countColor,
            height: 1.05,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.pixel(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}

class _DotDivider extends StatelessWidget {
  const _DotDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      height: 4,
      decoration: const BoxDecoration(
        color: AppColors.dotSeparator,
        shape: BoxShape.circle,
      ),
    );
  }
}
