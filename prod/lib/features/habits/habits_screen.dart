import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../data/db.dart';
import '../../design/charts.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ListenableBuilder(
      listenable: s.db.watch(['habits', 'habit_logs']),
      builder: (context, _) {
        final habits = s.db.query('habits', where: 'archived = 0', orderBy: 'created_at');
        final today = DateTime.now();
        final doneToday = habits.where((h) => s.ws.isHabitDone(h['id'] as String, today)).length;
        return PageFrame(
          eyebrow: 'Ежедневная рутина',
          title: 'Привычки',
          actions: [Btn('Привычка', icon: Icons.add, dense: true, onPressed: () => editHabit(context))],
          children: [
            if (habits.isNotEmpty)
              Panel(
                child: Row(children: [
                  Ring(value: habits.isEmpty ? 0 : doneToday / habits.length, size: 64, color: C.aurora, child: Text('$doneToday/${habits.length}', style: T.mono.copyWith(color: C.text))),
                  const SizedBox(width: S.lg),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Сегодня', style: T.h3),
                      Text('Выполнение за 30 дней: ${(s.analytics.habitRate(s.analytics.daysBack(30)) * 100).round()}% от плана', style: T.small),
                    ]),
                  ),
                ]),
              ),
            const SizedBox(height: S.lg),
            if (habits.isEmpty)
              EmptyState(icon: Icons.repeat, title: 'Привычек пока нет', hint: 'Начните с одной маленькой привычки — например, 20 минут чтения.', action: Btn('Создать', dense: true, onPressed: () => editHabit(context))),
            for (final h in habits) Padding(padding: const EdgeInsets.only(bottom: S.md), child: _HabitCard(habit: h)),
          ],
        );
      },
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({required this.habit});
  final DbRow habit;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final id = habit['id'] as String;
    final days = s.ws.habitDays(id, lastDays: 7 * 18);
    final streak = s.ws.habitStreak(id);
    final today = startOfDay(DateTime.now());
    final week = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));
    final doneWeek = week.where((d) => days.contains(dayKey(d))).length;
    // Heatmap: 18 weeks ending this week, Monday-first columns.
    final start = today.subtract(Duration(days: today.weekday - 1 + 7 * 17));
    final cells = [
      for (var i = 0; i < 18 * 7; i++)
        () {
          final d = start.add(Duration(days: i));
          if (d.isAfter(today)) return -1.0;
          return days.contains(dayKey(d)) ? 1.0 : 0.0;
        }(),
    ];
    return Panel(
      onTap: () => editHabit(context, habit: habit),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(habit['title'] as String, style: T.h3),
              Text('Серия: $streak дн · неделя: $doneWeek/${habit['target_per_week']}${habit['remind_time'] != null ? ' · напоминание ${habit['remind_time']}' : ''}', style: T.small),
            ]),
          ),
          for (final d in week)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: _DayDot(date: d, done: days.contains(dayKey(d)), onTap: () => s.ws.toggleHabit(id, d)),
            ),
        ]),
        const SizedBox(height: S.md),
        Heatmap(cells: cells, color: C.aurora, cell: 10),
      ]),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.date, required this.done, required this.onTap});
  final DateTime date;
  final bool done;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final isToday = dayKey(date) == dayKey(DateTime.now());
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Column(children: [
        Text(DateFormat('E', 'ru').format(date).substring(0, 2), style: T.label.copyWith(letterSpacing: 0, color: isToday ? C.text : C.textFaint)),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: M.fast,
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? C.aurora : C.surface2,
            border: Border.all(color: isToday ? C.text.withValues(alpha: 0.6) : C.line),
          ),
          child: done ? const Icon(Icons.check, size: 16, color: C.void_) : null,
        ),
      ]),
    );
  }
}

Future<void> editHabit(BuildContext context, {DbRow? habit}) async {
  final s = context.s;
  final title = TextEditingController(text: habit?['title'] as String? ?? '');
  final desc = TextEditingController(text: habit?['description'] as String? ?? '');
  int target = habit?['target_per_week'] as int? ?? 7;
  String? remind = habit?['remind_time'] as String?;
  String? goalId = habit?['goal_id'] as String?;
  final goals = s.db.query('goals', where: "status = 'active'");
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(habit == null ? 'Новая привычка' : 'Привычка', style: T.h2),
        content: SizedBox(
          width: 440,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(controller: title, autofocus: habit == null, decoration: const InputDecoration(labelText: 'Название')),
            const SizedBox(height: S.md),
            TextField(controller: desc, decoration: const InputDecoration(labelText: 'Описание (необязательно)')),
            const SizedBox(height: S.md),
            Text('Раз в неделю: $target', style: T.small),
            Slider(value: target.toDouble(), min: 1, max: 7, divisions: 6, onChanged: (v) => set(() => target = v.round())),
            DropdownButtonFormField<String?>(
              initialValue: goals.any((g) => g['id'] == goalId) ? goalId : null,
              decoration: const InputDecoration(labelText: 'Связать с целью'),
              isExpanded: true,
              items: [const DropdownMenuItem(value: null, child: Text('Без цели')), for (final g in goals) DropdownMenuItem(value: g['id'] as String, child: Text(g['title'] as String))],
              onChanged: (v) => set(() => goalId = v),
            ),
            const SizedBox(height: S.md),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(spacing: S.sm, children: [
                Tag(remind == null ? 'Напоминание' : '$remind', icon: Icons.alarm, selected: remind != null, color: C.solar, onTap: () async {
                  final t = await showTimePicker(context: ctx, initialTime: const TimeOfDay(hour: 9, minute: 0));
                  if (t != null) set(() => remind = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
                }),
                if (remind != null) Tag('Без напоминания', onTap: () => set(() => remind = null)),
              ]),
            ),
          ]),
        ),
        actions: [
          if (habit != null)
            Btn('В архив', kind: BtnKind.danger, dense: true, onPressed: () {
              s.db.update('habits', habit['id'] as String, {'archived': 1});
              s.notifier.syncReminders(s.db);
              Navigator.pop(ctx);
            }),
          Btn('Сохранить', dense: true, onPressed: () {
            try {
              if (habit == null) {
                s.ws.createHabit(title: title.text, description: desc.text, targetPerWeek: target, goalId: goalId, remindTime: remind);
              } else {
                if (title.text.trim().isEmpty) return;
                s.db.update('habits', habit['id'] as String, {'title': title.text.trim(), 'description': desc.text, 'target_per_week': target, 'goal_id': goalId, 'remind_time': remind});
              }
              s.notifier.syncReminders(s.db);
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
