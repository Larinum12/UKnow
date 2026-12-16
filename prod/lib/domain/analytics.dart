import '../data/db.dart';

/// Local analytics engine. Every number Product reasons about is computed
/// here, in code, from real rows — the model never does arithmetic on raw data.

const appCategories = <String, String>{
  'work': 'Работа',
  'study': 'Обучение',
  'code': 'Программирование',
  'communication': 'Коммуникация',
  'social': 'Соцсети',
  'entertainment': 'Развлечения',
  'finance': 'Финансы',
  'health': 'Здоровье',
  'other': 'Прочее',
};

const productiveCategories = {'work', 'study', 'code'};
const distractingCategories = {'social', 'entertainment'};

/// Built-in defaults; the user can override any app in app_categories.
/// Keys are Android package names or lower-case Windows executable names.
const defaultAppCategory = <String, String>{
  'com.google.android.youtube': 'entertainment',
  'youtube': 'entertainment',
  'com.instagram.android': 'social',
  'com.zhiliaoapp.musically': 'social',
  'com.ss.android.ugc.trill': 'social',
  'com.facebook.katana': 'social',
  'com.twitter.android': 'social',
  'com.reddit.frontpage': 'social',
  'org.telegram.messenger': 'communication',
  'telegram.exe': 'communication',
  'com.whatsapp': 'communication',
  'whatsapp.exe': 'communication',
  'discord.exe': 'communication',
  'com.discord': 'communication',
  'slack.exe': 'communication',
  'outlook.exe': 'communication',
  'olk.exe': 'communication',
  'code.exe': 'code',
  'cursor.exe': 'code',
  'devenv.exe': 'code',
  'idea64.exe': 'code',
  'pycharm64.exe': 'code',
  'windowsterminal.exe': 'code',
  'powershell.exe': 'code',
  'cmd.exe': 'code',
  'githubdesktop.exe': 'code',
  'winword.exe': 'work',
  'excel.exe': 'work',
  'powerpnt.exe': 'work',
  'onenote.exe': 'study',
  'notion.exe': 'work',
  'obsidian.exe': 'study',
  'com.microsoft.office.word': 'work',
  'com.microsoft.office.excel': 'work',
  'com.google.android.apps.docs': 'work',
  'com.duolingo': 'study',
  'org.coursera.android': 'study',
  'steam.exe': 'entertainment',
  'netflix.exe': 'entertainment',
  'com.netflix.mediaclient': 'entertainment',
  'spotify.exe': 'entertainment',
  'com.spotify.music': 'entertainment',
  'prod.exe': 'work',
  'app.prod.prod': 'work',
};

class AppUsageStat {
  AppUsageStat(this.appId, this.name, this.category);
  final String appId;
  final String name;
  String category;
  int foreground = 0;
  int active = 0;
  int launches = 0;
}

class DayFocus {
  DayFocus(this.day);
  final String day;
  int focusedSeconds = 0;
  int sessions = 0;
  int distractions = 0;
  int distractionSeconds = 0;
}

class Analytics {
  Analytics(this.db);
  final Db db;

  Map<String, String> _overrides() => {for (final r in db.query('app_categories')) r['id'] as String: r['category'] as String};

  String categoryOf(String appId, [Map<String, String>? overrides]) {
    final o = overrides ?? _overrides();
    return o[appId] ?? defaultAppCategory[appId.toLowerCase()] ?? 'other';
  }

  void setCategory(String appId, String category, {String? displayName}) {
    if (!appCategories.containsKey(category)) throw ArgumentError('Неизвестная категория');
    db.upsert('app_categories', appId, {'category': category, 'display_name': displayName});
  }

  List<String> daysBack(int n, {DateTime? end}) {
    final e = startOfDay(end ?? DateTime.now());
    return [for (var i = n - 1; i >= 0; i--) dayKey(e.subtract(Duration(days: i)))];
  }

