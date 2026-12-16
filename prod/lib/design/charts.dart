import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// Lightweight, dependency-free charts drawn with CustomPainter so the visual
/// language stays consistent across platforms. Data comes from the local
/// analytics engine; charts never invent values.

/// SIGNAL bar chart: each bar is a column of LED segments. The highlighted
/// bar (usually today) is lit in [color] with a glow, the rest in soft white.
class BarSeriesChart extends StatelessWidget {
  const BarSeriesChart({super.key, required this.labels, required this.values, this.color = C.ice, this.height = 160, this.format, this.highlightLast = true, this.highlight});
  final List<String> labels;
  final List<double> values;
  final Color color;
  final double height;
  final String Function(double)? format;
  final bool highlightLast;
  /// Explicit index to highlight; overrides [highlightLast].
  final int? highlight;

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<double>(0, math.max);
    final hi = highlight ?? (highlightLast ? values.length - 1 : -1);
    final dense = values.length > 16;
    final filled = labels.where((l) => l.isNotEmpty).length;
    final step = filled <= 10 ? 1 : (values.length / 6).ceil();
    bool showLabel(int i) => labels[i].isNotEmpty && (!dense || i % step == 0 || i == values.length - 1);
    return SizedBox(
      height: height,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: M.slow,
        curve: Curves.easeOutCubic,
        builder: (_, t, _) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Tooltip(
                message: '${labels[i]}: ${format?.call(values[i]) ?? values[i].toStringAsFixed(0)}',
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: dense ? 1 : 4),
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Expanded(
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _LedColumn(
                          fraction: maxV == 0 ? 0 : values[i] / maxV * t,
                          lit: i == hi ? color : C.textSoft.withValues(alpha: 0.62),
                          glow: i == hi,
                          seg: dense ? 4 : 6,
                        ),
                      ),
                    ),
                    if (showLabel(i)) ...[
                      const SizedBox(height: 8),
                      Text(labels[i].toUpperCase(), style: T.label.copyWith(fontSize: 9.5, letterSpacing: 0.8, color: i == hi ? C.text : C.textDim), maxLines: 1, overflow: TextOverflow.visible, softWrap: false),
                    ] else
                      const SizedBox(height: 8 + 12),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _LedColumn extends CustomPainter {
  _LedColumn({required this.fraction, required this.lit, required this.glow, required this.seg});
  final double fraction;
  final Color lit;
  final bool glow;
  final double seg;
  @override
  void paint(Canvas canvas, Size size) {
    const gap = 3.0;
    final n = math.max(1, ((size.height + gap) / (seg + gap)).floor());
    final on = fraction <= 0 ? 0 : math.max(1, (fraction * n).round());
    final w = math.min(size.width, 22.0);
    final x = (size.width - w) / 2;
    final off = Paint()..color = const Color(0x0FFFFFFF);
    final p = Paint()..color = lit;
    final g = Paint()
      ..color = lit.withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    for (var k = 0; k < n; k++) {
      final y = size.height - (k + 1) * seg - k * gap;
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, seg), const Radius.circular(1.5));
      if (k < on) {
        if (glow) canvas.drawRRect(r, g);
        canvas.drawRRect(r, p);
      } else {
        canvas.drawRRect(r, off);
      }
    }
  }

  @override
  bool shouldRepaint(_LedColumn o) => o.fraction != fraction || o.lit != lit || o.glow != glow || o.seg != seg;
}

class LineChart extends StatelessWidget {
  const LineChart({super.key, required this.series, this.colors = C.series, this.height = 160});
  final List<List<double>> series;
  final List<Color> colors;
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: M.slow,
          builder: (_, t, _) => CustomPaint(size: Size.infinite, painter: _LinePainter(series, colors, t)),
        ),
      );
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.series, this.colors, this.t);
  final List<List<double>> series;
  final List<Color> colors;
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = C.line;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final maxV = series.expand((s) => s).fold<double>(0, math.max);
    if (maxV == 0) return;
    for (var s = 0; s < series.length; s++) {
      final d = series[s];
      if (d.length < 2) continue;
      final path = Path();
      final pts = <Offset>[];
      for (var i = 0; i < d.length; i++) {
        pts.add(Offset(size.width * i / (d.length - 1), size.height - size.height * (d[i] / maxV) * t * 0.92));
      }
      path.moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        final c = (pts[i - 1].dx + pts[i].dx) / 2;
        path.cubicTo(c, pts[i - 1].dy, c, pts[i].dy, pts[i].dx, pts[i].dy);
      }
      final color = colors[s % colors.length];
      final fill = Path.from(path)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
          fill,
          Paint()
            ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)])
                .createShader(Offset.zero & size));
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color);
      canvas.drawCircle(pts.last, 3.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_LinePainter o) => o.t != t || o.series != series;
}

