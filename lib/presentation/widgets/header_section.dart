import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

/// Minimalist frosted opaque white glass top header bar for **Drafted**.
///
/// Displays only the active screen title in crisp SF-style geometric sans
/// alongside the monochrome creator avatar, allowing scrollable content
/// underneath to softly diffuse through the `BackdropFilter`.
class HeaderSection extends StatelessWidget {
  /// Height of the visible header content area (excluding top status-bar inset).
  static const double contentHeight = 60.0;

  final String title;
  final VoidCallback? onAvatarTap;

  const HeaderSection({
    super.key,
    this.title = 'Calendar',
    this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        boxShadow: AppColors.glassHeaderShadow,
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            color: AppColors.glassHeaderSurface,
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: contentHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Left: Active screen title only with smooth cross-fade
                      Flexible(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.14),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          ),
                          child: Align(
                            key: ValueKey<String>(title),
                            alignment: Alignment.centerLeft,
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.sans(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppColors.charcoalInk,
                                height: 1.15,
                                letterSpacing: -0.65,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Right: Minimal monochrome Creator Avatar Circle
                      GestureDetector(
                        onTap: onAvatarTap,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.softWell,
                            boxShadow: AppColors.avatarShadow,
                          ),
                          child: ClipOval(
                            child: CustomPaint(
                              painter: _MinimalAvatarPainter(),
                              child: const SizedBox.expand(),
                            ),
                          ),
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
    );
  }
}

/// Crisp monochrome avatar glyph for zero-network offline startup.
class _MinimalAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = AppColors.avatarBackdrop;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final shoulderPaint = Paint()..color = AppColors.avatarShoulder;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.96),
        width: size.width * 0.72,
        height: size.height * 0.48,
      ),
      shoulderPaint,
    );

    final headPaint = Paint()..color = AppColors.avatarHair;
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.40),
      size.width * 0.19,
      headPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Reusable `SoftWell` recessed container (`#F5F5F7`) from the Drafty design system.
class SoftWell extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadiusGeometry borderRadius;
  final Color color;

  const SoftWell({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = AppRadii.subCardRadius,
    this.color = AppColors.softWell,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: borderRadius,
      ),
      child: child,
    );
  }
}
