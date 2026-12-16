import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/db.dart';
import '../platform/focus_platform.dart';
import '../platform/notifier.dart';
import 'analytics.dart';
import 'workspace.dart';

enum FocusPhase { idle, focus, breakTime }

enum Strictness {
  soft('Мягкий', 'Одно уведомление при отвлечении'),
  standard('Стандартный', 'Уведомление и повтор через минуту'),
  strict('Строгий', 'Повтор каждые 20 секунд, пока не вернёшься (не более 10 раз)');

  const Strictness(this.title, this.hint);
  final String title;
  final String hint;
}

enum FocusMode {
  pomodoro('Pomodoro', 25, 5),
  deep('Глубокий фокус', 90, 15),
  long('Длинный интервал', 50, 10),
  free('Свободный таймер', 0, 0);

  const FocusMode(this.title, this.focusMin, this.breakMin);
  final String title;
  final int focusMin;
  final int breakMin;
}

/// Built-in profiles; users can create their own (focus_profiles table).
const builtinProfiles = <Map<String, Object?>>[
  {'name': 'Программирование', 'blocked_apps': ['com.google.android.youtube', 'com.instagram.android', 'com.zhiliaoapp.musically', 'org.telegram.messenger', 'telegram.exe', 'discord.exe', 'steam.exe'], 'mode': 'deep'},
  {'name': 'Учёба', 'blocked_apps': ['com.instagram.android', 'com.zhiliaoapp.musically', 'com.facebook.katana', 'steam.exe', 'discord.exe'], 'mode': 'pomodoro'},
  {'name': 'Работа', 'blocked_apps': ['com.instagram.android', 'com.zhiliaoapp.musically', 'com.google.android.youtube', 'steam.exe'], 'mode': 'long'},
  {'name': 'Создание контента', 'blocked_apps': ['com.zhiliaoapp.musically', 'steam.exe'], 'mode': 'long'},
  {'name': 'Чтение', 'blocked_apps': ['com.google.android.youtube', 'com.instagram.android', 'com.zhiliaoapp.musically', 'org.telegram.messenger', 'telegram.exe'], 'mode': 'pomodoro'},
];

/// Focus session state machine. One source of truth for timer UI, alerts and
/// the persisted focus_sessions row (updated every 15 s, so a crash loses
/// at most 15 s).
class FocusEngine extends ChangeNotifier with WidgetsBindingObserver {
  FocusEngine({required this.db, required this.ws, required this.platform, required this.notifier}) {
    WidgetsBinding.instance.addObserver(this);
    _recoverInterrupted();
  }

  final Db db;
  final Workspace ws;
  final FocusPlatform platform;
  final Notifier notifier;

  FocusPhase phase = FocusPhase.idle;
  FocusMode mode = FocusMode.pomodoro;
  Strictness strictness = Strictness.standard;
  String? sessionId;
  DbRow? task;
  String? profileId;
  List<String> blocked = [];
  List<String> allowed = [];
  int plannedSeconds = 25 * 60;
  int breakSeconds = 5 * 60;
  int elapsed = 0; // focused seconds in the current focus block
  int breakElapsed = 0;
  int distractions = 0;
  int distractionSeconds = 0;
  int cycles = 0;
  bool autoBreak = true;
  bool paused = false;
  String? distractingApp; // currently in front, if distracting
  final appsSeconds = <String, int>{};
  DateTime? _leftAt;
  int _alertsThisDistraction = 0;
  int _distractedFor = 0;
  Timer? _timer;

  bool get running => phase != FocusPhase.idle;
  int get remaining => mode == FocusMode.free ? 0 : (phase == FocusPhase.breakTime ? breakSeconds - breakElapsed : plannedSeconds - elapsed);
  double get progress => mode == FocusMode.free ? 0 : (phase == FocusPhase.breakTime ? breakElapsed / breakSeconds : elapsed / plannedSeconds).clamp(0, 1);

  void _recoverInterrupted() {
    for (final s in db.query('focus_sessions', where: "outcome = 'running'")) {
      db.update('focus_sessions', s['id'] as String, {'outcome': 'interrupted', 'ended_at': s['updated_at']});
    }
  }

