import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../data/db.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import 'task_widgets.dart';

enum TaskView { today, upcoming, all, done }

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  TaskView view = TaskView.today;
  String query = '';
  final quick = TextEditingController();

  List<DbRow> _load() {
    final s = context.s;
    final q = query.isEmpty ? '' : ' AND title LIKE ?';
    final qa = query.isEmpty ? <Object?>[] : ['%$query%'];
    final today = dayKey(DateTime.now());
    return switch (view) {
      TaskView.today => s.ws.tasksForDay(DateTime.now()).where((t) => t['parent_id'] == null && (query.isEmpty || (t['title'] as String).toLowerCase().contains(query.toLowerCase()))).toList(),
      TaskView.upcoming => s.db.query('tasks', where: "status != 'done' AND parent_id IS NULL AND due_date > ?$q", args: [today, ...qa], orderBy: 'due_date, priority DESC'),
      TaskView.all => s.db.query('tasks', where: "status != 'done' AND parent_id IS NULL$q", args: qa, orderBy: "priority DESC, COALESCE(due_date, '9999'), sort"),
      TaskView.done => s.db.query('tasks', where: "status = 'done' AND parent_id IS NULL$q", args: qa, orderBy: 'completed_at DESC', limit: 200),
    };
  }

  void _quickAdd(String v) {
    final t = v.trim();
    if (t.isEmpty) return;
    context.s.ws.createTask(title: t, dueDate: view == TaskView.today ? dayKey(DateTime.now()) : null);
    quick.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ListenableBuilder(
      listenable: s.db.watch(['tasks', 'projects']),
      builder: (context, _) {
        final tasks = _load();
        final grouped = view == TaskView.upcoming;
        return PageFrame(
          eyebrow: 'Workspace',
          title: 'Задачи',
          actions: [Btn('Задача', icon: Icons.add, dense: true, onPressed: () => showTaskEditor(context, dueDate: view == TaskView.today ? dayKey(DateTime.now()) : null))],
          children: [
            Wrap(spacing: S.sm, runSpacing: S.sm, children: [
              for (final v in TaskView.values)
                Tag(switch (v) { TaskView.today => 'Сегодня', TaskView.upcoming => 'Предстоящие', TaskView.all => 'Все открытые', TaskView.done => 'Выполненные' },
                    selected: view == v, color: C.ion, onTap: () => setState(() => view = v)),
            ]),
            const SizedBox(height: S.lg),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: quick,
                  decoration: const InputDecoration(hintText: 'Быстро добавить задачу и нажать Enter', prefixIcon: Icon(Icons.add, color: C.textDim)),
                  onSubmitted: _quickAdd,
                ),
              ),
              const SizedBox(width: S.md),
              SizedBox(
                width: 200,
                child: TextField(decoration: const InputDecoration(hintText: 'Поиск', prefixIcon: Icon(Icons.search, color: C.textDim)), onChanged: (v) => setState(() => query = v)),
              ),
            ]),
            const SizedBox(height: S.lg),
            if (tasks.isEmpty)
              EmptyState(
                icon: Icons.check_circle_outline,
                title: view == TaskView.done ? 'Пока нет выполненных задач' : 'Задач нет',
                hint: view == TaskView.today ? 'Добавьте задачу или попросите Product составить план дня.' : null,
              )
            else
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: S.sm, vertical: S.sm),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (var i = 0; i < tasks.length; i++) ...[
                    if (grouped && (i == 0 || tasks[i]['due_date'] != tasks[i - 1]['due_date']))
                      Padding(padding: const EdgeInsets.fromLTRB(S.sm, S.md, S.sm, S.xs), child: Eyebrow(humanDay(tasks[i]['due_date'] as String?))),
                    TaskTile(task: tasks[i]),
                    if (i < tasks.length - 1) const Divider(indent: 44),
                  ],
                ]),
              ),
            if (view == TaskView.today) ...[
              const SizedBox(height: S.md),
              Text('В «Сегодня» входят задачи со сроком на сегодня, запланированные на сегодня и просроченные.', style: T.small),
            ],
          ],
        );
      },
    );
  }
}
