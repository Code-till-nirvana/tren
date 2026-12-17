import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'local_image.dart';

class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.pattern, this.photo, this.dim = 0.55});

  final String pattern;
  final String? photo;
  final double dim;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    if (pattern == 'photo') {
      final path = photo;
      if (path == null) return const SizedBox.shrink();
      final media = MediaQuery.of(context);
      final cacheWidth = (media.size.width * media.devicePixelRatio).round();
      return IgnorePointer(
        child: RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image(
                image: ResizeImage.resizeIfNeeded(cacheWidth, null, localImage(path)),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      gc.bg.withValues(alpha: dim),
                      gc.bg.withValues(alpha: (dim + 0.18).clamp(0.0, 1.0)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (!const {'flow', 'contours', 'rays'}.contains(pattern)) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _AthleticBgPainter(
            pattern: pattern,
            border: gc.border,
            accent: gc.accent,
            ember: gc.ember,
          ),
        ),
      ),
    );
  }
}

class _AthleticBgPainter extends CustomPainter {
  _AthleticBgPainter({
    required this.pattern,
    required this.border,
    required this.accent,
    required this.ember,
  });

  final String pattern;
  final Color border;
  final Color accent;
  final Color ember;

  @override
  void paint(Canvas canvas, Size size) {
    final short = size.shortestSide;

    // Subtle ambient telemetry glow at top-right
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [accent.withValues(alpha: 0.08), Colors.transparent],
      ).createShader(Rect.fromCircle(center: Offset(size.width * 0.86, size.height * 0.14), radius: short * 0.62));
    canvas.drawRect(Offset.zero & size, glow);

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = border.withValues(alpha: 0.24);

    if (pattern == 'flow') {
      // Precision architectural micro-grid + subtle kinetic diagonal
      const step = 44.0;
      for (double x = 0; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
      }
      for (double y = 0; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
      }
      final sweep = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = ember.withValues(alpha: 0.08);
      for (var i = 0; i < 3; i++) {
        final y = size.height * (0.28 + i * 0.16);
        canvas.drawLine(Offset(-20, y + 60), Offset(size.width + 20, y - 90), sweep);
      }
      return;
    }

    if (pattern == 'contours') {
      final center = Offset(size.width * 0.5, size.height * 0.25);
      for (var i = 1; i <= 9; i++) {
        final r = short * 0.14 * i;
        line.color = (i % 3 == 0 ? accent : border).withValues(alpha: i % 3 == 0 ? 0.14 : 0.16);
        canvas.drawCircle(center, r, line);
      }
      return;
    }

    // 'rays': angular athletic velocity vectors
    final origin = Offset(size.width * 0.92, 0);
    final reach = size.longestSide * 1.25;
    for (var i = 0; i < 16; i++) {
      final angle = math.pi * (0.52 + i * 0.032);
      final end = origin + Offset(math.cos(angle) * reach, math.sin(angle) * reach);
      line.color = (i % 4 == 0 ? accent : border).withValues(alpha: i % 4 == 0 ? 0.14 : 0.10);
      canvas.drawLine(origin, end, line);
    }
  }

  @override
  bool shouldRepaint(_AthleticBgPainter old) =>
      old.pattern != pattern || old.border != border || old.accent != accent || old.ember != ember;
}
