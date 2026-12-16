import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

// ─────────────────────────────────────────────────────────────── Backdrop

/// SIGNAL ground: graphite with a faint 96 px hairline grid and one warm
/// light at the top right. Static, painted once.
class SignalBackground extends StatelessWidget {
  const SignalBackground({super.key, required this.child, this.grid = 96, this.light = C.ember});
  final Widget child;
  final double grid;
  final Color light;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(color: C.ground),
        child: Stack(children: [
          Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _GridPainter(grid)))),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.75, -1.15),
                    radius: 0.9,
                    colors: [light.withValues(alpha: 0.10), light.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(child: child),
        ]),
      );
}

class _GridPainter extends CustomPainter {
  const _GridPainter(this.step);
  final double step;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0x06FFFFFF);
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 1, size.height), p);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), p);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter o) => o.step != step;
}

// ─────────────────────────────────────────────────────────────── Surfaces

/// Base card: graphite panel, hairline border, 1 px inner top highlight.
/// [crosshairs] marks the corners like an instrument plate (hero cards only).
/// [glow] adds one coloured light (radial wash + border tint).
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(S.lg + 4),
    this.onTap,
    this.accent,
    this.radius = R.lg,
    this.crosshairs = false,
    this.glow,
    this.glowAt = const Alignment(0, -0.2),
    this.color = C.panel,
    this.semanticLabel,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  /// Tints the border and adds a soft shadow (selection, "waiting for you").
  final Color? accent;
  final double radius;
  final bool crosshairs;
  final Color? glow;
  final Alignment glowAt;
  final Color color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    Widget body = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        color: color,
        gradient: glow == null
            ? null
            : RadialGradient(center: glowAt, radius: 0.85, colors: [glow!.withValues(alpha: 0.13), glow!.withValues(alpha: 0.0)]),
        border: Border.all(color: accent?.withValues(alpha: 0.45) ?? C.line),
      ),
      child: DecoratedBox(
        // Inner top highlight.
        decoration: BoxDecoration(
          borderRadius: br,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment(0, -0.92),
            colors: [Color(0x0AFFFFFF), Color(0x00FFFFFF)],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: br,
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
    // Opaque base under the (possibly translucent) gradient; the accent
    // shadow lives here so it never shows through the panel.
    if (glow != null || accent != null) {
      body = DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: br, boxShadow: accent == null ? null : Fx.glow(accent!, blur: 50, spread: -24, alpha: 0.6)), child: body);
    }
    if (semanticLabel != null) body = Semantics(container: true, label: semanticLabel, child: body);
    if (!crosshairs) return body;
    return Stack(clipBehavior: Clip.none, children: [
      body,
      for (final a in const [Alignment.topLeft, Alignment.topRight, Alignment.bottomLeft, Alignment.bottomRight])
        Positioned(
          left: a.x < 0 ? -6 : null,
          right: a.x > 0 ? -6 : null,
          top: a.y < 0 ? -6 : null,
          bottom: a.y > 0 ? -6 : null,
          child: const IgnorePointer(child: CustomPaint(size: Size(11, 11), painter: _CrossPainter())),
        ),
    ]);
  }
}