  Future<void> start({required FocusMode mode, int? minutes, DbRow? task, DbRow? profile, Strictness strictness = Strictness.standard, int? breakMinutes}) async {
    if (running) return;
    this.mode = mode;
    this.task = task;
    this.strictness = strictness;
    profileId = profile?['id'] as String?;
    blocked = ((profile?['blocked_apps'] as List?) ?? const []).cast<String>();
    allowed = ((profile?['allowed_apps'] as List?) ?? const []).cast<String>();
    plannedSeconds = (minutes ?? mode.focusMin) * 60;
    breakSeconds = (breakMinutes ?? mode.breakMin) * 60;
    elapsed = 0;
    breakElapsed = 0;
    distractions = 0;
    distractionSeconds = 0;
    cycles = 0;
    paused = false;
    appsSeconds.clear();
    phase = FocusPhase.focus;
    final row = db.insert('focus_sessions', {
      'started_at': nowMs(),
      'planned_minutes': mode == FocusMode.free ? 0 : plannedSeconds ~/ 60,
      'task_id': task?['id'],
      'project_id': task?['project_id'],
      'goal_id': task?['goal_id'],
      'profile_id': profileId,
      'mode': mode.name,
      'strictness': strictness.name,
      'outcome': 'running',
      'platform': platform.caps.platform,
    });
    sessionId = row['id'] as String;
    await _startGuard();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    notifyListeners();
  }

  Future<void> _startGuard() async {
    if (!platform.caps.nativeGuard || !await platform.hasPermission()) return;
    final ends = mode == FocusMode.free ? nowMs() + const Duration(hours: 8).inMilliseconds : nowMs() + (plannedSeconds - elapsed) * 1000;
    await platform.startGuard(GuardConfig(endsAtMs: ends, blocked: blocked, allowed: allowed, strictness: strictness.name, taskTitle: (task?['title'] as String?) ?? 'Focus'));
  }

  void togglePause() {
    paused = !paused;
    notifyListeners();
  }

  Future<void> _tick() async {
    if (paused) return;
    if (phase == FocusPhase.breakTime) {
      breakElapsed++;
      if (breakElapsed >= breakSeconds) {
        phase = FocusPhase.focus;
        elapsed = 0;
        await _startGuard();
        notifier.focusAlert('Перерыв окончен', 'Возвращаемся к работе${task != null ? ': ${task!['title']}' : ''}');
      }
      notifyListeners();
      return;
    }
    elapsed++;
    if (elapsed % 3 == 0 && platform.caps.foregroundApp && !platform.caps.nativeGuard) await _checkForeground();
    if (elapsed % 15 == 0) _persist();
    if (mode != FocusMode.free && elapsed >= plannedSeconds) {
      await _blockFinished();
    }
    notifyListeners();
  }

  bool isDistracting(String app) {
    final a = app.toLowerCase();
    if (a == 'prod.exe' || a == 'app.prod.prod') return false;
    if (blocked.any((b) => b.toLowerCase() == a)) return true;
    if (allowed.isNotEmpty) return !allowed.any((b) => b.toLowerCase() == a);
    if (blocked.isEmpty) return distractingCategories.contains(defaultAppCategory[a]);
    return false;
  }

  /// Desktop path: poll foreground app (Android uses its native guard).
  Future<void> _checkForeground() async {
    final app = await platform.currentApp();
    if (app == null) return;
    appsSeconds[app] = (appsSeconds[app] ?? 0) + 3;
    if (isDistracting(app)) {
      if (distractingApp != app) {
        distractions++;
        distractingApp = app;
        _alertsThisDistraction = 0;
        _distractedFor = 0;
        await _alert(first: true);
      } else {
        _distractedFor += 3;
        distractionSeconds += 3;
        final repeatEvery = switch (strictness) { Strictness.soft => 0, Strictness.standard => 60, Strictness.strict => 21 };
        if (repeatEvery > 0 && _distractedFor % repeatEvery < 3 && _alertsThisDistraction < (strictness == Strictness.strict ? 10 : 2)) {
          await _alert(first: false);
        }
      }
    } else {
      distractingApp = null;
    }
  }

  Future<void> _alert({required bool first}) async {
    _alertsThisDistraction++;
    final left = remaining ~/ 60;
    final msgs = first
        ? ['Ты теряешь фокус. Вернись к своей цели.', 'Ты снова отвлёкся. Вернись к задаче, которую сам выбрал.']
        : ['Ты уже ${_distractedFor ~/ 60 > 0 ? '${_distractedFor ~/ 60} мин' : '${_distractedFor}с'} вне рабочего режима.', 'Отвлечений за сессию: $distractions. До конца — $left мин.'];
    await notifier.focusAlert('PROD Focus', msgs[distractions % msgs.length], vibrate: strictness != Strictness.soft);
  }

