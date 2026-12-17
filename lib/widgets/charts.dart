import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/fit_state.dart' show shiftDays;
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/tren_tokens.dart';
import 'body_map.dart';
import 'svg_icon.dart';
import 'ui_kit.dart';

class GoalRing extends StatelessWidget {
  const GoalRing({super.key, required this.pct, this.size = 40, this.color});
  final double pct;
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: pct),
        duration: const Duration(milliseconds: 650),
        curve: TrenMotion.easeOut,
        builder: (context, v, _) => CustomPaint(painter: _RingPainter(v, gc.bgRaised2, color ?? gc.ember)),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.pct, this.track, this.accent);
  final double pct;
  final Color track, accent;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40);
    const center = Offset(20, 20);
    const r = 15.5;
    final t = Paint()..style = PaintingStyle.stroke..strokeWidth = 4.2..color = track;
    canvas.drawCircle(center, r, t);
    final a = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.butt
      ..color = accent;
    canvas.drawArc(Rect.fromCircle(center: center, radius: r), -math.pi / 2, pct / 100 * 2 * math.pi, false, a);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.pct != pct || o.accent != accent || o.track != track;
}

class VolumeChart extends StatelessWidget {
  const VolumeChart({
    super.key,
    required this.points,
    required this.label,
    this.unit = '',
    this.xLabels = const [],
    this.height = 128,
  });

  final List<double> points;
  final String Function(double value) label;
  final String unit;
  final List<String> xLabels;
  final double height;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final top = points.isEmpty ? 0.0 : points.reduce(math.max);
    final style = AppTheme.mono(9.5, weight: FontWeight.w600, color: gc.textTertiary);
    final hasSeries = points.length >= 2 && top > 0;
    final maxY = hasSeries ? top * 1.12 : 1.0;

    return Ltr(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 38,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final f in [1.0, 0.5, 0.0])
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            f == 1 ? '${label(top)} $unit'.trim() : label(top * f),
                            maxLines: 1,
                            style: style,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: LineChart(
                    LineChartData(
                      minX: 0,
                      maxX: math.max(1, points.length - 1).toDouble(),
                      minY: 0,
                      maxY: maxY,
                      clipData: const FlClipData.all(),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: maxY / 2,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: gc.border.withValues(alpha: 0.7),
                          strokeWidth: 1,
                          dashArray: [4, 4],
                        ),
                      ),
                      titlesData: const FlTitlesData(show: false),
                      borderData: FlBorderData(
                        show: true,
                        border: Border(
                          bottom: BorderSide(color: gc.border, width: 1),
                        ),
                      ),
                      lineTouchData: const LineTouchData(enabled: false),
                      lineBarsData: hasSeries
                          ? [
                              LineChartBarData(
                                spots: [
                                  for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i]),
                                ],
                                isCurved: true,
                                curveSmoothness: 0.25,
                                preventCurveOverShooting: true,
                                color: gc.accent,
                                barWidth: 2.6,
                                isStrokeCapRound: true,
                                dotData: FlDotData(
                                  show: true,
                                  checkToShowDot: (spot, _) => spot.x.round() == points.length - 1,
                                  getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                                    radius: 4.5,
                                    color: gc.bgRaised,
                                    strokeWidth: 2.6,
                                    strokeColor: gc.ember,
                                  ),
                                ),
                                belowBarData: BarAreaData(
                                  show: true,
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      gc.accent.withValues(alpha: 0.24),
                                      gc.accent.withValues(alpha: 0.0),
                                    ],
                                  ),
                                ),
                              ),
                            ]
                          : [],
                    ),
                    duration: const Duration(milliseconds: 240),
                  ),
                ),
              ],
            ),
          ),
          if (xLabels.isNotEmpty) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 46),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [for (final x in xLabels) Text(x, style: style)],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

(double, double) niceBounds(List<double> values) {
  var lo = values.reduce(math.min), hi = values.reduce(math.max);
  if ((hi - lo).abs() < 1e-9) {
    final pad = lo.abs() < 1e-9 ? 1.0 : lo.abs() * 0.1;
    lo -= pad;
    hi += pad;
  }
  final rough = (hi - lo) / 4;
  final mag = math.pow(10, (math.log(rough) / math.ln10).floor()).toDouble();
  final r = rough / mag;
  final step = (r <= 1 ? 1 : r <= 2 ? 2 : r <= 2.5 ? 2.5 : r <= 5 ? 5 : 10) * mag;
  final a = (lo / step).floorToDouble() * step;
  var n = (((hi / step).ceilToDouble() * step - a) / step).round();
  if (n < 2) n = 2;
  if (n.isOdd) n++;
  return (a, a + n * step);
}

