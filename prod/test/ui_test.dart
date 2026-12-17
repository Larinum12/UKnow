// UI smoke test: renders every section at phone / tablet / desktop sizes with
// realistic data. Fails on any exception or RenderFlex overflow. Screenshots go
// to build/screens/ for manual review (not committed).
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
import 'package:prod/features/tasks/task_widgets.dart';
import 'package:prod/platform/notifier.dart';

Future<void> _font(String family, String path) async {
  final l = FontLoader(family)..addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())));
  await l.load();
}

/// The Material icon font ships inside the Flutter SDK; its location differs
/// between machines (local SDK, CI runner), so it is looked up, not hardcoded.
String? _materialIconsPath() {
  const rel = 'bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  final tester = File(Platform.resolvedExecutable); // <root>/bin/cache/artifacts/engine/<platform>/flutter_tester
  final roots = [?Platform.environment['FLUTTER_ROOT'], tester.parent.parent.parent.parent.parent.parent.path];
  for (final root in roots) {
    final f = File('$root/$rel');
    if (f.existsSync()) return f.path;
  }
  return null;
}

Services _services(Directory dir) {
  final db = Db.open(null, deviceId: 'test-device');
  final s = Services(db: db, secrets: MemorySecretStore(), dataDir: dir.path, platform: NoopFocusPlatform('test'), notifier: Notifier());
  final ws = s.ws;
  final now = DateTime.now();
  final today = dayKey(now);
  final goal = ws.createGoal(title: 'Выпустить PROD 1.0', horizon: 'mid', dueDate: dayKey(now.add(const Duration(days: 60))), priority: 3);
  final proj = ws.createProject(title: 'Мобильное приложение', goalId: goal['id'] as String, dueDate: dayKey(now.add(const Duration(days: 5))));
  ws.createGoal(title: 'Прочитать 24 книги', targetValue: 24, unit: 'книг', category: 'learning');
  for (final (i, t) in ['Подготовить отчёт для кафедры', 'Созвон с командой', 'Разобрать входящие', 'Тренировка', 'Купить продукты'].indexed) {
    final r = ws.createTask(title: t, dueDate: today, priority: i % 4, projectId: i == 0 ? proj['id'] as String : null, estimateMinutes: 30 + i * 15);
    if (i >= 3) ws.completeTask(r['id'] as String);
  }
  ws.createTask(title: 'Дедлайн по курсовой', dueDate: dayKey(now.add(const Duration(days: 3))), priority: 3);
  ws.createTask(title: 'Просроченная задача', dueDate: dayKey(now.subtract(const Duration(days: 2))), priority: 2);
  for (final h in ['Медитация 10 минут', 'Чтение 30 страниц', 'Без сахара']) {
    final r = ws.createHabit(title: h);
    for (var d = 1; d < 9; d += (h.length % 3) + 1) {
      ws.toggleHabit(r['id'] as String, now.subtract(Duration(days: d)));
    }
  }
  ws.createNote(title: 'Идеи для PROD', body: '# Идеи\n\nСвязать с [[Чтение]] и **фокусом**.\n\n- пункт один\n- пункт два', folder: 'Проекты', tags: ['prod']);
  ws.createNote(title: 'Чтение', body: 'Список книг на год.', folder: 'Личное');
  ws.createEvent(title: 'Лекция по экономике', start: DateTime(now.year, now.month, now.day, 10), end: DateTime(now.year, now.month, now.day, 11, 30));
  ws.addFinance(kind: 'income', amount: 12000000, category: 'salary', day: today);
  ws.addFinance(kind: 'expense', amount: 850000, category: 'food', day: today);
  db.setKv('fx.cbu', {
    'fetched': now.millisecondsSinceEpoch,
    'date': DateFormat('dd.MM.yyyy').format(now),
    'rates': {
      'USD': {'rate': 12650.5, 'diff': 12.3, 'name': 'Доллар США'},
      'EUR': {'rate': 13720.1, 'diff': -8.4, 'name': 'Евро'},
      'RUB': {'rate': 143.2, 'diff': 0.4, 'name': 'Российский рубль'},
    }
  });
  for (var d = 0; d < 7; d++) {
    final start = DateTime(now.year, now.month, now.day, 9).subtract(Duration(days: d));
    db.insert('focus_sessions', {
      'mode': 'pomodoro', 'outcome': 'completed', 'started_at': start.millisecondsSinceEpoch, 'ended_at': start.add(const Duration(minutes: 50)).millisecondsSinceEpoch,
      'planned_minutes': 50, 'focused_seconds': 1500 + d * 400, 'distractions': d % 3, 'platform': 'test',
    });
  }
  return s;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ru');
    Intl.defaultLocale = 'ru';
    await _font('Onest', 'assets/fonts/Onest.ttf');
    await _font('JetBrainsMono', 'assets/fonts/JetBrainsMono.ttf');
    final icons = _materialIconsPath();
    if (icons != null) await _font('MaterialIcons', icons);
  });

  const sizes = {'phone': Size(390, 844), 'tablet': Size(820, 1180), 'desktop': Size(1440, 900)};
  final shots = Platform.environment['PROD_SHOTS'] == '1';

  for (final size in sizes.entries) {
    for (final section in Section.values) {
      testWidgets('${section.name} @ ${size.key}', (tester) async {
        tester.view.physicalSize = size.value * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final dir = Directory.systemTemp.createTempSync('prod_ui');
        late Services s;
        s = _services(dir);
        await tester.pumpWidget(AppScope(
          services: s,
          child: MaterialApp(
            theme: buildTheme(),
            locale: const Locale('ru'),
            supportedLocales: const [Locale('ru')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: RepaintBoundary(key: const Key('shot'), child: Shell(initial: section)),
          ),
        ));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.takeException(), isNull);
        if (shots) {
          await expectLater(find.byKey(const Key('shot')), matchesGoldenFile('../build/screens/${size.key}_${section.name}.png'));
        }
        await tester.pumpWidget(const SizedBox());
        s.focus.dispose();
        s.db.close();
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }

  group('interactions', () {
    Future<Services> boot(WidgetTester tester, Section section) async {
      tester.view.physicalSize = const Size(1440, 900) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final s = _services(Directory.systemTemp.createTempSync('prod_ui'));
      await tester.pumpWidget(AppScope(
        services: s,
        child: MaterialApp(theme: buildTheme(), locale: const Locale('ru'), supportedLocales: const [Locale('ru')], localizationsDelegates: GlobalMaterialLocalizations.delegates, home: Shell(initial: section)),
      ));
      await tester.pump(const Duration(milliseconds: 600));
      return s;
    }

    Future<void> done(WidgetTester tester, Services s) async {
      await tester.pumpWidget(const SizedBox());
      s.focus.dispose();
      s.db.close();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('quick-add task from dashboard and complete it', (tester) async {
      final s = await boot(tester, Section.home);
      await tester.enterText(find.widgetWithText(TextField, 'Задача на сегодня'), 'Новая из виджета');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(milliseconds: 300));
      final row = s.db.query('tasks', where: 'title = ?', args: ['Новая из виджета']).single;
      expect(row['due_date'], dayKey(DateTime.now()));
      expect(find.text('Новая из виджета'), findsOneWidget);
      expect(find.ancestor(of: find.text('Новая из виджета'), matching: find.byType(TaskTile)), findsOneWidget, reason: 'dashboard must refresh on data change');
      // Tap the check circle in the same tile.
      final tile = find.ancestor(of: find.text('Новая из виджета'), matching: find.byType(TaskTile));
      await tester.tap(find.descendant(of: tile, matching: find.bySemanticsLabel('Отметить выполненной')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(s.db.get('tasks', row['id'] as String)!['status'], 'done');
      await done(tester, s);
    });

    testWidgets('dashboard: remove a widget and the layout persists', (tester) async {
      final s = await boot(tester, Section.home);
      await tester.tap(find.text('Настроить'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byIcon(Icons.close).first);
      await tester.pump(const Duration(milliseconds: 300));
      final layout = s.db.getKv<List<dynamic>>('dashboard.layout')!;
      expect(layout.length, 8);
      expect(layout.any((m) => (m as Map)['t'] == 'focus'), isFalse);
      await tester.tap(find.text('Готово'));
      await tester.pump(const Duration(milliseconds: 300));
      await done(tester, s);
    });

    testWidgets('project detail opens inline; tapping the section again returns to the list', (tester) async {
      final s = await boot(tester, Section.goals);
      await tester.tap(find.text('Мобильное приложение').first);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('МОБИЛЬНОЕ ПРИЛОЖЕНИЕ'), findsOneWidget, reason: 'detail heading');
      await tester.tap(find.text('Цели и проекты').first);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('МОБИЛЬНОЕ ПРИЛОЖЕНИЕ'), findsNothing);
      expect(find.text('Выпустить PROD 1.0'), findsWidgets);
      await done(tester, s);
    });

    testWidgets('long task lists render in pages', (tester) async {
      final s = await boot(tester, Section.tasks);
      for (var i = 0; i < 130; i++) {
        s.ws.createTask(title: 'Пакет $i', dueDate: dayKey(DateTime.now()));
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(TaskTile), findsNWidgets(100));
      final more = find.textContaining('Показать ещё');
      expect(more, findsOneWidget);
      await tester.ensureVisible(more);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(more);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(TaskTile), findsNWidgets(130 + 6));
      expect(find.textContaining('Показать ещё'), findsNothing);
      await done(tester, s);
    });

    testWidgets('habit toggles from dashboard', (tester) async {
      final s = await boot(tester, Section.home);
      final h = s.db.query('habits', where: 'title = ?', args: ['Без сахара']).single;
      expect(s.ws.isHabitDone(h['id'] as String, DateTime.now()), isFalse);
      await tester.tap(find.text('Без сахара'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(s.ws.isHabitDone(h['id'] as String, DateTime.now()), isTrue);
      await done(tester, s);
    });

    testWidgets('focus session starts and stops from the Focus screen', (tester) async {
      final s = await boot(tester, Section.focus);
      await tester.tap(find.text('Начать сессию'));
      await tester.pump(const Duration(seconds: 3));
      expect(s.focus.running, isTrue);
      expect(s.db.query('focus_sessions', where: "outcome = 'running'").length, 1);
      await s.focus.stop();
      await tester.pump(const Duration(milliseconds: 300));
      expect(s.focus.running, isFalse);
      await done(tester, s);
    });
  });
}
