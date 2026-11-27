import 'package:flutter/material.dart';

/// Official 1-bit pixel logo mark for **Drafted** (Concept 1: **The Stepped
/// Calendar Tile**).
///
/// Renders a razor-sharp `16×16` integer-snapped pixel grid with zero
/// anti-aliasing (`isAntiAlias = false`):
/// - Two chunky `2×2` top binding tabs at columns `4..5` and `10..11` (rows `1..2`)
/// - `12×12` stepped outer calendar frame (rows `3..14`, columns `2..13`) with a
///   solid `2px` top header bar (rows `3..4`) and crisp `1px` side/bottom borders
/// - Pure [fillColor] interior (rows `5..13`, columns `3..12`)
/// - Bold, centered stepped pixel checkmark (`✓`) inside rows `7..11`, cols `5..10`
class DraftedPixelLogo extends StatelessWidget {
  final double size;
  final Color inkColor;
  final Color fillColor;

  const DraftedPixelLogo({
    super.key,
    this.size = 24.0,
    this.inkColor = const Color(0xFF111111),
    this.fillColor = const Color(0xFFFFFFFF),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DraftedCalendarPainter(
          inkColor: inkColor,
          fillColor: fillColor,
        ),
      ),
    );
  }
}

class _DraftedCalendarPainter extends CustomPainter {
  final Color inkColor;
  final Color fillColor;

  const _DraftedCalendarPainter({
    required this.inkColor,
    required this.fillColor,
  });

  static const int _gridSize = 16;

  /// `16×16` 1-bit pixel matrix for **The Stepped Calendar Tile**.
  /// `#` = [inkColor], `.` = background / interior.
  static const List<String> _inkBitmap = [
    '................', // 0
    '....##....##....', // 1  (2×2 binding tabs: cols 4..5, 10..11)
    '....##....##....', // 2
    '...##########...', // 3  (2px top header bar with stepped top corners)
    '..############..', // 4
    '..#..........#..', // 5  (1px side borders enclosing 10×9 interior)
    '..#..........#..', // 6
    '..#.......#..#..', // 7  (stepped pixel checkmark: rows 7..11, cols 5..10)
    '..#......##..#..', // 8
    '..#..#..##...#..', // 9
    '..#..####....#..', // 10
    '..#...##.....#..', // 11
    '..#..........#..', // 12
    '..#..........#..', // 13
    '...##########...', // 14 (1px bottom border with stepped bottom corners)
    '................', // 15
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / _gridSize;
    final cellH = size.height / _gridSize;

    double snapX(int col) => (col * cellW).roundToDouble();
    double snapY(int row) => (row * cellH).roundToDouble();

    // 1. Interior fill (rows 5..13, cols 3..12) when non-transparent
    if (fillColor.a > 0) {
      final fillPaint = Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill
        ..isAntiAlias = false;

      canvas.drawRect(
        Rect.fromLTRB(
          snapX(3),
          snapY(5),
          snapX(13),
          snapY(14),
        ),
        fillPaint,
      );
    }

    // 2. Crisp 1-bit ink pixels (merged into horizontal runs per row)
    final inkPaint = Paint()
      ..color = inkColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (var y = 0; y < _gridSize; y++) {
      final row = _inkBitmap[y];
      final top = snapY(y);
      final bottom = snapY(y + 1);
      var x = 0;
      while (x < _gridSize) {
        if (row.codeUnitAt(x) == 35) {
          final startX = x;
          while (x < _gridSize && row.codeUnitAt(x) == 35) {
            x++;
          }
          canvas.drawRect(
            Rect.fromLTRB(snapX(startX), top, snapX(x), bottom),
            inkPaint,
          );
        } else {
          x++;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DraftedCalendarPainter oldDelegate) {
    return oldDelegate.inkColor != inkColor ||
        oldDelegate.fillColor != fillColor;
  }
}
