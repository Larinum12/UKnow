import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../data/db.dart';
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
        final rate = (s.analytics.habitRate(s.analytics.daysBack(30)) * 100).round();
        return PageFrame(
          idx: '07',
          eyebrow: 'Ежедневная рутина',
          title: 'Привычки',
          actions: [Btn('Привычка', icon: Icons.add, dense: true, onPressed: () => editHabit(context))],
          children: [
            if (habits.isNotEmpty)
              Panel(
                glow: C.mint,
                glowAt: const Alignment(-0.9, 0),
                child: Row(children: [
                  Ring(value: doneToday / habits.length, size: 60, stroke: 2, color: C.mint, child: Text('$doneToday/${habits.length}', style: T.label.copyWith(color: C.text, letterSpacing: 0.5))),
                  const SizedBox(width: S.lg),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Сегодня', style: T.h2),
                      const SizedBox(height: 2),
                      Text('Выполнение за 30 дней: $rate% от плана', style: T.small),
                    ]),
                  ),
                  if (MediaQuery.sizeOf(context).width >= BP.compact) const Bracket('последние 30 дней'),
                ]),
              ),
            const SizedBox(height: S.lg),
            if (habits.isEmpty)
              EmptyState(icon: Icons.repeat, title: 'Привычек пока нет', hint: 'Начните с одной маленькой привычки — например, 20 минут чтения.', action: Btn('Создать', dense: true, onPressed: () => editHabit(context))),
            for (final (i, h) in habits.indexed) Padding(padding: const EdgeInsets.only(bottom: S.md), child: _HabitCard(habit: h, n: i + 1)),
          ],
        );
      },
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({required this.habit, required this.n});
  final DbRow habit;
  final int n;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final id = habit['id'] as String;
    final days = s.ws.habitDays(id, lastDays: 31);
    final streak = s.ws.habitStreak(id);
    final today = startOfDay(DateTime.now());
    final week = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));
    final doneWeek = week.where((d) => days.contains(dayKey(d))).length;
    final month = List.generate(30, (i) => days.contains(dayKey(today.subtract(Duration(days: 29 - i)))));
    final compact = MediaQuery.sizeOf(context).width < 720;
    final info = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(habit['title'] as String, style: T.h2, maxLines: 2, overflow: TextOverflow.ellipsis),
      const SizedBox(height: 4),
      Text('Серия: $streak дн · неделя: $doneWeek/${habit['target_per_week']}${habit['remind_time'] != null ? ' · напоминание ${habit['remind_time']}' : ''}', style: T.small),
      const SizedBox(height: S.md),
      Semantics(
        label: 'За 30 дней отмечено ${month.where((x) => x).length}',
        excludeSemantics: true,
        child: Wrap(spacing: 4, runSpacing: 4, children: [
          for (final x in month)
            Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: x ? C.mint : const Color(0x1FFFFFFF), boxShadow: x ? [BoxShadow(color: C.mint.withValues(alpha: 0.5), blurRadius: 4)] : null)),
        ]),
      ),
    ]);
    final dots = Row(mainAxisSize: compact ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      for (final d in week) Padding(padding: EdgeInsets.only(left: compact ? 0 : 4), child: _DayDot(date: d, done: days.contains(dayKey(d)), onTap: () => s.ws.toggleHabit(id, d))),
    ]);
    return Panel(
      onTap: () => editHabit(context, habit: habit),
      semanticLabel: 'Привычка: ${habit['title']}',
      child: compact
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [info, const SizedBox(height: S.lg), dots])
          : Row(children: [
              SizedBox(width: 80, child: Text(n.toString().padLeft(2, '0'), style: T.metricXL.copyWith(fontSize: 40, color: C.ghost))),
              Expanded(child: info),
              const SizedBox(width: S.lg),
              dots,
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
    final day = DateFormat('E', 'ru').format(date).replaceAll('.', '');
    return Semantics(
      button: true,
      checked: done,
      label: '${DateFormat('EEEE, d MMMM', 'ru').format(date)}: ${done ? 'отмечено' : 'не отмечено'}',
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: SizedBox(
          width: 38,
          child: Column(children: [
            Text(day.toUpperCase(), style: T.label.copyWith(fontSize: 9, letterSpacing: 0.5, color: isToday ? C.text : C.textDim)),
            const SizedBox(height: 6),
            AnimatedContainer(
              duration: M.fast,
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? C.mint : Colors.transparent,
                border: Border.all(color: done ? C.mint : (isToday ? C.textSoft : C.lineStrong), width: isToday ? 1.4 : 1),
                boxShadow: done ? [BoxShadow(color: C.mint.withValues(alpha: 0.35), blurRadius: 10)] : null,
              ),
              child: done ? const Icon(Icons.check, size: 15, color: C.emberInk) : null,
            ),
          ]),
        ),
      ),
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
            LedSlider(label: 'Раз в неделю', value: target, min: 1, max: 7, unit: 'раз', onChanged: (v) => set(() => target = v)),
            const SizedBox(height: S.lg),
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
                Tag(remind == null ? 'Напоминание' : '$remind', icon: Icons.alarm, selected: remind != null, onTap: () async {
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
