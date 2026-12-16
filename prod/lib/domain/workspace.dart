import '../data/db.dart';

/// Business rules for Workspace entities (tasks, projects, goals, habits,
/// notes, calendar, finance). UI and the Product agent both go through this
/// layer, so validation lives in exactly one place.
class Workspace {
  Workspace(this.db);
  final Db db;

  static const taskStatuses = {'todo', 'doing', 'done'};
  static const recurrences = {'none', 'daily', 'weekdays', 'weekly', 'monthly'};
  static const projectStatuses = {'planned', 'active', 'paused', 'done'};
  static const goalHorizons = {'long', 'mid', 'short'};
  static const eventKinds = {'event', 'work', 'study', 'training', 'deadline', 'rest'};
  static const financeKinds = {'income', 'expense'};

  // ------------------------------------------------------------------ tasks

  DbRow createTask({
    required String title,
    String notes = '',
    int priority = 1,
    String? dueDate,
    int? scheduledAt,
    int? estimateMinutes,
    String? projectId,
    String? goalId,
    String? parentId,
    List<String> tags = const [],
    String recurrence = 'none',
    int? remindAt,
  }) {
    final t = title.trim();
    if (t.isEmpty) throw ArgumentError('Название задачи не может быть пустым');
    _checkDay(dueDate);
    if (!recurrences.contains(recurrence)) throw ArgumentError('Неизвестный повтор: $recurrence');
    if (parentId != null && db.get('tasks', parentId) == null) throw ArgumentError('Родительская задача не найдена');
    if (projectId != null && db.get('projects', projectId) == null) throw ArgumentError('Проект не найден');
    if (goalId != null && db.get('goals', goalId) == null) throw ArgumentError('Цель не найдена');
    return db.insert('tasks', {
      'title': t,
      'notes': notes,
      'status': 'todo',
      'priority': priority.clamp(0, 3),
      'due_date': dueDate,
      'scheduled_at': scheduledAt,
      'estimate_minutes': estimateMinutes,
      'project_id': projectId,
      'goal_id': goalId,
      'parent_id': parentId,
      'tags': tags,
      'recurrence': recurrence,
      'remind_at': remindAt,
      'sort': nowMs().toDouble(),
    });
  }

  DbRow? updateTask(String id, Map<String, Object?> patch) {
    final allowed = {
      'title', 'notes', 'status', 'priority', 'due_date', 'scheduled_at', 'estimate_minutes',
      'project_id', 'goal_id', 'parent_id', 'tags', 'recurrence', 'remind_at', 'sort',
    };
    final p = {for (final e in patch.entries) if (allowed.contains(e.key)) e.key: e.value};
    if (p['title'] is String && (p['title'] as String).trim().isEmpty) throw ArgumentError('Пустое название');
    if (p.containsKey('status') && !taskStatuses.contains(p['status'])) throw ArgumentError('Неизвестный статус');
    if (p.containsKey('due_date')) _checkDay(p['due_date'] as String?);
    if (p['status'] == 'done') return completeTask(id, extra: p);
    if (p.containsKey('status')) p['completed_at'] = null;
    return db.update('tasks', id, p);
  }

  /// Completes a task. Recurring tasks spawn their next occurrence.
  DbRow? completeTask(String id, {Map<String, Object?> extra = const {}}) {
    final t = db.get('tasks', id);
    if (t == null) return null;
    return db.transaction(() {
      final done = db.update('tasks', id, {...extra, 'status': 'done', 'completed_at': nowMs()});
      final rec = t['recurrence'] as String;
      if (rec != 'none' && t['status'] != 'done') {
        final base = t['due_date'] != null ? parseDay(t['due_date'] as String) : startOfDay(DateTime.now());
        final next = nextOccurrence(base, rec);
        db.insert('tasks', {
          ...Map.of(t)..removeWhere((k, _) => const {'id', 'created_at', 'updated_at', 'deleted_at', 'device_id', 'version'}.contains(k)),
          'status': 'todo',
          'completed_at': null,
          'spent_seconds': 0,
          'due_date': dayKey(next),
          'scheduled_at': t['scheduled_at'] == null
              ? null
              : (t['scheduled_at'] as int) + next.difference(base).inMilliseconds,
        });
      }
      return done;
    });
  }

  static DateTime nextOccurrence(DateTime from, String rec) {
    switch (rec) {
      case 'daily':
        return from.add(const Duration(days: 1));
      case 'weekdays':
        var d = from.add(const Duration(days: 1));
        while (d.weekday > 5) {
          d = d.add(const Duration(days: 1));
        }
        return d;
      case 'weekly':
        return from.add(const Duration(days: 7));
      case 'monthly':
        final m = DateTime(from.year, from.month + 1, 1);
        final lastDay = DateTime(m.year, m.month + 1, 0).day;
        return DateTime(m.year, m.month, from.day > lastDay ? lastDay : from.day);
      default:
        return from;
    }
  }

