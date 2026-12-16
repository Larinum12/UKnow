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
        return PageFrame(
          eyebrow: 'Учёт без банков — данные только у вас',
          title: 'Финансы',
          actions: [
            Btn('Расход', icon: Icons.remove, dense: true, kind: BtnKind.ghost, onPressed: () => _add(context, 'expense')),
            Btn('Доход', icon: Icons.add, dense: true, onPressed: () => _add(context, 'income')),
          ],
          children: [
            Row(children: [
              IconButton(onPressed: () => setState(() => month = DateTime(month.year, month.month - 1)), icon: const Icon(Icons.chevron_left, color: C.text)),
              Text(DateFormat('LLLL yyyy', 'ru').format(month), style: T.h3),
              IconButton(onPressed: () => setState(() => month = DateTime(month.year, month.month + 1)), icon: const Icon(Icons.chevron_right, color: C.text)),
            ]),
            const SizedBox(height: S.md),
            if (currencies.isEmpty)
              const EmptyState(icon: Icons.account_balance_wallet_outlined, title: 'В этом месяце записей нет', hint: 'Добавляйте доходы и расходы вручную. Банковские интеграции — в планах.'),
            AdaptiveGrid(minTile: 260, children: [
              for (final c in currencies)
                Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Eyebrow('Баланс · $c'),
                    const SizedBox(height: 8),
                    Text(_money.format(totals[c]!.$1 - totals[c]!.$2), style: T.metric.copyWith(color: totals[c]!.$1 >= totals[c]!.$2 ? C.aurora : C.flare)),
                    const SizedBox(height: 6),
                    Text('Доход ${_money.format(totals[c]!.$1)} · Расход ${_money.format(totals[c]!.$2)}', style: T.small),
                  ]),
                ),
            ]),
            if (byCat.isNotEmpty) ...[
              SectionTitle('Расходы по категориям · $main'),
              Panel(child: DonutChart(values: byCat.values.toList(), labels: byCat.keys.map((k) => expenseCategories[k] ?? k).toList())),
            ],
            const SectionTitle('Курсы ЦБ Узбекистана'),
            const CurrencyPanel(expanded: true),
            if (entries.isNotEmpty) ...[
              const SectionTitle('Записи'),
              Panel(
                padding: const EdgeInsets.symmetric(vertical: S.sm),
                child: Column(children: [
                  for (final e in entries)
                    ListTile(
                      dense: true,
                      leading: Icon(e['kind'] == 'income' ? Icons.south_west : Icons.north_east, color: e['kind'] == 'income' ? C.aurora : C.flare, size: 18),
                      title: Text((e['note'] as String).isEmpty ? ((e['kind'] == 'income' ? incomeCategories : expenseCategories)[e['category']] ?? e['category'] as String) : e['note'] as String, style: T.body),
                      subtitle: Text('${DateFormat('d MMM', 'ru').format(parseDay(e['occurred_on'] as String))} · ${(e['kind'] == 'income' ? incomeCategories : expenseCategories)[e['category']] ?? e['category']}', style: T.small),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('${e['kind'] == 'income' ? '+' : '−'}${_money.format(e['amount'])} ${e['currency']}', style: T.mono.copyWith(color: e['kind'] == 'income' ? C.aurora : C.text)),
                        IconButton(icon: const Icon(Icons.close, size: 16, color: C.textFaint), onPressed: () => s.db.delete('finance_entries', e['id'] as String)),
                      ]),
                    ),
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
              Wrap(spacing: 6, runSpacing: 6, children: [for (final e in cats.entries) Tag(e.value, selected: cat == e.key, color: kind == 'income' ? C.aurora : C.flare, onTap: () => set(() => cat = e.key))]),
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
