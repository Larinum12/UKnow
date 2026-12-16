import 'dart:async';
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../app/services.dart';
import '../../app/shell.dart';
import '../../data/db.dart';
import '../../design/charts.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/analytics.dart';
import '../finance/finance_screen.dart' show FinanceScreen;
import '../tasks/task_widgets.dart';
import 'widgets/currency_widget.dart';

/// Catalog of dashboard widgets. Each has a default span (1 or 2 columns).
enum WidgetType {
  focus('Focus', 'Кнопка старта и время концентрации сегодня', 1),
  today('Задачи на сегодня', 'Список с выполнением', 2),
  goals('Прогресс целей', 'Кольца прогресса активных целей', 1),
  habits('Привычки сегодня', 'Отметки в одно касание', 1),
  screen('Экранное время', 'Сегодня по категориям', 1),
  deadlines('Ближайшие дедлайны', 'Задачи и проекты на 7 дней', 1),
  calendar('Календарь сегодня', 'События дня', 1),
  week('Неделя фокуса', 'График за 7 дней', 1),
  currency('Курсы валют', 'Официальные курсы ЦБ РУз', 1),
  finance('Финансы месяца', 'Доходы, расходы, баланс', 1),
  product('Product', 'Быстрые запросы к агенту', 1),
  clock('Мировое время', 'Часовые пояса', 1),
  note('Быстрая заметка', 'Мысль — в базу знаний', 1);

  const WidgetType(this.title, this.hint, this.span);
  final String title;
  final String hint;
  final int span;
}

const _defaultLayout = [
  {'t': 'focus', 's': 1},
  {'t': 'today', 's': 2},
  {'t': 'habits', 's': 1},
  {'t': 'goals', 's': 1},
  {'t': 'screen', 's': 1},
  {'t': 'week', 's': 1},
  {'t': 'deadlines', 's': 1},
  {'t': 'currency', 's': 1},
  {'t': 'product', 's': 1},
];

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool editing = false;

  List<Map<String, dynamic>> get layout =>
      (context.s.db.getKv<List<dynamic>>('dashboard.layout') ?? _defaultLayout).cast<Map<String, dynamic>>().where((m) => WidgetType.values.any((w) => w.name == m['t'])).toList();
  set layout(List<Map<String, dynamic>> v) => context.s.db.setKv('dashboard.layout', v);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final now = DateTime.now();
    final greet = now.hour < 5 ? 'Доброй ночи' : now.hour < 12 ? 'Доброе утро' : now.hour < 18 ? 'Добрый день' : 'Добрый вечер';
    return ListenableBuilder(
      listenable: s.db.watch(['tasks', 'habits', 'habit_logs', 'goals', 'projects', 'focus_sessions', 'app_usage', 'events', 'kv', 'finance_entries']),
      builder: (context, _) {
        final items = layout;
        return PageFrame(
          eyebrow: DateFormat('EEEE, d MMMM', 'ru').format(now),
          title: greet,
          actions: [
            if (editing) Btn('Добавить', icon: Icons.add, dense: true, kind: BtnKind.ghost, onPressed: () => _add(context)),
            Btn(editing ? 'Готово' : 'Настроить', icon: editing ? Icons.check : Icons.dashboard_customize_outlined, dense: true, kind: editing ? BtnKind.primary : BtnKind.ghost, onPressed: () => setState(() => editing = !editing)),
          ],
          children: [
            if (editing)
              Padding(
                padding: const EdgeInsets.only(bottom: S.lg),
                child: Text('Меняйте порядок стрелками, ширину — третьей кнопкой, удаляйте лишнее. Макет сохраняется на устройстве и переносится в экспорте.', style: T.small),
              ),
            LayoutBuilder(builder: (context, c) {
              const gap = S.lg;
              final cols = c.maxWidth >= 1050 ? 3 : (c.maxWidth >= 640 ? 2 : 1);
              final unit = (c.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(spacing: gap, runSpacing: gap, children: [
                for (var i = 0; i < items.length; i++)
                  SizedBox(
                    width: () {
                      final span = math.min(cols, (items[i]['s'] as int?) ?? 1);
                      return unit * span + gap * (span - 1);
                    }(),
                    child: _Editable(
                      editing: editing,
                      onUp: i == 0 ? null : () => _move(i, -1),
                      onDown: i == items.length - 1 ? null : () => _move(i, 1),
                      onSpan: () => _toggleSpan(i),
                      onRemove: () => _remove(i),
                      child: _build(WidgetType.values.byName(items[i]['t'] as String)),
                    ),
                  ),
              ]);
            }),
            if (items.isEmpty) EmptyState(icon: Icons.dashboard_customize_outlined, title: 'Главный экран пуст', action: Btn('Добавить виджет', dense: true, onPressed: () => _add(context))),
          ],
        );
      },
    );
  }

  void _move(int i, int d) {
    final l = [...layout];
    final x = l.removeAt(i);
    l.insert(i + d, x);
    layout = l;
  }

  void _toggleSpan(int i) {
    final l = [...layout];
    l[i] = {...l[i], 's': (l[i]['s'] as int? ?? 1) == 1 ? 2 : 1};
    layout = l;
  }

  void _remove(int i) => layout = [...layout]..removeAt(i);

  void _add(BuildContext context) {
    final present = layout.map((m) => m['t']).toSet();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(S.lg, 0, S.lg, S.lg), shrinkWrap: true, children: [
          for (final w in WidgetType.values.where((w) => !present.contains(w.name)))
            ListTile(
              title: Text(w.title, style: T.body),
              subtitle: Text(w.hint, style: T.small),
              trailing: const Icon(Icons.add, color: C.text),
              onTap: () {
                layout = [...layout, {'t': w.name, 's': w.span}];
                Navigator.pop(ctx);
              },
            ),
          if (WidgetType.values.every((w) => present.contains(w.name))) Padding(padding: const EdgeInsets.all(S.lg), child: Text('Все виджеты уже на экране.', style: T.bodyDim)),
        ]),
      ),
    );
  }

  Widget _build(WidgetType t) => switch (t) {
        WidgetType.focus => _FocusW(),
        WidgetType.today => _TodayW(),
        WidgetType.goals => _GoalsW(),
        WidgetType.habits => _HabitsW(),
        WidgetType.screen => _ScreenW(),
        WidgetType.deadlines => _DeadlinesW(),
        WidgetType.calendar => _CalendarW(),
        WidgetType.week => _WeekW(),
        WidgetType.currency => CurrencyPanel(),
        WidgetType.finance => _FinanceW(),
        WidgetType.product => _ProductW(),
        WidgetType.clock => _ClockW(),
        WidgetType.note => _NoteW(),
      };
}

