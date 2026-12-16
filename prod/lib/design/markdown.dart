import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// Minimal Markdown renderer for Product replies and note previews:
/// headings, bullet/numbered lists, checkboxes, quotes, code blocks,
/// **bold**, *italic*, `code` and [[wiki links]].
class Md extends StatelessWidget {
  const Md(this.text, {super.key, this.onLink, this.base});
  final String text;
  final void Function(String title)? onLink;
  final TextStyle? base;

  @override
  Widget build(BuildContext context) {
    final b = base ?? T.body;
    final lines = text.split('\n');
    final out = <Widget>[];
    var inCode = false;
    final code = StringBuffer();
    for (final raw in lines) {
      final l = raw.trimRight();
      if (l.trimLeft().startsWith('```')) {
        if (inCode) {
          out.add(Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.all(S.md),
            decoration: BoxDecoration(color: C.surface2, borderRadius: BorderRadius.circular(R.sm), border: Border.all(color: C.line)),
            child: SelectableText(code.toString().trimRight(), style: T.mono.copyWith(color: C.text)),
          ));
          code.clear();
        }
        inCode = !inCode;
        continue;
      }
      if (inCode) {
        code.writeln(raw);
        continue;
      }
      if (l.isEmpty) {
        out.add(const SizedBox(height: 8));
        continue;
      }
      final h = RegExp(r'^(#{1,4})\s+(.*)').firstMatch(l);
      if (h != null) {
        final lvl = h.group(1)!.length;
        out.add(Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text.rich(_inline(h.group(2)!, (lvl == 1 ? T.h1 : lvl == 2 ? T.h2 : T.h3))),
        ));
        continue;
      }
      final cb = RegExp(r'^\s*[-*]\s+\[( |x|X)\]\s+(.*)').firstMatch(l);
      if (cb != null) {
        final done = cb.group(1)!.toLowerCase() == 'x';
        out.add(_row(Icon(done ? Icons.check_box : Icons.check_box_outline_blank, size: 16, color: done ? C.aurora : C.textDim), cb.group(2)!, b));
        continue;
      }
      final bl = RegExp(r'^(\s*)[-*•]\s+(.*)').firstMatch(l);
      if (bl != null) {
        out.add(Padding(
          padding: EdgeInsets.only(left: bl.group(1)!.length * 6.0),
          child: _row(const Padding(padding: EdgeInsets.only(top: 8), child: CircleAvatar(radius: 2.5, backgroundColor: C.ion)), bl.group(2)!, b),
        ));
        continue;
      }
      final nl = RegExp(r'^\s*(\d+)[.)]\s+(.*)').firstMatch(l);
      if (nl != null) {
        out.add(_row(Text('${nl.group(1)}.', style: T.mono.copyWith(color: C.ion)), nl.group(2)!, b));
        continue;
      }
      if (l.startsWith('>')) {
        out.add(Container(
          padding: const EdgeInsets.only(left: S.md),
          margin: const EdgeInsets.symmetric(vertical: 2),
          decoration: const BoxDecoration(border: Border(left: BorderSide(color: C.ion, width: 2))),
          child: Text.rich(_inline(l.substring(1).trim(), b.copyWith(color: C.textDim))),
        ));
        continue;
      }
      out.add(Padding(padding: const EdgeInsets.symmetric(vertical: 1), child: Text.rich(_inline(l, b))));
    }
    return SelectionArea(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: out));
  }

  Widget _row(Widget lead, String text, TextStyle b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 22, child: Align(alignment: Alignment.topLeft, child: lead)), Expanded(child: Text.rich(_inline(text, b)))]),
      );

  static final _tok = RegExp(r'(\*\*[^*]+\*\*|`[^`]+`|\[\[[^\]]+\]\]|\*[^*\s][^*]*\*)');

  InlineSpan _inline(String s, TextStyle style) {
    final spans = <InlineSpan>[];
    var i = 0;
    for (final m in _tok.allMatches(s)) {
      if (m.start > i) spans.add(TextSpan(text: s.substring(i, m.start)));
      final t = m.group(0)!;
      if (t.startsWith('**')) {
        spans.add(TextSpan(text: t.substring(2, t.length - 2), style: const TextStyle(fontWeight: FontWeight.w700, fontVariations: [FontVariation('wght', 700)])));
      } else if (t.startsWith('`')) {
        spans.add(TextSpan(text: t.substring(1, t.length - 1), style: T.mono.copyWith(color: C.plasma, fontSize: (style.fontSize ?? 14) - 1)));
      } else if (t.startsWith('[[')) {
        final title = t.substring(2, t.length - 2);
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: GestureDetector(
            onTap: onLink == null ? null : () => onLink!(title),
            child: Text(title, style: style.copyWith(color: C.ion, decoration: TextDecoration.underline, decorationColor: C.ion.withValues(alpha: 0.4))),
          ),
        ));
      } else {
        spans.add(TextSpan(text: t.substring(1, t.length - 1), style: const TextStyle(fontStyle: FontStyle.italic)));
      }
      i = m.end;
    }
    if (i < s.length) spans.add(TextSpan(text: s.substring(i)));
    return TextSpan(style: style, children: spans);
  }
}
