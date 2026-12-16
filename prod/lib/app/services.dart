import 'dart:async';

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../agent/llm_client.dart';
import '../agent/product_agent.dart';
import '../backup/backup_service.dart';
import '../data/db.dart';
import '../domain/analytics.dart';
import '../domain/currency.dart';
import '../domain/focus_engine.dart';
import '../domain/workspace.dart';
import '../platform/focus_platform.dart';
import '../platform/notifier.dart';

const appVersion = '0.1.0';

/// Secrets live in the OS keystore (Android Keystore, iOS Keychain,
/// Windows Credential Manager/DPAPI). Never in the database or backups.
abstract class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);
}

class OsSecretStore implements SecretStore {
  static const _s = FlutterSecureStorage();
  @override
  Future<String?> read(String key) => _s.read(key: key);
  @override
  Future<void> write(String key, String? value) => value == null ? _s.delete(key: key) : _s.write(key: key, value: value);
}

/// Development-only fallback for Linux desktops without libsecret.
class FileSecretStore implements SecretStore {
  FileSecretStore(this.dir);
  final String dir;
  File get _f => File(p.join(dir, '.secrets.json'));
  Map<String, dynamic> _load() => _f.existsSync() ? jsonDecode(_f.readAsStringSync()) as Map<String, dynamic> : {};
  @override
  Future<String?> read(String key) async => _load()[key] as String?;
  @override
  Future<void> write(String key, String? value) async {
    final m = _load();
    value == null ? m.remove(key) : m[key] = value;
    _f.writeAsStringSync(jsonEncode(m));
    if (!Platform.isWindows) await Process.run('chmod', ['600', _f.path]);
  }
}

class MemorySecretStore implements SecretStore {
  final m = <String, String>{};
  @override
  Future<String?> read(String key) async => m[key];
  @override
  Future<void> write(String key, String? value) async => value == null ? m.remove(key) : m[key] = value;
}

/// Composition root. Created once in main(); passed down via [AppScope].
class Services {
  Services({required this.db, required this.secrets, required this.dataDir, required this.platform, required this.notifier}) {
    ws = Workspace(db);
    analytics = Analytics(db);
    backup = BackupService(db, appVersion: appVersion);
    focus = FocusEngine(db: db, ws: ws, platform: platform, notifier: notifier);
    agent = ProductAgent(db: db, ws: ws, analytics: analytics, clientFactory: () => _llmConfig == null ? null : OpenAiCompatibleClient(_llmConfig!));
    currency = CurrencyService(db);
  }

  final Db db;
  final SecretStore secrets;
  final String dataDir;
  final FocusPlatform platform;
  final Notifier notifier;
  late final Workspace ws;
  late final Analytics analytics;
  late final BackupService backup;
  late final FocusEngine focus;
  late final ProductAgent agent;
  late final CurrencyService currency;

  LlmConfig? _llmConfig;
  LlmConfig? get llmConfig => _llmConfig;

  Future<void> loadLlmConfig() async {
    final j = db.getKv<Map<String, dynamic>>('ai.config');
    final token = await secrets.read('ai.token');
    _llmConfig = LlmConfig(
      mode: (j?['mode'] as String?) ?? 'direct',
      baseUrl: (j?['baseUrl'] as String?) ?? LlmConfig.defaultDirectUrl,
      model: (j?['model'] as String?) ?? LlmConfig.defaultModel,
      token: token,
      inputPricePerM: (j?['inPrice'] as num?)?.toDouble() ?? 0.15,
      outputPricePerM: (j?['outPrice'] as num?)?.toDouble() ?? 0.6,
      monthlyTokenBudget: (j?['budget'] as int?) ?? 2000000,
    );
  }

  Future<void> saveLlmConfig({required String mode, required String baseUrl, required String model, String? token, required double inPrice, required double outPrice, required int budget}) async {
    db.setKv('ai.config', {'mode': mode, 'baseUrl': baseUrl, 'model': model, 'inPrice': inPrice, 'outPrice': outPrice, 'budget': budget});
    if (token != null) await secrets.write('ai.token', token.isEmpty ? null : token);
    await loadLlmConfig();
  }

  String get backupsDir => p.join(dataDir, 'Backups');

  /// Safety snapshot before risky operations (imports). Keeps the last 10.
  Future<String> safetyBackup() async {
    final dir = Directory(backupsDir)..createSync(recursive: true);
    final f = File(p.join(dir.path, 'auto_${DateTime.now().toIso8601String().replaceAll(':', '-').substring(0, 19)}.prodbackup'));
    await f.writeAsBytes(await backup.export());
    final all = dir.listSync().whereType<File>().where((f) => p.basename(f.path).startsWith('auto_')).toList()..sort((a, b) => b.path.compareTo(a.path));
    for (final old in all.skip(10)) {
      old.deleteSync();
    }
    return f.path;
  }

  static Future<Services> bootstrap() async {
    final support = await getApplicationSupportDirectory();
    final dataDir = p.join(support.path, 'PROD');
    Directory(p.join(dataDir, 'Database')).createSync(recursive: true);

    // Linux is a development-only target: libsecret aborts the process (native
    // exception, not catchable from Dart) when no keyring daemon runs, so dev
    // builds use a 0600 file. Shipping platforms always use the OS keystore.
    final SecretStore secrets = Platform.isLinux ? FileSecretStore(dataDir) : OsSecretStore();

    var deviceId = await secrets.read('device.id');
    if (deviceId == null) {
      deviceId = newId();
      await secrets.write('device.id', deviceId);
    }
    var key = await secrets.read('db.key');
    final dbPath = p.join(dataDir, 'Database', 'prod.db');
    if (key == null) {
      if (File(dbPath).existsSync()) {
        throw StateError('Ключ шифрования базы утерян (например, после переустановки ОС). Восстановите данные из файла .prodbackup.');
      }
      final r = Random.secure();
      key = List.generate(32, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
      await secrets.write('db.key', key);
    }
    final db = Db.open(dbPath, deviceId: deviceId, keyHex: key);
    final notifier = Notifier();
    await notifier.init();
    final s = Services(db: db, secrets: secrets, dataDir: dataDir, platform: FocusPlatform.create(db), notifier: notifier);
    await s.loadLlmConfig();
    _seedProfiles(db);
    unawaited(notifier.syncReminders(db).catchError((Object e) => debugPrint('reminders: $e')));
    return s;
  }

  static void _seedProfiles(Db db) {
    if (db.getKv<bool>('seed.profiles') == true) return;
    for (final pr in builtinProfiles) {
      db.insert('focus_profiles', {...pr, 'allowed_apps': const <String>[], 'strictness': 'standard'});
    }
    db.setKv('seed.profiles', true);
  }
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});
  final Services services;
  static Services of(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.services;
  @override
  bool updateShouldNotify(AppScope oldWidget) => oldWidget.services != services;
}

extension ServicesX on BuildContext {
  Services get s => AppScope.of(this);
}
