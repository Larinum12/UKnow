// Second launch of the real app, as a separate process, on the data folder
// left by app_test.dart: the encrypted database reopens with the stored key
// and everything created in the first run is still there.
// Run after app_test.dart with the same XDG_DATA_HOME (flutter test does not
// keep file order, so run the two files one after the other):
//   xvfb-run -a flutter test integration_test/app_test.dart -d linux
//   xvfb-run -a flutter test integration_test/restart_test.dart -d linux
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prod/app/services.dart';
import 'package:prod/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reopen: data survives closing the app', (t) async {
    await app.main();
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('PROD не смог открыть хранилище'), findsNothing);
    final s = AppScope.of(t.element(find.byType(Scaffold).first));
    expect(s.db.encrypted, isTrue);
    final task = s.db.query('tasks', where: 'title = ?', args: ['Интеграционная проверка 42']);
    expect(task, hasLength(1), reason: 'task from the first launch');
    expect(task.single['status'], 'done');
    expect(s.db.query('notes', where: 'title = ?', args: ['Заметка из e2e']), hasLength(1));
    expect(s.db.query('focus_sessions', where: "outcome != 'running'"), isNotEmpty, reason: 'stopped Focus session was recorded');
    expect(s.db.query('focus_sessions', where: "outcome = 'running'"), isEmpty);
  });
}