  DbRow? reopenTask(String id) => db.update('tasks', id, {'status': 'todo', 'completed_at': null});

  /// Deletes a task and its subtasks (soft delete).
  List<DbRow> deleteTask(String id) {
    final removed = <DbRow>[];
    void rec(String tid) {
      final r = db.get('tasks', tid);
      if (r == null) return;
      removed.add(r);
      for (final c in db.query('tasks', where: 'parent_id = ?', args: [tid])) {
        rec(c['id'] as String);
      }
      db.delete('tasks', tid);
    }

    db.transaction(() => rec(id));
    return removed;
  }

  List<DbRow> subtasks(String id) => db.query('tasks', where: 'parent_id = ?', args: [id], orderBy: 'sort');

  /// Top-level open tasks for a day: due/scheduled on it, or overdue.
  List<DbRow> tasksForDay(DateTime day, {bool includeDone = true}) {
    final k = dayKey(day);
    final from = startOfDay(day).toUtc().millisecondsSinceEpoch;
    final to = from + const Duration(days: 1).inMilliseconds;
    final isToday = k == dayKey(DateTime.now());
    return db.query('tasks',
        where: '(due_date = ? OR (scheduled_at >= ? AND scheduled_at < ?) ${isToday ? "OR (due_date < ? AND status != 'done')" : ''}) '
            '${includeDone ? '' : "AND status != 'done'"}',
        args: [k, from, to, if (isToday) k],
        orderBy: "status = 'done', priority DESC, COALESCE(scheduled_at, 9e15), sort");
  }

  List<DbRow> openTasks({String? projectId, String? goalId}) => db.query('tasks',
      where: "status != 'done' AND parent_id IS NULL ${projectId != null ? 'AND project_id = ?' : ''} ${goalId != null ? 'AND goal_id = ?' : ''}",
      args: [?projectId, ?goalId],
      orderBy: 'priority DESC, COALESCE(due_date, \'9999\'), sort');

  void addSpentSeconds(String taskId, int seconds) {
    final t = db.get('tasks', taskId);
    if (t == null) return;
    db.update('tasks', taskId, {'spent_seconds': (t['spent_seconds'] as int) + seconds});
  }

  // ------------------------------------------------------------------ projects

  DbRow createProject({required String title, String description = '', String status = 'active', String? goalId, String? dueDate, int priority = 1}) {
    if (title.trim().isEmpty) throw ArgumentError('Пустое название проекта');
    if (!projectStatuses.contains(status)) throw ArgumentError('Неизвестный статус проекта');
    _checkDay(dueDate);
    return db.insert('projects', {
      'title': title.trim(),
      'description': description,
      'status': status,
      'goal_id': goalId,
      'due_date': dueDate,
      'start_date': dayKey(DateTime.now()),
      'priority': priority.clamp(0, 3),
    });
  }

  DbRow? updateProject(String id, Map<String, Object?> patch) {
    const allowed = {'title', 'description', 'status', 'goal_id', 'due_date', 'priority', 'color'};
    final p = {for (final e in patch.entries) if (allowed.contains(e.key)) e.key: e.value};
    if (p.containsKey('status') && !projectStatuses.contains(p['status'])) throw ArgumentError('Неизвестный статус проекта');
    return db.update('projects', id, p);
  }

  /// (done, total) over all tasks including subtasks.
  (int, int) projectProgress(String id) {
    final r = db.select("SELECT SUM(status = 'done') d, COUNT(*) n FROM tasks WHERE deleted_at IS NULL AND project_id = ?", [id]).first;
    return ((r['d'] as int?) ?? 0, r['n'] as int);
  }

  // ------------------------------------------------------------------ goals

  DbRow createGoal({required String title, String description = '', String horizon = 'mid', String category = 'general', double? targetValue, String? unit, String? dueDate, int priority = 1}) {
    if (title.trim().isEmpty) throw ArgumentError('Пустое название цели');
    if (!goalHorizons.contains(horizon)) throw ArgumentError('Горизонт: long, mid или short');
    _checkDay(dueDate);
    return db.insert('goals', {
      'title': title.trim(),
      'description': description,
      'horizon': horizon,
      'category': category,
      'target_value': targetValue,
      'unit': unit,
      'due_date': dueDate,
      'priority': priority.clamp(0, 3),
    });
  }

