import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

import '../data/db.dart';
import '../data/schema.dart';

/// PROD Backup Format (.prodbackup), version 1.
///
/// Plain archive  = ZIP:
///   manifest.json        format, versions, device, per-table counts, sha256 of each data file
///   data/<table>.json    all rows of the table incl. tombstones (array of objects)
///   settings.json        user settings (kv), device-local keys excluded
///   notes/<folder>/<title>.md   human-readable mirror of notes (ignored on import)
/// Encrypted archive = "PRODENC1" | u32 header length | header JSON | AES-256-GCM(ciphertext ‖ mac)
///   header: {kdf: "pbkdf2-sha256", iterations, salt, nonce}
/// See docs/LOCAL_FIRST.md.
class BackupFormat {
  static const formatName = 'prodbackup';
  static const formatVersion = 1;
  static const magic = 'PRODENC1';
  static const kdfIterations = 310000;
  static const maxUncompressedBytes = 1024 * 1024 * 1024; // 1 GiB guard against zip bombs
}

class BackupException implements Exception {
  BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

enum ImportMode { fullRestore, merge }

enum ConflictPolicy { newer, local, incoming }

class Conflict {
  Conflict(this.table, this.local, this.incoming);
  final String table;
  final DbRow local;
  final DbRow incoming;
  String get id => local['id'] as String;
  String get key => '$table/$id';
  String get title => (incoming['title'] ?? incoming['name'] ?? local['title'] ?? id).toString();
}

class ImportPreview {
  ImportPreview({required this.manifest, required this.tables, required this.settings, required this.newRows, required this.conflicts, required this.identical});
  final Map<String, Object?> manifest;
  final Map<String, List<DbRow>> tables;
  final Map<String, Object?> settings;
  final Map<String, int> newRows;
  final List<Conflict> conflicts;
  final int identical;
  int get totalRows => tables.values.fold(0, (a, l) => a + l.length);
  Map<String, int> get counts => {for (final e in tables.entries) e.key: e.value.where((r) => r['deleted_at'] == null).length};
}

class ImportResult {
  ImportResult(this.inserted, this.updated, this.skipped);
  final int inserted;
  final int updated;
  final int skipped;
}

class BackupService {
  BackupService(this.db, {this.appVersion = '0.1.0'});
  final Db db;
  final String appVersion;

  /// Keys in kv that belong to this device and must not travel.
  static bool _deviceLocalKey(String k) => k.startsWith('device.') || k.startsWith('focus.runtime') || k.startsWith('ai.usage');

  // ------------------------------------------------------------------ export

  Future<Uint8List> export({String? password}) async {
    final zip = _buildZip();
    final bytes = ZipEncoder().encodeBytes(zip);
    if (password == null || password.isEmpty) return bytes;
    return encrypt(bytes, password);
  }

  Archive _buildZip() {
    final a = Archive();
    final hashes = <String, String>{};
    final counts = <String, int>{};
    for (final t in entityTables) {
      final rows = db.query(t, includeDeleted: true, orderBy: 'created_at');
      counts[t] = rows.length;
      final data = utf8.encode(jsonEncode(rows));
      final name = 'data/$t.json';
      hashes[name] = _sha256Hex(data);
      a.addFile(ArchiveFile.bytes(name, data));
    }
    final settings = {
      for (final r in db.select('SELECT key, value FROM kv'))
        if (!_deviceLocalKey(r['key'] as String)) r['key'] as String: jsonDecode(r['value'] as String),
    };
    final sBytes = utf8.encode(jsonEncode(settings));
    hashes['settings.json'] = _sha256Hex(sBytes);
    a.addFile(ArchiveFile.bytes('settings.json', sBytes));

    // Human-readable Markdown mirror of notes (portable like an Obsidian vault).
    final used = <String>{};
    for (final n in db.query('notes')) {
      final folder = _safe((n['folder'] as String?) ?? '');
      var base = _safe(n['title'] as String);
      if (base.isEmpty) base = 'note';
      var path = 'notes/${folder.isEmpty ? '' : '$folder/'}$base.md';
      var i = 2;
      while (!used.add(path)) {
        path = 'notes/${folder.isEmpty ? '' : '$folder/'}$base ($i).md';
        i++;
      }
      a.addFile(ArchiveFile.string(path, '# ${n['title']}\n\n${n['body']}\n'));
    }

    final manifest = {
      'format': BackupFormat.formatName,
      'format_version': BackupFormat.formatVersion,
      'schema_version': schemaVersion,
      'app_version': appVersion,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'device_id': db.deviceId,
      'counts': counts,
      'sha256': hashes,
    };
    a.addFile(ArchiveFile.string('manifest.json', const JsonEncoder.withIndent('  ').convert(manifest)));
    return a;
  }

