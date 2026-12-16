import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// Lightweight, dependency-free charts drawn with CustomPainter so the visual
/// language stays consistent across platforms. Data comes from the local
/// analytics engine; charts never invent values.

class BarSeriesChart extends StatelessWidget {
  const BarSeriesChart({super.key, required this.labels, required this.values, this.color = C.ion, this.height = 160, this.format, this.highlightLast = true});
  final List<String> labels;
  final List<double> values;
  final Color color;
  final double height;
  final String Function(double)? format;
  final bool highlightLast;

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<double>(0, math.max);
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
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: maxV == 0 ? 0.02 : math.max(0.02, values[i] / maxV * t),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(5),
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: (highlightLast && i == values.length - 1)
                                    ? [color.withValues(alpha: 0.55), color]
                                    : [color.withValues(alpha: 0.18), color.withValues(alpha: 0.45)],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(labels[i], style: T.label.copyWith(letterSpacing: 0.2, fontSize: 10), maxLines: 1, overflow: TextOverflow.clip),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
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
      ..strokeWidth = 14
      ..color = C.surface3);
    if (total == 0) return;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2 * t;
      if (sweep > 0.02) {
        canvas.drawArc(r, start + 0.02, sweep - 0.04, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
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