  /// App usage aggregated across devices for [fromDay]..[toDay] inclusive.
  List<AppUsageStat> appUsage(String fromDay, String toDay) {
    final o = _overrides();
    final rows = db.select(
        'SELECT app_id, MAX(app_name) name, SUM(foreground_seconds) fg, SUM(active_seconds) ac, SUM(launches) l '
        'FROM app_usage WHERE deleted_at IS NULL AND day >= ? AND day <= ? GROUP BY app_id ORDER BY fg DESC',
        [fromDay, toDay]);
    return [
      for (final r in rows)
        AppUsageStat(r['app_id'] as String, r['name'] as String, categoryOf(r['app_id'] as String, o))
          ..foreground = (r['fg'] as int?) ?? 0
          ..active = (r['ac'] as int?) ?? 0
          ..launches = (r['l'] as int?) ?? 0,
    ];
  }

  Map<String, int> categoryTotals(List<AppUsageStat> apps) {
    final m = <String, int>{};
    for (final a in apps) {
      m[a.category] = (m[a.category] ?? 0) + a.foreground;
    }
    return m;
  }

  int screenTime(String fromDay, String toDay) =>
      (db.select('SELECT SUM(foreground_seconds) s FROM app_usage WHERE deleted_at IS NULL AND day >= ? AND day <= ?', [fromDay, toDay]).first['s'] as int?) ?? 0;

  List<int> screenTimeSeries(List<String> days) {
    final rows = db.select(
        'SELECT day, SUM(foreground_seconds) s FROM app_usage WHERE deleted_at IS NULL AND day >= ? AND day <= ? GROUP BY day', [days.first, days.last]);
    final m = {for (final r in rows) r['day'] as String: (r['s'] as int?) ?? 0};
    return [for (final d in days) m[d] ?? 0];
  }

  List<DayFocus> focusByDay(List<String> days) {
    final m = {for (final d in days) d: DayFocus(d)};
    final from = parseDay(days.first).toUtc().millisecondsSinceEpoch;
    final to = parseDay(days.last).add(const Duration(days: 1)).toUtc().millisecondsSinceEpoch;
    for (final s in db.query('focus_sessions', where: 'started_at >= ? AND started_at < ?', args: [from, to])) {
      final d = dayKey(DateTime.fromMillisecondsSinceEpoch(s['started_at'] as int));
      final f = m[d];
      if (f == null) continue;
      f.sessions++;
      f.focusedSeconds += s['focused_seconds'] as int;
      f.distractions += s['distractions'] as int;
      f.distractionSeconds += s['distraction_seconds'] as int;
    }
    return days.map((d) => m[d]!).toList();
  }

  /// Focused seconds by hour of day (0..23) over the last [days].
  List<int> focusByHour(int days) {
    final from = startOfDay(DateTime.now().subtract(Duration(days: days - 1))).toUtc().millisecondsSinceEpoch;
    final out = List.filled(24, 0);
    for (final s in db.query('focus_sessions', where: 'started_at >= ?', args: [from])) {
      final h = DateTime.fromMillisecondsSinceEpoch(s['started_at'] as int).hour;
      out[h] += s['focused_seconds'] as int;
    }
    return out;
  }

  List<int> tasksDoneByDay(List<String> days) {
    final from = parseDay(days.first).toUtc().millisecondsSinceEpoch;
    final to = parseDay(days.last).add(const Duration(days: 1)).toUtc().millisecondsSinceEpoch;
    final counts = <String, int>{};
    for (final r in db.select('SELECT completed_at FROM tasks WHERE deleted_at IS NULL AND completed_at >= ? AND completed_at < ?', [from, to])) {
      final d = dayKey(DateTime.fromMillisecondsSinceEpoch(r['completed_at'] as int));
      counts[d] = (counts[d] ?? 0) + 1;
    }
    return [for (final d in days) counts[d] ?? 0];
  }

  /// Share of planned habit check-ins completed in [days].
  double habitRate(List<String> days) {
    final habits = db.query('habits', where: 'archived = 0');
    if (habits.isEmpty) return 0;
    var planned = 0.0;
    var done = 0;
    for (final h in habits) {
      planned += (h['target_per_week'] as int) * days.length / 7;
      done += db.count('habit_logs', where: 'habit_id = ? AND day >= ? AND day <= ?', args: [h['id'], days.first, days.last]);
    }
    return planned == 0 ? 0 : (done / planned).clamp(0, 1).toDouble();
  }