class _Editable extends StatelessWidget {
  const _Editable({required this.editing, required this.child, this.onUp, this.onDown, required this.onSpan, required this.onRemove});
  final bool editing;
  final Widget child;
  final VoidCallback? onUp, onDown;
  final VoidCallback onSpan, onRemove;
  @override
  Widget build(BuildContext context) {
    if (!editing) return child;
    return Stack(children: [
      IgnorePointer(child: Opacity(opacity: 0.55, child: child)),
      Positioned(
        top: 8,
        right: 8,
        child: Container(
          decoration: BoxDecoration(color: C.surface3, borderRadius: BorderRadius.circular(R.md), border: Border.all(color: C.lineStrong)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(visualDensity: VisualDensity.compact, onPressed: onUp, icon: const Icon(Icons.arrow_upward, size: 16)),
            IconButton(visualDensity: VisualDensity.compact, onPressed: onDown, icon: const Icon(Icons.arrow_downward, size: 16)),
            IconButton(visualDensity: VisualDensity.compact, onPressed: onSpan, icon: const Icon(Icons.width_normal_outlined, size: 16)),
            IconButton(visualDensity: VisualDensity.compact, onPressed: onRemove, icon: const Icon(Icons.close, size: 16, color: C.flare)),
          ]),
        ),
      ),
    ]);
  }
}

class _Head extends StatelessWidget {
  const _Head(this.title, {this.onMore, this.trailing});
  final String title;
  final VoidCallback? onMore;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: S.md),
        child: Row(children: [
          Expanded(child: Text(title, style: T.h3)),
          ?trailing,
          if (onMore != null) InkWell(onTap: onMore, child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.arrow_outward, size: 16, color: C.textDim))),
        ]),
      );
}