  Future<void> _blockFinished() async {
    cycles++;
    _persist();
    if (task != null) ws.addSpentSeconds(task!['id'] as String, elapsed);
    final report = await platform.stopGuard();
    _mergeGuard(report);
    if (breakSeconds > 0 && autoBreak) {
      phase = FocusPhase.breakTime;
      breakElapsed = 0;
      // New focus block will start counting from zero; keep totals in the row.
      _carry += elapsed;
      elapsed = 0;
      notifier.focusAlert('Блок завершён', 'Отличная работа. Перерыв ${breakSeconds ~/ 60} мин.');
    } else {
      _carry += elapsed;
      elapsed = 0;
      await stop(outcome: 'completed');
      notifier.focusAlert('Сессия завершена', 'Время зафиксировано в аналитике.');
    }
  }

  int _carry = 0; // focused seconds from completed blocks of this session
  int get totalFocused => _carry + (phase == FocusPhase.focus ? elapsed : 0);

  void _mergeGuard(GuardReport? r) {
    if (r == null) return;
    distractions += r.distractions;
    distractionSeconds += r.distractionSeconds;
    r.apps.forEach((k, v) => appsSeconds[k] = (appsSeconds[k] ?? 0) + v);
  }

  void _persist() {
    final id = sessionId;
    if (id == null) return;
    db.update('focus_sessions', id, {
      'focused_seconds': totalFocused,
      'distractions': distractions,
      'distraction_seconds': distractionSeconds,
      'apps': appsSeconds,
    });
  }

  /// Ends the session. [outcome]: completed | stopped.
  Future<void> stop({String outcome = 'stopped', String comment = ''}) async {
    if (!running) return;
    _timer?.cancel();
    _timer = null;
    if (phase == FocusPhase.focus) {
      _mergeGuard(await platform.stopGuard());
      if (task != null && elapsed > 0) ws.addSpentSeconds(task!['id'] as String, elapsed);
    }
    final total = totalFocused;
    if (phase == FocusPhase.focus) _carry += elapsed;
    final id = sessionId;
    if (id != null) {
      db.update('focus_sessions', id, {
        'ended_at': nowMs(),
        'focused_seconds': total,
        'distractions': distractions,
        'distraction_seconds': distractionSeconds,
        'apps': appsSeconds,
        'outcome': outcome,
        'comment': comment,
      });
    }
    await notifier.cancel(Notifier.leftAppId);
    phase = FocusPhase.idle;
    elapsed = 0;
    _carry = 0;
    distractingApp = null;
    lastSessionId = id;
    sessionId = null;
    notifyListeners();
  }

  String? lastSessionId;

  void addComment(String id, String comment) => db.update('focus_sessions', id, {'comment': comment});

  /// Mobile fallback (iOS, or Android without Usage Access): leaving PROD
  /// during a focus block counts as a distraction after 15 s, and an
  /// OS-scheduled reminder fires if the user stays away.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (phase != FocusPhase.focus || paused || platform.caps.foregroundApp) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      if (_leftAt != null) return;
      _leftAt = DateTime.now();
      notifier.scheduleLeftApp(const Duration(seconds: 15), 'PROD Focus', 'Ты вышел из сессии${task != null ? ' «${task!['title']}»' : ''}. Вернись к своей цели.');
    } else if (state == AppLifecycleState.resumed && _leftAt != null) {
      final away = DateTime.now().difference(_leftAt!).inSeconds;
      _leftAt = null;
      notifier.cancel(Notifier.leftAppId);
      if (away >= 15) {
        distractions++;
        distractionSeconds += away;
      }
      // Timers do not run while suspended on iOS: account for the gap.
      elapsed = (elapsed + away).clamp(0, mode == FocusMode.free ? 1 << 30 : plannedSeconds);
      _persist();
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- usage import

  /// Pulls OS usage (Android) for the last [days] into app_usage. Idempotent.
  Future<int> importUsage({int days = 7}) async {
    if (!platform.caps.usageStats || platform.caps.platform == 'windows') return 0;
    if (!await platform.hasPermission()) return 0;
    var n = 0;
    for (var i = 0; i < days; i++) {
      final day = startOfDay(DateTime.now().subtract(Duration(days: i)));
      final recs = await platform.usageForDay(day);
      db.transaction(() {
        for (final r in recs) {
          if (r.foregroundSeconds <= 0) continue;
          db.upsert('app_usage', '${db.deviceId}:${dayKey(day)}:${r.appId}', {
            'day': dayKey(day),
            'app_id': r.appId,
            'app_name': r.name,
            'foreground_seconds': r.foregroundSeconds,
            'active_seconds': r.foregroundSeconds,
            'launches': r.launches,
            'first_used': r.firstUsed,
            'last_used': r.lastUsed,
            'source': 'android_usage',
          });
          n++;
        }
      });
    }
    return n;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }
}
