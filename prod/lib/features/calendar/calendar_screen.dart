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
const eventKindColors = {'event': C.ember, 'work': C.ember, 'study': C.textSoft, 'training': C.mint, 'deadline': C.rose, 'rest': C.textDim};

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
        final compact = MediaQuery.sizeOf(context).width < BP.compact;
        return PageFrame(
          idx: '08',
          eyebrow: 'Планирование',
          title: 'Календарь',
          actions: [Btn('Событие', icon: Icons.add, dense: true, onPressed: () => editEvent(context, day: anchor))],
          children: [
            Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: S.md, runSpacing: S.md, children: [
              Segmented<CalView>(items: const [(CalView.day, 'День'), (CalView.week, 'Неделя'), (CalView.month, 'Месяц')], value: view, onChanged: (v) => setState(() => view = v)),
              Row(mainAxisSize: compact ? MainAxisSize.max : MainAxisSize.min, children: [
                RoundIconBtn(Icons.chevron_left, tooltip: 'Назад', onTap: () => shift(-1)),
                const SizedBox(width: S.md),
                if (compact)
                  Expanded(child: Text(title, style: T.figure.copyWith(fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center))
                else
                  ConstrainedBox(constraints: const BoxConstraints(maxWidth: 320), child: Text(title, style: T.figure, maxLines: 1, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: S.md),
                RoundIconBtn(Icons.chevron_right, tooltip: 'Вперёд', onTap: () => shift(1)),
                const SizedBox(width: S.sm),
                Btn('Сегодня', dense: true, kind: BtnKind.ghost, onPressed: () => setState(() => anchor = startOfDay(DateTime.now()))),
              ]),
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
    final columns = days.length == 7 && MediaQuery.sizeOf(context).width >= 1100;
    final today = dayKey(DateTime.now());
    Widget col(DateTime d, {required bool narrow}) {
      final de = events.where((e) => dayKey(DateTime.fromMillisecondsSinceEpoch(e['starts_at'] as int)) == dayKey(d)).toList();
      final dt = tasks.where((t) => t['due_date'] == dayKey(d)).toList();
      return _DayColumn(day: d, events: de, tasks: dt, isToday: dayKey(d) == today, narrow: narrow);
    }

    if (columns) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 520),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, d) in days.indexed) ...[
              if (i > 0) const SizedBox(width: S.sm),
              Expanded(flex: dayKey(d) == today ? 19 : 10, child: col(d, narrow: dayKey(d) != today)),
            ],
          ]),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final d in days) Padding(padding: const EdgeInsets.only(bottom: S.md), child: col(d, narrow: false)),
    ]);
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({required this.day, required this.events, required this.tasks, required this.isToday, required this.narrow});
  final DateTime day;
  final List<DbRow> events;
  final List<DbRow> tasks;
  final bool isToday;
  final bool narrow;
  @override
  Widget build(BuildContext context) {
    final todayKey = dayKey(DateTime.now());
    return Panel(
      padding: const EdgeInsets.all(S.md),
      accent: isToday ? C.ember : null,
      glow: isToday ? C.ember : null,
      glowAt: const Alignment(0, -1.2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(DateFormat('EE', 'ru').format(day).replaceAll('.', '').toUpperCase(), style: T.label.copyWith(color: isToday ? C.text : C.textDim)),
            const Spacer(),
            Text('${day.day}', style: T.metric.copyWith(fontSize: 28, color: isToday ? C.ember : C.text)),
          ]),
        ),
        const SizedBox(height: S.sm),
        const Hairline(),
        const SizedBox(height: S.sm),
        if (events.isEmpty && tasks.isEmpty) Padding(padding: const EdgeInsets.fromLTRB(4, 4, 4, 8), child: Text('Свободно', style: T.small)),
        for (final e in events) _EventChip(e),
        for (final t in tasks)
          if (narrow)
            _MiniTask(task: t, overdue: t['status'] != 'done' && (t['due_date'] as String).compareTo(todayKey) < 0)
          else
            TaskTile(task: t, compact: true),
        const SizedBox(height: S.sm),
        Semantics(
          button: true,
          label: 'Новое событие ${DateFormat('d MMMM', 'ru').format(day)}',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(R.sm),
            onTap: () => editEvent(context, day: day),
            child: Container(
              height: 34,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(R.sm), border: Border.all(color: C.lineSoft)),
              child: const Icon(Icons.add, size: 16, color: C.textDim),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Compact task card for narrow week columns.
class _MiniTask extends StatelessWidget {
  const _MiniTask({required this.task, required this.overdue});
  final DbRow task;
  final bool overdue;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final done = task['status'] == 'done';
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(color: C.raised, borderRadius: BorderRadius.circular(R.sm), border: Border.all(color: C.line)),
      child: InkWell(
        borderRadius: BorderRadius.circular(R.sm),
        onTap: () => showTaskEditor(context, task: task),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 2, 8, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CheckDot(
                state: done ? CheckState.done : (overdue ? CheckState.overdue : CheckState.normal),
                size: 16,
                label: done ? 'Вернуть задачу в работу' : 'Отметить выполненной',
                onTap: () => done ? s.ws.reopenTask(task['id'] as String) : s.ws.completeTask(task['id'] as String),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(task['title'] as String, style: T.small.copyWith(color: done ? C.textDim : C.text, decoration: done ? TextDecoration.lineThrough : null), maxLines: 3, overflow: TextOverflow.ellipsis),
            ),
            if (overdue) Padding(padding: const EdgeInsets.only(left: 8, top: 2), child: Text('просрочено', style: T.small.copyWith(color: C.rose, fontSize: 11.5))),
          ]),
        ),
      ),
    );
  }
}

