import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/db.dart';
import 'windows_tracker.dart';

/// What the current OS actually allows (spec §14). The UI reads these flags
/// and never shows a control the platform cannot honour.
class FocusCaps {
  const FocusCaps({required this.platform, required this.usageStats, required this.foregroundApp, required this.nativeGuard, required this.background, required this.limitations});
  final String platform;
  /// Historical per-app usage (Android UsageStatsManager / Windows tracker).
  final bool usageStats;
  /// Can tell which app is in front right now.
  final bool foregroundApp;
  /// A native service watches the session while PROD is in background.
  final bool nativeGuard;
  /// Tracking continues while PROD is not visible.
  final bool background;
  final String limitations;
}

class InstalledApp {
  InstalledApp(this.id, this.name);
  final String id;
  final String name;
}

class UsageRecord {
  UsageRecord({required this.appId, required this.name, required this.foregroundSeconds, required this.launches, this.firstUsed, this.lastUsed});
  final String appId;
  final String name;
  final int foregroundSeconds;
  final int launches;
  final int? firstUsed;
  final int? lastUsed;
}

class GuardConfig {
  GuardConfig({required this.endsAtMs, required this.blocked, required this.allowed, required this.strictness, required this.taskTitle});
  final int endsAtMs;
  final List<String> blocked;
  final List<String> allowed;
  final String strictness;
  final String taskTitle;
  Map<String, Object?> toMap() => {'endsAt': endsAtMs, 'blocked': blocked, 'allowed': allowed, 'strictness': strictness, 'task': taskTitle};
}

class GuardReport {
  GuardReport({required this.distractions, required this.distractionSeconds, required this.apps});
  final int distractions;
  final int distractionSeconds;
  final Map<String, int> apps;
}

abstract class FocusPlatform {
  FocusCaps get caps;
  Future<bool> hasPermission() async => true;
  Future<void> requestPermission() async {}
  Future<List<InstalledApp>> installedApps() async => const [];
  /// Usage for a local calendar day. Empty when unsupported.
  Future<List<UsageRecord>> usageForDay(DateTime day) async => const [];
  /// Current foreground app id, if detectable.
  Future<String?> currentApp() async => null;
  Future<void> startGuard(GuardConfig c) async {}
  Future<GuardReport?> stopGuard() async => null;
  void dispose() {}

  static FocusPlatform create(Db db) {
    if (kIsWeb) return NoopFocusPlatform('web');
    if (Platform.isAndroid) return AndroidFocusPlatform();
    if (Platform.isWindows) return WindowsFocusPlatform(db);
    if (Platform.isIOS) return NoopFocusPlatform('ios');
    return NoopFocusPlatform(Platform.operatingSystem);
  }
}

class NoopFocusPlatform extends FocusPlatform {
  NoopFocusPlatform(this.os);
  final String os;
  @override
  FocusCaps get caps => FocusCaps(
        platform: os,
        usageStats: false,
        foregroundApp: false,
        nativeGuard: false,
        background: false,
        limitations: os == 'ios'
            ? 'iOS не даёт сторонним приложениям читать статистику экранного времени: данные Screen Time видит только системное расширение DeviceActivityReport внутри песочницы, и для него нужно отдельное разрешение Apple (Family Controls). '
                'Поэтому на iPhone PROD считает фокус-сессии, фиксирует уход из приложения во время сессии и присылает напоминание вернуться. Блокировка приложений через Screen Time запланирована после получения разрешения Apple.'
            : 'На этой платформе мониторинг приложений не поддерживается. Доступны таймер, профили, история и уведомления.',
      );
}

/// Android: UsageStatsManager via a Kotlin channel + a foreground service
/// (FocusGuardService) that detects distracting apps while PROD is in background.
class AndroidFocusPlatform extends FocusPlatform {
  static const _ch = MethodChannel('prod/focus');

  @override
  FocusCaps get caps => const FocusCaps(
        platform: 'android',
        usageStats: true,
        foregroundApp: true,
        nativeGuard: true,
        background: true,
        limitations:
            'Нужен доступ «Статистика использования» (Usage Access). Android отдаёт время, когда приложение было на экране; фоновая работа приложений не считается использованием. Во время сессии работает служба Focus с постоянным уведомлением. Некоторые производители агрессивно закрывают фоновые службы — отключите для PROD оптимизацию батареи.',
      );

  @override
  Future<bool> hasPermission() async => (await _ch.invokeMethod<bool>('hasUsageAccess')) ?? false;
  @override
  Future<void> requestPermission() => _ch.invokeMethod('openUsageAccessSettings');

  Future<void> openBatterySettings() => _ch.invokeMethod('openBatterySettings');

  @override
  Future<List<InstalledApp>> installedApps() async {
    final l = (await _ch.invokeListMethod<Map>('installedApps')) ?? const [];
    return [for (final m in l) InstalledApp(m['id'] as String, m['name'] as String)]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  @override
  Future<List<UsageRecord>> usageForDay(DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final l = (await _ch.invokeListMethod<Map>('queryUsage', {'from': start.millisecondsSinceEpoch, 'to': end.millisecondsSinceEpoch})) ?? const [];
    return [
      for (final m in l)
        UsageRecord(
          appId: m['id'] as String,
          name: m['name'] as String,
          foregroundSeconds: ((m['foregroundMs'] as num) / 1000).round(),
          launches: (m['launches'] as num).toInt(),
          firstUsed: (m['first'] as num?)?.toInt(),
          lastUsed: (m['last'] as num?)?.toInt(),
        ),
    ];
  }

  @override
  Future<String?> currentApp() => _ch.invokeMethod<String>('currentApp');

  @override
  Future<void> startGuard(GuardConfig c) => _ch.invokeMethod('startGuard', c.toMap());

  @override
  Future<GuardReport?> stopGuard() async {
    final m = await _ch.invokeMapMethod<String, Object?>('stopGuard');
    if (m == null) return null;
    return GuardReport(
      distractions: (m['distractions'] as num?)?.toInt() ?? 0,
      distractionSeconds: (((m['distractionMs'] as num?) ?? 0) / 1000).round(),
      apps: {for (final e in ((m['apps'] as Map?) ?? {}).entries) e.key as String: (((e.value as num) / 1000).round())},
    );
  }
}

/// Windows: foreground-window tracker in Dart FFI (Win32).
class WindowsFocusPlatform extends FocusPlatform {
  WindowsFocusPlatform(Db db) : tracker = WindowsUsageTracker(db) {
    tracker.start();
  }
  final WindowsUsageTracker tracker;

  @override
  FocusCaps get caps => const FocusCaps(
        platform: 'windows',
        usageStats: true,
        foregroundApp: true,
        nativeGuard: false,
        background: true,
        limitations:
            'PROD учитывает активное окно, пока приложение запущено (можно свернуть). Время без ввода с клавиатуры и мыши дольше 2 минут считается простоем: оно входит в «на переднем плане», но не в «активное использование». Если закрыть PROD, учёт останавливается.',
      );

  @override
  Future<String?> currentApp() async => tracker.current?.appId;

  @override
  Future<List<InstalledApp>> installedApps() async => tracker.seenApps();

  @override
  void dispose() => tracker.stop();
}