  static String _safe(String s) => s.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_').trim();

  // ------------------------------------------------------------------ crypto

  static Future<Uint8List> encrypt(Uint8List plain, String password, {int? iterations}) async {
    final it = iterations ?? BackupFormat.kdfIterations;
    final algo = AesGcm.with256bits();
    final salt = SecretKeyData.random(length: 16).bytes;
    final key = await Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: it, bits: 256).deriveKeyFromPassword(password: password, nonce: salt);
    final nonce = algo.newNonce();
    final box = await algo.encrypt(plain, secretKey: key, nonce: nonce);
    final header = utf8.encode(jsonEncode({'kdf': 'pbkdf2-sha256', 'iterations': it, 'salt': base64.encode(salt), 'nonce': base64.encode(nonce)}));
    final out = BytesBuilder(copy: false)
      ..add(ascii.encode(BackupFormat.magic))
      ..add((ByteData(4)..setUint32(0, header.length)).buffer.asUint8List())
      ..add(header)
      ..add(box.cipherText)
      ..add(box.mac.bytes);
    return out.toBytes();
  }

  static bool isEncrypted(Uint8List bytes) =>
      bytes.length > 12 && ascii.decode(bytes.sublist(0, 8), allowInvalid: true) == BackupFormat.magic;

  static Future<Uint8List> decrypt(Uint8List bytes, String password) async {
    final hl = ByteData.sublistView(bytes, 8, 12).getUint32(0);
    if (hl > 4096 || 12 + hl + 16 > bytes.length) throw BackupException('Повреждённый заголовок архива');
    final header = jsonDecode(utf8.decode(bytes.sublist(12, 12 + hl))) as Map<String, dynamic>;
    if (header['kdf'] != 'pbkdf2-sha256') throw BackupException('Неподдерживаемый KDF: ${header['kdf']}');
    final it = header['iterations'] as int;
    if (it < 100000 || it > 10000000) throw BackupException('Недопустимые параметры KDF');
    final key = await Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: it, bits: 256)
        .deriveKeyFromPassword(password: password, nonce: base64.decode(header['salt'] as String));
    final body = bytes.sublist(12 + hl);
    final box = SecretBox(body.sublist(0, body.length - 16), nonce: base64.decode(header['nonce'] as String), mac: Mac(body.sublist(body.length - 16)));
    try {
      return Uint8List.fromList(await AesGcm.with256bits().decrypt(box, secretKey: key));
    } on SecretBoxAuthenticationError {
      throw BackupException('Неверный пароль или архив повреждён');
    }
  }

  static String _sha256Hex(List<int> data) {
    final h = const DartSha256().hashSync(data);
    return h.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  // ------------------------------------------------------------------ import

  /// Parses, verifies and analyses an archive without touching the database.
  Future<ImportPreview> preview(Uint8List bytes, {String? password}) async {
    var data = bytes;
    if (isEncrypted(bytes)) {
      if (password == null || password.isEmpty) throw BackupException('Архив зашифрован — нужен пароль');
      data = await decrypt(bytes, password);
    }
    final Archive zip;
    try {
      zip = ZipDecoder().decodeBytes(data, verify: true);
    } catch (_) {
      throw BackupException('Файл не является архивом PROD');
    }
    var total = 0;
    final files = <String, Uint8List>{};
    for (final f in zip.files) {
      if (!f.isFile) continue;
      total += f.size;
      if (total > BackupFormat.maxUncompressedBytes) throw BackupException('Архив слишком большой');
      if (f.name == 'manifest.json' || f.name == 'settings.json' || f.name.startsWith('data/')) {
        files[f.name] = f.readBytes() ?? Uint8List(0);
      }
    }
    final mBytes = files['manifest.json'];
    if (mBytes == null) throw BackupException('В архиве нет manifest.json');
    final manifest = jsonDecode(utf8.decode(mBytes)) as Map<String, dynamic>;
    if (manifest['format'] != BackupFormat.formatName) throw BackupException('Неизвестный формат архива');
    final fv = manifest['format_version'] as int? ?? 0;
    if (fv < 1 || fv > BackupFormat.formatVersion) throw BackupException('Версия формата $fv не поддерживается этой версией PROD — обновите приложение');
    final sv = manifest['schema_version'] as int? ?? 0;
    if (sv > schemaVersion) throw BackupException('Архив создан более новой версией PROD (схема v$sv). Обновите приложение.');

    final hashes = (manifest['sha256'] as Map?)?.cast<String, String>() ?? {};
    for (final e in hashes.entries) {
      final b = files[e.key];
      if (b == null) throw BackupException('В архиве отсутствует ${e.key}');
      if (_sha256Hex(b) != e.value) throw BackupException('Нарушена целостность файла ${e.key}');
    }

    final tables = <String, List<DbRow>>{};
    for (final t in entityTables) {
      final b = files['data/$t.json'];
      if (b == null) continue; // older archive without this table
      final cols = _columns(t);
      final list = (jsonDecode(utf8.decode(b)) as List).cast<Map<String, dynamic>>();
      tables[t] = [for (final r in list) _sanitize(t, r, cols, sv)];
    }
    final settings = files['settings.json'] == null ? <String, Object?>{} : (jsonDecode(utf8.decode(files['settings.json']!)) as Map<String, dynamic>);

    // Diff against local data.
    final newRows = <String, int>{};
    final conflicts = <Conflict>[];
    var identical = 0;
    for (final e in tables.entries) {
      for (final r in e.value) {
        final local = db.get(e.key, r['id'] as String, includeDeleted: true);
        if (local == null) {
          newRows[e.key] = (newRows[e.key] ?? 0) + 1;
        } else if (local['updated_at'] == r['updated_at'] && local['version'] == r['version']) {
          identical++;
        } else {
          conflicts.add(Conflict(e.key, local, r));
        }
      }
    }
    return ImportPreview(manifest: manifest, tables: tables, settings: settings, newRows: newRows, conflicts: conflicts, identical: identical);
  }

  final _colCache = <String, Set<String>>{};
  Set<String> _columns(String table) =>
      _colCache.putIfAbsent(table, () => db.select('PRAGMA table_info($table)').map((r) => r['name'] as String).toSet());

  /// Whitelists columns (archive keys never reach SQL as identifiers),
  /// validates metadata and upgrades rows from older schema versions.
  DbRow _sanitize(String table, Map<String, dynamic> r, Set<String> cols, int fromSchema) {
    final row = <String, Object?>{for (final c in cols) if (r.containsKey(c)) c: r[c]};
    if (row['id'] is! String || (row['id'] as String).isEmpty) throw BackupException('Запись без id в $table');
    if (row['created_at'] is! int || row['updated_at'] is! int) throw BackupException('Некорректные метаданные в $table');
    row['version'] = row['version'] is int ? row['version'] : 1;
    row['device_id'] = row['device_id'] is String ? row['device_id'] : 'unknown';
    // Schema upgrades for archives from older versions go here, e.g.
    // if (fromSchema < 2 && table == 'tasks') row['new_col'] = default;
    return row;
  }

  /// Applies a previewed archive. Caller must take a safety backup first
  /// (see [export]) — the UI does this automatically.
  ImportResult apply(ImportPreview p, {required ImportMode mode, ConflictPolicy policy = ConflictPolicy.newer, Map<String, ConflictPolicy> overrides = const {}}) {
    var ins = 0, upd = 0, skip = 0;
    db.transaction(() {
      if (mode == ImportMode.fullRestore) {
        for (final t in entityTables) {
          db.raw.execute('DELETE FROM $t');
        }
        db.raw.execute("DELETE FROM kv WHERE key NOT LIKE 'device.%'");
        for (final e in p.tables.entries) {
          for (final r in e.value) {
            db.putRaw(e.key, r);
            ins++;
          }
        }
        for (final e in p.settings.entries) {
          if (!_deviceLocalKey(e.key)) db.setKv(e.key, e.value);
        }
        return;
      }
      final byKey = {for (final c in p.conflicts) c.key: c};
      for (final e in p.tables.entries) {
        for (final r in e.value) {
          final key = '${e.key}/${r['id']}';
          final c = byKey[key];
          if (c == null) {
            final exists = db.get(e.key, r['id'] as String, includeDeleted: true);
            if (exists == null) {
              db.putRaw(e.key, r);
              ins++;
            } else {
              skip++;
            }
            continue;
          }
          final pol = overrides[key] ?? policy;
          final takeIncoming = switch (pol) {
            ConflictPolicy.incoming => true,
            ConflictPolicy.local => false,
            ConflictPolicy.newer => _incomingWins(c.local, c.incoming),
          };
          if (takeIncoming) {
            db.putRaw(e.key, r);
            upd++;
          } else {
            skip++;
          }
        }
      }
      // Settings: only fill missing keys on merge; never override local prefs.
      for (final e in p.settings.entries) {
        if (_deviceLocalKey(e.key)) continue;
        if (db.getKv<Object?>(e.key) == null) db.setKv(e.key, e.value);
      }
    });
    db.notifyAll();
    return ImportResult(ins, upd, skip);
  }

  static bool _incomingWins(DbRow local, DbRow incoming) {
    final lu = local['updated_at'] as int, iu = incoming['updated_at'] as int;
    if (iu != lu) return iu > lu;
    return (incoming['version'] as int) > (local['version'] as int);
  }
}