class _EventChip extends StatelessWidget {
  const _EventChip(this.e);
  final DbRow e;
  @override
  Widget build(BuildContext context) {
    final c = eventKindColors[e['kind']] ?? C.ember;
    final st = DateTime.fromMillisecondsSinceEpoch(e['starts_at'] as int);
    final en = DateTime.fromMillisecondsSinceEpoch(e['ends_at'] as int);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(color: C.raised, borderRadius: BorderRadius.circular(R.sm), border: Border.all(color: C.lineStrong)),
      child: InkWell(
        borderRadius: BorderRadius.circular(R.sm),
        onTap: () => editEvent(context, event: e),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: S.md, vertical: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${DateFormat('HH:mm').format(st)} – ${DateFormat('HH:mm').format(en)}', style: T.label.copyWith(color: c, letterSpacing: 0.8), maxLines: 1, overflow: TextOverflow.clip),
            const SizedBox(height: 4),
            Text(e['title'] as String, style: T.body, maxLines: 2, overflow: TextOverflow.ellipsis),
            Text(eventKindLabels[e['kind']] ?? '', style: T.small),
          ]),
        ),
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
                return Semantics(
                  button: true,
                  label: '${DateFormat('d MMMM', 'ru').format(day)}: событий ${ne.length}, задач $nt',
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(R.sm),
                    onTap: () => onDay(day),
                    child: Container(
                      height: 84,
                      margin: const EdgeInsets.all(2),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: inMonth ? C.panel : Colors.transparent,
                        borderRadius: BorderRadius.circular(R.sm),
                        border: Border.all(color: today ? C.ember : C.line),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${day.day}', style: T.figure.copyWith(fontSize: 15, color: today ? C.ember : (inMonth ? C.text : C.textFaint))),
                        const Spacer(),
                        Wrap(spacing: 3, runSpacing: 3, children: [
                          for (final e in ne.take(6)) Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: eventKindColors[e['kind']] ?? C.ember)),
                        ]),
                        if (nt > 0) Text('$nt ${nt == 1 ? 'задача' : (nt < 5 ? 'задачи' : 'задач')}'.toUpperCase(), style: T.label.copyWith(letterSpacing: 0.3, fontSize: 9), maxLines: 1, overflow: TextOverflow.clip),
                      ]),
                    ),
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
                for (final e in eventKindLabels.entries) Tag(e.value, selected: kind == e.key, onTap: () => set(() => kind = e.key)),
              ]),
              const SizedBox(height: S.md),
              Row(children: [
                Expanded(child: Tag('Начало: ${DateFormat('d MMM HH:mm', 'ru').format(start)}', icon: Icons.schedule, onTap: () async {
                  final d = await pick(start);
                  if (d != null) {
                    set(() {
                      final dur = end.difference(start);
                      start = d;
                      end = d.add(dur);
                    });
                  }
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