class ChartScale extends StatelessWidget {
  const ChartScale({
    super.key,
    required this.bounds,
    required this.stops,
    required this.label,
    required this.child,
    this.fontSize = 10,
  });

  final (double, double) bounds;
  final (double, double) stops;
  final String Function(double) label;
  final Widget child;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final (lo, hi) = bounds;
    final (top, bottom) = stops;
    final marks = [
      (top, label(hi)),
      if (fontSize >= 10) ((top + bottom) / 2, label((hi + lo) / 2)),
      (bottom, label(lo)),
    ];
    final style = AppTheme.mono(fontSize, weight: FontWeight.w600, color: gc.textTertiary, height: 1);
    final scaler = MediaQuery.textScalerOf(context);
    final width = marks
        .map((m) => (TextPainter(
              text: TextSpan(text: m.$2, style: style),
              textDirection: TextDirection.ltr,
              textScaler: scaler,
            )..layout())
            .width)
        .reduce(math.max);
    return LayoutBuilder(
      builder: (context, box) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: child),
          SizedBox(width: fontSize),
          SizedBox(
            width: width + 1,
            child: LayoutBuilder(
              builder: (context, col) => Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (y, text) in marks)
                    Positioned(
                      right: 0,
                      top: col.maxHeight * y - fontSize * scaler.scale(1) / 2,
                      child: Text(text, maxLines: 1, style: style),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, this.height = 48, this.color, this.scale});
  final List<double> values;
  final double height;
  final Color? color;
  final String Function(double)? scale;
  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final label = scale;
    final bounds = label == null || values.length < 2 ? null : niceBounds(values);
    final chart = CustomPaint(painter: _SparkPainter(values, color ?? gc.accent, gc.bgRaised, bounds));
    return SizedBox(
      height: height,
      width: double.infinity,
      child: label == null || bounds == null
          ? chart
          : ChartScale(bounds: bounds, stops: (0.15, 0.85), label: label, fontSize: 9, child: chart),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.dotBg, [this.bounds]);
  final List<double> values;
  final Color color;
  final Color dotBg;
  final (double, double)? bounds;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final maxV = bounds?.$2 ?? values.reduce(math.max);
    final minV = bounds?.$1 ?? values.reduce(math.min);
    final range = (maxV - minV).abs() < 1e-6 ? 1.0 : (maxV - minV);
    Offset m(int i) {
      final x = size.width * i / (values.length - 1);
      final norm = (values[i] - minV) / range;
      final y = size.height * (0.85 - norm * 0.7);
      return Offset(x, y);
    }

    final line = Path()..moveTo(m(0).dx, m(0).dy);
    for (var i = 1; i < values.length; i++) {
      line.lineTo(m(i).dx, m(i).dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final end = m(values.length - 1);
    canvas.drawCircle(end, 4, Paint()..color = dotBg);
    canvas.drawCircle(end, 4, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2.4);
  }

  @override
  bool shouldRepaint(_SparkPainter o) => o.values != values || o.color != color || o.bounds != bounds;
}

class TrendChart extends StatelessWidget {
  const TrendChart({super.key, required this.values, this.height = 96, this.color, this.scale});
  final List<double> values;
  final double height;
  final Color? color;
  final String Function(double)? scale;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final label = scale;
    final bounds = label == null || values.length < 2 ? null : niceBounds(values);
    final lineColor = color ?? gc.accent;
    final hasSeries = values.length >= 2;
    final lo = bounds?.$1 ?? (hasSeries ? values.reduce(math.min) : 0.0);
    final hi = bounds?.$2 ?? (hasSeries ? values.reduce(math.max) : 1.0);
    final span = (hi - lo).abs() < 1e-6 ? 1.0 : (hi - lo);