class _CrossPainter extends CustomPainter {
  const _CrossPainter();
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = const Color(0x59FFFFFF)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(s.width / 2, 0), Offset(s.width / 2, s.height), p);
    canvas.drawLine(Offset(0, s.height / 2), Offset(s.width, s.height / 2), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

/// Hairline divider between list rows.
class Hairline extends StatelessWidget {
  const Hairline({super.key, this.soft = true});
  final bool soft;
  @override
  Widget build(BuildContext context) => Container(height: 1, color: soft ? C.lineSoft : C.line);
}

// ─────────────────────────────────────────────────────────────── Buttons

enum BtnKind { primary, ghost, danger, focus, quiet }

/// SIGNAL button. Primary: ember pill with the icon in a dark circle at the
/// end. Ghost: hairline outline pill. Quiet: text only. One primary per view.
class Btn extends StatelessWidget {
  const Btn(this.label, {super.key, this.onPressed, this.icon, this.kind = BtnKind.primary, this.dense = false, this.expand = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final BtnKind kind;
  final bool dense;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final h = dense ? 38.0 : 44.0;
    final disabled = onPressed == null;
    final primary = kind == BtnKind.primary || kind == BtnKind.focus;
    final (bg, fg, border) = switch (kind) {
      BtnKind.primary => (C.ember, C.emberInk, Colors.transparent),
      BtnKind.focus => (C.ember, C.emberInk, Colors.transparent),
      BtnKind.ghost => (Colors.transparent, C.text, const Color(0x2EFFFFFF)),
      BtnKind.danger => (C.rose.withValues(alpha: 0.10), C.rose, C.rose.withValues(alpha: 0.45)),
      BtnKind.quiet => (Colors.transparent, C.textSoft, Colors.transparent),
    };
    final text = Text(label,
        style: T.button.copyWith(color: fg, fontSize: dense ? 13 : 14), maxLines: 1, overflow: TextOverflow.ellipsis);
    final children = primary
        ? <Widget>[
            Flexible(child: text),
            SizedBox(width: dense ? 10 : 12),
            Container(
              width: h - 12,
              height: h - 12,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x2E000000)),
              child: Icon(icon ?? Icons.arrow_forward, size: dense ? 15 : 16, color: fg),
            ),
          ]
        : <Widget>[
            if (icon != null) ...[Icon(icon, size: dense ? 15 : 16, color: fg), const SizedBox(width: 8)],
            Flexible(child: text),
          ];
    return Semantics(
      button: true,
      enabled: !disabled,
      child: Opacity(
        opacity: disabled ? 0.4 : 1,
        child: Container(
          decoration: primary && !disabled
              ? BoxDecoration(borderRadius: BorderRadius.circular(R.pill), boxShadow: Fx.glow(C.ember, blur: 28, spread: -12, alpha: 0.7))
              : null,
          child: Material(
            color: bg,
            shape: StadiumBorder(side: BorderSide(color: border)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: h),
                child: Padding(
                  padding: primary
                      ? EdgeInsets.only(left: dense ? 16 : 20, right: 6)
                      : EdgeInsets.symmetric(horizontal: kind == BtnKind.quiet ? 10 : (dense ? 14 : 18)),
                  child: Row(
                    mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                    mainAxisAlignment: expand && primary ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
                    children: children,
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

/// Circular hairline icon button (40 px, 44 px hit area by default).
class RoundIconBtn extends StatelessWidget {
  const RoundIconBtn(this.icon, {super.key, required this.tooltip, this.onTap, this.size = 40, this.color, this.filled = false});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final double size;
  final Color? color;
  final bool filled;
  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          label: tooltip,
          child: SizedBox(
            width: math.max(size, 44),
            height: math.max(size, 44),
            child: Center(
              child: Material(
                color: filled ? C.ember : Colors.transparent,
                shape: CircleBorder(side: BorderSide(color: filled ? Colors.transparent : const Color(0x24FFFFFF))),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: SizedBox(
                    width: size,
                    height: size,
                    child: Icon(icon, size: size * 0.43, color: filled ? C.emberInk : (color ?? C.textSoft)),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────── Chips & labels

/// Pill chip. Selected = ember outline + 13% ember fill. A non-interactive
/// [Tag] with a [color] is a status label (mono, hairline).
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color = C.textDim, this.selected = false, this.onTap, this.icon});
  final String text;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    if (onTap == null && !selected) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(R.xs), border: Border.all(color: color == C.textDim ? const Color(0x1FFFFFFF) : color.withValues(alpha: 0.45))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12, color: color), const SizedBox(width: 6)],
          Flexible(child: Text(text.toUpperCase(), style: T.label.copyWith(color: color == C.textDim ? C.textSoft : color, fontSize: 9.5), maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
      );
    }
    final accent = color == C.textDim ? C.ember : color;
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Material(
        color: selected ? accent.withValues(alpha: 0.13) : Colors.transparent,
        shape: StadiumBorder(side: BorderSide(color: selected ? accent : const Color(0x1FFFFFFF))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 34),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 14, color: selected ? C.text : C.textDim), const SizedBox(width: 6)],
                Flexible(child: Text(text, style: T.small.copyWith(color: selected ? C.text : const Color(0xFFA3A6AE), fontWeight: FontWeight.w500, fontVariations: const [FontVariation('wght', 500)]), maxLines: 1, overflow: TextOverflow.ellipsis)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mono annotation: "02 / ПЛАН И ФАКТ". [idx] is set in ember.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color, this.idx, this.size});
  final String text;
  final Color? color;
  final String? idx;
  final double? size;
  @override
  Widget build(BuildContext context) {
    final st = T.label.copyWith(color: color, fontSize: size);
    if (idx == null) return Text(text.toUpperCase(), style: st, maxLines: 2, overflow: TextOverflow.ellipsis);
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: idx, style: st.copyWith(color: C.ember)),
        TextSpan(text: '  /  ', style: st.copyWith(color: C.textMute)),
        TextSpan(text: text.toUpperCase()),
      ]),
      style: st,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// "[ ЛОКАЛЬНО · AES-256 ]".
class Bracket extends StatelessWidget {
  const Bracket(this.text, {super.key, this.color = C.textDim});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Text('[ ${text.toUpperCase()} ]', style: T.label.copyWith(color: color), maxLines: 1, overflow: TextOverflow.ellipsis);
}

/// Small glowing status dot.
class SignalDot extends StatelessWidget {
  const SignalDot({super.key, this.color = C.ember, this.size = 6});
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color, boxShadow: Fx.dot(color)),
      );
}

// ─────────────────────────────────────────────────────────────── Page frame

/// Page scaffold: mono eyebrow with section index, Unbounded capitals title,
/// optional subtitle and actions that wrap on narrow screens.
class PageFrame extends StatelessWidget {
  const PageFrame({
    super.key,
    required this.title,
    this.eyebrow,
    this.idx,
    this.subtitle,
    this.leading,
    this.actions = const [],
    required this.children,
    this.maxWidth = 1180,
    this.fab,
    this.controller,
  });
  final String title;
  final String? eyebrow;
  final String? idx;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final List<Widget> children;
  final double maxWidth;
  final Widget? fab;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final compact = w < BP.compact;
    final pad = compact ? 18.0 : (w < BP.expanded ? S.xxl : S.page);
    final heading = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (leading != null) ...[leading!, const SizedBox(height: S.lg)],
      if (eyebrow != null) ...[Eyebrow(eyebrow!, idx: idx, size: compact ? 9.5 : null), SizedBox(height: compact ? 10 : 14)],
      Text(upper(title), style: compact ? T.displayM : T.display),
      if (subtitle != null) ...[const SizedBox(height: 12), Text(subtitle!, style: T.bodyDim)],
    ]);
    return Stack(children: [
      CustomScrollView(controller: controller, slivers: [
        SliverSafeArea(
          bottom: false,
          sliver: SliverPadding(
            padding: EdgeInsets.fromLTRB(pad, compact ? 20 : 8, pad, 132),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (actions.isEmpty)
                      heading
                    else if (compact && actions.length > 1)
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        heading,
                        const SizedBox(height: S.lg),
                        Wrap(spacing: S.sm, runSpacing: S.sm, children: actions),
                      ])
                    else
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.end,
                        runSpacing: S.lg,
                        spacing: S.lg,
                        children: [
                          ConstrainedBox(constraints: BoxConstraints(maxWidth: compact ? w - 2 * pad - 60 : 760), child: heading),
                          Wrap(spacing: S.sm, runSpacing: S.sm, crossAxisAlignment: WrapCrossAlignment.center, children: actions),
                        ],
                      ),
                    SizedBox(height: compact ? 20 : 28),
                    ...children,
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
      if (fab != null) Positioned(right: pad, bottom: pad + (w < BP.expanded ? 96 : 0), child: SafeArea(child: fab!)),
    ]);
  }
}

/// Section header: "A / ЦЕЛИ ──────── 2".
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.idx});
  final String text;
  final Widget? trailing;
  final String? idx;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: S.xl, bottom: S.md),
        child: LayoutBuilder(
          builder: (context, c) => Row(children: [
          ConstrainedBox(constraints: BoxConstraints(maxWidth: c.maxWidth * 0.72), child: Eyebrow(text, idx: idx ?? '—')),
          const SizedBox(width: S.md),
          const Expanded(child: Hairline(soft: false)),
          if (trailing != null) ...[const SizedBox(width: S.md), trailing!],
        ]),
        ),
      );
}

