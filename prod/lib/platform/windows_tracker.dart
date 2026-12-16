import 'dart:async';
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import '../data/db.dart';
import 'focus_platform.dart';

class ForegroundSample {
  ForegroundSample(this.appId, this.name, this.idleMs);
  final String appId; // lower-case exe name, e.g. "code.exe"
  final String name; // display name
  final int idleMs;
}

/// Samples the foreground window every [interval] and aggregates per day/app.
/// Writes to app_usage every 30 s (idempotent upsert per device/day/app).
class WindowsUsageTracker {
  WindowsUsageTracker(this.db, {this.interval = const Duration(seconds: 2)});
  final Db db;
  final Duration interval;
  static const idleThresholdMs = 120000;

  Timer? _timer;
  int _ticks = 0;
  ForegroundSample? current;
  String? _lastApp;
  final _pending = <String, _Agg>{};

  void start() {
    _timer ??= Timer.periodic(interval, (_) => _tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    flush();
  }

  void _tick() {
    final s = sample();
    current = s;
    if (s == null) return;
    final now = DateTime.now();
    final day = dayKey(now);
    final key = '$day|${s.appId}';
    final a = _pending.putIfAbsent(key, () => _Agg(day, s.appId, s.name));
    final secs = interval.inSeconds;
    a.fg += secs;
    if (s.idleMs < idleThresholdMs) a.active += secs;
    if (_lastApp != s.appId) a.launches++;
    a.first ??= now.toUtc().millisecondsSinceEpoch;
    a.last = now.toUtc().millisecondsSinceEpoch;
    _lastApp = s.appId;
    if (++_ticks % 15 == 0) flush();
  }

  void flush() {
    if (_pending.isEmpty) return;
    db.transaction(() {
      for (final a in _pending.values) {
        final id = '${db.deviceId}:${a.day}:${a.app}';
        final ex = db.get('app_usage', id);
        db.upsert('app_usage', id, {
          'day': a.day,
          'app_id': a.app,
          'app_name': a.name,
          'foreground_seconds': ((ex?['foreground_seconds'] as int?) ?? 0) + a.fg,
          'active_seconds': ((ex?['active_seconds'] as int?) ?? 0) + a.active,
          'launches': ((ex?['launches'] as int?) ?? 0) + a.launches,
          'first_used': ex?['first_used'] ?? a.first,
          'last_used': a.last,
          'source': 'windows_foreground',
        });
      }
    });
    _pending.clear();
  }

  List<InstalledApp> seenApps() => [
        for (final r in db.select('SELECT app_id, MAX(app_name) n FROM app_usage WHERE deleted_at IS NULL GROUP BY app_id ORDER BY SUM(foreground_seconds) DESC LIMIT 200'))
          InstalledApp(r['app_id'] as String, r['n'] as String),
      ];

  /// One Win32 sample. Returns null on the lock screen / no window.
  static ForegroundSample? sample() {
    final hwnd = GetForegroundWindow();
    if (hwnd.address == 0) return null;
    return using((arena) {
      final pid = arena<Uint32>();
      GetWindowThreadProcessId(hwnd, pid);
      if (pid.value == 0) return null;
      String? exePath;
      final h = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, pid.value).value;
      if (h.address != 0) {
        final buf = arena<Uint16>(1024).cast<Utf16>();
        final size = arena<Uint32>()..value = 1024;
        if (QueryFullProcessImageName(h, PROCESS_NAME_FORMAT(0), PWSTR(buf), size).value) {
          exePath = buf.toDartString(length: size.value);
        }
        CloseHandle(h);
      }
      if (exePath == null) return null;
      final exe = exePath.split(RegExp(r'[\\/]')).last.toLowerCase();
      if (exe == 'lockapp.exe') return null;
      final lii = arena<LASTINPUTINFO>();
      lii.ref.cbSize = sizeOf<LASTINPUTINFO>();
      var idle = 0;
      if (GetLastInputInfo(lii)) idle = (GetTickCount() - lii.ref.dwTime) & 0xFFFFFFFF;
      return ForegroundSample(exe, _displayName(exe), idle);
    });
  }

  static String _displayName(String exe) {
    const known = {
      'code.exe': 'VS Code',
      'chrome.exe': 'Google Chrome',
      'msedge.exe': 'Microsoft Edge',
      'firefox.exe': 'Firefox',
      'winword.exe': 'Word',
      'excel.exe': 'Excel',
      'powerpnt.exe': 'PowerPoint',
      'telegram.exe': 'Telegram',
      'discord.exe': 'Discord',
      'explorer.exe': 'Проводник',
      'windowsterminal.exe': 'Терминал',
      'prod.exe': 'PROD',
    };
    final k = known[exe];
    if (k != null) return k;
    final base = exe.endsWith('.exe') ? exe.substring(0, exe.length - 4) : exe;
    return base.isEmpty ? exe : base[0].toUpperCase() + base.substring(1);
  }
}

class _Agg {
  _Agg(this.day, this.app, this.name);
  final String day;
  final String app;
  final String name;
  int fg = 0, active = 0, launches = 0;
  int? first, last;
}
