import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../data/db.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../tasks/task_widgets.dart';

const horizonLabels = {'long': 'Долгосрочная', 'mid': 'Среднесрочная', 'short': 'Краткосрочная'};
const projectStatusLabels = {'planned': 'Запланирован', 'active': 'Активен', 'paused': 'На паузе', 'done': 'Завершён'};
const goalCategories = {'career': 'Карьера', 'business': 'Бизнес', 'learning': 'Обучение', 'health': 'Здоровье', 'fitness': 'Спорт', 'finance': 'Финансы', 'personal': 'Личное', 'general': 'Общее'};

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});
  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  /// Project opened inline, so the shell (sidebar, tab bar) stays in place.
  String? openId;

  void open(String id) => setState(() => openId = id);
  void close() => setState(() => openId = null);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    if (openId != null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) close();
        },
        child: _ProjectDetail(id: openId!, onBack: close),
      );
    }
    return ListenableBuilder(
      listenable: s.db.watch(['goals', 'projects', 'tasks']),
      builder: (context, _) {
        final goals = s.db.query('goals', where: "status = 'active'", orderBy: "CASE horizon WHEN 'long' THEN 0 WHEN 'mid' THEN 1 ELSE 2 END, priority DESC");
        final projects = s.db.query('projects', where: "status != 'done'", orderBy: 'priority DESC, created_at');
        final done = s.db.query('projects', where: "status = 'done'", orderBy: 'updated_at DESC', limit: 20);
        return PageFrame(
          idx: '05',
          eyebrow: 'Рабочая область',
          title: 'Цели и проекты',
          actions: [
            Btn('Цель', icon: Icons.flag_outlined, dense: true, kind: BtnKind.ghost, onPressed: () => editGoal(context)),
            Btn('Проект', icon: Icons.add, dense: true, onPressed: () => editProject(context)),
          ],
          children: [
            SectionTitle('Цели', idx: 'A', trailing: Text('${goals.length}', style: T.label)),
            if (goals.isEmpty)
              EmptyState(icon: Icons.flag_outlined, title: 'Целей пока нет', hint: 'Цель связывает проекты и задачи. Product может разложить большую цель на шаги.', action: Btn('Создать цель', dense: true, onPressed: () => editGoal(context))),
            AdaptiveGrid(minTile: 340, children: [for (final (i, g) in goals.indexed) _GoalCard(goal: g, n: i + 1)]),
            SectionTitle('Проекты', idx: 'B', trailing: Text('${projects.length}', style: T.label)),
            if (projects.isEmpty) EmptyState(icon: Icons.folder_open, title: 'Нет активных проектов'),
            for (final p in projects) Padding(padding: const EdgeInsets.only(bottom: S.md), child: _ProjectRow(project: p)),
            if (done.isNotEmpty) ...[
              SectionTitle('Завершённые', idx: 'C', trailing: Text('${done.length}', style: T.label)),
              Wrap(spacing: S.sm, runSpacing: S.sm, children: [for (final p in done) Tag('✓ ${p['title']}', onTap: () => openProject(context, p))]),
            ],
          ],
        );
      },
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal, required this.n});
  final DbRow goal;
  final int n;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = s.ws.goalProgress(goal);
    final projects = s.db.count('projects', where: 'goal_id = ?', args: [goal['id']]);
    final tasks = s.db.count('tasks', where: "goal_id = ? AND status != 'done'", args: [goal['id']]);
    return Panel(
      crosshairs: true,
      onTap: () => editGoal(context, goal: goal),
      semanticLabel: 'Цель: ${goal['title']}, ${(p * 100).round()}%',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(n.toString().padLeft(2, '0'), style: T.metricXL.copyWith(fontSize: 44, color: C.ghost))),
          Ring(value: p, size: 58, stroke: 2, color: C.ember, child: Text('${(p * 100).round()}%', style: T.label.copyWith(color: C.text, letterSpacing: 0.5))),
        ]),
        const SizedBox(height: S.lg),
        Text('${horizonLabels[goal['horizon']]} · ${goalCategories[goal['category']] ?? goal['category']}'.toUpperCase(), style: T.label.copyWith(color: C.ember)),
        const SizedBox(height: 8),
        Text(goal['title'] as String, style: T.h2.copyWith(fontSize: 19), maxLines: 2, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 6),
        Text(
            [
              if (goal['target_value'] != null) '${_num(goal['current_value'])} / ${_num(goal['target_value'])} ${goal['unit'] ?? ''}'.trim(),
              if (goal['due_date'] != null) 'до ${humanDay(goal['due_date'] as String)}',
              'проектов: $projects',
              'задач: $tasks',
            ].join(' · '),
            style: T.small),
      ]),
    );
  }
}