  DbRow? updateGoal(String id, Map<String, Object?> patch) {
    const allowed = {'title', 'description', 'horizon', 'category', 'target_value', 'current_value', 'unit', 'due_date', 'priority', 'status'};
    final p = {for (final e in patch.entries) if (allowed.contains(e.key)) e.key: e.value};
    return db.update('goals', id, p);
  }

  /// Goal progress 0..1: measurable target if set, else share of linked
  /// tasks (direct or via linked projects) that are done.
  double goalProgress(DbRow g) {
    final target = (g['target_value'] as num?)?.toDouble();
    if (target != null && target > 0) return ((g['current_value'] as num).toDouble() / target).clamp(0, 1);
    final r = db.select(
        "SELECT SUM(status = 'done') d, COUNT(*) n FROM tasks WHERE deleted_at IS NULL AND "
        '(goal_id = ? OR project_id IN (SELECT id FROM projects WHERE deleted_at IS NULL AND goal_id = ?))',
        [g['id'], g['id']]).first;
    final n = r['n'] as int;
    return n == 0 ? 0 : ((r['d'] as int?) ?? 0) / n;
  }

  // ------------------------------------------------------------------ habits

  DbRow createHabit({required String title, String description = '', int targetPerWeek = 7, String? goalId, String? remindTime}) {
    if (title.trim().isEmpty) throw ArgumentError('Пустое название привычки');
    if (remindTime != null && !RegExp(r'^\d{2}:\d{2}$').hasMatch(remindTime)) throw ArgumentError('Время в формате ЧЧ:ММ');
    return db.insert('habits', {
      'title': title.trim(),
      'description': description,
      'target_per_week': targetPerWeek.clamp(1, 7),
      'goal_id': goalId,
      'remind_time': remindTime,
    });
  }

  String _logId(String habitId, String day) => '$habitId:$day';

  bool isHabitDone(String habitId, DateTime day) => db.get('habit_logs', _logId(habitId, dayKey(day))) != null;

  /// Toggles completion for [day]; returns new state.
  bool toggleHabit(String habitId, DateTime day) {
    final k = dayKey(day);
    final id = _logId(habitId, k);
    if (db.get('habit_logs', id) != null) {
      db.delete('habit_logs', id);
      return false;
    }
    db.upsert('habit_logs', id, {'habit_id': habitId, 'day': k, 'count': 1});
    return true;
  }

  Set<String> habitDays(String habitId, {int lastDays = 400}) {
    final from = dayKey(DateTime.now().subtract(Duration(days: lastDays)));
    return db
        .query('habit_logs', where: 'habit_id = ? AND day >= ?', args: [habitId, from])
        .map((r) => r['day'] as String)
        .toSet();
  }

