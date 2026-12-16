// Performance check with a large local database: data queries and first
// render of every section. Budgets are generous (CI-like debug VM); the test
// prints the measured times so they can be quoted in the release report.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prod/app/services.dart';
import 'package:prod/app/shell.dart';
import 'package:prod/data/db.dart';
import 'package:prod/design/theme.dart';
import 'package:prod/platform/focus_platform.dart';
import 'package:prod/platform/notifier.dart';

const nTasks = 5000, nNotes = 1000, nSessions = 2000, nFinance = 3000, nHabits = 20, nProjects = 50;

Future<void> _font(String family, String path) async {
  final l = FontLoader(family)..addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())));
  await l.load();
}

Services _big() {
  final db = Db.open(null, deviceId: 'perf');
  final s = Services(db: db, secrets: MemorySecretStore(), dataDir: Directory.systemTemp.createTempSync('prod_perf').path, platform: NoopFocusPlatform('test'), notifier: Notifier());
  final ws = s.ws;
  final now = DateTime.now();
  db.transaction(() {
    final goals = [for (var i = 0; i < 10; i++) ws.createGoal(title: 'Цель $i')['id'] as String];
    final projects = [for (var i = 0; i < nProjects; i++) ws.createProject(title: 'Проект $i', goalId: goals[i % 10])['id'] as String];
    for (var i = 0; i < nTasks; i++) {
      final day = dayKey(now.add(Duration(days: (i % 365) - 180)));
      final t = ws.createTask(title: 'Задача номер $i', dueDate: day, priority: i % 4, projectId: i % 3 == 0 ? projects[i % nProjects] : null, estimateMinutes: 15 + i % 60);
      if (i % 2 == 0) ws.completeTask(t['id'] as String);
    }
    for (var i = 0; i < nNotes; i++) {
      ws.createNote(title: 'Заметка $i', body: 'Текст заметки $i про экономику, [[Заметка ${i + 1}]] и фокус. ' * 8, folder: 'Папка ${i % 12}', tags: ['t${i % 7}']);
    }
    for (var i = 0; i < nHabits; i++) {
      final h = ws.createHabit(title: 'Привычка $i');
      for (var d = 0; d < 300; d += 1 + i % 3) {
        ws.toggleHabit(h['id'] as String, now.subtract(Duration(days: d)));
      }
    }
    for (var i = 0; i < nSessions; i++) {
      final start = now.subtract(Duration(hours: i * 4));
      db.insert('focus_sessions', {
        'mode': 'pomodoro', 'outcome': 'completed', 'started_at': start.millisecondsSinceEpoch, 'ended_at': start.add(const Duration(minutes: 30)).millisecondsSinceEpoch,
        'planned_minutes': 25, 'focused_seconds': 1500, 'distractions': i % 4, 'platform': 'test',
      });
    }
    for (var i = 0; i < nFinance; i++) {
      ws.addFinance(kind: i % 5 == 0 ? 'income' : 'expense', amount: 10000.0 + i, category: i % 5 == 0 ? 'salary' : 'food', day: dayKey(now.subtract(Duration(days: i % 365))));
    }
    for (var i = 0; i < 500; i++) {
      final st = DateTime(now.year, now.month, now.day, 9).add(Duration(days: (i % 120) - 60, hours: i % 8));
      ws.createEvent(title: 'Событие $i', start: st, end: st.add(const Duration(hours: 1)));
    }
  });
  return s;
}

int _ms(void Function() f) {
  final sw = Stopwatch()..start();
  f();
  return sw.elapsedMilliseconds;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ru');
    Intl.defaultLocale = 'ru';
    await _font('Onest', 'assets/fonts/Onest.ttf');
    await _font('JetBrainsMono', 'assets/fonts/JetBrainsMono.ttf');
    await _font('Unbounded', 'assets/fonts/Unbounded-300.ttf');
  });

  test('data layer stays fast with a large database', () {
    final seed = Stopwatch()..start();
    final s = _big();
    stdout.writeln('PERF seed ${seed.elapsedMilliseconds} ms ($nTasks tasks, $nNotes notes, $nSessions sessions, $nFinance finance)');
    final ws = s.ws, an = s.analytics;
    final now = DateTime.now();
    final days30 = an.daysBack(30), days90 = an.daysBack(90);
    final m = <String, int>{
      'tasksForDay': _ms(() => ws.tasksForDay(now)),
      'openTasks': _ms(() => ws.openTasks()),
      'searchNotes': _ms(() => ws.searchNotes('экономик')),
      'focusByDay(90)': _ms(() => an.focusByDay(days90)),
      'tasksDoneByDay(90)': _ms(() => an.tasksDoneByDay(days90)),
      'focusByHour(90)': _ms(() => an.focusByHour(90)),
      'habitRate(30)': _ms(() => an.habitRate(days30)),
      'planVsFact(30)': _ms(() => an.planVsFact(days30)),
      'financeTotals(month)': _ms(() => ws.financeTotals(DateTime(now.year, now.month), DateTime(now.year, now.month + 1))),
      'eventsBetween(week)': _ms(() => ws.eventsBetween(now, now.add(const Duration(days: 7)))),
      'habitStreak×20': _ms(() {
        for (final h in s.db.query('habits')) {
          ws.habitStreak(h['id'] as String);
        }
      }),
    };
    m.forEach((k, v) => stdout.writeln('PERF $k $v ms'));
    for (final e in m.entries) {
      expect(e.value, lessThan(500), reason: e.key);
    }
    s.focus.dispose();
    s.db.close();
  });

  for (final section in Section.values) {
    testWidgets('first render with large data: ${section.name}', (tester) async {
      tester.view.physicalSize = const Size(1440, 900) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final s = _big();
      final sw = Stopwatch()..start();
      await tester.pumpWidget(AppScope(
        services: s,
        child: MaterialApp(
          theme: buildTheme(),
          locale: const Locale('ru'),
          supportedLocales: const [Locale('ru')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Shell(initial: section),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      final ms = sw.elapsedMilliseconds;
      stdout.writeln('PERF render ${section.name} $ms ms');
      final err = tester.takeException();
      if (err is Error) stdout.writeln('STACK ${err.stackTrace}');
      expect(err, isNull);
      expect(ms, lessThan(4000));
      await tester.pumpWidget(const SizedBox());
      s.focus.dispose();
      s.db.close();
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
