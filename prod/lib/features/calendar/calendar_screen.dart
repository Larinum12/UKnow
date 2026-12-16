import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../data/db.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../tasks/task_widgets.dart';

enum CalView { day, week, month }

const eventKindLabels = {'event': 'Событие', 'work': 'Работа', 'study': 'Учёба', 'training': 'Тренировка', 'deadline': 'Дедлайн', 'rest': 'Отдых'};
const eventKindColors = {'event': C.ion, 'work': C.plasma, 'study': C.nebula, 'training': C.aurora, 'deadline': C.flare, 'rest': C.solar};

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  CalView view = CalView.week;
  DateTime anchor = startOfDay(DateTime.now());

  (DateTime, DateTime) get range => switch (view) {
        CalView.day => (anchor, anchor.add(const Duration(days: 1))),
        CalView.week => () {
            final st = anchor.subtract(Duration(days: anchor.weekday - 1));
            return (st, st.add(const Duration(days: 7)));
          }(),
        CalView.month => () {
            final first = DateTime(anchor.year, anchor.month, 1);
            final st = first.subtract(Duration(days: first.weekday - 1));
            return (st, st.add(const Duration(days: 42)));
          }(),
      };

  void shift(int dir) => setState(() {
        anchor = switch (view) {
          CalView.day => anchor.add(Duration(days: dir)),
          CalView.week => anchor.add(Duration(days: 7 * dir)),
          CalView.month => DateTime(anchor.year, anchor.month + dir, 1),
        };
      });

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ListenableBuilder(
      listenable: s.db.watch(['events', 'tasks']),
      builder: (context, _) {
        final (from, to) = range;
        final events = s.ws.eventsBetween(from, to);
        final tasks = s.db.query('tasks', where: "due_date >= ? AND due_date < ? AND parent_id IS NULL", args: [dayKey(from), dayKey(to)]);
        final title = switch (view) {
          CalView.day => DateFormat('EEEE, d MMMM', 'ru').format(anchor),
          CalView.week => '${DateFormat('d MMM', 'ru').format(from)} – ${DateFormat('d MMM', 'ru').format(to.subtract(const Duration(days: 1)))}',
          CalView.month => DateFormat('LLLL yyyy', 'ru').format(anchor),
        };
        return PageFrame(
          eyebrow: 'Планирование',
          title: 'Календарь',
          actions: [Btn('Событие', icon: Icons.add, dense: true, onPressed: () => editEvent(context, day: anchor))],
          children: [
            Wrap(spacing: S.sm, runSpacing: S.sm, crossAxisAlignment: WrapCrossAlignment.center, children: [
              for (final v in CalView.values) Tag(switch (v) { CalView.day => 'День', CalView.week => 'Неделя', CalView.month => 'Месяц' }, selected: view == v, color: C.ion, onTap: () => setState(() => view = v)),
              const SizedBox(width: S.md),
              IconButton(onPressed: () => shift(-1), icon: const Icon(Icons.chevron_left, color: C.text)),
              Text(title, style: T.h3),
              IconButton(onPressed: () => shift(1), icon: const Icon(Icons.chevron_right, color: C.text)),
              Tag('Сегодня', onTap: () => setState(() => anchor = startOfDay(DateTime.now()))),
            ]),
            const SizedBox(height: S.lg),
            if (view == CalView.month)
              _Month(start: from, anchor: anchor, events: events, tasks: tasks, onDay: (d) => setState(() {
                    anchor = d;
                    view = CalView.day;
                  }))
            else
              _Days(days: List.generate(view == CalView.day ? 1 : 7, (i) => from.add(Duration(days: i))), events: events, tasks: tasks),
          ],
        );
      },
    );
  }
}

class _Days extends StatelessWidget {
  const _Days({required this.days, required this.events, required this.tasks});
  final List<DateTime> days;
  final List<DbRow> events;
  final List<DbRow> tasks;
  @override
  Widget build(BuildContext context) {
    return AdaptiveGrid(minTile: days.length == 1 ? 600 : 260, gap: S.md, children: [
      for (final d in days)
        () {
          final de = events.where((e) => dayKey(DateTime.fromMillisecondsSinceEpoch(e['starts_at'] as int)) == dayKey(d)).toList();
          final dt = tasks.where((t) => t['due_date'] == dayKey(d)).toList();
          final isToday = dayKey(d) == dayKey(DateTime.now());
          return Panel(
            accent: isToday ? C.ion : null,
            padding: const EdgeInsets.all(S.md),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Text(DateFormat('EEE d', 'ru').format(d), style: T.h3.copyWith(color: isToday ? C.ion : C.text)),
                const Spacer(),
                InkWell(onTap: () => editEvent(context, day: d), child: const Icon(Icons.add, size: 18, color: C.textDim)),
              ]),
              const SizedBox(height: S.sm),
              if (de.isEmpty && dt.isEmpty) Text('Свободно', style: T.small),
              for (final e in de) _EventChip(e),
              for (final t in dt) TaskTile(task: t, compact: true),
            ]),
          );
        }(),
    ]);
  }
}

