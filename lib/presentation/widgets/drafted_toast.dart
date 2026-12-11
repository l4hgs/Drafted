import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// Minimalist top-anchored floating toast utility for **Drafted**.
///
/// - Renders in the root [Overlay] below the status bar (`top + 12px`), never
///   overlapping [FloatingBottomDock], modal bottom sheets, or the keyboard.
/// - Immediately replaces any currently visible toast instead of queueing
///   stacked Material `SnackBar`s.
/// - Auto-dismisses after `2.2s` (`3.2s` when an action button is present),
///   supports swipe-up-to-dismiss, and cleans up its timer on dispose.
class DraftedToast {
  DraftedToast._();

  static OverlayEntry? _activeEntry;

  /// Immediately dismisses any active toast overlay.
  static void dismiss() {
    final entry = _activeEntry;
    _activeEntry = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    }
  }

  /// Displays a crisp white floating toast anchored at the top of the screen.
  static void show(
    BuildContext context, {
    required String message,
    IconData? icon,
    bool isSuccess = false,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
  }) {
    final effectiveDuration = duration ??
        (actionLabel != null
            ? const Duration(milliseconds: 3200)
            : const Duration(milliseconds: 2200));

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger == null) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          duration: effectiveDuration,
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE4E4E7), width: 1),
          ),
          content: Text(
            message,
            style: AppTypography.sans(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.charcoalInk,
            ),
          ),
          action: actionLabel != null && onAction != null
              ? SnackBarAction(
                  label: actionLabel,
                  textColor: AppColors.charcoalInk,
                  onPressed: onAction,
                )
              : null,
        ),
      );
      return;
    }

    // Replace any active toast immediately (zero stacking).
    dismiss();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => _DraftedToastOverlay(
        message: message,
        icon: icon,
        isSuccess: isSuccess,
        actionLabel: actionLabel,
        onAction: onAction,
        duration: effectiveDuration,
        onDismissed: () {
          if (_activeEntry == entry) {
            _activeEntry = null;
          }
          if (entry.mounted) {
            entry.remove();
          }
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
  }
}

class _DraftedToastOverlay extends StatefulWidget {
  final String message;
  final IconData? icon;
  final bool isSuccess;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final VoidCallback onDismissed;

  const _DraftedToastOverlay({
    required this.message,
    required this.icon,
    required this.isSuccess,
    required this.actionLabel,
    required this.onAction,
    required this.duration,
    required this.onDismissed,
  });

  @override
  State<_DraftedToastOverlay> createState() => _DraftedToastOverlayState();
}

class _DraftedToastOverlayState extends State<_DraftedToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    reverseDuration: const Duration(milliseconds: 150),
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, -0.35),
    end: Offset.zero,
  ).animate(_opacity);

  Timer? _autoDismissTimer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _autoDismissTimer = Timer(widget.duration, _triggerDismiss);
  }

  Future<void> _triggerDismiss() async {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
    try {
      await _controller.reverse();
    } catch (_) {}
    if (mounted) {
      widget.onDismissed();
    }
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topOffset = MediaQuery.paddingOf(context).top + 12.0;

    return Positioned(
      top: topOffset,
      left: 16.0,
      right: 16.0,
      child: FadeTransition(
        opacity: _opacity,
        child: SlideTransition(
          position: _slide,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: GestureDetector(
                onVerticalDragEnd: (details) {
                  if ((details.primaryVelocity ?? 0) < -80) {
                    _triggerDismiss();
                  }
                },
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFE4E4E7),
                        width: 1.0,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x14000000),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(
                            widget.icon,
                            size: 16,
                            color: widget.isSuccess
                                ? const Color(0xFF16A34A)
                                : AppColors.charcoalInk,
                          ),
                          const SizedBox(width: 9),
                        ] else if (widget.isSuccess) ...[
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFF16A34A),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 9),
                        ],
                        Expanded(
                          child: Text(
                            widget.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.sans(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.charcoalInk,
                              height: 1.3,
                            ),
                          ),
                        ),
                        if (widget.actionLabel != null &&
                            widget.onAction != null) ...[
                          const SizedBox(width: 10),
                          Material(
                            color: AppColors.charcoalInk,
                            borderRadius: BorderRadius.circular(999),
                            child: InkWell(
                              onTap: () {
                                final callback = widget.onAction!;
                                _autoDismissTimer?.cancel();
                                widget.onDismissed();
                                callback();
                              },
                              borderRadius: BorderRadius.circular(999),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 5,
                                ),
                                child: Text(
                                  widget.actionLabel!,
                                  style: AppTypography.sans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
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