class DonutChart extends StatelessWidget {
  const DonutChart({super.key, required this.values, required this.labels, this.size = 150, this.center, this.colors = C.series});
  final List<double> values;
  final List<String> labels;
  final double size;
  final Widget? center;
  final List<Color> colors;
  @override
  Widget build(BuildContext context) {
    final total = values.fold<double>(0, (a, b) => a + b);
    return Wrap(spacing: S.xl, runSpacing: S.lg, crossAxisAlignment: WrapCrossAlignment.center, children: [
      SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: M.slow,
          curve: Curves.easeOutCubic,
          builder: (_, t, _) => CustomPaint(painter: _DonutPainter(values, colors, t), child: Center(child: center)),
        ),
      ),
      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < values.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: colors[i % colors.length], shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text(labels[i], style: T.small.copyWith(color: C.text)),
              const SizedBox(width: 8),
              Text(total == 0 ? '0%' : '${(values[i] / total * 100).round()}%', style: T.mono.copyWith(fontSize: 12)),
            ]),
          ),
      ]),
    ]);
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.values, this.colors, this.t);
  final List<double> values;
  final List<Color> colors;
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    final r = (Offset.zero & size).deflate(10);
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = C.lineStrong);
    if (total == 0) return;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2 * t;
      if (sweep > 0.02) {
        canvas.drawArc(r, start + 0.02, sweep - 0.04, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.butt
          ..color = colors[i % colors.length]);
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter o) => o.t != t || o.values != values;
}

/// GitHub-style activity heatmap: [weeks] columns × 7 rows, values 0..1.
class Heatmap extends StatelessWidget {
  const Heatmap({super.key, required this.cells, this.color = C.plasma, this.cell = 12});
  /// Ordered oldest → newest, length multiple of 7 (Mon..Sun per column).
  final List<double> cells;
  final Color color;
  final double cell;
  @override
  Widget build(BuildContext context) {
    final weeks = (cells.length / 7).ceil();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true,
      child: Row(children: [
        for (var w = 0; w < weeks; w++)
          Padding(
            padding: const EdgeInsets.only(right: 3),
            child: Column(children: [
              for (var d = 0; d < 7; d++)
                Builder(builder: (_) {
                  final i = w * 7 + d;
                  final v = i < cells.length ? cells[i] : -1.0;
                  return Container(
                    width: cell,
                    height: cell,
                    margin: const EdgeInsets.only(bottom: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: v < 0 ? Colors.transparent : (v == 0 ? C.surface3 : color.withValues(alpha: 0.2 + 0.8 * v)),
                    ),
                  );
                }),
            ]),
          ),
      ]),
    );
  }
}

/// Horizontal ranked bars (e.g. top apps).
class RankList extends StatelessWidget {
  const RankList({super.key, required this.items, this.color = C.ion, this.format});
  final List<(String, double, Color?)> items;
  final Color color;
  final String Function(double)? format;
  @override
  Widget build(BuildContext context) {
    final maxV = items.fold<double>(0, (a, b) => math.max(a, b.$2));
    return Column(children: [
      for (final it in items)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(it.$1, style: T.body, overflow: TextOverflow.ellipsis)),
              Text(format?.call(it.$2) ?? it.$2.toStringAsFixed(0), style: T.mono),
            ]),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: maxV == 0 ? 0 : it.$2 / maxV,
                minHeight: 4,
                color: it.$3 ?? color,
                backgroundColor: C.surface3,
              ),
            ),
          ]),
        ),
    ]);
  }
}
