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
import '../../domain/focus_engine.dart' show FocusPhase;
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
  {'t': 'today', 's': 1},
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

  List<Map<String, dynamic>> get layout => (context.s.db.getKv<List<dynamic>>('dashboard.layout') ?? _defaultLayout).cast<Map<String, dynamic>>().where((m) => WidgetType.values.any((w) => w.name == m['t'])).toList();
  set layout(List<Map<String, dynamic>> v) => context.s.db.setKv('dashboard.layout', v);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ListenableBuilder(
      listenable: s.db.watch(['tasks', 'habits', 'habit_logs', 'goals', 'projects', 'focus_sessions', 'app_usage', 'events', 'kv', 'finance_entries']),
      builder: (context, _) {
        final now = DateTime.now();
        final greet = now.hour < 5
            ? 'Доброй ночи'
            : now.hour < 12
            ? 'Доброе утро'
            : now.hour < 18
            ? 'Добрый день'
            : 'Добрый вечер';
        final items = layout;
        return PageFrame(
          idx: '01',
          eyebrow: DateFormat('EEEE · d MMMM', 'ru').format(now),
          title: greet,
          subtitle: _summary(s, now),
          actions: MediaQuery.sizeOf(context).width < BP.compact && !editing
              ? [RoundIconBtn(Icons.tune, tooltip: 'Настроить главный экран', onTap: () => setState(() => editing = true))]
              : [
                  if (editing) Btn('Виджет', icon: Icons.add, dense: true, kind: BtnKind.ghost, onPressed: () => _add(context)),
                  Btn(editing ? 'Готово' : 'Настроить', icon: editing ? Icons.check : Icons.tune, dense: true, kind: BtnKind.ghost, onPressed: () => setState(() => editing = !editing)),
                  if (!editing)
                    Btn(
                      'Задача',
                      icon: Icons.add,
                      dense: true,
                      onPressed: () => showTaskEditor(context, dueDate: dayKey(DateTime.now())),
                    ),
                ],
          children: [
            if (editing)
              Padding(
                padding: const EdgeInsets.only(bottom: S.lg),
                child: Text('Меняйте порядок стрелками, ширину — третьей кнопкой, удаляйте лишнее. Макет сохраняется на устройстве и переносится в экспорте.', style: T.small),
              ),
            LayoutBuilder(
              builder: (context, c) {
                final cols = c.maxWidth >= 1000 ? 3 : (c.maxWidth >= 640 ? 2 : 1);
                return Masonry(
                  columns: cols,
                  gap: cols == 1 ? S.md : S.lg,
                  children: [
                    for (var i = 0; i < items.length; i++)
                      MasonrySpan(
                        span: (items[i]['s'] as int?) ?? 1,
                        child: _Editable(editing: editing, onUp: i == 0 ? null : () => _move(i, -1), onDown: i == items.length - 1 ? null : () => _move(i, 1), onSpan: () => _toggleSpan(i), onRemove: () => _remove(i), child: _build(WidgetType.values.byName(items[i]['t'] as String), (i + 1).toString().padLeft(2, '0'))),
                      ),
                  ],
                );
              },
            ),
            if (items.isEmpty)
              EmptyState(
                icon: Icons.dashboard_customize_outlined,
                title: 'Главный экран пуст',
                action: Btn('Добавить виджет', dense: true, onPressed: () => _add(context)),
              ),
          ],
        );
      },
    );
  }

  /// One honest line under the greeting, computed from real data.
  String _summary(Services s, DateTime now) {
    final today = dayKey(now);
    final open = s.db.select("SELECT COUNT(*) n FROM tasks WHERE deleted_at IS NULL AND parent_id IS NULL AND status != 'done' AND due_date = ?", [today]).first['n'] as int;
    final overdue = s.db.select("SELECT COUNT(*) n FROM tasks WHERE deleted_at IS NULL AND parent_id IS NULL AND status != 'done' AND due_date < ?", [today]).first['n'] as int;
    final parts = <String>[open == 0 ? 'На сегодня задач нет' : '$open ${plural(open, 'задача', 'задачи', 'задач')} на сегодня', if (overdue > 0) '$overdue ${plural(overdue, 'просрочена', 'просрочены', 'просрочено')}', s.focus.running ? 'Focus идёт' : 'Focus готов к запуску'];
    return parts.join(' · ');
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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(S.lg, S.lg, S.lg, S.lg),
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(S.lg, 0, S.lg, S.md),
              child: Eyebrow('Добавить виджет', idx: '+'),
            ),
            for (final w in WidgetType.values.where((w) => !present.contains(w.name)))
              ListTile(
                title: Text(w.title, style: T.body),
                subtitle: Text(w.hint, style: T.small),
                trailing: const Icon(Icons.add, color: C.ember),
                onTap: () {
                  layout = [
                    ...layout,
                    {'t': w.name, 's': w.span},
                  ];
                  Navigator.pop(ctx);
                },
              ),
            if (WidgetType.values.every((w) => present.contains(w.name)))
              Padding(
                padding: const EdgeInsets.all(S.lg),
                child: Text('Все виджеты уже на экране.', style: T.bodyDim),
              ),
          ],
        ),
      ),
    );
  }

  Widget _build(WidgetType t, String idx) => switch (t) {
    WidgetType.focus => _FocusW(idx),
    WidgetType.today => _TodayW(idx),
    WidgetType.goals => _GoalsW(idx),
    WidgetType.habits => _HabitsW(idx),
    WidgetType.screen => _ScreenW(idx),
    WidgetType.deadlines => _DeadlinesW(idx),
    WidgetType.calendar => _CalendarW(idx),
    WidgetType.week => _WeekW(idx),
    WidgetType.currency => CurrencyPanel(idx: idx),
    WidgetType.finance => _FinanceW(idx),
    WidgetType.product => _ProductW(idx),
    WidgetType.clock => _ClockW(idx),
    WidgetType.note => _NoteW(idx),
  };
}