    final chart = LineChart(
      LineChartData(
        minX: 0,
        maxX: math.max(1, values.length - 1).toDouble(),
        minY: lo - span * 0.12,
        maxY: hi + span * 0.12,
        clipData: const FlClipData.all(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: span / 2,
          getDrawingHorizontalLine: (_) => FlLine(
            color: gc.border.withValues(alpha: 0.55),
            strokeWidth: 1,
            dashArray: [3, 4],
          ),
        ),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: hasSeries
            ? [
                LineChartBarData(
                  spots: [for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i])],
                  isCurved: true,
                  curveSmoothness: 0.28,
                  preventCurveOverShooting: true,
                  color: lineColor,
                  barWidth: 2.5,
                  isStrokeCapRound: true,
                  dotData: FlDotData(
                    show: true,
                    checkToShowDot: (spot, _) => spot.x.round() == values.length - 1,
                    getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                      radius: 4.5,
                      color: gc.bgRaised,
                      strokeWidth: 2.5,
                      strokeColor: lineColor,
                    ),
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [lineColor.withValues(alpha: 0.24), lineColor.withValues(alpha: 0.0)],
                    ),
                  ),
                ),
              ]
            : [],
      ),
      duration: const Duration(milliseconds: 240),
    );

    return SizedBox(
      height: height,
      width: double.infinity,
      child: label == null || bounds == null
          ? chart
          : ChartScale(bounds: bounds, stops: (0.12, 0.88), label: label, child: chart),
    );
  }
}

class Heatmap extends StatelessWidget {
  const Heatmap({
    super.key,
    required this.levels,
    this.onTapDay,
    this.firstDay,
    this.labels = false,
    this.cellSize,
    this.weekdays = true,
  });
  final List<int> levels;
  final void Function(int index)? onTapDay;
  final DateTime? firstDay;
  final bool labels;
  final double? cellSize;
  final bool weekdays;

  Color _color(int level, GymColors gc) => level <= 0 ? gc.heatEmpty : heatLevelColor(gc, level);

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    const rows = 7, gap = 4.0;
    final cols = (levels.length / rows).ceil();
    final start = firstDay;
    final named = labels && start != null;
    final side = named && weekdays ? 16.0 : 0.0;
    final top = named ? 16.0 : 0.0;
    final labelStyle = AppTheme.mono(9, weight: FontWeight.w600, color: gc.textTertiary);
    final yearStyle = AppTheme.mono(9, weight: FontWeight.w700, color: gc.textSecondary);
    return Ltr(child: LayoutBuilder(builder: (context, c) {
      var cell = cellSize ?? (c.maxWidth - side - gap * (cols - 1)) / cols;
      if (cellSize == null && c.hasBoundedHeight) cell = math.min(cell, (c.maxHeight - top - gap * (rows - 1)) / rows);
      Widget box(int i) {
        final level = i < levels.length ? levels[i] : -1;
        if (level < 0) return SizedBox(width: cell, height: cell);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTapDay == null ? null : () => onTapDay!(i),
          child: Container(
            width: cell,
            height: cell,
            decoration: BoxDecoration(color: _color(level, gc), borderRadius: BorderRadius.circular(3)),
          ),
        );
      }

      Widget spaced(Axis axis, List<Widget> items) {
        final out = <Widget>[];
        for (var i = 0; i < items.length; i++) {
          if (i > 0) out.add(SizedBox(width: axis == Axis.horizontal ? gap : 0, height: axis == Axis.vertical ? gap : 0));
          out.add(items[i]);
        }
        return axis == Axis.horizontal
            ? Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: out)
            : Column(mainAxisSize: MainAxisSize.min, children: out);
      }

      final grid = spaced(Axis.horizontal, [
        for (var col = 0; col < cols; col++) spaced(Axis.vertical, [for (var r = 0; r < rows; r++) box(col * rows + r)]),
      ]);
      if (!named) return grid;

      final months = <Widget>[];
      int? lastMonth;
      for (var col = 0; col < cols; col++) {
        final day = shiftDays(start, col * rows);
        final month = day.month;
        if (month != lastMonth && (col > 0 || shiftDays(start, 0).day <= 7)) {
          final year = cellSize != null && month == 1;
          months.add(Positioned(
            left: side + col * (cell + gap),
            top: 0,
            child: Text(year ? '${day.year}' : t.monthShort(month), style: year ? yearStyle : labelStyle),
          ));
        }
        lastMonth = month;
      }
      return SizedBox(
        width: side + cols * cell + (cols - 1) * gap,
        height: top + rows * cell + (rows - 1) * gap,
        child: Stack(clipBehavior: Clip.none, children: [
          ...months,
          if (weekdays)
            Positioned(
              left: 0,
              top: top,
              child: spaced(Axis.vertical, [
                for (var r = 0; r < rows; r++)
                  SizedBox(
                    width: side,
                    height: cell,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(t.weekdayInitial(shiftDays(start, r).weekday), style: labelStyle),
                    ),
                  ),
              ]),
            ),
          Positioned(left: side, top: top, child: grid),
        ]),
      );
    }));
  }
}

