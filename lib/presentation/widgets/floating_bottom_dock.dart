import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/enums/content_enums.dart';
import '../controllers/calendar_controller.dart';
import 'pixel_icons.dart';

/// Floating Frosted Opaque White Glass Pill Navbar framing a central `#111111`
/// pixel-styled `+` Quick Capture button, monochrome pixel-art icons, and pixel
/// micro-labels.
class FloatingBottomDock extends ConsumerWidget {
  final VoidCallback onCenterAddTap;

  const FloatingBottomDock({
    super.key,
    required this.onCenterAddTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTab = ref.watch(activeNavTabProvider);
    final allPosts = ref.watch(postsControllerProvider);
    final radarEvents = ref.watch(radarControllerProvider);
    final publishBadgeCount =
        allPosts.where((p) => p.status == PostStatus.ready).length;
    final hasUnreadRadar =
        radarEvents.any((e) => e.isUnread && !e.isConvertedToDraft);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 384),
            child: Container(
              decoration: const BoxDecoration(
                borderRadius: AppRadii.pillRadius,
                boxShadow: AppColors.glassDockShadow,
              ),
              child: ClipRRect(
                borderRadius: AppRadii.pillRadius,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.glassSurface,
                      borderRadius: AppRadii.pillRadius,
                      border: Border.all(
                        color: AppColors.glassHighlight,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // 1. Calendar
                        Expanded(
                          child: _DockNavItem(
                            glyph: PixelGlyph.calendar,
                            label: 'Calendar',
                            isSelected: activeTab == 0,
                            onTap: () => ref
                                .read(activeNavTabProvider.notifier)
                                .selectTab(0),
                          ),
                        ),

                        // 2. Tasks
                        Expanded(
                          child: _DockNavItem(
                            glyph: PixelGlyph.tasks,
                            label: 'Tasks',
                            isSelected: activeTab == 1,
                            onTap: () => ref
                                .read(activeNavTabProvider.notifier)
                                .selectTab(1),
                          ),
                        ),

                        // 3. Central Pixel-Accented #111111 Quick Capture (+) Button
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: GestureDetector(
                            key: const ValueKey('center_add_fab'),
                            onTap: onCenterAddTap,
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: AppColors.charcoalInk,
                                borderRadius: AppRadii.buttonRadius,
                                boxShadow: AppColors.fabShadow,
                              ),
                              alignment: Alignment.center,
                              child: const PixelIcon(
                                PixelGlyph.plus,
                                size: 20,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ),

                        // 4. Radar (with reactive status dot)
                        Expanded(
                          child: _DockNavItem(
                            glyph: PixelGlyph.radar,
                            label: 'Radar',
                            isSelected: activeTab == 2,
                            showUnreadDot: hasUnreadRadar,
                            onTap: () => ref
                                .read(activeNavTabProvider.notifier)
                                .selectTab(2),
                          ),
                        ),

                        // 5. Publish (with pixel ready count badge)
                        Expanded(
                          child: _DockNavItem(
                            glyph: PixelGlyph.publish,
                            label: 'Publish',
                            isSelected: activeTab == 3,
                            badgeCount: publishBadgeCount,
                            onTap: () => ref
                                .read(activeNavTabProvider.notifier)
                                .selectTab(3),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockNavItem extends StatelessWidget {
  final PixelGlyph glyph;
  final String label;
  final bool isSelected;
  final bool showUnreadDot;
  final int? badgeCount;
  final VoidCallback onTap;

  const _DockNavItem({
    required this.glyph,
    required this.label,
    required this.isSelected,
    this.showUnreadDot = false,
    this.badgeCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const activeColor = AppColors.pixelIconActive;
    const inactiveColor = AppColors.pixelIconInactive;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.softWell.withValues(alpha: 0.9)
              : Colors.transparent,
          borderRadius: AppRadii.pillRadius,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: isSelected ? 1.08 : 1.0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  PixelIcon(
                    glyph,
                    size: 19,
                    color: isSelected ? activeColor : inactiveColor,
                  ),
                  if (showUnreadDot)
                    Positioned(
                      top: -2,
                      right: -4,
                      child: Container(
                        width: 6.5,
                        height: 6.5,
                        decoration: const BoxDecoration(
                          color: AppColors.platformInstagram,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  if (badgeCount != null && badgeCount! > 0)
                    Positioned(
                      top: -5,
                      right: -9,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 15,
                          minHeight: 15,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: const BoxDecoration(
                          color: AppColors.charcoalInk,
                          borderRadius: AppRadii.pillRadius,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$badgeCount',
                          style: AppTypography.pixel(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppColors.white,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              style: AppTypography.pixel(
                fontSize: 9.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? activeColor : inactiveColor,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}