class _FocusW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _FocusW();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final today = s.analytics.focusByDay(s.analytics.daysBack(1)).first;
    final goal = (s.db.getKv<int>('focus.daily_goal_min') ?? 120) * 60;
    return ListenableBuilder(
      listenable: s.focus,
      builder: (context, _) {
        final f = s.focus;
        final focused = today.focusedSeconds + (f.running ? f.totalFocused : 0);
        return Panel(
          accent: C.plasma,
          onTap: () => Nav.to(context, Section.focus),
          child: Row(children: [
            Ring(value: focused / goal, size: 92, stroke: 6, color: C.plasma, child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(fmtDuration(focused, short: focused >= 3600), style: T.mono.copyWith(color: C.text, fontSize: 15)),
              Text('из ${goal ~/ 3600}ч', style: T.label.copyWith(letterSpacing: 0)),
            ])),
            const SizedBox(width: S.lg),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Eyebrow('Focus', color: C.plasma),
                const SizedBox(height: 4),
                Text(f.running ? (f.task?['title'] as String? ?? 'Сессия идёт') : 'Готов к глубокой работе?', style: T.h3, maxLines: 2),
                const SizedBox(height: S.md),
                Btn(f.running ? fmtClock(f.mode.focusMin == 0 ? f.elapsed : f.remaining) : 'Начать', kind: BtnKind.focus, dense: true, icon: f.running ? Icons.timer_outlined : Icons.play_arrow, onPressed: () => Nav.to(context, Section.focus)),
              ]),
            ),
          ]),
        );
      },
    );
  }
}

class _TodayW extends StatefulWidget {
  // ignore: prefer_const_constructors_in_immutables
  _TodayW();
  @override
  State<_TodayW> createState() => _TodayWState();
}

class _TodayWState extends State<_TodayW> {
  final quick = TextEditingController();

  @override
  void dispose() {
    quick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final tasks = s.ws.tasksForDay(DateTime.now()).where((t) => t['parent_id'] == null).toList();
    final done = tasks.where((t) => t['status'] == 'done').length;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Head('Сегодня · $done/${tasks.length}', onMore: () => Nav.to(context, Section.tasks), trailing: SizedBox(width: 120, child: Bar(value: tasks.isEmpty ? 0 : done / tasks.length, color: C.aurora))),
        if (tasks.isEmpty) Text('На сегодня задач нет. Добавьте первую или попросите Product спланировать день.', style: T.small),
        for (final t in tasks.take(7)) TaskTile(task: t, compact: true),
        if (tasks.length > 7) Text('и ещё ${tasks.length - 7}', style: T.small),
        const SizedBox(height: S.sm),
        TextField(
          controller: quick,
          decoration: const InputDecoration(hintText: '+ Задача на сегодня', isDense: true),
          onSubmitted: (v) {
            if (v.trim().isEmpty) return;
            try {
              s.ws.createTask(title: v, dueDate: dayKey(DateTime.now()));
              quick.clear();
            } catch (e) {
              toast(context, '$e');
            }
          },
        ),
      ]),
    );
  }
}

class _GoalsW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _GoalsW();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final goals = s.db.query('goals', where: "status = 'active'", orderBy: 'priority DESC', limit: 4);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Head('Цели', onMore: () => Nav.to(context, Section.goals)),
        if (goals.isEmpty) Text('Поставьте первую цель — Product поможет разложить её на шаги.', style: T.small),
        for (final g in goals)
          Padding(
            padding: const EdgeInsets.only(bottom: S.md),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text(g['title'] as String, style: T.body, maxLines: 1, overflow: TextOverflow.ellipsis)), Text('${(s.ws.goalProgress(g) * 100).round()}%', style: T.mono)]),
              const SizedBox(height: 6),
              Bar(value: s.ws.goalProgress(g), color: C.ion),
            ]),
          ),
      ]),
    );
  }
}

