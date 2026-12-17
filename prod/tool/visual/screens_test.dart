// Visual review harness (not part of `flutter test`): renders every section at
// the SIGNAL review sizes with realistic local data and a scripted Product
// conversation, writing PNGs next to this file under screens/<size>/.
// Run: flutter test tool/visual/screens_test.dart --update-goldens
// Optional: --dart-define=SIZES=desktop,mobile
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
import 'dart:convert';
import 'package:prod/agent/llm_client.dart';
import 'package:prod/agent/product_agent.dart';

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


class FakeLlm implements LlmClient {
  FakeLlm(this.replies);
  final List<LlmReply> replies;
  @override
  Future<LlmReply> chat(List<Map<String, Object?>> m, List<Map<String, Object?>> t) async => replies.removeAt(0);
}

const cfg = LlmConfig(mode: 'direct', baseUrl: 'https://api.deepseek.com', model: 'deepseek-v4-flash', token: 'demo');

/// Demo conversation produced by the real agent pipeline with a scripted
/// model (no network): one read tool, one proposed write awaiting confirmation.
Future<void> seedProduct(Services s) async {
  await s.saveLlmConfig(mode: 'direct', baseUrl: 'https://api.deepseek.com', model: 'deepseek-v4-flash', token: 'demo-token', inPrice: 0.15, outPrice: 0.6, budget: 2000000);
  final ag = ProductAgent(db: s.db, ws: s.ws, analytics: s.analytics, clientFactory: () => FakeLlm([
        LlmReply(content: '', toolCalls: [ToolCall('c1', 'get_today_overview', '{}')], promptTokens: 900, completionTokens: 40),
        LlmReply(content: '', toolCalls: [ToolCall('c2', 'create_task', jsonEncode({'title': 'Повторить главу 3 по экономике', 'due_date': dayKey(DateTime.now()), 'priority': 2, 'estimate_minutes': 45}))], promptTokens: 1400, completionTokens: 60),
        LlmReply(content: 'На сегодня 4 открытые задачи, одна просрочена. Предлагаю добавить 45 минут на повторение главы 3 перед лекцией — подтвердите задачу ниже.', toolCalls: [], promptTokens: 1500, completionTokens: 90),
      ]));
  ag.settings = AgentSettings(autonomy: Autonomy.assist);
  final conv = ag.newConversation('План на сегодня')['id'] as String;
  await ag.send(conv, 'Помоги спланировать сегодняшний день', config: cfg);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ru');
    Intl.defaultLocale = 'ru';
    for (final w in [300, 400, 500]) {
      await _font('Unbounded', 'assets/fonts/Unbounded-$w.ttf');
    }
    await _font('Onest', 'assets/fonts/Onest.ttf');
    await _font('JetBrainsMono', 'assets/fonts/JetBrainsMono.ttf');
    final icons = _materialIconsPath();
    if (icons != null) await _font('MaterialIcons', icons);
  });

  const all = {
    'desktop': Size(1440, 900),
    'laptop': Size(1280, 800),
    'short': Size(1280, 720),
    'tablet': Size(768, 1024),
    'mobile': Size(390, 844),
    'narrow': Size(360, 740),
  };
  const pick = String.fromEnvironment('SIZES', defaultValue: 'desktop,mobile');
  final sizes = {for (final k in pick.split(',')) k: all[k]!};
  const names = {
    Section.home: '01_dashboard', Section.focus: '02_focus', Section.product: '03_product', Section.tasks: '04_tasks',
    Section.goals: '05_goals_projects', Section.habits: '07_habits', Section.notes: '08_notes', Section.calendar: '09_calendar',
    Section.analytics: '10_analytics', Section.finance: '11_finance', Section.settings: '12_settings', Section.more: '13_more',
  };

  Future<Services> boot(WidgetTester tester, Size size, Section section) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final s = _services(Directory.systemTemp.createTempSync('prod_ui'));
    await tester.runAsync(() => seedProduct(s));
    await tester.pumpWidget(AppScope(
      services: s,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('ru'),
        supportedLocales: const [Locale('ru')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: RepaintBoundary(key: const Key('shot'), child: Shell(initial: section)),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 700));
    return s;
  }

  Future<void> close(WidgetTester tester, Services s) async {
    await tester.pumpWidget(const SizedBox());
    s.focus.dispose();
    s.db.close();
    await tester.pump(const Duration(seconds: 1));
  }

  for (final size in sizes.entries) {
    for (final e in names.entries) {
      testWidgets('${size.key} ${e.value}', (tester) async {
        final s = await boot(tester, size.value, e.key);
        final ex = tester.takeException();
        if (ex != null) print('DEFECT ${size.key} ${e.value}: ${'$ex'.split('\n').first}');
        await expectLater(find.byKey(const Key('shot')), matchesGoldenFile('screens/${size.key}/${e.value}.png'));
        await close(tester, s);
      });
    }
    testWidgets('${size.key} 06_project_detail', (tester) async {
      final s = await boot(tester, size.value, Section.goals);
      await tester.tap(find.text('Мобильное приложение').first);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 700));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/${size.key}/06_project_detail.png'));
      await close(tester, s);
    });
  }
}