class _EventChip extends StatelessWidget {
  const _EventChip(this.e);
  final DbRow e;
  @override
  Widget build(BuildContext context) {
    final c = eventKindColors[e['kind']] ?? C.ion;
    final st = DateTime.fromMillisecondsSinceEpoch(e['starts_at'] as int);
    final en = DateTime.fromMillisecondsSinceEpoch(e['ends_at'] as int);
    return GestureDetector(
      onTap: () => editEvent(context, event: e),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: S.md, vertical: S.sm),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(R.sm), border: Border(left: BorderSide(color: c, width: 3))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e['title'] as String, style: T.body, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('${DateFormat('HH:mm').format(st)}–${DateFormat('HH:mm').format(en)} · ${eventKindLabels[e['kind']]}', style: T.small),
        ]),
      ),
    );
  }
}

class _Month extends StatelessWidget {
  const _Month({required this.start, required this.anchor, required this.events, required this.tasks, required this.onDay});
  final DateTime start;
  final DateTime anchor;
  final List<DbRow> events;
  final List<DbRow> tasks;
  final void Function(DateTime) onDay;
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Row(children: [for (final w in ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс']) Expanded(child: Center(child: Eyebrow(w)))]),
      const SizedBox(height: S.sm),
      for (var w = 0; w < 6; w++)
        Row(children: [
          for (var d = 0; d < 7; d++)
            Expanded(
              child: () {
                final day = start.add(Duration(days: w * 7 + d));
                final k = dayKey(day);
                final ne = events.where((e) => dayKey(DateTime.fromMillisecondsSinceEpoch(e['starts_at'] as int)) == k).toList();
                final nt = tasks.where((t) => t['due_date'] == k).length;
                final inMonth = day.month == anchor.month;
                final today = k == dayKey(DateTime.now());
                return InkWell(
                  onTap: () => onDay(day),
                  child: Container(
                    height: 84,
                    margin: const EdgeInsets.all(2),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: inMonth ? C.surface.withValues(alpha: 0.7) : Colors.transparent,
                      borderRadius: BorderRadius.circular(R.sm),
                      border: Border.all(color: today ? C.ion : C.line),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${day.day}', style: T.mono.copyWith(color: inMonth ? C.text : C.textFaint)),
                      const Spacer(),
                      Wrap(spacing: 3, runSpacing: 3, children: [
                        for (final e in ne.take(6)) Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: eventKindColors[e['kind']] ?? C.ion)),
                      ]),
                      if (nt > 0) Text('$nt задач', style: T.label.copyWith(letterSpacing: 0, fontSize: 9.5)),
                    ]),
                  ),
                );
              }(),
            ),
        ]),
    ]);
  }
}

Future<void> editEvent(BuildContext context, {DbRow? event, DateTime? day}) async {
  final s = context.s;
  final title = TextEditingController(text: event?['title'] as String? ?? '');
  var start = event == null ? (day ?? DateTime.now()).copyWith(hour: 10, minute: 0, second: 0, millisecond: 0, microsecond: 0) : DateTime.fromMillisecondsSinceEpoch(event['starts_at'] as int);
  var end = event == null ? start.add(const Duration(hours: 1)) : DateTime.fromMillisecondsSinceEpoch(event['ends_at'] as int);
  String kind = event?['kind'] as String? ?? 'event';
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) {
        Future<DateTime?> pick(DateTime base) async {
          final d = await showDatePicker(context: ctx, initialDate: base, firstDate: DateTime(2020), lastDate: DateTime(2100));
          if (d == null || !ctx.mounted) return null;
          final t = await showTimePicker(context: ctx, initialTime: TimeOfDay.fromDateTime(base));
          if (t == null) return null;
          return DateTime(d.year, d.month, d.day, t.hour, t.minute);
        }

        return AlertDialog(
          title: Text(event == null ? 'Новое событие' : 'Событие', style: T.h2),
          content: SizedBox(
            width: 440,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextField(controller: title, autofocus: event == null, decoration: const InputDecoration(labelText: 'Название')),
              const SizedBox(height: S.md),
              Wrap(spacing: S.sm, runSpacing: S.sm, children: [
                for (final e in eventKindLabels.entries) Tag(e.value, selected: kind == e.key, color: eventKindColors[e.key]!, onTap: () => set(() => kind = e.key)),
              ]),
              const SizedBox(height: S.md),
              Row(children: [
                Expanded(child: Tag('Начало: ${DateFormat('d MMM HH:mm', 'ru').format(start)}', icon: Icons.schedule, onTap: () async {
                  final d = await pick(start);
                  if (d != null) set(() {
                    final dur = end.difference(start);
                    start = d;
                    end = d.add(dur);
                  });
                })),
              ]),
              const SizedBox(height: S.sm),
              Row(children: [
                Expanded(child: Tag('Конец: ${DateFormat('d MMM HH:mm', 'ru').format(end)}', icon: Icons.schedule, onTap: () async {
                  final d = await pick(end);
                  if (d != null) set(() => end = d);
                })),
              ]),
            ]),
          ),
          actions: [
            if (event != null)
              Btn('Удалить', kind: BtnKind.danger, dense: true, onPressed: () {
                s.db.delete('events', event['id'] as String);
                Navigator.pop(ctx);
              }),
            Btn('Сохранить', dense: true, onPressed: () {
              try {
                if (event == null) {
                  s.ws.createEvent(title: title.text, start: start, end: end, kind: kind);
                } else {
                  s.ws.updateEvent(event['id'] as String, {'title': title.text.trim(), 'kind': kind, 'starts_at': start.toUtc().millisecondsSinceEpoch, 'ends_at': end.toUtc().millisecondsSinceEpoch});
                }
                Navigator.pop(ctx);
              } on ArgumentError catch (e) {
                toast(ctx, '${e.message}');
              }
            }),
          ],
        );
      },
    ),
  );
}
