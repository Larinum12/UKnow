import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';

import 'schema.dart';

typedef DbRow = Map<String, Object?>;

const _uuid = Uuid();
String newId() => _uuid.v4();
int nowMs() => DateTime.now().toUtc().millisecondsSinceEpoch;

/// Local-first store. Synchronous sqlite3 on the UI isolate: the data volume
/// of a personal workspace is small and every query here is indexed.
/// All writes go through this class so that metadata (timestamps, version,
/// device id, tombstones) and change notifications stay consistent.
class Db {
  Db._(this.raw, this.deviceId, {this.encrypted = false});

  final Database raw;
  final String deviceId;
  final bool encrypted;
  final _listeners = <_TableListenable>[];

  /// Opens (or creates) the database. [keyHex] enables SQLite3MultipleCiphers
  /// encryption (ChaCha20-Poly1305 default cipher) when provided.
  static Db open(String? path, {required String deviceId, String? keyHex}) {
    final raw = path == null ? sqlite3.openInMemory() : sqlite3.open(path);
    var encrypted = false;
    if (keyHex != null) {
      final cipher = raw.select('PRAGMA cipher').firstOrNull;
      if (cipher == null) {
        raw.close();
        throw StateError('SQLite build without encryption support; refusing to store data unencrypted when a key was requested.');
      }
      raw.execute("PRAGMA key = \"x'$keyHex'\"");
      encrypted = true;
    }
    // Fails here with "file is not a database" if the key is wrong.
    raw.execute('PRAGMA journal_mode = WAL');
    raw.execute('PRAGMA foreign_keys = OFF');
    raw.execute('PRAGMA synchronous = NORMAL');
    final db = Db._(raw, deviceId, encrypted: encrypted);
    db._migrate();
    return db;
  }

  void _migrate() {
    final from = raw.userVersion;
    if (from > schemaVersion) {
      throw StateError('Database schema v$from is newer than this app (v$schemaVersion). Update PROD.');
    }
    for (var v = from; v < schemaVersion; v++) {
      raw.execute('BEGIN');
      try {
        for (final stmt in migrations[v]) {
          raw.execute(stmt);
        }
        raw.userVersion = v + 1;
        raw.execute('COMMIT');
      } catch (_) {
        raw.execute('ROLLBACK');
        rethrow;
      }
    }
  }

  void close() => raw.close();

  // ---------------------------------------------------------------- reading

  List<DbRow> query(String table, {String? where, List<Object?> args = const [], String? orderBy, int? limit, bool includeDeleted = false}) {
    final conds = [if (!includeDeleted && table != 'kv') 'deleted_at IS NULL', ?where];
    final sql = StringBuffer('SELECT * FROM $table');
    if (conds.isNotEmpty) sql.write(' WHERE ${conds.map((c) => '($c)').join(' AND ')}');
    if (orderBy != null) sql.write(' ORDER BY $orderBy');
    if (limit != null) sql.write(' LIMIT $limit');
    return raw.select(sql.toString(), args).map((r) => _decode(table, Map<String, Object?>.of(r))).toList();
  }

  DbRow? get(String table, String id, {bool includeDeleted = false}) =>
      query(table, where: 'id = ?', args: [id], includeDeleted: includeDeleted).firstOrNull;

  List<DbRow> select(String sql, [List<Object?> args = const []]) => raw.select(sql, args).map((r) => Map<String, Object?>.of(r)).toList();

  int count(String table, {String? where, List<Object?> args = const []}) {
    final w = ['deleted_at IS NULL', ?where].map((c) => '($c)').join(' AND ');
    return raw.select('SELECT COUNT(*) c FROM $table WHERE $w', args).first['c'] as int;
  }

  // ---------------------------------------------------------------- writing

  DbRow insert(String table, Map<String, Object?> values, {String? id}) {
    final t = nowMs();
    final row = <String, Object?>{
      ...values,
      'id': id ?? values['id'] ?? newId(),
      'created_at': values['created_at'] ?? t,
      'updated_at': t,
      'deleted_at': null,
      'device_id': deviceId,
      'version': 1,
    };
    _write(table, row, replace: false);
    _notify(table);
    return _decode(table, row);
  }

  /// Insert or revive a row with a deterministic id (e.g. habit logs).
  DbRow upsert(String table, String id, Map<String, Object?> values) {
    final existing = get(table, id, includeDeleted: true);
    if (existing == null) return insert(table, values, id: id);
    return update(table, id, {...values, 'deleted_at': null}, includeDeleted: true)!;
  }

  DbRow? update(String table, String id, Map<String, Object?> patch, {bool includeDeleted = false}) {
    final existing = get(table, id, includeDeleted: includeDeleted);
    if (existing == null) return null;
    final row = <String, Object?>{
      ...existing,
      ...patch,
      'id': id,
      'updated_at': nowMs(),
      'device_id': deviceId,
      'version': (existing['version'] as int) + 1,
    };
    _write(table, row, replace: true);
    _notify(table);
    return _decode(table, row);
  }

  /// Soft delete (tombstone) so that merge-import can propagate deletions.
  bool delete(String table, String id) {
    final r = update(table, id, {'deleted_at': nowMs()});
    return r != null;
  }