/// Card header: "02  Сегодня ............ 2 / 6  (↗)".
class CardHeader extends StatelessWidget {
  const CardHeader(this.title, {super.key, this.idx, this.trailing, this.onOpen, this.openLabel});
  final String title;
  final String? idx;
  final Widget? trailing;
  final VoidCallback? onOpen;
  final String? openLabel;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: S.md),
        child: Row(children: [
          if (idx != null) ...[Text(idx!, style: T.label.copyWith(color: C.ember)), const SizedBox(width: S.md)],
          Expanded(child: Text(title, style: T.h2, maxLines: 2, overflow: TextOverflow.ellipsis)),
          if (trailing != null) ...[const SizedBox(width: S.sm), trailing!],
          if (onOpen != null) ...[const SizedBox(width: S.xs), RoundIconBtn(Icons.north_east, tooltip: openLabel ?? 'Открыть: $title', onTap: onOpen, size: 32)],
        ]),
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
        padding: const EdgeInsets.symmetric(vertical: S.xxl, horizontal: S.lg),
        child: Column(children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.lineStrong)),
            child: Icon(icon, color: C.textSoft, size: 22),
          ),
          const SizedBox(height: S.lg),
          Text(title, style: T.h3, textAlign: TextAlign.center),
          if (hint != null) ...[const SizedBox(height: 6), Text(hint!, style: T.bodyDim, textAlign: TextAlign.center)],
          if (action != null) ...[const SizedBox(height: S.lg), action!],
        ]),
      );
}

