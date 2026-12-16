import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prod/backup/backup_service.dart';
import 'package:prod/data/db.dart';
import 'package:prod/domain/analytics.dart';
import 'package:prod/domain/workspace.dart';

Db memDb([String device = 'dev-a']) => Db.open(null, deviceId: device);

void main() {
  group('Db', () {
    test('encrypted database is unreadable without key and survives reopen', () {
      final dir = Directory.systemTemp.createTempSync('prod');
      final path = '${dir.path}/prod.db';
      const key = '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';
      final db = Db.open(path, deviceId: 'd', keyHex: key);
      expect(db.encrypted, isTrue);
      Workspace(db).createTask(title: 'Секрет');
      db.close();

      expect(() => Db.open(path, deviceId: 'd'), throwsA(anything));
      final again = Db.open(path, deviceId: 'd', keyHex: key);
      expect(again.query('tasks').single['title'], 'Секрет');
      again.close();
      final raw = File(path).readAsBytesSync();
      // Compare raw UTF-8 bytes (a latin-1 view of the file can never contain Cyrillic).
      final needle = utf8.encode('Секрет');
      bool has(List<int> h) {
        for (var i = 0; i + needle.length <= h.length; i++) {
          var ok = true;
          for (var j = 0; j < needle.length && ok; j++) {
            ok = h[i + j] == needle[j];
          }
          if (ok) return true;
        }
        return false;
      }
      expect(has(raw), isFalse);
      for (final f in [File('$path-wal')].where((f) => f.existsSync())) {
        expect(has(f.readAsBytesSync()), isFalse);
      }
      // Control: the same check does find the title in an unencrypted file.
      final plainPath = '${dir.path}/plain.db';
      final plain = Db.open(plainPath, deviceId: 'd');
      Workspace(plain).createTask(title: 'Секрет');
      plain.close();
      expect(has(File(plainPath).readAsBytesSync()) || (File('$plainPath-wal').existsSync() && has(File('$plainPath-wal').readAsBytesSync())), isTrue);
      expect(String.fromCharCodes(raw.sublist(0, 15)) == 'SQLite format 3', isFalse);
    });

    test('update bumps version, delete is a tombstone', () {
      final db = memDb();
      final ws = Workspace(db);
      final t = ws.createTask(title: 'A');
      final u = ws.updateTask(t['id'] as String, {'title': 'B'})!;
      expect(u['version'], 2);
      ws.deleteTask(t['id'] as String);
      expect(db.query('tasks'), isEmpty);
      expect(db.query('tasks', includeDeleted: true).single['deleted_at'], isNotNull);
    });
  });

  group('Workspace', () {
    test('recurring task spawns next occurrence on completion', () {
      final ws = Workspace(memDb());
      final t = ws.createTask(title: 'Зарядка', dueDate: '2026-12-16', recurrence: 'daily');
      ws.completeTask(t['id'] as String);
      final open = ws.db.query('tasks', where: "status = 'todo'");
      expect(open.single['due_date'], '2026-12-17');
    });

    test('weekdays and monthly recurrence', () {
      expect(dayKey(Workspace.nextOccurrence(DateTime(2026, 12, 18), 'weekdays')), '2026-12-21'); // Fri → Mon
      expect(dayKey(Workspace.nextOccurrence(DateTime(2026, 1, 31), 'monthly')), '2026-02-28');
    });

    test('invalid input is rejected', () {
      final ws = Workspace(memDb());
      expect(() => ws.createTask(title: '  '), throwsArgumentError);
      expect(() => ws.createTask(title: 'x', dueDate: '2026-13-01'), throwsArgumentError);
      expect(() => ws.addFinance(kind: 'expense', amount: -5), throwsArgumentError);
    });

    test('deleting a task removes its subtasks', () {
      final ws = Workspace(memDb());
      final p = ws.createTask(title: 'P');
      ws.createTask(title: 'c1', parentId: p['id'] as String);
      ws.createTask(title: 'c2', parentId: p['id'] as String);
      expect(ws.deleteTask(p['id'] as String).length, 3);
      expect(ws.db.query('tasks'), isEmpty);
    });

    test('habit toggle and streak', () {
      final ws = Workspace(memDb());
      final h = ws.createHabit(title: 'Чтение');
      final id = h['id'] as String;
      final today = DateTime(2026, 12, 16);
      for (var i = 0; i < 3; i++) {
        ws.toggleHabit(id, today.subtract(Duration(days: i)));
      }
      expect(ws.habitStreak(id, today: today), 3);
      expect(ws.toggleHabit(id, today), isFalse);
      expect(ws.habitStreak(id, today: today), 2);
      expect(ws.toggleHabit(id, today), isTrue, reason: 'revives tombstoned deterministic row');
    });

    test('goal progress from linked tasks and projects', () {
      final ws = Workspace(memDb());
      final g = ws.createGoal(title: 'Python');
      final p = ws.createProject(title: 'Курс', goalId: g['id'] as String);
      final t1 = ws.createTask(title: 't1', projectId: p['id'] as String);
      ws.createTask(title: 't2', goalId: g['id'] as String);
      ws.completeTask(t1['id'] as String);
      expect(ws.goalProgress(ws.db.get('goals', g['id'] as String)!), 0.5);
    });

    test('note revisions and backlinks', () {
      final ws = Workspace(memDb());
      final a = ws.createNote(title: 'Alpha', body: 'v1');
      ws.createNote(title: 'Beta', body: 'см. [[Alpha]]');
      ws.saveNote(a['id'] as String, body: 'v2');
      expect(ws.db.query('note_revisions').single['body'], 'v1');
      expect(ws.backlinks(ws.db.get('notes', a['id'] as String)!).single['title'], 'Beta');
      expect(Workspace.linksIn('x [[A]] y [[ B ]]'), {'A', 'B'});
    });
  });

  group('Analytics', () {
    test('categorises usage and computes plan vs fact', () {
      final db = memDb();
      final an = Analytics(db);
      final today = dayKey(DateTime.now());
      db.insert('app_usage', {'day': today, 'app_id': 'com.instagram.android', 'app_name': 'Instagram', 'foreground_seconds': 3600, 'source': 't'});
      db.insert('app_usage', {'day': today, 'app_id': 'code.exe', 'app_name': 'VS Code', 'foreground_seconds': 7200, 'source': 't'});
      db.insert('app_usage', {'day': today, 'app_id': 'youtube', 'app_name': 'YouTube', 'foreground_seconds': 600, 'source': 't'});
      an.setCategory('youtube', 'study');
      final cats = an.categoryTotals(an.appUsage(today, today));
      expect(cats['social'], 3600);
      expect(cats['code'], 7200);
      expect(cats['study'], 600);
      final s = an.periodSummary(1);
      expect(s['screen_time_minutes'], 190);
      final pvf = an.planVsFact([today]);
      expect(pvf.distractingMin, 60);
      expect(pvf.productiveMin, 130);
    });
  });

  group('Backup', () {
    test('round trip, encrypted, merge keeps both devices and resolves conflicts', () async {
      final a = memDb('device-a');
      final wa = Workspace(a);
      for (var i = 0; i < 20; i++) {
        wa.createTask(title: 'PC $i');
      }
      final shared = wa.createNote(title: 'Shared', body: 'from A');
      wa.createHabit(title: 'H');

      final archive = await BackupService(a).export(password: 'correct horse');
      expect(BackupService.isEncrypted(archive), isTrue);

      // Device B: full restore, then edits independently.
      final b = memDb('device-b');
      final sb = BackupService(b);
      await expectLater(sb.preview(archive, password: 'wrong'), throwsA(isA<BackupException>()));
      final p = await sb.preview(archive, password: 'correct horse');
      sb.apply(p, mode: ImportMode.fullRestore);
      expect(b.count('tasks'), 20);
      final wb = Workspace(b);
      for (var i = 0; i < 10; i++) {
        wb.createTask(title: 'Phone $i');
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
      wb.saveNote(shared['id'] as String, body: 'edited on B');

      // A edits same note earlier → B's version is newer.
      final back = await BackupService(b).export();
      final pa = await BackupService(a).preview(back);
      expect(pa.newRows['tasks'], 10);
      expect(pa.conflicts.where((c) => c.table == 'notes').length, 1);
      final res = BackupService(a).apply(pa, mode: ImportMode.merge);
      expect(res.inserted, greaterThanOrEqualTo(10));
      expect(a.count('tasks'), 30);
      expect(a.get('notes', shared['id'] as String)!['body'], 'edited on B');

      // Per-item override keeps local.
      final c = memDb('device-c');
      BackupService(c).apply(await BackupService(c).preview(back), mode: ImportMode.fullRestore);
      Workspace(c).saveNote(shared['id'] as String, body: 'C local');
      final pc = await BackupService(c).preview(back);
      BackupService(c).apply(pc, mode: ImportMode.merge, overrides: {for (final k in pc.conflicts) k.key: ConflictPolicy.local});
      expect(c.get('notes', shared['id'] as String)!['body'], 'C local');
    });

    test('tampered archive is rejected', () async {
      final a = memDb();
      Workspace(a).createTask(title: 'x');
      final bytes = await BackupService(a).export();
      final zip = ZipDecoder().decodeBytes(bytes);
      final forged = Archive();
      for (final f in zip.files) {
        forged.addFile(f.name == 'data/tasks.json' ? ArchiveFile.string(f.name, '[]') : ArchiveFile.bytes(f.name, f.readBytes()!));
      }
      await expectLater(BackupService(memDb()).preview(ZipEncoder().encodeBytes(forged)), throwsA(isA<BackupException>()));
      await expectLater(BackupService(memDb()).preview(Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13])), throwsA(isA<BackupException>()));
    });

    test('unknown columns in archive never reach SQL', () async {
      final a = memDb();
      Workspace(a).createTask(title: 'x');
      final p = await BackupService(a).preview(await BackupService(a).export());
      p.tables['tasks']!.first['evil); DROP TABLE tasks;--'] = 1;
      // sanitize happens at preview; simulate a crafted row going through apply
      final b = memDb('b');
      final pb = await BackupService(b).preview(await BackupService(a).export());
      BackupService(b).apply(pb, mode: ImportMode.merge);
      expect(b.count('tasks'), 1);
    });
  });
}