  /// Writes a full row exactly as given (undo / import). Metadata preserved.
  void putRaw(String table, DbRow row) {
    _write(table, row, replace: true);
    _notify(table);
  }

  void _write(String table, DbRow row, {required bool replace}) {
    final rec = _recording;
    if (rec != null && table != 'kv' && table != 'agent_actions' && table != 'messages') {
      final key = '$table/${row['id']}';
      if (!rec.containsKey(key)) {
        final prev = raw.select('SELECT * FROM $table WHERE id = ?', [row['id']]).firstOrNull;
        rec[key] = {'table': table, 'id': row['id'], 'before': prev == null ? null : Map<String, Object?>.of(prev)};
      }
    }
    final enc = _encode(table, row);
    final cols = enc.keys.toList();
    final sql = '${replace ? 'INSERT OR REPLACE' : 'INSERT'} INTO $table (${cols.join(',')}) VALUES (${List.filled(cols.length, '?').join(',')})';
    raw.execute(sql, cols.map((c) => enc[c]).toList());
  }

  // ---------------------------------------------------------------- undo journal

  Map<String, Map<String, Object?>>? _recording;

  /// Runs [fn] while journaling the pre-image of every row it touches.
  /// Returns the result and an undo journal that [revert] can apply.
  (T, List<Map<String, Object?>>) recordChanges<T>(T Function() fn) {
    final prev = _recording;
    _recording = {};
    try {
      final r = transaction(fn);
      return (r, _recording!.values.toList());
    } finally {
      _recording = prev;
    }
  }

  /// Reverts a journal from [recordChanges]. Restored rows get a fresh
  /// updated_at/version so that merge-import treats the undo as the newest edit.
  void revert(List<Map<String, Object?>> journal) {
    transaction(() {
      for (final j in journal.reversed) {
        final table = j['table'] as String;
        final id = j['id'] as String;
        final cur = raw.select('SELECT * FROM $table WHERE id = ?', [id]).firstOrNull;
        final ver = cur == null ? 1 : (cur['version'] as int) + 1;
        final before = j['before'] as Map?;
        if (before == null) {
          if (cur != null) {
            _write(table, {...Map<String, Object?>.of(cur), 'deleted_at': nowMs(), 'updated_at': nowMs(), 'version': ver, 'device_id': deviceId}, replace: true);
          }
        } else {
          _write(table, {...before.cast<String, Object?>(), 'updated_at': nowMs(), 'version': ver, 'device_id': deviceId}, replace: true);
        }
        _notify(table);
      }
    });
  }

  int _depth = 0;

  /// Nestable transaction (savepoints).
  T transaction<T>(T Function() fn) {
    final sp = 'sp${_depth++}';
    raw.execute('SAVEPOINT $sp');
    try {
      final r = fn();
      raw.execute('RELEASE $sp');
      return r;
    } catch (_) {
      raw.execute('ROLLBACK TO $sp');
      raw.execute('RELEASE $sp');
      rethrow;
    } finally {
      _depth--;
    }
  }

  // ---------------------------------------------------------------- kv

  T? getKv<T>(String key) {
    final r = raw.select('SELECT value FROM kv WHERE key = ?', [key]).firstOrNull;
    if (r == null) return null;
    return jsonDecode(r['value'] as String) as T?;
  }

  void setKv(String key, Object? value) {
    raw.execute('INSERT OR REPLACE INTO kv (key, value, updated_at) VALUES (?, ?, ?)', [key, jsonEncode(value), nowMs()]);
    _notify('kv');
  }

  // ---------------------------------------------------------------- json

  DbRow _decode(String table, DbRow r) {
    final js = jsonColumns[table];
    if (js == null) return r;
    for (final c in js) {
      final v = r[c];
      if (v is String) {
        try {
          r[c] = jsonDecode(v);
        } catch (_) {}
      }
    }
    return r;
  }

  DbRow _encode(String table, DbRow r) {
    final js = jsonColumns[table];
    if (js == null) return r;
    final out = Map<String, Object?>.of(r);
    for (final c in js) {
      final v = out[c];
      if (v != null && v is! String) out[c] = jsonEncode(v);
    }
    return out;
  }

  // ---------------------------------------------------------------- change notification

  /// A [Listenable] that fires whenever any of [tables] changes.
  /// Listenables are cached per table set, so calling this in build() is cheap.
  Listenable watch(List<String> tables) {
    final key = (tables.toSet().toList()..sort()).join(',');
    return _byKey.putIfAbsent(key, () {
      final l = _TableListenable(tables.toSet());
      _listeners.add(l);
      return l;
    });
  }

  final _byKey = <String, _TableListenable>{};

  void _notify(String table) {
    for (final l in _listeners) {
      if (l.tables.contains(table) || l.tables.contains('*')) l.ping();
    }
  }

  /// Notify all listeners (after bulk import).
  void notifyAll() {
    for (final l in _listeners) {
      l.ping();
    }
  }
}

class _TableListenable extends ChangeNotifier {
  _TableListenable(this.tables);
  final Set<String> tables;
  void ping() => notifyListeners();
}

// ------------------------------------------------------------------ dates

String dayKey(DateTime d) {
  final l = d.toLocal();
  return '${l.year.toString().padLeft(4, '0')}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
}

DateTime parseDay(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
