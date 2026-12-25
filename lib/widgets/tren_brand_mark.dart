import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Crisp, unified TREN brand mark for in-app hero surfaces.
class TrenBrandMark extends StatelessWidget {
  const TrenBrandMark({super.key, this.opacity = 1, this.size = 176});

  final double opacity;
  final double size;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: opacity.clamp(0.0, 1.0).toDouble(),
        child: Image.asset(
          'assets/icon/tren-logo-mark.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      );
}

/// Sharp geometric obsidian-and-burgundy backdrop for hero banners.
class TrenBannerBackdrop extends StatelessWidget {
  const TrenBannerBackdrop({super.key, required this.gc});

  final GymColors gc;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: CustomPaint(
          painter: _TrenBannerBackdropPainter(gc),
        ),
      );
}

class _TrenBannerBackdropPainter extends CustomPainter {
  const _TrenBannerBackdropPainter(this.gc);

  final GymColors gc;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle top-right radial burgundy sheen
    final glowRect = Rect.fromCircle(center: Offset(w * 0.82, h * 0.22), radius: w * 0.58);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          colors: [gc.ember.withValues(alpha: 0.22), Colors.transparent],
        ).createShader(glowRect),
    );

    // Crisp diagonal architectural prism planes
    final plane1 = Path()
      ..moveTo(w * 0.44, 0)
      ..lineTo(w * 0.72, 0)
      ..lineTo(w * 0.50, h)
      ..lineTo(w * 0.22, h)
      ..close();
    canvas.drawPath(plane1, Paint()..color = gc.ember.withValues(alpha: 0.055));

    final plane2 = Path()
      ..moveTo(w * 0.66, 0)
      ..lineTo(w * 0.90, 0)
      ..lineTo(w * 0.68, h)
      ..lineTo(w * 0.44, h)
      ..close();
    canvas.drawPath(plane2, Paint()..color = gc.accent.withValues(alpha: 0.05));

    // Precision concentric arcs anchored upper-right
    final arcCenter = Offset(w * 0.82, h * 0.34);
    for (final (r, a) in [(h * 0.52, 0.14), (h * 0.86, 0.09), (h * 1.22, 0.05)]) {
      canvas.drawCircle(
        arcCenter,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = gc.accent.withValues(alpha: a),
      );
    }

    // Razor-sharp diagonal rim hairlines
    canvas.drawLine(
      Offset(w * 0.44, 0),
      Offset(w * 0.22, h),
      Paint()
        ..strokeWidth = 1.1
        ..color = gc.accent.withValues(alpha: 0.22),
    );
    canvas.drawLine(
      Offset(w * 0.66, 0),
      Offset(w * 0.44, h),
      Paint()
        ..strokeWidth = 1.4
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            gc.accent.withValues(alpha: 0.45),
            gc.ember.withValues(alpha: 0.14),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _TrenBannerBackdropPainter oldDelegate) => oldDelegate.gc != gc;
}