class HeatmapYear extends StatelessWidget {
  const HeatmapYear({super.key, required this.levels, required this.firstDay, this.onTapDay, this.weekdays = true});
  final List<int> levels;
  final DateTime firstDay;
  final void Function(int index)? onTapDay;
  final bool weekdays;

  static const cell = 13.0;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final labelStyle = AppTheme.mono(9, weight: FontWeight.w600, color: gc.textTertiary);
    return Ltr(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (weekdays)
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Column(children: [
            for (var r = 0; r < 7; r++)
              Container(
                width: 16,
                height: cell,
                margin: EdgeInsets.only(top: r == 0 ? 0 : 4),
                alignment: Alignment.centerLeft,
                child: Text(t.weekdayInitial(shiftDays(firstDay, r).weekday), style: labelStyle),
              ),
          ]),
        ),
      Expanded(
        child: ShaderMask(
          shaderCallback: (r) => const LinearGradient(
            colors: [Color(0x00FFFFFF), Color(0xFFFFFFFF)],
            stops: [0, 0.08],
          ).createShader(r),
          blendMode: BlendMode.dstIn,
          child: SingleChildScrollView(
            key: const PageStorageKey('h-charts-582'),
            scrollDirection: Axis.horizontal,
            reverse: true,
            padding: const EdgeInsets.only(left: 18),
            child: Heatmap(
              levels: levels,
              firstDay: firstDay,
              labels: true,
              weekdays: false,
              cellSize: cell,
              onTapDay: onTapDay,
            ),
          ),
        ),
      ),
    ]));
  }
}

class SplitBars extends StatelessWidget {
  const SplitBars({super.key, required this.entries});
  final List<({String name, int pct})> entries;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Column(
      children: [
        for (final e in entries) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(e.name, style: AppTheme.f(13, weight: FontWeight.w600, color: gc.text)),
              Text('${e.pct}%', style: AppTheme.mono(12.5, weight: FontWeight.w600, color: gc.textSecondary)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: e.pct / 100,
              minHeight: 6,
              backgroundColor: gc.bgRaised2,
              valueColor: AlwaysStoppedAnimation(gc.accent),
            ),
          ),
          if (e != entries.last) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

enum EmblemVariant { settings, complete, about }

class Emblem extends StatelessWidget {
  const Emblem({super.key, required this.size, this.variant = EmblemVariant.complete, this.ringEmber = false});
  final double size;
  final EmblemVariant variant;
  final bool ringEmber;
  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _EmblemPainter(gc, variant, ringEmber)),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  _EmblemPainter(this.gc, this.variant, this.ringEmber);
  final GymColors gc;
  final EmblemVariant variant;
  final bool ringEmber;

  static const _cardinal = [
    'M50 8 L56 26 L50 20 L44 26 Z',
    'M50 92 L44 74 L50 80 L56 74 Z',
    'M8 50 L26 44 L20 50 L26 56 Z',
    'M92 50 L74 56 L80 50 L74 44 Z',
  ];
  static const _diagonal = [
    'M17 17 L33 28 L25 28 L28 33 Z',
    'M83 83 L67 72 L75 72 L72 67 Z',
    'M83 17 L72 33 L72 25 L67 28 Z',
    'M17 83 L28 67 L28 75 L33 72 Z',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    final starColor = variant == EmblemVariant.about ? gc.ember : gc.accent;

    if (variant != EmblemVariant.settings) {
      final ringColor = variant == EmblemVariant.about ? gc.border : gc.accent;
      canvas.drawCircle(const Offset(50, 50), 47,
          Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = ringColor);
    }

    final starPaint = Paint()..color = variant == EmblemVariant.settings ? gc.accent : starColor;
    for (final d in _cardinal) {
      canvas.drawPath(svgPath(d), starPaint);
    }
    if (variant == EmblemVariant.about) {
      for (final d in _diagonal) {
        canvas.drawPath(svgPath(d), starPaint);
      }
    }

    final innerR = variant == EmblemVariant.settings ? 22.0 : 24.0;
    canvas.drawCircle(const Offset(50, 50), innerR, Paint()..color = gc.bgRaised2);
    if (variant != EmblemVariant.settings) {
      canvas.drawCircle(const Offset(50, 50), 24,
          Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = gc.accent);
    }

    final facePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..color = gc.text;
    final eye = Paint()..color = gc.text;
    if (variant == EmblemVariant.complete) {
      canvas.drawPath(svgPath('M39 44 Q50 52 61 44'), facePaint);
      canvas.drawCircle(const Offset(42, 46), 2.5, eye);
      canvas.drawCircle(const Offset(58, 46), 2.5, eye);
    } else if (variant == EmblemVariant.about) {
      canvas.drawPath(svgPath('M39 46 Q50 38 61 46 M42 58 Q50 63 58 58'), facePaint);
      canvas.drawCircle(const Offset(42, 48), 2.5, eye);
      canvas.drawCircle(const Offset(58, 48), 2.5, eye);
    }
  }

  @override
  bool shouldRepaint(_EmblemPainter o) => o.gc != gc || o.variant != variant;
}

class ValueLineChart extends StatelessWidget {
  const ValueLineChart({
    super.key,
    required this.values,
    required this.labels,
    required this.format,
    required this.color,
    this.goal,
    this.goalLabel,
    this.highlight,
    this.fromZero = true,
    this.height = 168,
    this.tone,
    this.tags,
  });