String _num(Object? v) {
  final d = (v as num?)?.toDouble() ?? 0;
  return d == d.roundToDouble() ? d.toInt().toString() : d.toStringAsFixed(1);
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.status);
  final String status;
  @override
  Widget build(BuildContext context) {
    final c = switch (status) { 'active' => C.mint, 'paused' => C.textDim, 'done' => C.mint, _ => C.textSoft };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: c.withValues(alpha: 0.4)), color: c.withValues(alpha: 0.06)),
      child: Text((projectStatusLabels[status] ?? status).toUpperCase(), style: T.label.copyWith(color: c, fontSize: 9.5)),
    );
  }
}

class _ProjectRow extends StatelessWidget {
  const _ProjectRow({required this.project});
  final DbRow project;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final (d, n) = s.ws.projectProgress(project['id'] as String);
    final goal = project['goal_id'] == null ? null : s.db.get('goals', project['goal_id'] as String);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final meta = Text(['$d из $n задач', if (project['due_date'] != null) 'срок ${humanDay(project['due_date'] as String)}', if (goal != null) 'цель: ${goal['title']}'].join(' · '), style: T.small, maxLines: 2, overflow: TextOverflow.ellipsis);
    final progress = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Bar(value: n == 0 ? 0 : d / n, color: C.ember, height: 2),
      const SizedBox(height: 8),
      Text('$d / $n', style: T.label),
    ]);
    return Panel(
      onTap: () => openProject(context, project),
      semanticLabel: 'Проект: ${project['title']}',
      child: Row(children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: C.sunken, borderRadius: BorderRadius.circular(R.md), border: Border.all(color: C.line)),
          child: const Icon(Icons.account_tree_outlined, size: 19, color: C.ember),
        ),
        const SizedBox(width: S.lg),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(project['title'] as String, style: T.h2, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            meta,
            if (!wide) ...[const SizedBox(height: S.md), progress],
          ]),
        ),
        if (wide) ...[const SizedBox(width: S.xl), SizedBox(width: 220, child: progress), const SizedBox(width: S.xl), _StatusChip(project['status'] as String)],
        const SizedBox(width: S.md),
        const IgnorePointer(child: RoundIconBtn(Icons.chevron_right, tooltip: 'Открыть проект')),
      ]),
    );
  }
}

void openProject(BuildContext context, DbRow project) {
  final host = context.findAncestorStateOfType<_ProjectsScreenState>();
  if (host != null) {
    host.open(project['id'] as String);
    return;
  }
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (ctx) => AppScope(
      services: context.s,
      child: Scaffold(body: SignalBackground(child: _ProjectDetail(id: project['id'] as String, onBack: () => Navigator.of(ctx).pop()))),
    ),
  ));
}