/// Russian plural: 1 задача, 2 задачи, 5 задач.
String plural(int n, String one, String few, String many) {
  final m10 = n % 10, m100 = n % 100;
  if (m10 == 1 && m100 != 11) return one;
  if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return few;
  return many;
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
    return Stack(
      children: [
        IgnorePointer(child: Opacity(opacity: 0.5, child: child)),
        Positioned(
          top: 10,
          right: 10,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: C.raised,
              borderRadius: BorderRadius.circular(R.pill),
              border: Border.all(color: C.lineStrong),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(tooltip: 'Выше', visualDensity: VisualDensity.compact, onPressed: onUp, icon: const Icon(Icons.arrow_upward, size: 16)),
                IconButton(tooltip: 'Ниже', visualDensity: VisualDensity.compact, onPressed: onDown, icon: const Icon(Icons.arrow_downward, size: 16)),
                IconButton(tooltip: 'Ширина', visualDensity: VisualDensity.compact, onPressed: onSpan, icon: const Icon(Icons.width_normal_outlined, size: 16)),
                IconButton(
                  tooltip: 'Убрать',
                  visualDensity: VisualDensity.compact,
                  onPressed: onRemove,
                  icon: const Icon(Icons.close, size: 16, color: C.rose),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Mono counter shown at the right of a card header ("2 / 6 ГОТОВО").
Widget _count(String text, {Color color = C.textDim}) => Text(text.toUpperCase(), style: T.label.copyWith(color: color));

class _FocusW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _FocusW(this.idx);
  final String idx;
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
        final free = f.mode.focusMin == 0;
        final status = !f.running ? ('ГОТОВ', C.mint) : (f.phase == FocusPhase.breakTime ? ('ПЕРЕРЫВ', C.mint) : ('ИДЁТ', C.ice));
        return Panel(
          crosshairs: true,
          glow: C.ice,
          glowAt: const Alignment(0, -0.25),
          onTap: () => Nav.to(context, Section.focus),
          semanticLabel: 'Focus',
          child: LayoutBuilder(
            builder: (context, c) {
              final progress = f.running ? (free ? (f.elapsed % 3600) / 3600 : f.progress) : focused / goal;
              final dialText = f.running ? fmtClock(free ? f.elapsed : f.remaining) : (free ? '00:00' : '${f.mode.focusMin}');
              final caption = f.running ? (free ? 'прошло' : 'осталось') : (free ? 'секундомер' : 'минут');
              final dialLabel = f.running ? 'Сессия Focus идёт' : 'Focus: ${f.mode.focusMin} минут';
              final title = Text(f.running ? (f.task?['title'] as String? ?? 'Сессия идёт') : 'Готов к глубокой работе?', style: T.h2, maxLines: 2, overflow: TextOverflow.ellipsis);
              final sub = Text('${free ? f.mode.title : '${f.mode.focusMin} мин · ${f.mode.title}'} · сегодня ${fmtDuration(focused, short: true)} из ${fmtDuration(goal, short: true)}', style: T.small);
              final btn = Btn(f.running ? 'Открыть' : 'Начать', kind: f.running ? BtnKind.focus : BtnKind.primary, dense: c.maxWidth < 420, icon: f.running ? Icons.north_east : Icons.play_arrow_rounded, onPressed: () => Nav.to(context, Section.focus));
              if (c.maxWidth < 420) {
                // Phone: dial on the left, copy on the right (SIGNAL m/01).
                return Row(
                  children: [
                    FocusDial(size: 104, progress: progress, text: dialText, label: dialLabel),
                    const SizedBox(width: S.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Eyebrow('Focus', idx: idx, size: 9.5),
                          const SizedBox(height: 8),
                          title,
                          const SizedBox(height: 2),
                          sub,
                          const SizedBox(height: S.md),
                          btn,
                        ],
                      ),
                    ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Eyebrow('Focus', idx: idx)),
                      SignalDot(color: status.$2),
                      const SizedBox(width: 6),
                      Text(status.$1, style: T.label.copyWith(color: status.$2)),
                    ],
                  ),
                  const SizedBox(height: S.xl),
                  Center(
                    child: FocusDial(size: math.min(220.0, c.maxWidth * 0.78), progress: progress, text: dialText, caption: caption, label: dialLabel),
                  ),
                  const SizedBox(height: S.xl),
                  title,
                  const SizedBox(height: 4),
                  sub,
                  const SizedBox(height: S.lg),
                  Align(alignment: Alignment.centerLeft, child: btn),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _TodayW extends StatefulWidget {
  // ignore: prefer_const_constructors_in_immutables
  _TodayW(this.idx);
  final String idx;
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader(
            'Сегодня',
            idx: widget.idx,
            trailing: _count('$done / ${tasks.length} готово', color: C.mint),
            onOpen: () => Nav.to(context, Section.tasks),
            openLabel: 'Открыть задачи',
          ),
          Bar(value: tasks.isEmpty ? 0 : done / tasks.length, color: C.mint, height: 2),
          const SizedBox(height: S.sm),
          if (tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: S.md),
              child: Text('На сегодня задач нет. Добавьте первую или попросите Product спланировать день.', style: T.small),
            ),
          for (final t in tasks.take(7)) TaskTile(task: t, compact: true),
          if (tasks.length > 7)
            Padding(
              padding: const EdgeInsets.only(top: S.sm),
              child: Text('и ещё ${tasks.length - 7}', style: T.small),
            ),
          const SizedBox(height: S.md),
          TextField(
            controller: quick,
            decoration: InputDecoration(
              hintText: 'Задача на сегодня',
              isDense: true,
              prefixIcon: const Icon(Icons.add, size: 18, color: C.textDim),
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Center(widthFactor: 1, child: Bracket('enter', color: C.textFaint)),
              ),
            ),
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
        ],
      ),
    );
  }
}

class _GoalsW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _GoalsW(this.idx);
  final String idx;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final goals = s.db.query('goals', where: "status = 'active'", orderBy: 'priority DESC', limit: 4);
    final active = s.db.select("SELECT COUNT(*) n FROM goals WHERE deleted_at IS NULL AND status = 'active'").first['n'] as int;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader('Цели', idx: idx, trailing: _count('$active ${plural(active, 'активная', 'активные', 'активных')}'), onOpen: () => Nav.to(context, Section.goals), openLabel: 'Открыть цели'),
          if (goals.isEmpty) Text('Поставьте первую цель — Product поможет разложить её на шаги.', style: T.small),
          for (final (i, g) in goals.indexed) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: S.md),
                child: Hairline(),
              ),
            Row(
              children: [
                Expanded(
                  child: Text(g['title'] as String, style: T.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                Text('${(s.ws.goalProgress(g) * 100).round()}%', style: T.mono.copyWith(color: C.text)),
              ],
            ),
            const SizedBox(height: 8),
            Bar(value: s.ws.goalProgress(g), color: C.ember, height: 2),
            if (_goalMeta(g) case final m?) ...[const SizedBox(height: 8), Text(m, style: T.small)],
          ],
        ],
      ),
    );
  }

  String? _goalMeta(DbRow g) {
    final parts = <String>[if (g['target_value'] != null) '${_n(g['current_value'] as num)} / ${_n(g['target_value'] as num)}${g['unit'] == null ? '' : ' ${g['unit']}'}', if (g['due_date'] != null) 'до ${DateFormat('d MMM', 'ru').format(parseDay(g['due_date'] as String))}'];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static String _n(num v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

class _HabitsW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _HabitsW(this.idx);
  final String idx;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final habits = s.db.query('habits', where: 'archived = 0', orderBy: 'created_at', limit: 6);
    final now = DateTime.now();
    final doneCount = habits.where((h) => s.ws.isHabitDone(h['id'] as String, now)).length;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader(
            'Привычки',
            idx: idx,
            trailing: _count('$doneCount / ${habits.length}', color: doneCount > 0 && doneCount == habits.length ? C.mint : C.textDim),
            onOpen: () => Nav.to(context, Section.habits),
            openLabel: 'Открыть привычки',
          ),
          if (habits.isEmpty) Text('Привычек пока нет.', style: T.small),
          for (final h in habits)
            () {
              final id = h['id'] as String;
              final done = s.ws.isHabitDone(id, now);
              final streak = s.ws.habitStreak(id);
              return InkWell(
                onTap: () => s.ws.toggleHabit(id, now),
                child: Row(
                  children: [
                    CheckDot(state: done ? CheckState.done : CheckState.normal, label: done ? 'Снять отметку: ${h['title']}' : 'Отметить: ${h['title']}', onTap: () => s.ws.toggleHabit(id, now)),
                    const SizedBox(width: S.sm),
                    Expanded(
                      child: Text(
                        h['title'] as String,
                        style: T.body.copyWith(color: done ? C.textDim : C.text),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (streak >= 3)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(Icons.local_fire_department_outlined, size: 14, color: C.ember),
                      ),
                    Text('$streak дн', style: T.label.copyWith(color: streak >= 3 ? C.text : C.textDim)),
                  ],
                ),
              );
            }(),
        ],
      ),
    );
  }
}