class _HabitsW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _HabitsW();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final habits = s.db.query('habits', where: 'archived = 0', orderBy: 'created_at', limit: 6);
    final now = DateTime.now();
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Head('Привычки', onMore: () => Nav.to(context, Section.habits)),
        if (habits.isEmpty) Text('Привычек пока нет.', style: T.small),
        for (final h in habits)
          () {
            final done = s.ws.isHabitDone(h['id'] as String, now);
            return InkWell(
              onTap: () => s.ws.toggleHabit(h['id'] as String, now),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  AnimatedContainer(
                    duration: M.fast,
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(7), color: done ? C.aurora : Colors.transparent, border: Border.all(color: done ? C.aurora : C.textFaint, width: 1.5)),
                    child: done ? const Icon(Icons.check, size: 14, color: C.void_) : null,
                  ),
                  const SizedBox(width: S.md),
                  Expanded(child: Text(h['title'] as String, style: T.body.copyWith(color: done ? C.textDim : C.text))),
                  IconLabel(Icons.local_fire_department_outlined, '${s.ws.habitStreak(h['id'] as String)}', color: C.solar),
                ]),
              ),
            );
          }(),
      ]),
    );
  }
}

class _ScreenW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _ScreenW();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = dayKey(DateTime.now());
    final apps = s.analytics.appUsage(d, d);
    final cats = s.analytics.categoryTotals(apps);
    final total = cats.values.fold(0, (a, b) => a + b);
    final prod = productiveCategories.fold(0, (a, c) => a + (cats[c] ?? 0));
    final dist = distractingCategories.fold(0, (a, c) => a + (cats[c] ?? 0));
    return Panel(
      onTap: () => Nav.to(context, Section.analytics),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const _Head('Экранное время'),
        if (!s.platform.caps.usageStats && total == 0)
          Text('На этом устройстве ОС не даёт данных об экранном времени. Подробнее — в разделе Focus.', style: T.small)
        else ...[
          Text(fmtDuration(total), style: T.metric),
          const SizedBox(height: S.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: total == 0
                  ? const ColoredBox(color: C.surface3)
                  : Row(children: [
                      Expanded(flex: math.max(1, prod), child: const ColoredBox(color: C.plasma)),
                      Expanded(flex: math.max(1, dist), child: const ColoredBox(color: C.flare)),
                      Expanded(flex: math.max(1, total - prod - dist), child: const ColoredBox(color: C.surface3)),
                    ]),
            ),
          ),
          const SizedBox(height: S.sm),
          Text('продуктивно ${fmtDuration(prod)} · отвлечения ${fmtDuration(dist)}', style: T.small),
          for (final a in apps.take(3)) Padding(padding: const EdgeInsets.only(top: 4), child: Row(children: [Expanded(child: Text(a.name, style: T.small.copyWith(color: C.text))), Text(fmtDuration(a.foreground), style: T.mono.copyWith(fontSize: 12))])),
        ],
      ]),
    );
  }
}

class _DeadlinesW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _DeadlinesW();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final today = dayKey(DateTime.now());
    final week = dayKey(DateTime.now().add(const Duration(days: 7)));
    final tasks = s.db.query('tasks', where: "status != 'done' AND due_date > ? AND due_date <= ?", args: [today, week], orderBy: 'due_date, priority DESC', limit: 5);
    final projects = s.db.query('projects', where: "status != 'done' AND due_date >= ? AND due_date <= ?", args: [today, week], orderBy: 'due_date', limit: 3);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Head('Ближайшие дедлайны', onMore: () => Nav.to(context, Section.calendar)),
        if (tasks.isEmpty && projects.isEmpty) Text('На неделе дедлайнов нет.', style: T.small),
        for (final p in projects) _line('Проект: ${p['title']}', humanDay(p['due_date'] as String), C.ion),
        for (final t in tasks) _line(t['title'] as String, humanDay(t['due_date'] as String), C.priority(t['priority'] as int)),
      ]),
    );
  }

  Widget _line(String a, String b, Color c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: S.sm),
          Expanded(child: Text(a, style: T.body, maxLines: 1, overflow: TextOverflow.ellipsis)),
          Text(b, style: T.small),
        ]),
      );
}

class _CalendarW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _CalendarW();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = startOfDay(DateTime.now());
    final ev = s.ws.eventsBetween(d, d.add(const Duration(days: 1)));
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Head('Календарь сегодня', onMore: () => Nav.to(context, Section.calendar)),
        if (ev.isEmpty) Text('Событий нет.', style: T.small),
        for (final e in ev)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              Text(DateFormat('HH:mm').format(DateTime.fromMillisecondsSinceEpoch(e['starts_at'] as int)), style: T.mono),
              const SizedBox(width: S.md),
              Expanded(child: Text(e['title'] as String, style: T.body, maxLines: 1, overflow: TextOverflow.ellipsis)),
            ]),
          ),
      ]),
    );
  }
}

