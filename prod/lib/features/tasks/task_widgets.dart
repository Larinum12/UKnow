import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/shell.dart';
import '../../data/db.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/analytics.dart';
import '../focus/focus_screen.dart';

const priorityLabels = ['Низкий', 'Обычный', 'Высокий', 'Критичный'];
const recurrenceLabels = {'none': 'Без повтора', 'daily': 'Каждый день', 'weekdays': 'По будням', 'weekly': 'Каждую неделю', 'monthly': 'Каждый месяц'};

String humanDay(String? d) {
  if (d == null) return '';
  final day = parseDay(d);
  final today = startOfDay(DateTime.now());
  final diff = day.difference(today).inDays;
  if (diff == 0) return 'Сегодня';
  if (diff == 1) return 'Завтра';
  if (diff == -1) return 'Вчера';
  return DateFormat('d MMM', 'ru').format(day);
}

class TaskTile extends StatelessWidget {
  const TaskTile({super.key, required this.task, this.compact = false});
  final DbRow task;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final done = task['status'] == 'done';
    final due = task['due_date'] as String?;
    final overdue = !done && due != null && due.compareTo(dayKey(DateTime.now())) < 0;
    final subs = s.ws.subtasks(task['id'] as String);
    final subsDone = subs.where((x) => x['status'] == 'done').length;
    final project = task['project_id'] == null ? null : s.db.get('projects', task['project_id'] as String);
    final spent = task['spent_seconds'] as int;
    return InkWell(
      borderRadius: BorderRadius.circular(R.md),
      onTap: () => showTaskEditor(context, task: task),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: compact ? 6 : 10, horizontal: S.sm),
        child: Row(
          children: [
            _Check(done: done, color: C.priority(task['priority'] as int), onTap: () => done ? s.ws.reopenTask(task['id'] as String) : s.ws.completeTask(task['id'] as String)),
            const SizedBox(width: S.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task['title'] as String,
                    style: T.body.copyWith(color: done ? C.textFaint : C.text, decoration: done ? TextDecoration.lineThrough : null, decorationColor: C.textFaint),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (!compact || due != null || project != null || subs.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Wrap(
                        spacing: 10,
                        children: [
                          if (due != null) Text(humanDay(due), style: T.small.copyWith(color: overdue ? C.flare : C.textDim)),
                          if (task['recurrence'] != 'none') const Icon(Icons.repeat, size: 13, color: C.textDim),
                          if (project != null) IconLabel(Icons.folder_outlined, project['title'] as String),
                          if (subs.isNotEmpty) Text('$subsDone/${subs.length}', style: T.small),
                          if (spent > 0) IconLabel(Icons.timer_outlined, fmtDuration(spent)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (!done)
              IconButton(
                tooltip: 'Focus на задаче',
                icon: const Icon(Icons.play_circle_outline, color: C.plasma, size: 22),
                onPressed: () {
                  FocusScreen.preselect = task;
                  Nav.to(context, Section.focus);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.done, required this.color, required this.onTap});
  final bool done;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    checked: done,
    label: done ? 'Вернуть задачу в работу' : 'Отметить выполненной',
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: AnimatedContainer(
          duration: M.fast,
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? C.aurora : Colors.transparent,
            border: Border.all(color: done ? C.aurora : color.withValues(alpha: 0.9), width: 1.6),
          ),
          child: done ? const Icon(Icons.check, size: 14, color: C.void_) : null,
        ),
      ),
    ),
  );
}

/// Create/edit a task. Returns when closed.
Future<void> showTaskEditor(BuildContext context, {DbRow? task, String? projectId, String? goalId, String? parentId, String? dueDate}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppScope(
        services: context.s,
        child: _TaskEditor(task: task, projectId: projectId, goalId: goalId, parentId: parentId, dueDate: dueDate),
      ),
    ),
  );
}

class _TaskEditor extends StatefulWidget {
  const _TaskEditor({this.task, this.projectId, this.goalId, this.parentId, this.dueDate});
  final DbRow? task;
  final String? projectId, goalId, parentId, dueDate;
  @override
  State<_TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<_TaskEditor> {
  late final title = TextEditingController(text: widget.task?['title'] as String? ?? '');
  late final notes = TextEditingController(text: widget.task?['notes'] as String? ?? '');
  late final tags = TextEditingController(text: ((widget.task?['tags'] as List?) ?? const []).join(', '));
  late int priority = widget.task?['priority'] as int? ?? 1;
  late String? due = widget.task?['due_date'] as String? ?? widget.dueDate;
  late String recurrence = widget.task?['recurrence'] as String? ?? 'none';
  late String? projectId = widget.task?['project_id'] as String? ?? widget.projectId;
  late String? goalId = widget.task?['goal_id'] as String? ?? widget.goalId;
  late int? estimate = widget.task?['estimate_minutes'] as int?;
  late int? remindAt = widget.task?['remind_at'] as int?;
  final sub = TextEditingController();

  bool get editing => widget.task != null;

  void _save() {
    final s = context.s;
    final t = title.text.trim();
    if (t.isEmpty) return;
    final tagList = tags.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    try {
      if (editing) {
        s.ws.updateTask(widget.task!['id'] as String, {
          'title': t,
          'notes': notes.text,
          'priority': priority,
          'due_date': due,
          'recurrence': recurrence,
          'project_id': projectId,
          'goal_id': goalId,
          'estimate_minutes': estimate,
          'tags': tagList,
          'remind_at': remindAt,
        });
      } else {
        s.ws.createTask(
          title: t,
          notes: notes.text,
          priority: priority,
          dueDate: due,
          recurrence: recurrence,
          projectId: projectId,
          goalId: goalId,
          parentId: widget.parentId,
          estimateMinutes: estimate,
          tags: tagList,
          remindAt: remindAt,
        );
      }
      s.notifier.syncReminders(s.db);
      Navigator.pop(context);
    } on ArgumentError catch (e) {
      toast(context, '${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final projects = s.db.query('projects', where: "status != 'done'", orderBy: 'title');
    final goals = s.db.query('goals', where: "status = 'active'", orderBy: 'title');
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(S.xl, 0, S.xl, S.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Eyebrow(
              editing
                  ? 'Задача'
                  : widget.parentId != null
                  ? 'Новая подзадача'
                  : 'Новая задача',
            ),
            const SizedBox(height: S.sm),
            TextField(
              controller: title,
              autofocus: !editing,
              style: T.h2,
              decoration: const InputDecoration(hintText: 'Что нужно сделать?', filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none),
              onSubmitted: (_) => _save(),
            ),
            TextField(
              controller: notes,
              minLines: 2,
              maxLines: 6,
              decoration: const InputDecoration(hintText: 'Заметки'),
            ),
            const SizedBox(height: S.lg),
            Wrap(
              spacing: S.sm,
              runSpacing: S.sm,
              children: [for (var i = 0; i < 4; i++) Tag(priorityLabels[i], color: C.priority(i), selected: priority == i, onTap: () => setState(() => priority = i))],
            ),
            const SizedBox(height: S.md),
            Wrap(
              spacing: S.sm,
              runSpacing: S.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Tag(
                  due == null ? 'Срок' : humanDay(due),
                  icon: Icons.event,
                  selected: due != null,
                  color: C.ion,
                  onTap: () async {
                    final d = await showDatePicker(context: context, initialDate: due == null ? DateTime.now() : parseDay(due!), firstDate: DateTime(2020), lastDate: DateTime(2100));
                    setState(() => due = d == null ? null : dayKey(d));
                  },
                ),
                if (due != null) Tag('Сегодня', onTap: () => setState(() => due = dayKey(DateTime.now()))),
                if (due != null) Tag('Убрать срок', onTap: () => setState(() => due = null)),
                PopupMenuButton<String>(
                  initialValue: recurrence,
                  onSelected: (v) => setState(() => recurrence = v),
                  itemBuilder: (_) => [for (final e in recurrenceLabels.entries) PopupMenuItem(value: e.key, child: Text(e.value))],
                  child: Tag(recurrenceLabels[recurrence]!, icon: Icons.repeat, selected: recurrence != 'none', color: C.ion),
                ),
                PopupMenuButton<int?>(
                  onSelected: (v) => setState(() => estimate = v),
                  itemBuilder: (_) => [
                    for (final m in [null, 15, 30, 45, 60, 90, 120, 180, 240]) PopupMenuItem(value: m, child: Text(m == null ? 'Без оценки' : fmtDuration(m * 60))),
                  ],
                  child: Tag(estimate == null ? 'Оценка' : fmtDuration(estimate! * 60), icon: Icons.timelapse, selected: estimate != null, color: C.ion),
                ),
                Tag(
                  remindAt == null ? 'Напомнить' : DateFormat('d MMM HH:mm', 'ru').format(DateTime.fromMillisecondsSinceEpoch(remindAt!)),
                  icon: Icons.notifications_none,
                  selected: remindAt != null,
                  color: C.solar,
                  onTap: () async {
                    final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime.now().subtract(const Duration(days: 1)), lastDate: DateTime(2100));
                    if (d == null || !context.mounted) return;
                    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(DateTime.now().add(const Duration(hours: 1))));
                    if (t == null) return;
                    setState(() => remindAt = DateTime(d.year, d.month, d.day, t.hour, t.minute).toUtc().millisecondsSinceEpoch);
                  },
                ),
              ],
            ),
            const SizedBox(height: S.md),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: projects.any((p) => p['id'] == projectId) ? projectId : null,
                    decoration: const InputDecoration(labelText: 'Проект'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Без проекта')),
                      for (final p in projects)
                        DropdownMenuItem(
                          value: p['id'] as String,
                          child: Text(p['title'] as String, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => setState(() => projectId = v),
                  ),
                ),
                const SizedBox(width: S.md),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: goals.any((g) => g['id'] == goalId) ? goalId : null,
                    decoration: const InputDecoration(labelText: 'Цель'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Без цели')),
                      for (final g in goals)
                        DropdownMenuItem(
                          value: g['id'] as String,
                          child: Text(g['title'] as String, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => setState(() => goalId = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: S.md),
            TextField(
              controller: tags,
              decoration: const InputDecoration(labelText: 'Теги через запятую'),
            ),
            if (editing) ...[
              SectionTitle('Подзадачи'),
              ListenableBuilder(
                listenable: s.db.watch(['tasks']),
                builder: (_, _) => Column(children: [for (final st in s.ws.subtasks(widget.task!['id'] as String)) TaskTile(task: st, compact: true)]),
              ),
              TextField(
                controller: sub,
                decoration: const InputDecoration(hintText: '+ Добавить подзадачу'),
                onSubmitted: (v) {
                  if (v.trim().isEmpty) return;
                  s.ws.createTask(title: v, parentId: widget.task!['id'] as String, projectId: projectId, goalId: goalId);
                  sub.clear();
                },
              ),
            ],
            const SizedBox(height: S.xl),
            Row(
              children: [
                if (editing)
                  Btn(
                    'Удалить',
                    kind: BtnKind.danger,
                    dense: true,
                    icon: Icons.delete_outline,
                    onPressed: () async {
                      final n = s.ws.subtasks(widget.task!['id'] as String).length;
                      if (await confirm(context, 'Удалить задачу?', n > 0 ? 'Вместе с ней будут удалены подзадачи: $n.' : 'Задача будет удалена.', ok: 'Удалить', danger: true)) {
                        s.ws.deleteTask(widget.task!['id'] as String);
                        if (context.mounted) Navigator.pop(context);
                      }
                    },
                  ),
                const Spacer(),
                Btn(editing ? 'Сохранить' : 'Создать', onPressed: _save),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
