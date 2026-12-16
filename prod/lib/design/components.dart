import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// Deep-space backdrop: static star field + two slow nebula glows.
class SpaceBackground extends StatelessWidget {
  const SpaceBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: C.void_),
      child: Stack(children: [
        const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _StarPainter()))),
        Positioned(
          top: -220,
          right: -160,
          child: _Glow(color: C.ion.withValues(alpha: 0.10), size: 560),
        ),
        Positioned(
          bottom: -260,
          left: -200,
          child: _Glow(color: C.nebula.withValues(alpha: 0.07), size: 620),
        ),
        Positioned.fill(child: child),
      ]),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
          ),
        ),
      );
}

class _StarPainter extends CustomPainter {
  const _StarPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(42);
    final p = Paint();
    final count = (size.width * size.height / 9000).clamp(40, 260).toInt();
    for (var i = 0; i < count; i++) {
      final o = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final r = rnd.nextDouble() * 0.9 + 0.2;
      p.color = Colors.white.withValues(alpha: rnd.nextDouble() * 0.35 + 0.05);
      canvas.drawCircle(o, r, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Base surface. Hairline border, soft inner gradient, optional accent edge.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(S.lg), this.onTap, this.accent, this.radius = R.lg});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? accent;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xE6121622), Color(0xE60B0E16)],
        ),
        border: Border.all(color: accent?.withValues(alpha: 0.35) ?? C.line),
        boxShadow: accent == null ? null : [BoxShadow(color: accent!.withValues(alpha: 0.10), blurRadius: 30, spreadRadius: -6)],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: br,
          onTap: onTap,
          hoverColor: Colors.white.withValues(alpha: 0.02),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

enum BtnKind { primary, ghost, danger, focus }

class Btn extends StatelessWidget {
  const Btn(this.label, {super.key, this.onPressed, this.icon, this.kind = BtnKind.primary, this.dense = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final BtnKind kind;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (kind) {
      BtnKind.primary => (C.text, C.void_, Colors.transparent),
      BtnKind.ghost => (Colors.transparent, C.text, C.lineStrong),
      BtnKind.danger => (C.flare.withValues(alpha: 0.12), C.flare, C.flare.withValues(alpha: 0.4)),
      BtnKind.focus => (C.plasma, C.void_, Colors.transparent),
    };
    final disabled = onPressed == null;
    return Opacity(
      opacity: disabled ? 0.4 : 1,
      child: Material(
        color: bg,
        shape: StadiumBorder(side: BorderSide(color: border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: dense ? 14 : 20, vertical: dense ? 8 : 12),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: dense ? 16 : 18, color: fg), const SizedBox(width: 8)],
              Text(label, style: T.h3.copyWith(color: fg, fontSize: dense ? 13 : 14.5)),
            ]),
          ),
        ),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color = C.textDim, this.selected = false, this.onTap, this.icon});
  final String text;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color.withValues(alpha: 0.16) : C.surface2,
      shape: StadiumBorder(side: BorderSide(color: selected ? color.withValues(alpha: 0.5) : C.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 14, color: selected ? color : C.textDim), const SizedBox(width: 6)],
            Text(text, style: T.small.copyWith(color: selected ? color : C.textDim)),
          ]),
        ),
      ),
    );
  }
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(), style: T.label.copyWith(color: color));
}

/// Page frame with a large title, optional actions and scrollable content.
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.title, this.eyebrow, this.actions = const [], required this.children, this.maxWidth = 1180, this.fab});
  final String title;
  final String? eyebrow;
  final List<Widget> actions;
  final List<Widget> children;
  final double maxWidth;
  final Widget? fab;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final pad = w < BP.compact ? S.lg : S.xxl;
    return Stack(children: [
      CustomScrollView(slivers: [
        SliverSafeArea(
          bottom: false,
          sliver: SliverPadding(
            padding: EdgeInsets.fromLTRB(pad, pad, pad, 120),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (eyebrow != null) ...[Eyebrow(eyebrow!), const SizedBox(height: 6)],
                          Text(title, style: w < BP.compact ? T.h1 : T.display),
                        ]),
                      ),
                      ...actions.map((a) => Padding(padding: const EdgeInsets.only(left: S.sm), child: a)),
                    ]),
                    const SizedBox(height: S.xl),
                    ...children,
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
      if (fab != null) Positioned(right: pad, bottom: pad + (w < BP.expanded ? 72 : 0), child: SafeArea(child: fab!)),
    ]);
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: S.xl, bottom: S.md),
        child: Row(children: [Expanded(child: Text(text, style: T.h2)), ?trailing]),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.hint, this.action});
  final IconData icon;
  final String title;
  final String? hint;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: S.xxl),
        child: Column(children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.lineStrong)),
            child: Icon(icon, color: C.textDim),
          ),
          const SizedBox(height: S.lg),
          Text(title, style: T.h3, textAlign: TextAlign.center),
          if (hint != null) ...[const SizedBox(height: 6), Text(hint!, style: T.bodyDim, textAlign: TextAlign.center)],
          if (action != null) ...[const SizedBox(height: S.lg), action!],
        ]),
      );
}