  /// Current streak in days (today counts if done; otherwise counts from yesterday).
  int habitStreak(String habitId, {DateTime? today}) {
    final days = habitDays(habitId);
    var d = startOfDay(today ?? DateTime.now());
    if (!days.contains(dayKey(d))) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(dayKey(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  // ------------------------------------------------------------------ notes

  DbRow createNote({required String title, String body = '', String folder = '', List<String> tags = const []}) {
    return db.insert('notes', {'title': title.trim().isEmpty ? 'Без названия' : title.trim(), 'body': body, 'folder': folder, 'tags': tags});
  }

  /// Saves a note and keeps a revision of the previous content
  /// (at most one revision per 5 minutes to avoid noise; last 50 kept).
  DbRow? saveNote(String id, {String? title, String? body, String? folder, List<String>? tags, bool? pinned, bool? favorite}) {
    final old = db.get('notes', id);
    if (old == null) return null;
    final contentChanged = (title != null && title != old['title']) || (body != null && body != old['body']);
    if (contentChanged) {
      final last = db.query('note_revisions', where: 'note_id = ?', args: [id], orderBy: 'created_at DESC', limit: 1).firstOrNull;
      if (last == null || nowMs() - (last['created_at'] as int) > 5 * 60 * 1000) {
        db.insert('note_revisions', {'note_id': id, 'title': old['title'], 'body': old['body']});
        final extra = db.query('note_revisions', where: 'note_id = ?', args: [id], orderBy: 'created_at DESC').skip(50);
        for (final r in extra) {
          db.delete('note_revisions', r['id'] as String);
        }
      }
    }
    return db.update('notes', id, {
      'title': ?title,
      'body': ?body,
      'folder': ?folder,
      'tags': ?tags,
      if (pinned != null) 'pinned': pinned ? 1 : 0,
      if (favorite != null) 'favorite': favorite ? 1 : 0,
    });
  }

  static final wikiLink = RegExp(r'\[\[([^\]\n]+)\]\]');

  /// Titles referenced via [[Title]].
  static Set<String> linksIn(String body) => wikiLink.allMatches(body).map((m) => m.group(1)!.trim()).toSet();

  List<DbRow> backlinks(DbRow note) {
    final t = note['title'] as String;
    return db.query('notes', where: 'id != ? AND body LIKE ?', args: [note['id'], '%[[$t]]%'], orderBy: 'updated_at DESC');
  }

  List<DbRow> searchNotes(String q, {int limit = 50}) {
    final like = '%${q.replaceAll('%', r'\%')}%';
    return db.query('notes', where: "title LIKE ? ESCAPE '\\' OR body LIKE ? ESCAPE '\\'", args: [like, like], orderBy: 'pinned DESC, updated_at DESC', limit: limit);
  }

  // ------------------------------------------------------------------ calendar

  DbRow createEvent({required String title, required DateTime start, required DateTime end, String kind = 'event', String? taskId, String notes = '', int? remindMinutes}) {
    if (title.trim().isEmpty) throw ArgumentError('Пустое название события');
    if (!end.isAfter(start)) throw ArgumentError('Окончание должно быть позже начала');
    if (!eventKinds.contains(kind)) throw ArgumentError('Неизвестный тип события');
    return db.insert('events', {
      'title': title.trim(),
      'starts_at': start.toUtc().millisecondsSinceEpoch,
      'ends_at': end.toUtc().millisecondsSinceEpoch,
      'kind': kind,
      'task_id': taskId,
      'notes': notes,
      'remind_minutes': remindMinutes,
    });
  }

  DbRow? updateEvent(String id, Map<String, Object?> patch) {
    const allowed = {'title', 'starts_at', 'ends_at', 'kind', 'notes', 'remind_minutes', 'task_id'};
    final p = {for (final e in patch.entries) if (allowed.contains(e.key)) e.key: e.value};
    final cur = db.get('events', id);
    if (cur == null) return null;
    final s = (p['starts_at'] ?? cur['starts_at']) as int;
    final e = (p['ends_at'] ?? cur['ends_at']) as int;
    if (e <= s) throw ArgumentError('Окончание должно быть позже начала');
    return db.update('events', id, p);
  }

  List<DbRow> eventsBetween(DateTime from, DateTime to) => db.query('events',
      where: 'starts_at < ? AND ends_at > ?',
      args: [to.toUtc().millisecondsSinceEpoch, from.toUtc().millisecondsSinceEpoch],
      orderBy: 'starts_at');

  // ------------------------------------------------------------------ finance

  DbRow addFinance({required String kind, required double amount, String currency = 'UZS', String category = 'other', String note = '', String? day}) {
    if (!financeKinds.contains(kind)) throw ArgumentError('kind: income или expense');
    if (amount <= 0 || amount.isNaN || amount.isInfinite) throw ArgumentError('Сумма должна быть положительной');
    _checkDay(day);
    return db.insert('finance_entries', {
      'kind': kind,
      'amount': amount,
      'currency': currency.toUpperCase(),
      'category': category,
      'note': note,
      'occurred_on': day ?? dayKey(DateTime.now()),
    });
  }

  /// Totals per currency for a period: {currency: (income, expense)}.
  Map<String, (double, double)> financeTotals(DateTime from, DateTime to) {
    final rows = db.select(
        "SELECT currency, SUM(CASE WHEN kind='income' THEN amount ELSE 0 END) i, SUM(CASE WHEN kind='expense' THEN amount ELSE 0 END) e "
        'FROM finance_entries WHERE deleted_at IS NULL AND occurred_on >= ? AND occurred_on < ? GROUP BY currency',
        [dayKey(from), dayKey(to)]);
    return {for (final r in rows) r['currency'] as String: ((r['i'] as num).toDouble(), (r['e'] as num).toDouble())};
  }

  Map<String, double> expensesByCategory(DateTime from, DateTime to, String currency) {
    final rows = db.select(
        "SELECT category, SUM(amount) s FROM finance_entries WHERE deleted_at IS NULL AND kind='expense' AND currency = ? AND occurred_on >= ? AND occurred_on < ? GROUP BY category ORDER BY s DESC",
        [currency, dayKey(from), dayKey(to)]);
    return {for (final r in rows) r['category'] as String: (r['s'] as num).toDouble()};
  }

  // ------------------------------------------------------------------ helpers

  static void _checkDay(String? d) {
    if (d == null) return;
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d)) throw ArgumentError('Дата должна быть в формате ГГГГ-ММ-ДД: $d');
    final p = parseDay(d);
    if (dayKey(p) != d) throw ArgumentError('Некорректная дата: $d');
  }
}
