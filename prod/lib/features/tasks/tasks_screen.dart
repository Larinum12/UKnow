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
  // Long lists render in pages so a big backlog stays responsive.
  static const _page = 100;
  int shown = _page;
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
        final w = MediaQuery.sizeOf(context).width;
        final compact = w < BP.compact;
        final columns = w >= 1100;
        final todayAll = s.ws.tasksForDay(DateTime.now()).where((t) => t['parent_id'] == null).toList();
        final todayDone = todayAll.where((t) => t['status'] == 'done').length;
        final viewTitle = switch (view) { TaskView.today => 'Сегодня', TaskView.upcoming => 'Предстоящие', TaskView.all => 'Все открытые', TaskView.done => 'Выполненные' };
        final listDone = tasks.where((t) => t['status'] == 'done').length;
        final quickField = TextField(
          controller: quick,
          decoration: InputDecoration(
            hintText: compact ? 'Быстро добавить задачу' : 'Быстро добавить задачу и нажать Enter',
            prefixIcon: const Icon(Icons.add, color: C.textDim, size: 20),
            suffixIcon: compact ? null : const Padding(padding: EdgeInsets.only(right: 12), child: Center(widthFactor: 1, child: Bracket('enter', color: C.textFaint))),
          ),
          onSubmitted: _quickAdd,
        );
        final search = TextField(
          decoration: const InputDecoration(hintText: 'Поиск', prefixIcon: Icon(Icons.search, color: C.textDim, size: 20)),
          onChanged: (v) => setState(() {
            query = v;
            shown = _page;
          }),
        );
        return PageFrame(
          idx: '04',
          eyebrow: 'Рабочая область',
          title: 'Задачи',
          subtitle: '${todayAll.length} на сегодня · $todayDone выполнено',
          actions: [Btn('Задача', icon: Icons.add, dense: true, onPressed: () => showTaskEditor(context, dueDate: view == TaskView.today ? dayKey(DateTime.now()) : null))],
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(children: [
                for (final v in TaskView.values)
                  Padding(
                    padding: const EdgeInsets.only(right: S.sm),
                    child: Tag(switch (v) { TaskView.today => 'Сегодня', TaskView.upcoming => 'Предстоящие', TaskView.all => 'Все открытые', TaskView.done => 'Выполненные' },
                        selected: view == v, onTap: () => setState(() {
                          view = v;
                          shown = _page;
                        })),
                  ),
              ]),
            ),
            const SizedBox(height: S.lg),
            if (compact) ...[quickField, const SizedBox(height: S.sm), search] else Row(children: [Expanded(child: quickField), const SizedBox(width: S.md), SizedBox(width: 320, child: search)]),
            const SizedBox(height: S.lg),
            if (tasks.isEmpty)
              EmptyState(
                icon: Icons.check_circle_outline,
                title: view == TaskView.done ? 'Пока нет выполненных задач' : 'Задач нет',
                hint: view == TaskView.today ? 'Добавьте задачу или попросите Product составить план дня.' : null,
              )
            else
              Panel(
                padding: EdgeInsets.fromLTRB(compact ? S.sm : S.lg, S.md, compact ? S.sm : S.lg, S.sm),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, S.md),
                    child: Row(children: [
                      SizedBox(width: 48, child: Text('01', style: T.label.copyWith(color: C.ember))),
                      Expanded(child: Text(viewTitle.toUpperCase(), style: T.label)),
                      if (columns) ...[SizedBox(width: 180, child: Text('ПРОЕКТ', style: T.label)), SizedBox(width: 96, child: Text('ПРИОРИТЕТ', style: T.label))],
                      SizedBox(width: 44, child: Text(view == TaskView.done ? '${tasks.length}' : '$listDone/${tasks.length}', textAlign: TextAlign.end, style: T.label.copyWith(color: C.mint))),
                    ]),
                  ),
                  const Hairline(soft: false),
                  for (var i = 0; i < tasks.length && i < shown; i++) ...[
                    if (grouped && (i == 0 || tasks[i]['due_date'] != tasks[i - 1]['due_date']))
                      Padding(padding: const EdgeInsets.fromLTRB(S.sm, S.lg, S.sm, S.xs), child: Eyebrow(humanDay(tasks[i]['due_date'] as String?))),
                    TaskTile(task: tasks[i], columns: columns),
                  ],
                  if (tasks.length > shown)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: S.md),
                      child: Center(
                        child: Btn('Показать ещё ${tasks.length - shown > _page ? _page : tasks.length - shown} из ${tasks.length - shown}',
                            kind: BtnKind.ghost, dense: true, icon: Icons.expand_more, onPressed: () => setState(() => shown += _page)),
                      ),
                    ),
                ]),
              ),
            const SizedBox(height: S.md),
            Wrap(alignment: WrapAlignment.spaceBetween, spacing: S.lg, runSpacing: S.sm, children: [
              if (view == TaskView.today) Text('В «Сегодня» входят задачи со сроком на сегодня, запланированные на сегодня и просроченные.', style: T.small),
              Wrap(spacing: S.lg, runSpacing: S.xs, children: [
                for (final (c, l) in const [(C.ember, 'высокий'), (C.textSoft, 'обычный'), (C.textFaint, 'низкий'), (C.rose, 'просрочено')])
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 11, height: 11, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c, width: 1.4))),
                    const SizedBox(width: 6),
                    Text(l.toUpperCase(), style: T.label.copyWith(fontSize: 9.5)),
                  ]),
              ]),
            ]),
          ],
        );
      },
    );
  }
}