class _ProjectDetail extends StatelessWidget {
  const _ProjectDetail({required this.id, required this.onBack});
  final String id;
  final VoidCallback onBack;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ListenableBuilder(
      listenable: s.db.watch(['projects', 'tasks', 'goals']),
      builder: (context, _) {
        final p = s.db.get('projects', id);
        if (p == null) {
          return PageFrame(title: 'Проект удалён', leading: _BackLink(onBack: onBack), children: [Text('Этот проект больше не существует.', style: T.bodyDim)]);
        }
        final open = s.ws.openTasks(projectId: id);
        final done = s.db.query('tasks', where: "project_id = ? AND status = 'done' AND parent_id IS NULL", args: [id], orderBy: 'completed_at DESC');
        final (d, n) = s.ws.projectProgress(id);
        final goal = p['goal_id'] == null ? null : s.db.get('goals', p['goal_id'] as String);
        final due = p['due_date'] as String?;
        final left = due == null ? null : parseDay(due).difference(startOfDay(DateTime.now())).inDays;
        final compact = MediaQuery.sizeOf(context).width < BP.compact;
        Widget stat(String label, String value, {Color color = C.text}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label.toUpperCase(), style: T.label),
              const SizedBox(height: 10),
              Text(value, style: (compact ? T.figure : T.metric.copyWith(fontSize: 28)).copyWith(color: color), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]);
        final stats = [
          stat('Прогресс', '$d / $n'),
          stat('Срок', due == null ? '—' : humanDay(due)),
          stat('Осталось', left == null ? '—' : (left < 0 ? 'просрочен' : '$left дн.'), color: left != null && left < 0 ? C.rose : C.text),
          stat('Цель', goal?['title'] as String? ?? '—'),
        ];
        return PageFrame(
          leading: _BackLink(onBack: onBack),
          idx: '05',
          eyebrow: 'Проект · ${projectStatusLabels[p['status']]}',
          title: p['title'] as String,
          actions: [
            Btn('Изменить', icon: Icons.edit_outlined, dense: true, kind: BtnKind.ghost, onPressed: () => editProject(context, project: p, onDeleted: onBack)),
            Btn('Задача', icon: Icons.add, dense: true, onPressed: () => showTaskEditor(context, projectId: id, goalId: p['goal_id'] as String?)),
          ],
          children: [
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (compact)
                  Wrap(runSpacing: S.lg, children: [for (final w in stats) FractionallySizedBox(widthFactor: 0.5, child: w)])
                else
                  IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      for (final (i, w) in stats.indexed) ...[
                        if (i > 0) const Padding(padding: EdgeInsets.symmetric(horizontal: S.lg), child: VerticalDivider(width: 1, color: C.line)),
                        Expanded(child: w),
                      ],
                    ]),
                  ),
                const SizedBox(height: S.lg),
                Bar(value: n == 0 ? 0 : d / n, color: C.ember, height: 3),
                const SizedBox(height: S.sm),
                Text('$d из $n ${n == 1 ? 'задачи' : 'задач'} выполнено', style: T.small),
              ]),
            ),
            if ((p['description'] as String).isNotEmpty) ...[const SizedBox(height: S.lg), Text(p['description'] as String, style: T.bodySoft)],
            SectionTitle('Открытые задачи', idx: '01', trailing: Text('${open.length}', style: T.label)),
            if (open.isEmpty) Text('Нет открытых задач.', style: T.bodyDim) else Panel(padding: const EdgeInsets.symmetric(horizontal: S.md, vertical: S.xs), child: Column(children: [for (final t in open) TaskTile(task: t)])),
            SectionTitle('Выполненные', idx: '02', trailing: Text('${done.length}', style: T.label)),
            if (done.isEmpty) Text('Пока нет выполненных задач в этом проекте.', style: T.bodyDim) else Panel(padding: const EdgeInsets.symmetric(horizontal: S.md, vertical: S.xs), child: Column(children: [for (final t in done) TaskTile(task: t, compact: true)])),
          ],
        );
      },
    );
  }
}

class _BackLink extends StatelessWidget {
  const _BackLink({required this.onBack});
  final VoidCallback onBack;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Назад к целям и проектам',
        excludeSemantics: true,
        child: InkWell(
          onTap: onBack,
          borderRadius: BorderRadius.circular(R.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.arrow_back, size: 15, color: C.textSoft),
              const SizedBox(width: 8),
              Text('ЦЕЛИ И ПРОЕКТЫ', style: T.label.copyWith(color: C.textSoft)),
            ]),
          ),
        ),
      );
}