/// KPI: mono label, Unbounded figure, caption.
class Metric extends StatelessWidget {
  const Metric({super.key, required this.label, required this.value, this.sub, this.color = C.text});
  final String label;
  final String value;
  final String? sub;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Eyebrow(label),
        const SizedBox(height: 14),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: T.metric.copyWith(color: color))),
        if (sub != null) ...[const SizedBox(height: 8), Text(sub!, style: T.small, maxLines: 2, overflow: TextOverflow.ellipsis)],
      ]);
}

// ─────────────────────────────────────────────────────────────── Data marks

/// Animated progress ring.
class Ring extends StatelessWidget {
  const Ring({super.key, required this.value, this.size = 56, this.stroke = 2, this.color = C.ember, this.child});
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
  RingPainter(this.v, this.color, this.stroke, {this.track = const Color(0x14FFFFFF), this.glow = false, this.ticks = 0});
  final double v;
  final Color color;
  final double stroke;
  final Color track;
  final bool glow;
  /// Number of hairline ticks drawn outside the ring (instrument dial).
  final int ticks;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final inset = ticks > 0 ? 12.0 : 0.0;
    final r = rect.deflate(stroke / 2 + inset + (glow ? 2 : 0));
    final c = rect.center;
    if (ticks > 0) {
      final outer = size.width / 2 - 1;
      for (var i = 0; i < ticks; i++) {
        final major = i % 5 == 0;
        final a = -math.pi / 2 + i * 2 * math.pi / ticks;
        final len = major ? 7.0 : 4.0;
        final p = Paint()
          ..color = Colors.white.withValues(alpha: major ? 0.22 : 0.10)
          ..strokeWidth = 1;
        canvas.drawLine(c + Offset(math.cos(a), math.sin(a)) * outer, c + Offset(math.cos(a), math.sin(a)) * (outer - len), p);
      }
    }
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track);
    if (v <= 0) return;
    final sweep = math.pi * 2 * v.clamp(0, 1);
    if (glow) {
      canvas.drawArc(r, -math.pi / 2, sweep, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke + 4
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }
    canvas.drawArc(r, -math.pi / 2, sweep, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color);
  }

  @override
  bool shouldRepaint(RingPainter o) => o.v != v || o.color != color || o.ticks != ticks;
}

/// Thin progress bar with a soft glow.
class Bar extends StatelessWidget {
  const Bar({super.key, required this.value, this.color = C.ember, this.height = 3});
  final double value;
  final Color color;
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(color: const Color(0x12FFFFFF), borderRadius: BorderRadius.circular(height)))),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.clamp(0, 1)),
            duration: M.slow,
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: math.max(v, value > 0 ? 0.012 : 0),
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(height),
                  boxShadow: [BoxShadow(color: color.withValues(alpha: 0.7), blurRadius: 10)],
                ),
              ),
            ),
          ),
        ]),
      );
}