  final List<double?> values;
  final List<String> labels;
  final List<String?>? tags;
  final String Function(double) format;
  final Color color;
  final double? goal;
  final String? goalLabel;
  final int? highlight;
  final bool fromZero;
  final double height;
  final Color Function(double)? tone;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: TweenAnimationBuilder<double>(
        key: ValueKey(Object.hashAll([...values, ...?tags, goal])),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, p, _) => CustomPaint(
          painter: _ValueLinePainter(
            values: values,
            labels: labels,
            tags: tags,
            format: format,
            color: color,
            goal: goal,
            goalLabel: goalLabel,
            highlight: highlight,
            fromZero: fromZero,
            tone: tone,
            progress: p,
            gc: gc,
          ),
        ),
      ),
    );
  }
}

class _ValueLinePainter extends CustomPainter {
  _ValueLinePainter({
    required this.values,
    required this.labels,
    required this.tags,
    required this.format,
    required this.color,
    required this.goal,
    required this.goalLabel,
    required this.highlight,
    required this.fromZero,
    required this.tone,
    required this.progress,
    required this.gc,
  });

  final List<double?> values;
  final List<String> labels;
  final List<String?>? tags;
  final String Function(double) format;
  final Color color;
  final double? goal;
  final String? goalLabel;
  final int? highlight;
  final bool fromZero;
  final Color Function(double)? tone;
  final double progress;
  final GymColors gc;

  static const _top = 30.0, _bottom = 26.0;

  TextPainter _text(String s, TextStyle style) =>
      TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final n = values.length;
    if (n == 0) return;
    final goalTag = goal == null || goalLabel == null
        ? null
        : _text(goalLabel!, AppTheme.mono(10, weight: FontWeight.w700, color: gc.textTertiary));
    final right = goalTag == null ? 0.0 : goalTag.width + 10;
    final width = size.width - right;
    final col = width / n;
    const plotTop = _top;
    final plotBottom = size.height - _bottom;
    final shown = [for (final v in values) ?v];
    var lo = shown.isEmpty ? 0.0 : shown.reduce(math.min);
    var hi = shown.isEmpty ? 1.0 : shown.reduce(math.max);
    if (goal != null) {
      lo = math.min(lo, goal!);
      hi = math.max(hi, goal!);
    }
    if (fromZero) {
      lo = 0;
    } else {
      final pad = math.max((hi - lo) * 0.25, hi.abs() * 0.01 + 0.5);
      lo -= pad;
      hi += pad * 0.4;
    }
    if (hi - lo < 1e-6) hi = lo + 1;
    double yOf(double v) => plotBottom - (v - lo) / (hi - lo) * (plotBottom - plotTop);
    double xOf(int i) => col * (i + 0.5);