Future<void> editProject(BuildContext context, {DbRow? project, VoidCallback? onDeleted}) async {
  final s = context.s;
  final title = TextEditingController(text: project?['title'] as String? ?? '');
  final desc = TextEditingController(text: project?['description'] as String? ?? '');
  String status = project?['status'] as String? ?? 'active';
  String? goalId = project?['goal_id'] as String?;
  String? due = project?['due_date'] as String?;
  final goals = s.db.query('goals', where: "status = 'active'");
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(project == null ? 'Новый проект' : 'Проект', style: T.h2),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: title, autofocus: project == null, decoration: const InputDecoration(labelText: 'Название')),
              const SizedBox(height: S.md),
              TextField(controller: desc, minLines: 2, maxLines: 5, decoration: const InputDecoration(labelText: 'Описание')),
              const SizedBox(height: S.md),
              DropdownButtonFormField<String?>(
                initialValue: goals.any((g) => g['id'] == goalId) ? goalId : null,
                decoration: const InputDecoration(labelText: 'Цель'),
                isExpanded: true,
                items: [const DropdownMenuItem(value: null, child: Text('Без цели')), for (final g in goals) DropdownMenuItem(value: g['id'] as String, child: Text(g['title'] as String))],
                onChanged: (v) => set(() => goalId = v),
              ),
              const SizedBox(height: S.md),
              Wrap(spacing: S.sm, runSpacing: S.sm, children: [
                for (final e in projectStatusLabels.entries) Tag(e.value, selected: status == e.key, color: C.plasma, onTap: () => set(() => status = e.key)),
                Tag(due == null ? 'Срок' : humanDay(due), icon: Icons.event, selected: due != null, color: C.ion, onTap: () async {
                  final d = await showDatePicker(context: ctx, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
                  set(() => due = d == null ? null : dayKey(d));
                }),
              ]),
            ]),
          ),
        ),
        actions: [
          if (project != null)
            Btn('Удалить', kind: BtnKind.danger, dense: true, onPressed: () async {
              if (await confirm(ctx, 'Удалить проект?', 'Задачи проекта останутся, но будут отвязаны от него.', danger: true, ok: 'Удалить')) {
                s.db.transaction(() {
                  for (final t in s.db.query('tasks', where: 'project_id = ?', args: [project['id']])) {
                    s.db.update('tasks', t['id'] as String, {'project_id': null});
                  }
                  s.db.delete('projects', project['id'] as String);
                });
                if (ctx.mounted) Navigator.pop(ctx);
                onDeleted?.call();
              }
            }),
          Btn('Сохранить', dense: true, onPressed: () {
            try {
              if (project == null) {
                final p = s.ws.createProject(title: title.text, description: desc.text, status: status, goalId: goalId, dueDate: due);
                s.ws.updateProject(p['id'] as String, {'status': status});
              } else {
                s.ws.updateProject(project['id'] as String, {'title': title.text.trim(), 'description': desc.text, 'status': status, 'goal_id': goalId, 'due_date': due});
              }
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

Future<void> editGoal(BuildContext context, {DbRow? goal}) async {
  final s = context.s;
  final title = TextEditingController(text: goal?['title'] as String? ?? '');
  final desc = TextEditingController(text: goal?['description'] as String? ?? '');
  final target = TextEditingController(text: goal?['target_value'] == null ? '' : _num(goal!['target_value']));
  final current = TextEditingController(text: goal == null ? '' : _num(goal['current_value']));
  final unit = TextEditingController(text: goal?['unit'] as String? ?? '');
  String horizon = goal?['horizon'] as String? ?? 'mid';
  String category = goal?['category'] as String? ?? 'general';
  String? due = goal?['due_date'] as String?;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(goal == null ? 'Новая цель' : 'Цель', style: T.h2),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextField(controller: title, autofocus: goal == null, decoration: const InputDecoration(labelText: 'Чего вы хотите достичь?')),
              const SizedBox(height: S.md),
              TextField(controller: desc, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Почему это важно / критерий успеха')),
              const SizedBox(height: S.md),
              Wrap(spacing: S.sm, runSpacing: S.sm, children: [for (final e in horizonLabels.entries) Tag(e.value, selected: horizon == e.key, color: C.ion, onTap: () => set(() => horizon = e.key))]),
              const SizedBox(height: S.sm),
              Wrap(spacing: S.sm, runSpacing: S.sm, children: [for (final e in goalCategories.entries) Tag(e.value, selected: category == e.key, color: C.nebula, onTap: () => set(() => category = e.key))]),
              const SizedBox(height: S.md),
              Row(children: [
                Expanded(child: TextField(controller: current, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Текущее'))),
                const SizedBox(width: S.sm),
                Expanded(child: TextField(controller: target, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Цель (число)'))),
                const SizedBox(width: S.sm),
                Expanded(child: TextField(controller: unit, decoration: const InputDecoration(labelText: 'Ед.'))),
              ]),
              const SizedBox(height: 6),
              Text('Без числовой цели прогресс считается по связанным задачам и проектам.', style: T.small),
              const SizedBox(height: S.md),
              Align(
                alignment: Alignment.centerLeft,
                child: Tag(due == null ? 'Дедлайн' : 'до ${humanDay(due)}', icon: Icons.event, selected: due != null, color: C.ion, onTap: () async {
                  final d = await showDatePicker(context: ctx, initialDate: DateTime.now().add(const Duration(days: 30)), firstDate: DateTime(2020), lastDate: DateTime(2100));
                  set(() => due = d == null ? null : dayKey(d));
                }),
              ),
            ]),
          ),
        ),
        actions: [
          if (goal != null) ...[
            Btn('Удалить', kind: BtnKind.danger, dense: true, onPressed: () {
              s.db.delete('goals', goal['id'] as String);
              Navigator.pop(ctx);
            }),
            Btn('Достигнута', kind: BtnKind.ghost, dense: true, onPressed: () {
              s.ws.updateGoal(goal['id'] as String, {'status': 'done'});
              Navigator.pop(ctx);
            }),
          ],
          Btn('Сохранить', dense: true, onPressed: () {
            final tv = double.tryParse(target.text.replaceAll(',', '.'));
            final cv = double.tryParse(current.text.replaceAll(',', '.')) ?? 0;
            try {
              if (goal == null) {
                final g = s.ws.createGoal(title: title.text, description: desc.text, horizon: horizon, category: category, targetValue: tv, unit: unit.text.isEmpty ? null : unit.text, dueDate: due);
                s.ws.updateGoal(g['id'] as String, {'current_value': cv});
              } else {
                s.ws.updateGoal(goal['id'] as String, {'title': title.text.trim(), 'description': desc.text, 'horizon': horizon, 'category': category, 'target_value': tv, 'current_value': cv, 'unit': unit.text.isEmpty ? null : unit.text, 'due_date': due});
              }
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