/// Dot-matrix glyphs (5×7) for timers and figures — the SIGNAL signature.
class DotMatrix extends StatelessWidget {
  const DotMatrix(this.text, {super.key, this.dot = 6, this.gap = 3, this.color = C.ember, this.off = const Color(0x09FFFFFF), this.glow = true, this.semanticsLabel});
  final String text;
  final double dot;
  final double gap;
  final Color color;
  final Color off;
  final bool glow;
  final String? semanticsLabel;

  static const _g = <String, String>{
    '0': '01110 10001 10011 10101 11001 10001 01110',
    '1': '00100 01100 00100 00100 00100 00100 01110',
    '2': '01110 10001 00001 00010 00100 01000 11111',
    '3': '11110 00001 00001 01110 00001 00001 11110',
    '4': '00010 00110 01010 10010 11111 00010 00010',
    '5': '11111 10000 11110 00001 00001 10001 01110',
    '6': '00110 01000 10000 11110 10001 10001 01110',
    '7': '11111 00001 00010 00100 01000 01000 01000',
    '8': '01110 10001 10001 01110 10001 10001 01110',
    '9': '01110 10001 10001 01111 00001 00010 01100',
    ':': '0 0 1 0 1 0 0',
    '.': '0 0 0 0 0 0 1',
    ' ': '00 00 00 00 00 00 00',
    '-': '000 000 000 111 000 000 000',
    '%': '11001 11010 00010 00100 01000 01011 10011',
    'P': '11110 10001 10001 11110 10000 10000 10000',
    'R': '11110 10001 10001 11110 10100 10010 10001',
    'O': '01110 10001 10001 10001 10001 10001 01110',
    'D': '11100 10010 10001 10001 10001 10010 11100',
  };

  static Size measure(String text, double dot, double gap) {
    final step = dot + gap;
    var w = 0.0;
    for (final ch in text.split('')) {
      final rows = (_g[ch] ?? _g[' ']!).split(' ');
      w += rows.first.length * step + step;
    }
    return Size(math.max(0, w - step - gap), 7 * step - gap);
  }

  @override
  Widget build(BuildContext context) {
    final size = measure(text, dot, gap);
    return Semantics(
      label: semanticsLabel ?? text,
      excludeSemantics: true,
      child: CustomPaint(size: size, painter: _DotPainter(text, dot, gap, color, off, glow)),
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.text, this.dot, this.gap, this.color, this.off, this.glow);
  final String text;
  final double dot, gap;
  final Color color, off;
  final bool glow;
  @override
  void paint(Canvas canvas, Size size) {
    final step = dot + gap;
    final on = <Offset>[];
    final offs = <Offset>[];
    var x = 0.0;
    for (final ch in text.split('')) {
      final rows = (DotMatrix._g[ch] ?? DotMatrix._g[' ']!).split(' ');
      for (var r = 0; r < rows.length; r++) {
        for (var c = 0; c < rows[r].length; c++) {
          final o = Offset(x + c * step + dot / 2, r * step + dot / 2);
          (rows[r][c] == '1' ? on : offs).add(o);
        }
      }
      x += rows.first.length * step + step;
    }
    final pOff = Paint()..color = off;
    for (final o in offs) {
      canvas.drawCircle(o, dot / 2, pOff);
    }
    if (glow) {
      final g = Paint()
        ..color = color.withValues(alpha: 0.45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, dot * 0.9);
      for (final o in on) {
        canvas.drawCircle(o, dot / 2, g);
      }
    }
    final p = Paint()..color = color;
    for (final o in on) {
      canvas.drawCircle(o, dot / 2, p);
    }
  }

  @override
  bool shouldRepaint(_DotPainter o) => o.text != text || o.color != color;
}

/// The Focus dial: cold light behind a ticked ring and a dot-matrix figure.
class FocusDial extends StatelessWidget {
  const FocusDial({super.key, required this.size, required this.progress, required this.text, this.caption, this.color = C.ice, this.dot, this.label});
  final double size;
  final double progress;
  final String text;
  final String? caption;
  final Color color;
  final double? dot;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final measureDot = dot ?? _fitDot(text, size * 0.62);
    return Semantics(
      label: label ?? text,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
          Positioned(
            left: -size * 0.18,
            right: -size * 0.18,
            top: -size * 0.18,
            bottom: -size * 0.18,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [color.withValues(alpha: 0.26), color.withValues(alpha: 0.07), color.withValues(alpha: 0)], stops: const [0, 0.45, 1]),
                ),
              ),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progress.clamp(0, 1)),
            duration: M.base,
            builder: (_, v, _) => CustomPaint(size: Size.square(size), painter: RingPainter(v, color, 3, glow: true, ticks: 60)),
          ),
          Column(mainAxisSize: MainAxisSize.min, children: [
            ExcludeSemantics(child: DotMatrix(text, dot: measureDot, gap: measureDot * 0.45, color: color, off: const Color(0x0DFFFFFF))),
            if (caption != null) ...[
              SizedBox(height: size * 0.05),
              Text(caption!.toUpperCase(), style: T.label.copyWith(color: color.withValues(alpha: 0.85))),
            ],
          ]),
        ]),
      ),
    );
  }

  static double _fitDot(String text, double width) {
    final unit = DotMatrix.measure(text, 1, 0.45).width;
    return (width / unit).clamp(2.0, 12.0);
  }
}

