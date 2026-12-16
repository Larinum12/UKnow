import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/services.dart';
import '../../../design/charts.dart';
import '../../../design/components.dart';
import '../../../design/theme.dart';
import '../../../design/tokens.dart';
import '../../../domain/currency.dart';

class CurrencyPanel extends StatefulWidget {
  const CurrencyPanel({super.key, this.expanded = false});
  final bool expanded;
  @override
  State<CurrencyPanel> createState() => _CurrencyPanelState();
}

class _CurrencyPanelState extends State<CurrencyPanel> {
  String? error;
  bool loading = false;
  final amount = TextEditingController(text: '100');
  String from = 'USD', to = 'UZS';

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh({bool force = false}) async {
    setState(() => loading = true);
    final e = await context.s.currency.refresh(force: force);
    if (mounted) {
      setState(() {
        loading = false;
        error = e;
      });
    }
  }

  String _fmt(double v) => v >= 100 ? NumberFormat('#,##0.00', 'ru').format(v) : v.toStringAsFixed(v >= 1 ? 4 : 6);

  @override
  Widget build(BuildContext context) {
    final cs = context.s.currency;
    final c = cs.cached;
    final conv = cs.rate(from, to);
    final amt = double.tryParse(amount.text.replaceAll(',', '.').replaceAll(' ', '')) ?? 0;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('Курсы валют', style: T.h3)),
          if (loading) const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
          IconButton(tooltip: 'Пары', onPressed: () => _editPairs(context), icon: const Icon(Icons.tune, size: 18, color: C.textDim)),
          IconButton(tooltip: 'Обновить', onPressed: () => _refresh(force: true), icon: const Icon(Icons.refresh, size: 18, color: C.textDim)),
        ]),
        if (c == null)
          Text(error ?? 'Загрузка…', style: T.small)
        else ...[
          for (final p in cs.pairs)
            () {
              final parts = p.split('/');
              final r = cs.rate(parts[0], parts[1]);
              final ch = cs.dayChangePct(parts[0], parts[1]);
              final hist = cs.history(parts[0], parts[1]);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  SizedBox(width: 84, child: Text(p, style: T.mono.copyWith(color: C.text))),
                  if (widget.expanded && hist.length >= 2) SizedBox(width: 90, height: 26, child: LineChart(series: [hist], colors: [(ch ?? 0) >= 0 ? C.aurora : C.flare], height: 26)),
                  const Spacer(),
                  Text(r == null ? '—' : _fmt(r), style: T.mono.copyWith(color: C.text, fontSize: 15)),
                  SizedBox(
                    width: 64,
                    child: Text(ch == null ? (parts[1] == 'UZS' ? '' : 'кросс') : '${ch >= 0 ? '+' : ''}${ch.toStringAsFixed(2)}%',
                        textAlign: TextAlign.end, style: T.small.copyWith(color: ch == null ? C.textFaint : (ch >= 0 ? C.aurora : C.flare))),
                  ),
                ]),
              );
            }(),
          const SizedBox(height: S.sm),
          Text('Официальный курс ЦБ РУз на ${c['date'] ?? '—'}. Это не рыночная котировка банков.${error != null ? ' $error — показаны сохранённые данные.' : ''}', style: T.small),
          if (widget.expanded) ...[
            const Divider(height: S.xl),
            Row(children: [
              SizedBox(width: 120, child: TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setState(() {}), decoration: const InputDecoration(isDense: true))),
              const SizedBox(width: S.sm),
              _CcyPick(value: from, onChanged: (v) => setState(() => from = v)),
              IconButton(onPressed: () => setState(() {
                    final t = from;
                    from = to;
                    to = t;
                  }), icon: const Icon(Icons.swap_horiz, color: C.textDim)),
              _CcyPick(value: to, onChanged: (v) => setState(() => to = v)),
              const SizedBox(width: S.md),
              Expanded(child: Text(conv == null ? '—' : '= ${_fmt(amt * conv)}', style: T.mono.copyWith(color: C.text, fontSize: 16), textAlign: TextAlign.end)),
            ]),
          ],
        ],
      ]),
    );
  }

  Future<void> _editPairs(BuildContext context) async {
    final cs = context.s.currency;
    final pairs = [...cs.pairs];
    String a = 'USD', b = 'UZS';
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text('Валютные пары', style: T.h2),
          content: SizedBox(
            width: 380,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final p in pairs) InputChip(label: Text(p), onDeleted: () => set(() => pairs.remove(p))),
              ]),
              const SizedBox(height: S.md),
              Row(children: [
                _CcyPick(value: a, onChanged: (v) => set(() => a = v)),
                const Text(' / '),
                _CcyPick(value: b, onChanged: (v) => set(() => b = v)),
                const Spacer(),
                Btn('Добавить', dense: true, kind: BtnKind.ghost, onPressed: a == b ? null : () => set(() => pairs.contains('$a/$b') ? null : pairs.add('$a/$b'))),
              ]),
            ]),
          ),
          actions: [Btn('Готово', dense: true, onPressed: () {
            cs.pairs = pairs;
            Navigator.pop(ctx);
          })],
        ),
      ),
    );
    setState(() {});
  }
}

class _CcyPick extends StatelessWidget {
  const _CcyPick({required this.value, required this.onChanged});
  final String value;
  final void Function(String) onChanged;
  @override
  Widget build(BuildContext context) => DropdownButton<String>(
        value: value,
        underline: const SizedBox(),
        items: [for (final c in ['UZS', ...CurrencyService.popular]) DropdownMenuItem(value: c, child: Text(c, style: T.mono.copyWith(color: C.text)))],
        onChanged: (v) => onChanged(v!),
      );
}
