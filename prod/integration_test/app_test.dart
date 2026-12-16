// End-to-end test of the real app (real main(), real bootstrap, encrypted
// on-disk database, real platform channels) on the Linux desktop runner.
// Run: xvfb-run -a flutter test integration_test -d linux
// Set XDG_DATA_HOME to a temporary folder so the run never touches real data.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:prod/app/services.dart';
import 'package:prod/main.dart' as app;

Future<void> settle(WidgetTester t, [int frames = 10]) async {
  for (var i = 0; i < frames; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> go(WidgetTester t, String section) async {
  expect(find.text(section), findsWidgets, reason: 'nav item "$section" view ${t.view.physicalSize / t.view.devicePixelRatio}');
  await t.tap(find.text(section).first);
  await settle(t);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('real app: bootstrap, tasks, focus, notes, storage is encrypted', (t) async {
    await app.main();
    await settle(t, 20);

    // Bootstrapped into the shell (not the fatal "storage" screen).
    expect(find.text('PROD не смог открыть хранилище'), findsNothing);
    final s = AppScope.of(t.element(find.byType(Scaffold).first));
    expect(s.db.encrypted, isTrue);

    // Tasks: quick add, then complete through the check control.
    await go(t, 'Задачи');
    const title = 'Интеграционная проверка 42';
    await t.enterText(find.byType(TextField).first, title);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(find.text(title), findsWidgets);
    final row = s.db.query('tasks', where: 'title = ?', args: [title]).single;
    expect(row['status'], 'todo');
    final tile = find.ancestor(of: find.text(title).first, matching: find.byWidgetPredicate((w) => w.runtimeType.toString() == 'TaskTile'));
    await t.tap(find.descendant(of: tile, matching: find.bySemanticsLabel('Отметить выполненной')));
    await settle(t);
    expect(s.db.get('tasks', row['id'] as String)!['status'], 'done');

    // Focus: a session really starts and is recorded, then stops.
    await go(t, 'Focus');
    await t.tap(find.text('Начать сессию'));
    await settle(t, 30);
    expect(s.focus.running, isTrue);
    expect(s.db.query('focus_sessions', where: "outcome = 'running'").length, 1);
    await s.focus.stop();
    await settle(t);
    expect(s.focus.running, isFalse);

    // Notes: create through the workspace API and see it in the list.
    s.ws.createNote(title: 'Заметка из e2e', body: 'тело');
    await go(t, 'Заметки');
    expect(find.text('Заметка из e2e'), findsWidgets);

    // Every section opens without exceptions.
    for (final name in ['Главная', 'Product', 'Цели и проекты', 'Привычки', 'Календарь', 'Аналитика', 'Финансы', 'Настройки']) {
      stdout.writeln('E2E section $name');
      await go(t, name);
      expect(t.takeException(), isNull, reason: name);
    }

    // On disk the database is encrypted: no plaintext header, no task title.
    final support = await getApplicationSupportDirectory();
    final file = File(p.join(support.path, 'PROD', 'Database', 'prod.db'));
    expect(file.existsSync(), isTrue);
    final raw = file.readAsBytesSync();
    expect(String.fromCharCodes(raw.sublist(0, 15)) == 'SQLite format 3', isFalse);
    // Search raw UTF-8 bytes in the database and its WAL, if any.
    final needle = utf8.encode('Интеграционная');
    for (final f in [file, File('${file.path}-wal')].where((f) => f.existsSync())) {
      expect(_has(f.readAsBytesSync(), needle), isFalse, reason: f.path);
    }
  });
}

bool _has(List<int> hay, List<int> needle) {
  outer:
  for (var i = 0; i + needle.length <= hay.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (hay[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}