  /// Plan vs fact for a period: planned minutes = task estimates due in the
  /// period + work/study calendar blocks; fact = focused minutes.
  ({int plannedMin, int focusedMin, int distractingMin, int productiveMin}) planVsFact(List<String> days) {
    final est = (db.select(
            "SELECT SUM(estimate_minutes) s FROM tasks WHERE deleted_at IS NULL AND due_date >= ? AND due_date <= ?", [days.first, days.last]).first['s'] as int?) ??
        0;
    final from = parseDay(days.first).toUtc().millisecondsSinceEpoch;
    final to = parseDay(days.last).add(const Duration(days: 1)).toUtc().millisecondsSinceEpoch;
    final blocks = (db.select(
            "SELECT SUM(ends_at - starts_at) s FROM events WHERE deleted_at IS NULL AND kind IN ('work','study') AND starts_at >= ? AND starts_at < ?", [from, to]).first['s'] as int?) ??
        0;
    final focus = focusByDay(days).fold<int>(0, (a, d) => a + d.focusedSeconds);
    final cats = categoryTotals(appUsage(days.first, days.last));
    final distracting = distractingCategories.fold<int>(0, (a, c) => a + (cats[c] ?? 0));
    final productive = productiveCategories.fold<int>(0, (a, c) => a + (cats[c] ?? 0));
    return (plannedMin: est + blocks ~/ 60000, focusedMin: focus ~/ 60, distractingMin: distracting ~/ 60, productiveMin: productive ~/ 60);
  }

  /// Compact numeric summary for Product (no raw rows, no note contents).
  Map<String, Object?> periodSummary(int nDays) {
    final days = daysBack(nDays);
    final prev = daysBack(nDays, end: parseDay(days.first).subtract(const Duration(days: 1)));
    final f = focusByDay(days);
    final pf = focusByDay(prev);
    final apps = appUsage(days.first, days.last);
    final cats = categoryTotals(apps);
    final pvf = planVsFact(days);
    int sum(List<DayFocus> l, int Function(DayFocus) g) => l.fold(0, (a, d) => a + g(d));
    return {
      'period_days': nDays,
      'from': days.first,
      'to': days.last,
      'focus_minutes': sum(f, (d) => d.focusedSeconds) ~/ 60,
      'focus_minutes_prev_period': sum(pf, (d) => d.focusedSeconds) ~/ 60,
      'focus_sessions': sum(f, (d) => d.sessions),
      'distractions': sum(f, (d) => d.distractions),
      'distractions_prev_period': sum(pf, (d) => d.distractions),
      'tasks_completed': tasksDoneByDay(days).fold<int>(0, (a, b) => a + b),
      'tasks_completed_prev_period': tasksDoneByDay(prev).fold<int>(0, (a, b) => a + b),
      'habit_completion_rate': double.parse(habitRate(days).toStringAsFixed(2)),
      'screen_time_minutes': screenTime(days.first, days.last) ~/ 60,
      'screen_time_by_category_minutes': {for (final e in cats.entries) e.key: e.value ~/ 60},
      'top_apps_minutes': {for (final a in apps.take(8)) a.name: a.foreground ~/ 60},
      'planned_minutes': pvf.plannedMin,
      'best_focus_hour': _argmax(focusByHour(nDays)),
    };
  }

  static int? _argmax(List<int> l) {
    var bi = -1, bv = 0;
    for (var i = 0; i < l.length; i++) {
      if (l[i] > bv) {
        bv = l[i];
        bi = i;
      }
    }
    return bi < 0 ? null : bi;
  }
}

String fmtDuration(int seconds, {bool short = false}) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  if (h == 0 && m == 0) return seconds > 0 ? '${seconds}с' : '0м';
  if (h == 0) return '$mм';
  return short ? '$hч' : '$hч $mм';
}