    canvas.drawLine(
      Offset(0, plotBottom + 0.5),
      Offset(width, plotBottom + 0.5),
      Paint()
        ..color = gc.border.withValues(alpha: 0.7)
        ..strokeWidth = 1,
    );

    if (goal != null) {
      final gy = yOf(goal!);
      final dash = Paint()
        ..color = gc.textTertiary.withValues(alpha: 0.7)
        ..strokeWidth = 1.2;
      for (var x = 0.0; x < width; x += 8) {
        canvas.drawLine(Offset(x, gy), Offset(math.min(x + 4, width), gy), dash);
      }
      goalTag?.paint(canvas, Offset(size.width - goalTag.width, gy - goalTag.height / 2));
    }

    final pts = <(int, Offset)>[
      for (var i = 0; i < n; i++)
        if (values[i] != null) (i, Offset(xOf(i), plotBottom - (plotBottom - yOf(values[i]!)) * progress)),
    ];

    if (pts.length >= 2) {
      final line = _smooth([for (final p in pts) p.$2]);
      final area = Path.from(line)
        ..lineTo(pts.last.$2.dx, plotBottom)
        ..lineTo(pts.first.$2.dx, plotBottom)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.26), color.withValues(alpha: 0)],
          ).createShader(Rect.fromLTRB(0, plotTop, width, plotBottom)),
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    for (final (i, o) in pts) {
      final hot = i == highlight;
      final c = tone?.call(values[i]!) ?? color;
      if (hot) canvas.drawCircle(o, 10, Paint()..color = c.withValues(alpha: 0.22));
      final r = hot ? 5.5 : 4.0;
      canvas.drawCircle(o, r, Paint()..color = gc.bgRaised);
      canvas.drawCircle(
        o,
        r,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = hot ? 3 : 2.2,
      );
      final tag = _text(
        (tags != null && i < tags!.length ? tags![i] : null) ?? format(values[i]!),
        AppTheme.mono(hot ? 11 : 10, weight: FontWeight.w700, color: hot ? gc.text : gc.textSecondary),
      );
      final at = Offset(o.dx, o.dy - 15 - tag.height / 2);
      if (hot) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: at, width: tag.width + 12, height: tag.height + 5),
            const Radius.circular(6),
          ),
          Paint()..color = c.withValues(alpha: 0.2),
        );
      }
      tag.paint(canvas, at - Offset(tag.width / 2, tag.height / 2));
    }

    for (var i = 0; i < n && i < labels.length; i++) {
      final hot = i == highlight;
      final tag = _text(
        labels[i],
        AppTheme.mono(10, weight: hot ? FontWeight.w700 : FontWeight.w600, color: hot ? gc.text : gc.textTertiary),
      );
      tag.paint(canvas, Offset(xOf(i) - tag.width / 2, size.height - tag.height - 2));
    }
  }

  Path _smooth(List<Offset> p) {
    final n = p.length;
    final slope = [for (var i = 0; i < n - 1; i++) (p[i + 1].dy - p[i].dy) / (p[i + 1].dx - p[i].dx)];
    final tan = List<double>.filled(n, 0);
    tan[0] = slope.first;
    tan[n - 1] = slope.last;
    for (var i = 1; i < n - 1; i++) {
      tan[i] = slope[i - 1] * slope[i] <= 0 ? 0 : (slope[i - 1] + slope[i]) / 2;
    }
    for (var i = 0; i < n - 1; i++) {
      if (slope[i] == 0) {
        tan[i] = 0;
        tan[i + 1] = 0;
        continue;
      }
      final a = tan[i] / slope[i], b = tan[i + 1] / slope[i];
      final h = a * a + b * b;
      if (h > 9) {
        final k = 3 / math.sqrt(h);
        tan[i] = k * a * slope[i];
        tan[i + 1] = k * b * slope[i];
      }
    }
    final path = Path()..moveTo(p.first.dx, p.first.dy);
    for (var i = 0; i < n - 1; i++) {
      final dx = (p[i + 1].dx - p[i].dx) / 3;
      path.cubicTo(p[i].dx + dx, p[i].dy + tan[i] * dx, p[i + 1].dx - dx, p[i + 1].dy - tan[i + 1] * dx,
          p[i + 1].dx, p[i + 1].dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(_ValueLinePainter o) =>
      o.progress != progress ||
      o.values != values ||
      o.goal != goal ||
      o.color != color ||
      o.highlight != highlight ||
      o.gc != gc;
}
