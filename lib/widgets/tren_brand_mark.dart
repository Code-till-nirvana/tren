import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Crisp, resolution-independent TREN athletic precision monogram.
class TrenBrandMark extends StatelessWidget {
  const TrenBrandMark({super.key, this.opacity = 1, this.size = 144});

  final double opacity;
  final double size;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Opacity(
      opacity: opacity.clamp(0.0, 1.0).toDouble(),
      child: CustomPaint(
        size: Size.square(size),
        painter: _TrenBrandMarkPainter(
          primary: gc.ember,
          accent: gc.accent,
          surface: gc.bgRaised,
        ),
      ),
    );
  }
}

class _TrenBrandMarkPainter extends CustomPainter {
  const _TrenBrandMarkPainter({
    required this.primary,
    required this.accent,
    required this.surface,
  });

  final Color primary;
  final Color accent;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.save();
    canvas.scale(s, size.height / 100);

    // Outer precision chamfered plate
    final frame = Path()
      ..moveTo(16, 6)
      ..lineTo(84, 6)
      ..lineTo(94, 16)
      ..lineTo(94, 84)
      ..lineTo(84, 94)
      ..lineTo(16, 94)
      ..lineTo(6, 84)
      ..lineTo(6, 16)
      ..close();

    canvas.drawPath(frame, Paint()..color = surface);
    canvas.drawPath(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = accent.withValues(alpha: 0.45),
    );

    // Top velocity crossbar
    final bar = Path()
      ..moveTo(20, 24)
      ..lineTo(82, 24)
      ..lineTo(75, 37)
      ..lineTo(27, 37)
      ..close();

    canvas.drawPath(
      bar,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [primary, accent],
        ).createShader(const Rect.fromLTWH(20, 24, 62, 13)),
    );

    // Precision kinetic stem + chevron notch
    final stem = Path()
      ..moveTo(43, 41)
      ..lineTo(59, 41)
      ..lineTo(59, 69)
      ..lineTo(51, 80)
      ..lineTo(43, 69)
      ..close();
    canvas.drawPath(stem, Paint()..color = primary);

    // Side calibration tick accent
    final tick = Path()
      ..moveTo(66, 44)
      ..lineTo(76, 44)
      ..lineTo(72, 52)
      ..lineTo(66, 52)
      ..close();
    canvas.drawPath(tick, Paint()..color = accent);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TrenBrandMarkPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.accent != accent || oldDelegate.surface != surface;
}