/// PROD mark: dot-matrix "P".
class ProdMark extends StatelessWidget {
  const ProdMark({super.key, this.size = 20});
  final double size;
  @override
  Widget build(BuildContext context) => DotMatrix('P', dot: size / 7 * 0.62, gap: size / 7 * 0.38, semanticsLabel: 'PROD');
}

/// Wordmark: P mark + tracked PROD.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 20, this.showVersion});
  final double size;
  final String? showVersion;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        ProdMark(size: size),
        SizedBox(width: size * 0.6),
        Text('PROD', style: TextStyle(fontFamily: Fonts.display, fontWeight: FontWeight.w400, fontSize: size * 0.75, letterSpacing: size * 0.25, color: C.text)),
      ]);
}

/// Task / habit check — 40 px hit area, ring coloured by priority or state.
enum CheckState { normal, mid, high, overdue, done }

class CheckDot extends StatelessWidget {
  const CheckDot({super.key, required this.state, required this.onTap, required this.label, this.size = 20});
  final CheckState state;
  final VoidCallback? onTap;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final done = state == CheckState.done;
    final ring = switch (state) {
      CheckState.high => C.ember,
      CheckState.overdue => C.rose,
      CheckState.mid => C.textSoft,
      CheckState.done => C.mint,
      CheckState.normal => C.textFaint,
    };
    return Semantics(
      button: true,
      checked: done,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: AnimatedContainer(
              duration: M.fast,
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? C.mint.withValues(alpha: 0.18) : Colors.transparent,
                border: Border.all(color: ring, width: 1.5),
              ),
              child: done ? Icon(Icons.check, size: size * 0.6, color: C.mint) : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Segmented pill control (День / Неделя / Месяц).
class Segmented<V> extends StatelessWidget {
  const Segmented({super.key, required this.items, required this.value, required this.onChanged, this.dense = false});
  final List<(V, String)> items;
  final V value;
  final ValueChanged<V> onChanged;
  final bool dense;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: C.sunken, borderRadius: BorderRadius.circular(R.pill), border: Border.all(color: const Color(0x1AFFFFFF))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final (v, l) in items)
            Semantics(
              button: true,
              selected: v == value,
              child: Material(
                color: v == value ? C.text : Colors.transparent,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onChanged(v),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: dense ? 30 : 34),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: dense ? 11 : 14, vertical: 7),
                      child: Center(
                        widthFactor: 1,
                        child: Text(l, style: T.small.copyWith(color: v == value ? const Color(0xFF0B0B0D) : const Color(0xFFA3A6AE), fontWeight: FontWeight.w500, fontVariations: const [FontVariation('wght', 500)])),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );
}

/// SIGNAL value picker: a row of LED segments, lit up to the value.
/// Drag or tap to set; arrow keys and screen-reader increase/decrease work.
class LedSlider extends StatelessWidget {
  const LedSlider({super.key, required this.label, required this.value, required this.min, required this.max, this.step = 1, required this.onChanged, this.unit = 'мин', this.color = C.ember});
  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;
  final String unit;
  final Color color;