class _ScreenW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _ScreenW(this.idx);
  final String idx;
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader('Экранное время', idx: idx, onOpen: () => Nav.to(context, Section.analytics), openLabel: 'Открыть аналитику'),
          if (!s.platform.caps.usageStats && total == 0) ...[
            const Bracket('нет данных'),
            const SizedBox(height: S.sm),
            Text('На этом устройстве ОС не даёт данных об экранном времени. Подробнее — в разделе Focus.', style: T.small),
          ] else ...[
            Text(fmtDuration(total), style: T.metric),
            const SizedBox(height: S.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: SizedBox(
                height: 4,
                child: total == 0
                    ? const ColoredBox(color: C.lineStrong)
                    : Row(
                        children: [
                          Expanded(
                            flex: math.max(1, prod),
                            child: const ColoredBox(color: C.ice),
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            flex: math.max(1, dist),
                            child: const ColoredBox(color: C.rose),
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            flex: math.max(1, total - prod - dist),
                            child: const ColoredBox(color: C.lineStrong),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: S.sm),
            Text('продуктивно ${fmtDuration(prod)} · отвлечения ${fmtDuration(dist)}', style: T.small),
            for (final a in apps.take(3))
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        a.name,
                        style: T.small.copyWith(color: C.text),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(fmtDuration(a.foreground), style: T.mono),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _DeadlinesW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _DeadlinesW(this.idx);
  final String idx;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final today = dayKey(DateTime.now());
    final week = dayKey(DateTime.now().add(const Duration(days: 7)));
    final tasks = s.db.query('tasks', where: "status != 'done' AND due_date > ? AND due_date <= ?", args: [today, week], orderBy: 'due_date, priority DESC', limit: 5);
    final projects = s.db.query('projects', where: "status != 'done' AND due_date >= ? AND due_date <= ?", args: [today, week], orderBy: 'due_date', limit: 3);
    final rows = [for (final p in projects) (p['title'] as String, 'Проект', p['due_date'] as String), for (final t in tasks) (t['title'] as String, 'Задача', t['due_date'] as String)]..sort((a, b) => a.$3.compareTo(b.$3));
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader('Ближайшие дедлайны', idx: idx, onOpen: () => Nav.to(context, Section.calendar), openLabel: 'Открыть календарь'),
          if (rows.isEmpty) Text('На неделе дедлайнов нет.', style: T.small),
          for (final (i, r) in rows.indexed) ...[
            if (i > 0) const Hairline(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    child: Column(
                      children: [
                        Text('${parseDay(r.$3).day}', style: T.figure.copyWith(fontSize: 22, fontWeight: FontWeight.w300)),
                        const SizedBox(height: 2),
                        Text(DateFormat('MMM', 'ru').format(parseDay(r.$3)).replaceAll('.', '').toUpperCase(), style: T.label.copyWith(fontSize: 9)),
                      ],
                    ),
                  ),
                  const SizedBox(width: S.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.$1, style: T.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                        Text('${r.$2} · ${_left(r.$3)}', style: T.small),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _left(String due) {
    final n = parseDay(due).difference(startOfDay(DateTime.now())).inDays;
    return n <= 0 ? 'сегодня' : (n == 1 ? 'завтра' : '$n ${plural(n, 'день', 'дня', 'дней')}');
  }
}

class _CalendarW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _CalendarW(this.idx);
  final String idx;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = startOfDay(DateTime.now());
    final ev = s.ws.eventsBetween(d, d.add(const Duration(days: 1)));
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader('Календарь сегодня', idx: idx, trailing: _count('${ev.length}'), onOpen: () => Nav.to(context, Section.calendar), openLabel: 'Открыть календарь'),
          if (ev.isEmpty) Text('Событий нет.', style: T.small),
          for (final e in ev)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Text(DateFormat('HH:mm').format(DateTime.fromMillisecondsSinceEpoch(e['starts_at'] as int)), style: T.mono.copyWith(color: C.ice)),
                  const SizedBox(width: S.md),
                  Expanded(
                    child: Text(e['title'] as String, style: T.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _WeekW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _WeekW(this.idx);
  final String idx;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final days = s.analytics.daysBack(7);
    final f = s.analytics.focusByDay(days);
    final total = f.fold(0, (a, d) => a + d.focusedSeconds);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader('Focus за неделю', idx: idx, onOpen: () => Nav.to(context, Section.analytics), openLabel: 'Открыть аналитику'),
          Text('${fmtDuration(total)} за 7 дней'.toUpperCase(), style: T.label.copyWith(color: C.ice)),
          const SizedBox(height: S.md),
          BarSeriesChart(labels: days.map((d) => DateFormat('E', 'ru').format(parseDay(d))).toList(), values: f.map((d) => d.focusedSeconds / 60).toList(), color: C.ice, height: 104, format: (v) => fmtDuration((v * 60).round())),
        ],
      ),
    );
  }
}

class _FinanceW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _FinanceW(this.idx);
  final String idx;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final now = DateTime.now();
    final t = s.ws.financeTotals(DateTime(now.year, now.month), DateTime(now.year, now.month + 1));
    final f = NumberFormat.compact(locale: 'ru');
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader('Финансы месяца', idx: idx, onOpen: () => Nav.to(context, Section.finance), openLabel: 'Открыть финансы'),
          if (t.isEmpty) Text('Записей пока нет.', style: T.small),
          for (final e in t.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: S.sm),
              child: Row(
                children: [
                  Text(e.key, style: T.label),
                  const Spacer(),
                  Text('+${f.format(e.value.$1)}', style: T.mono.copyWith(color: C.mint)),
                  const SizedBox(width: S.md),
                  Text('−${f.format(e.value.$2)}', style: T.mono.copyWith(color: C.rose)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ProductW extends StatelessWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _ProductW(this.idx);
  final String idx;
  @override
  Widget build(BuildContext context) {
    final ready = context.s.llmConfig?.isConfigured ?? false;
    return Panel(
      onTap: () => Nav.to(context, Section.product),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Eyebrow('Product', idx: idx)),
              Bracket(ready ? 'подключён' : 'не подключён', color: ready ? C.mint : C.textDim),
            ],
          ),
          const SizedBox(height: S.md),
          Text('Спланировать день, разобрать цель или проанализировать неделю', style: T.h3),
          const SizedBox(height: S.lg),
          Btn(ready ? 'Открыть диалог' : 'Подключить модель', dense: true, kind: BtnKind.ghost, icon: Icons.north_east, onPressed: () => Nav.to(context, ready ? Section.product : Section.settings)),
        ],
      ),
    );
  }
}

