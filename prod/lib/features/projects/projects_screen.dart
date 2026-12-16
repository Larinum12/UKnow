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

class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ListenableBuilder(
      listenable: s.db.watch(['goals', 'projects', 'tasks']),
      builder: (context, _) {
        final goals = s.db.query('goals', where: "status = 'active'", orderBy: "CASE horizon WHEN 'long' THEN 0 WHEN 'mid' THEN 1 ELSE 2 END, priority DESC");
        final projects = s.db.query('projects', where: "status != 'done'", orderBy: 'priority DESC, created_at');
        final done = s.db.query('projects', where: "status = 'done'", orderBy: 'updated_at DESC', limit: 20);
        return PageFrame(
          eyebrow: 'Workspace',
          title: 'Цели и проекты',
          actions: [
            Btn('Цель', icon: Icons.flag_outlined, dense: true, kind: BtnKind.ghost, onPressed: () => editGoal(context)),
            Btn('Проект', icon: Icons.add, dense: true, onPressed: () => editProject(context)),
          ],
          children: [
            const SectionTitle('Цели'),
            if (goals.isEmpty)
              EmptyState(icon: Icons.flag_outlined, title: 'Целей пока нет', hint: 'Цель связывает проекты и задачи. Product может разложить большую цель на шаги.', action: Btn('Создать цель', dense: true, onPressed: () => editGoal(context))),
            AdaptiveGrid(minTile: 320, children: [for (final g in goals) _GoalCard(goal: g)]),
            const SectionTitle('Проекты'),
            if (projects.isEmpty) EmptyState(icon: Icons.folder_open, title: 'Нет активных проектов'),
            AdaptiveGrid(minTile: 320, children: [for (final p in projects) _ProjectCard(project: p)]),
            if (done.isNotEmpty) ...[
              const SectionTitle('Завершённые'),
              Wrap(spacing: S.sm, runSpacing: S.sm, children: [for (final p in done) Tag('✓ ${p['title']}', onTap: () => openProject(context, p))]),
            ],
          ],
        );
      },
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal});
  final DbRow goal;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = s.ws.goalProgress(goal);
    final projects = s.db.count('projects', where: 'goal_id = ?', args: [goal['id']]);
    final tasks = s.db.count('tasks', where: "goal_id = ? AND status != 'done'", args: [goal['id']]);
    return Panel(
      onTap: () => editGoal(context, goal: goal),
      child: Row(children: [
        Ring(value: p, size: 62, color: C.ion, child: Text('${(p * 100).round()}%', style: T.mono.copyWith(color: C.text, fontSize: 12))),
        const SizedBox(width: S.lg),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Eyebrow('${horizonLabels[goal['horizon']]} · ${goalCategories[goal['category']] ?? goal['category']}'),
            const SizedBox(height: 4),
            Text(goal['title'] as String, style: T.h3, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(
                [
                  if (goal['target_value'] != null) '${_num(goal['current_value'])} / ${_num(goal['target_value'])} ${goal['unit'] ?? ''}',
                  if (goal['due_date'] != null) 'до ${humanDay(goal['due_date'] as String)}',
                  'проектов: $projects',
                  'задач: $tasks',
                ].join(' · '),
                style: T.small),
          ]),
        ),
      ]),
    );
  }
}

String _num(Object? v) {
  final d = (v as num?)?.toDouble() ?? 0;
  return d == d.roundToDouble() ? d.toInt().toString() : d.toStringAsFixed(1);
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project});
  final DbRow project;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final (d, n) = s.ws.projectProgress(project['id'] as String);
    final goal = project['goal_id'] == null ? null : s.db.get('goals', project['goal_id'] as String);
    return Panel(
      onTap: () => openProject(context, project),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(project['title'] as String, style: T.h3, maxLines: 1, overflow: TextOverflow.ellipsis)),
          Tag(projectStatusLabels[project['status']]!, color: project['status'] == 'active' ? C.plasma : C.textDim, selected: project['status'] == 'active'),
        ]),
        if ((project['description'] as String).isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(project['description'] as String, style: T.small, maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
        const SizedBox(height: S.md),
        Bar(value: n == 0 ? 0 : d / n, color: C.plasma),
        const SizedBox(height: 6),
        Text(['$d из $n задач', if (project['due_date'] != null) 'срок ${humanDay(project['due_date'] as String)}', if (goal != null) 'цель: ${goal['title']}'].join(' · '), style: T.small),
      ]),
    );
  }
}

void openProject(BuildContext context, DbRow project) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AppScope(services: context.s, child: _ProjectPage(id: project['id'] as String))));
}

class _ProjectPage extends StatelessWidget {
  const _ProjectPage({required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent),
      extendBodyBehindAppBar: true,
      body: SpaceBackground(
        child: ListenableBuilder(
          listenable: s.db.watch(['projects', 'tasks']),
          builder: (context, _) {
            final p = s.db.get('projects', id);
            if (p == null) return const SizedBox();
            final open = s.ws.openTasks(projectId: id);
            final done = s.db.query('tasks', where: "project_id = ? AND status = 'done' AND parent_id IS NULL", args: [id], orderBy: 'completed_at DESC');
            final (d, n) = s.ws.projectProgress(id);
            return PageFrame(
              eyebrow: 'Проект · ${projectStatusLabels[p['status']]}',
              title: p['title'] as String,
              actions: [
                IconButton(onPressed: () => editProject(context, project: p), icon: const Icon(Icons.edit_outlined, color: C.textDim)),
                Btn('Задача', icon: Icons.add, dense: true, onPressed: () => showTaskEditor(context, projectId: id, goalId: p['goal_id'] as String?)),
              ],
              children: [
                if ((p['description'] as String).isNotEmpty) Text(p['description'] as String, style: T.bodyDim),
                const SizedBox(height: S.lg),
                Bar(value: n == 0 ? 0 : d / n, color: C.plasma, height: 8),
                const SizedBox(height: 6),
                Text('$d из $n задач выполнено', style: T.small),
                const SectionTitle('Открытые задачи'),
                if (open.isEmpty) Text('Нет открытых задач.', style: T.bodyDim),
                Panel(padding: const EdgeInsets.all(S.sm), child: Column(children: [for (final t in open) TaskTile(task: t)])),
                if (done.isNotEmpty) ...[
                  const SectionTitle('Выполненные'),
                  Panel(padding: const EdgeInsets.all(S.sm), child: Column(children: [for (final t in done) TaskTile(task: t, compact: true)])),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

Future<void> editProject(BuildContext context, {DbRow? project}) async {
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
                if (context.mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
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