  int _clamp(int v) => (((v - min) / step).round() * step + min).clamp(min, max);

  @override
  Widget build(BuildContext context) {
    void setFrom(double dx, double width) => onChanged(_clamp((min + (dx / width).clamp(0.0, 1.0) * (max - min)).round()));
    return Semantics(
      slider: true,
      label: label,
      value: '$value $unit',
      increasedValue: '${_clamp(value + step)} $unit',
      decreasedValue: '${_clamp(value - step)} $unit',
      onIncrease: () => onChanged(_clamp(value + step)),
      onDecrease: () => onChanged(_clamp(value - step)),
      child: FocusableActionDetector(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.arrowRight): _Step(1),
          SingleActivator(LogicalKeyboardKey.arrowUp): _Step(1),
          SingleActivator(LogicalKeyboardKey.arrowLeft): _Step(-1),
          SingleActivator(LogicalKeyboardKey.arrowDown): _Step(-1),
        },
        actions: {_Step: CallbackAction<_Step>(onInvoke: (i) => onChanged(_clamp(value + i.d * step)))},
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(label, style: T.body)),
            Text('$value ${unit.toUpperCase()}', style: T.label.copyWith(color: C.text)),
          ]),
          const SizedBox(height: 10),
          LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => setFrom(d.localPosition.dx, w),
              onHorizontalDragUpdate: (d) => setFrom(d.localPosition.dx, w),
              child: SizedBox(
                height: 24,
                child: CustomPaint(painter: _LedTrack((value - min) / math.max(1, max - min), color)),
              ),
            );
          }),
        ]),
      ),
    );
  }
}

class _Step extends Intent {
  const _Step(this.d);
  final int d;
}

class _LedTrack extends CustomPainter {
  _LedTrack(this.v, this.color);
  final double v;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    const gap = 3.0;
    final n = math.max(8, ((size.width + gap) / (8 + gap)).floor());
    final w = (size.width - gap * (n - 1)) / n;
    final on = math.max(1, (v * n).ceil());
    final mid = size.height / 2;
    for (var k = 0; k < n; k++) {
      final lit = k < on;
      final h = lit ? 8.0 : 5.0;
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(k * (w + gap), mid - h / 2, w, h), const Radius.circular(1.5));
      if (lit) canvas.drawRRect(r.inflate(1), Paint()..color = color.withValues(alpha: 0.35)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      canvas.drawRRect(r, Paint()..color = lit ? color : const Color(0x1AFFFFFF));
    }
  }

  @override
  bool shouldRepaint(_LedTrack o) => o.v != v || o.color != color;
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

/// Masonry: each child drops into the column (or pair of columns for
/// span 2) whose bottom is highest, so cards of different heights pack
/// without holes — the SIGNAL dashboard composition. Heights are measured,
/// not estimated.
class Masonry extends MultiChildRenderObjectWidget {
  const Masonry({super.key, required this.columns, this.gap = S.lg, required super.children});
  final int columns;
  final double gap;
  @override
  RenderMasonry createRenderObject(BuildContext context) => RenderMasonry(columns: columns, gap: gap);
  @override
  void updateRenderObject(BuildContext context, RenderMasonry r) => r
    ..columns = columns
    ..gap = gap;
}

/// Wraps a [Masonry] child to give it a column span.
class MasonrySpan extends ParentDataWidget<MasonryParentData> {
  const MasonrySpan({super.key, required this.span, required super.child});
  final int span;
  @override
  void applyParentData(RenderObject renderObject) {
    final pd = renderObject.parentData! as MasonryParentData;
    if (pd.span != span) {
      pd.span = span;
      renderObject.parent?.markNeedsLayout();
    }
  }

  @override
  Type get debugTypicalAncestorWidgetClass => Masonry;
}

class MasonryParentData extends ContainerBoxParentData<RenderBox> {
  int span = 1;
}