class _ClockW extends StatefulWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _ClockW(this.idx);
  final String idx;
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
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CardHeader('Мировое время', idx: widget.idx),
        for (final e in zones.entries)
          () {
            String time;
            try {
              time = DateFormat('HH:mm').format(tz.TZDateTime.now(tz.getLocation(e.value)));
            } catch (_) {
              time = '—';
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(e.key, style: T.body)),
                  Text(time, style: T.figure),
                ],
              ),
            );
          }(),
      ],
    ),
  );
}

class _NoteW extends StatefulWidget {
  // Not const on purpose: must rebuild with the dashboard on every data change.
  // ignore: prefer_const_constructors_in_immutables
  _NoteW(this.idx);
  final String idx;
  @override
  State<_NoteW> createState() => _NoteWState();
}

class _NoteWState extends State<_NoteW> {
  final c = TextEditingController();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CardHeader('Быстрая заметка', idx: widget.idx, onOpen: () => Nav.to(context, Section.notes), openLabel: 'Открыть заметки'),
        TextField(
          controller: c,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'Мысль, идея, ссылка…'),
        ),
        const SizedBox(height: S.sm),
        Align(
          alignment: Alignment.centerRight,
          child: Btn(
            'Сохранить',
            dense: true,
            kind: BtnKind.ghost,
            onPressed: () {
              final t = c.text.trim();
              if (t.isEmpty) return;
              final first = t.split('\n').first;
              context.s.ws.createNote(title: first.length > 60 ? '${first.substring(0, 60)}…' : first, body: t, folder: 'Входящие');
              c.clear();
              toast(context, 'Заметка сохранена во «Входящие»');
            },
          ),
        ),
      ],
    ),
  );
}