class Metric extends StatelessWidget {
  const Metric({super.key, required this.label, required this.value, this.sub, this.color = C.text});
  final String label;
  final String value;
  final String? sub;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Eyebrow(label),
        const SizedBox(height: 8),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: T.metric.copyWith(color: color))),
        if (sub != null) ...[const SizedBox(height: 4), Text(sub!, style: T.small)],
      ]);
}

/// Animated progress ring.
class Ring extends StatelessWidget {
  const Ring({super.key, required this.value, this.size = 56, this.stroke = 5, this.color = C.ion, this.child});
  final double value;
  final double size;
  final double stroke;
  final Color color;
  final Widget? child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1)),
        duration: M.slow,
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: RingPainter(v, color, stroke), child: Center(child: child)),
        ),
      );
}

class RingPainter extends CustomPainter {
  RingPainter(this.v, this.color, this.stroke, {this.track = C.surface3, this.glow = false});
  final double v;
  final Color color;
  final double stroke;
  final Color track;
  final bool glow;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2 + (glow ? 6 : 0));
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track);
    if (v <= 0) return;
    final sweep = math.pi * 2 * v;
    if (glow) {
      canvas.drawArc(r, -math.pi / 2, sweep, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke + 6
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    }
    canvas.drawArc(r, -math.pi / 2, sweep, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + math.pi * 2,
        transform: const GradientRotation(-math.pi / 2),
        colors: [color.withValues(alpha: 0.5), color],
        stops: [0, v.clamp(0.01, 1)],
      ).createShader(r));
  }

  @override
  bool shouldRepaint(RingPainter o) => o.v != v || o.color != color;
}

class Bar extends StatelessWidget {
  const Bar({super.key, required this.value, this.color = C.ion, this.height = 6});
  final double value;
  final Color color;
  final double height;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: SizedBox(
          height: height,
          child: Stack(children: [
            const Positioned.fill(child: ColoredBox(color: C.surface3)),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value.clamp(0, 1)),
              duration: M.slow,
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: v,
                heightFactor: 1,
                child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [color.withValues(alpha: 0.6), color]))),
              ),
            ),
          ]),
        ),
      );
}

/// Adaptive grid: lays children in N columns depending on width.
class AdaptiveGrid extends StatelessWidget {
  const AdaptiveGrid({super.key, required this.children, this.minTile = 300, this.gap = S.lg});
  final List<Widget> children;
  final double minTile;
  final double gap;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final cols = math.max(1, math.min(children.length, ((c.maxWidth + gap) / (minTile + gap)).floor()));
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(spacing: gap, runSpacing: gap, children: [for (final ch in children) SizedBox(width: w, child: ch)]);
      });
}

Future<String?> promptText(BuildContext context, {required String title, String initial = '', String hint = '', bool multiline = false}) {
  final ctrl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: T.h2),
      content: SizedBox(
        width: 420,
        child: TextField(
          controller: ctrl,
          autofocus: true,
          minLines: multiline ? 3 : 1,
          maxLines: multiline ? 8 : 1,
          decoration: InputDecoration(hintText: hint),
          onSubmitted: multiline ? null : (v) => Navigator.pop(ctx, v.trim()),
        ),
      ),
      actions: [
        Btn('Отмена', kind: BtnKind.ghost, dense: true, onPressed: () => Navigator.pop(ctx)),
        Btn('Готово', dense: true, onPressed: () => Navigator.pop(ctx, ctrl.text.trim())),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext context, String title, String body, {String ok = 'Подтвердить', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: T.h2),
      content: Text(body, style: T.bodyDim),
      actions: [
        Btn('Отмена', kind: BtnKind.ghost, dense: true, onPressed: () => Navigator.pop(ctx, false)),
        Btn(ok, kind: danger ? BtnKind.danger : BtnKind.primary, dense: true, onPressed: () => Navigator.pop(ctx, true)),
      ],
    ),
  );
  return r ?? false;
}

void toast(BuildContext context, String msg) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(msg)));

/// Small icon + text pair for metadata lines. Icons instead of emoji/symbols:
/// glyph coverage differs between Android, Windows and iOS system fonts.
class IconLabel extends StatelessWidget {
  const IconLabel(this.icon, this.text, {super.key, this.color, this.style});
  final IconData icon;
  final String text;
  final Color? color;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) {
    final st = style ?? T.small;
    final c = color ?? st.color ?? C.textDim;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: (st.fontSize ?? 12) + 1, color: c),
      const SizedBox(width: 4),
      Flexible(child: Text(text, style: st.copyWith(color: c), maxLines: 1, overflow: TextOverflow.ellipsis)),
    ]);
  }
}