class RenderMasonry extends RenderBox with ContainerRenderObjectMixin<RenderBox, MasonryParentData>, RenderBoxContainerDefaultsMixin<RenderBox, MasonryParentData> {
  RenderMasonry({required int columns, required double gap})
      : _columns = columns,
        _gap = gap;
  int _columns;
  double _gap;
  set columns(int v) {
    if (v == _columns) return;
    _columns = v;
    markNeedsLayout();
  }

  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! MasonryParentData) child.parentData = MasonryParentData();
  }

  @override
  void performLayout() {
    final cols = math.max(1, _columns);
    final w = constraints.maxWidth;
    final unit = (w - _gap * (cols - 1)) / cols;
    final tops = List<double>.filled(cols, 0);
    var child = firstChild;
    while (child != null) {
      final pd = child.parentData! as MasonryParentData;
      final span = pd.span.clamp(1, cols);
      var best = 0;
      var bestTop = double.infinity;
      for (var c = 0; c + span <= cols; c++) {
        var top = 0.0;
        for (var k = c; k < c + span; k++) {
          top = math.max(top, tops[k]);
        }
        if (top < bestTop - 0.5) {
          bestTop = top;
          best = c;
        }
      }
      child.layout(BoxConstraints.tightFor(width: unit * span + _gap * (span - 1)), parentUsesSize: true);
      pd.offset = Offset(best * (unit + _gap), bestTop);
      for (var k = best; k < best + span; k++) {
        tops[k] = bestTop + child.size.height + _gap;
      }
      child = pd.nextSibling;
    }
    final h = math.max(0.0, tops.fold<double>(0, math.max) - (childCount == 0 ? 0 : _gap));
    size = constraints.constrain(Size(w, h));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => defaultHitTestChildren(result, position: position);
}

// ─────────────────────────────────────────────────────────────── Dialogs

/// Dialog shell in SIGNAL: index eyebrow, capitals title, crosshairs.
Future<R0?> showSignalDialog<R0>(BuildContext context, {required String title, String eyebrow = 'Новая запись', required Widget Function(BuildContext) body, List<Widget> Function(BuildContext)? actions, double width = 440}) {
  return showDialog<R0>(
    context: context,
    builder: (ctx) => AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(28, 26, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(28, 18, 28, 8),
      actionsPadding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
      title: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Eyebrow(eyebrow, idx: '+'),
            const SizedBox(height: 10),
            Text(upper(title), style: T.h1.copyWith(fontSize: 22)),
          ]),
        ),
        RoundIconBtn(Icons.close, tooltip: 'Закрыть', onTap: () => Navigator.pop(ctx)),
      ]),
      content: SizedBox(width: width, child: SingleChildScrollView(child: body(ctx))),
      actions: actions?.call(ctx),
    ),
  );
}

Future<String?> promptText(BuildContext context, {required String title, String initial = '', String hint = '', bool multiline = false}) {
  final ctrl = TextEditingController(text: initial);
  return showSignalDialog<String>(
    context,
    title: title,
    eyebrow: initial.isEmpty ? 'Новая запись' : 'Изменение',
    body: (ctx) => TextField(
      controller: ctrl,
      autofocus: true,
      minLines: multiline ? 3 : 1,
      maxLines: multiline ? 8 : 1,
      decoration: InputDecoration(hintText: hint),
      onSubmitted: multiline ? null : (v) => Navigator.pop(ctx, v.trim()),
    ),
    actions: (ctx) => [
      Btn('Отмена', kind: BtnKind.ghost, dense: true, onPressed: () => Navigator.pop(ctx)),
      Btn('Готово', dense: true, icon: Icons.check, onPressed: () => Navigator.pop(ctx, ctrl.text.trim())),
    ],
  );
}

Future<bool> confirm(BuildContext context, String title, String body, {String ok = 'Подтвердить', bool danger = false}) async {
  final r = await showSignalDialog<bool>(
    context,
    title: title,
    eyebrow: danger ? 'Внимание' : 'Подтверждение',
    width: 400,
    body: (ctx) => Text(body, style: T.bodySoft),
    actions: (ctx) => [
      Btn('Отмена', kind: BtnKind.ghost, dense: true, onPressed: () => Navigator.pop(ctx, false)),
      Btn(ok, kind: danger ? BtnKind.danger : BtnKind.primary, dense: true, icon: Icons.check, onPressed: () => Navigator.pop(ctx, true)),
    ],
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
