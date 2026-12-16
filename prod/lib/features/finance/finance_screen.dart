import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../data/db.dart';
import '../../design/charts.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../dashboard/widgets/currency_widget.dart';

const expenseCategories = {'food': 'Еда', 'transport': 'Транспорт', 'housing': 'Жильё', 'health': 'Здоровье', 'education': 'Обучение', 'fun': 'Развлечения', 'shopping': 'Покупки', 'business': 'Бизнес', 'other': 'Прочее'};
const incomeCategories = {'salary': 'Зарплата', 'business': 'Бизнес', 'freelance': 'Фриланс', 'gift': 'Подарок', 'other': 'Прочее'};

final _money = NumberFormat.decimalPattern('ru');

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});
  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ListenableBuilder(
      listenable: s.db.watch(['finance_entries', 'kv']),
      builder: (context, _) {
        final from = month;
        final to = DateTime(month.year, month.month + 1);
        final totals = s.ws.financeTotals(from, to);
        final currencies = totals.keys.toList()..sort((a, b) => a == 'UZS' ? -1 : (b == 'UZS' ? 1 : a.compareTo(b)));
        final main = currencies.firstOrNull ?? 'UZS';
        final byCat = s.ws.expensesByCategory(from, to, main);
        final entries = s.db.query('finance_entries', where: 'occurred_on >= ? AND occurred_on < ?', args: [dayKey(from), dayKey(to)], orderBy: 'occurred_on DESC, created_at DESC');
        final w = MediaQuery.sizeOf(context).width;
        final compact = w < BP.compact;
        final monthTitle = DateFormat('LLLL yyyy', 'ru').format(month);
        Widget hero(String c, int i) {
          final (inc, exp) = totals[c]!;
          final bal = inc - exp;
          return Panel(
            crosshairs: i == 0,
            glow: i == 0 ? C.ember : null,
            glowAt: const Alignment(1, -1),
            semanticLabel: 'Баланс $c: ${_money.format(bal)}',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Eyebrow('Баланс · $c', idx: (i + 1).toString().padLeft(2, '0'))),
                if (!compact) const Bracket('локально'),
              ]),
              SizedBox(height: compact ? S.lg : S.xxl),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text('${bal < 0 ? '−' : ''}${_money.format(bal.abs())}', style: T.metricXL.copyWith(fontSize: compact ? 44 : 72, color: bal < 0 ? C.rose : C.text)),
              ),
              const SizedBox(height: S.lg),
              Wrap(spacing: S.xxl, runSpacing: S.md, children: [
                for (final (label, v, col, icon) in [('Доход', inc, C.mint, Icons.arrow_upward), ('Расход', exp, C.rose, Icons.arrow_downward)])
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 12, color: col), const SizedBox(width: 4), Text(label.toUpperCase(), style: T.label.copyWith(color: col))]),
                    const SizedBox(height: 6),
                    Text(_money.format(v), style: T.figure.copyWith(fontSize: 20)),
                  ]),
              ]),
            ]),
          );
        }

        final cats = byCat.isEmpty
            ? null
            : Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  CardHeader('Расходы по категориям', trailing: Bracket(main)),
                  DonutChart(values: byCat.values.toList(), labels: byCat.keys.map((k) => expenseCategories[k] ?? k).toList()),
                ]),
              );
        return PageFrame(
          idx: '10',
          eyebrow: 'Учёт без банков',
          title: 'Финансы',
          subtitle: 'Данные только у вас',
          actions: [
            Btn('Расход', icon: Icons.remove, dense: true, kind: BtnKind.ghost, onPressed: () => _add(context, 'expense')),
            Btn('Доход', icon: Icons.add, dense: true, onPressed: () => _add(context, 'income')),
          ],
          children: [
            Row(children: [
              RoundIconBtn(Icons.chevron_left, tooltip: 'Предыдущий месяц', onTap: () => setState(() => month = DateTime(month.year, month.month - 1))),
              const SizedBox(width: S.md),
              Text('${monthTitle[0].toUpperCase()}${monthTitle.substring(1)}', style: T.figure),
              const SizedBox(width: S.md),
              RoundIconBtn(Icons.chevron_right, tooltip: 'Следующий месяц', onTap: () => setState(() => month = DateTime(month.year, month.month + 1))),
            ]),
            const SizedBox(height: S.lg),
            if (currencies.isEmpty)
              const EmptyState(icon: Icons.account_balance_wallet_outlined, title: 'В этом месяце записей нет', hint: 'Добавляйте доходы и расходы вручную. Банковские интеграции — в планах.')
            else if (w >= 1100 && cats != null)
              IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final (i, c) in currencies.indexed) ...[if (i > 0) const SizedBox(height: S.lg), Expanded(child: hero(c, i))]])),
                  const SizedBox(width: S.lg),
                  Expanded(flex: 2, child: cats),
                ]),
              )
            else ...[
              for (final (i, c) in currencies.indexed) Padding(padding: const EdgeInsets.only(bottom: S.lg), child: hero(c, i)),
              ?cats,
            ],
            const SectionTitle('Курсы ЦБ Узбекистана', idx: 'B'),
            const CurrencyPanel(expanded: true),
            if (entries.isNotEmpty) ...[
              SectionTitle('Записи', idx: 'C', trailing: Text('${entries.length}', style: T.label)),
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: S.xs),
                child: Column(children: [
                  for (final (i, e) in entries.indexed) ...[
                    if (i > 0) const Hairline(),
                    _EntryRow(entry: e, onDelete: () => s.db.delete('finance_entries', e['id'] as String)),
                  ],
                ]),
              ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _add(BuildContext context, String kind) async {
    final s = context.s;
    final amount = TextEditingController();
    final note = TextEditingController();
    final cats = kind == 'income' ? incomeCategories : expenseCategories;
    String cat = cats.keys.first;
    String cur = s.db.getKv<String>('finance.currency') ?? 'UZS';
    DateTime day = DateTime.now();
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(kind == 'income' ? 'Доход' : 'Расход', style: T.h2),
          content: SizedBox(
            width: 420,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: TextField(controller: amount, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: T.metric, decoration: const InputDecoration(hintText: '0'))),
                const SizedBox(width: S.sm),
                DropdownButton<String>(
                  value: cur,
                  items: [for (final c in ['UZS', 'USD', 'EUR', 'RUB', 'KZT', 'GBP', 'CNY']) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (v) => set(() => cur = v!),
                ),
              ]),
              const SizedBox(height: S.md),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final e in cats.entries) Tag(e.value, selected: cat == e.key, onTap: () => set(() => cat = e.key))]),
              const SizedBox(height: S.md),
              TextField(controller: note, decoration: const InputDecoration(labelText: 'Комментарий')),
              const SizedBox(height: S.md),
              Align(
                alignment: Alignment.centerLeft,
                child: Tag(DateFormat('d MMMM', 'ru').format(day), icon: Icons.event, onTap: () async {
                  final d = await showDatePicker(context: ctx, initialDate: day, firstDate: DateTime(2000), lastDate: DateTime(2100));
                  if (d != null) set(() => day = d);
                }),
              ),
            ]),
          ),
          actions: [
            Btn('Сохранить', dense: true, onPressed: () {
              final v = double.tryParse(amount.text.replaceAll(' ', '').replaceAll(',', '.'));
              if (v == null) return toast(ctx, 'Введите сумму');
              try {
                s.ws.addFinance(kind: kind, amount: v, currency: cur, category: cat, note: note.text, day: dayKey(day));
                s.db.setKv('finance.currency', cur);
                Navigator.pop(ctx);
              } on ArgumentError catch (e) {
                toast(ctx, '${e.message}');
              }
            }),
          ],
        ),
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry, required this.onDelete});
  final DbRow entry;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final e = entry;
    final income = e['kind'] == 'income';
    final cat = (income ? incomeCategories : expenseCategories)[e['category']] ?? e['category'] as String;
    final note = e['note'] as String;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(shape: BoxShape.circle, color: (income ? C.mint : C.rose).withValues(alpha: 0.12)),
          child: Icon(income ? Icons.south_west : Icons.north_east, color: income ? C.mint : C.rose, size: 15),
        ),
        const SizedBox(width: S.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(note.isEmpty ? cat : note, style: T.body, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('${DateFormat('d MMM', 'ru').format(parseDay(e['occurred_on'] as String))} · $cat', style: T.small),
          ]),
        ),
        Text('${income ? '+' : '−'}${_money.format(e['amount'])} ${e['currency']}', style: T.label.copyWith(color: income ? C.mint : C.text, letterSpacing: 0.5)),
        IconButton(tooltip: 'Удалить запись', icon: const Icon(Icons.close, size: 16, color: C.textFaint), onPressed: onDelete),
      ]),
    );
  }
}