class _WeekW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _WeekW();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final days = s.analytics.daysBack(7);
    final f = s.analytics.focusByDay(days);
    return Panel(
      onTap: () => Nav.to(context, Section.analytics),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Head('Фокус за неделю · ${fmtDuration(f.fold(0, (a, d) => a + d.focusedSeconds))}'),
        BarSeriesChart(labels: days.map((d) => DateFormat('E', 'ru').format(parseDay(d))).toList(), values: f.map((d) => d.focusedSeconds / 60).toList(), color: C.plasma, height: 110, format: (v) => fmtDuration((v * 60).round())),
      ]),
    );
  }
}

class _FinanceW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _FinanceW();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final now = DateTime.now();
    final t = s.ws.financeTotals(DateTime(now.year, now.month), DateTime(now.year, now.month + 1));
    final f = NumberFormat.compact(locale: 'ru');
    return Panel(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AppScope(services: s, child: const Scaffold(body: SpaceBackground(child: FinanceScreen()))))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const _Head('Финансы месяца'),
        if (t.isEmpty) Text('Записей пока нет.', style: T.small),
        for (final e in t.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: S.sm),
            child: Row(children: [
              Text(e.key, style: T.mono),
              const Spacer(),
              Text('+${f.format(e.value.$1)}', style: T.mono.copyWith(color: C.aurora)),
              const SizedBox(width: S.md),
              Text('−${f.format(e.value.$2)}', style: T.mono.copyWith(color: C.flare)),
            ]),
          ),
      ]),
    );
  }
}

class _ProductW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _ProductW();
  @override
  Widget build(BuildContext context) => Panel(
        accent: C.nebula,
        onTap: () => Nav.to(context, Section.product),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Eyebrow('Product', color: C.nebula),
          const SizedBox(height: 6),
          Text('Спланировать день, разобрать цель или проанализировать неделю', style: T.h3),
          const SizedBox(height: S.md),
          Text(context.s.llmConfig?.isConfigured ?? false ? 'Открыть диалог →' : 'Подключите модель в настройках →', style: T.small.copyWith(color: C.nebula)),
        ]),
      );
}

class _ClockW extends StatefulWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _ClockW();
  @override
  State<_ClockW> createState() => _ClockWState();
}

class _ClockWState extends State<_ClockW> {
  Timer? t;
  static const zones = {'Ташкент': 'Asia/Tashkent', 'Москва': 'Europe/Moscow', 'Лондон': 'Europe/London', 'Нью-Йорк': 'America/New_York'};
  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const _Head('Мировое время'),
          for (final e in zones.entries)
            () {
              String time;
              try {
                time = DateFormat('HH:mm').format(tz.TZDateTime.now(tz.getLocation(e.value)));
              } catch (_) {
                time = '—';
              }
              return Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [Expanded(child: Text(e.key, style: T.body)), Text(time, style: T.mono.copyWith(color: C.text, fontSize: 15))]));
            }(),
        ]),
      );
}

class _NoteW extends StatefulWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _NoteW();
  @override
  State<_NoteW> createState() => _NoteWState();
}

class _NoteWState extends State<_NoteW> {
  final c = TextEditingController();
  @override
  Widget build(BuildContext context) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Head('Быстрая заметка', onMore: () => Nav.to(context, Section.notes)),
          TextField(controller: c, minLines: 3, maxLines: 5, decoration: const InputDecoration(hintText: 'Мысль, идея, ссылка…')),
          const SizedBox(height: S.sm),
          Align(
            alignment: Alignment.centerRight,
            child: Btn('Сохранить', dense: true, kind: BtnKind.ghost, onPressed: () {
              final t = c.text.trim();
              if (t.isEmpty) return;
              final first = t.split('\n').first;
              context.s.ws.createNote(title: first.length > 60 ? '${first.substring(0, 60)}…' : first, body: t, folder: 'Входящие');
              c.clear();
              toast(context, 'Заметка сохранена во «Входящие»');
            }),
          ),
        ]),
      );
}
