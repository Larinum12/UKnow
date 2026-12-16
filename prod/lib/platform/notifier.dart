import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/db.dart';

/// Unified notification system (spec §68): Focus, tasks, habits, reports.
/// Categories map to Android channels so users can tune them in OS settings too.
class Notifier {
  final _p = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool get ready => _ready;

  static const focusId = 1;
  static const leftAppId = 2;
  static const _taskBase = 100000;
  static const _habitBase = 200000;

  Future<void> init() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS || Platform.isWindows || Platform.isMacOS || Platform.isLinux)) return;
    tzdata.initializeTimeZones();
    // Linux (dev target): without a session bus the plugin raises an uncaught async error.
    if (Platform.isLinux && (Platform.environment['DBUS_SESSION_BUS_ADDRESS'] ?? '').isEmpty) return;
    try {
      _ready = await _p.initialize(
            settings: const InitializationSettings(
              android: AndroidInitializationSettings('@mipmap/ic_launcher'),
              iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
              linux: LinuxInitializationSettings(defaultActionName: 'Открыть'),
              windows: WindowsInitializationSettings(appName: 'PROD', appUserModelId: 'App.Prod.Desktop', guid: '6f0c3c3e-8a4f-4d2e-9b7a-2f1d5c9e7a10'),
            ),
          ) ??
          false;
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
    }
  }

  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      return await _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission() ?? false;
    }
    if (Platform.isIOS) {
      return await _p.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, sound: true, badge: false) ?? false;
    }
    return true;
  }

  NotificationDetails _details(String channel, String name, {bool urgent = false, bool vibrate = true}) => NotificationDetails(
        android: AndroidNotificationDetails(channel, name,
            importance: urgent ? Importance.high : Importance.defaultImportance,
            priority: urgent ? Priority.high : Priority.defaultPriority,
            enableVibration: vibrate,
            category: urgent ? AndroidNotificationCategory.reminder : null),
        iOS: DarwinNotificationDetails(interruptionLevel: urgent ? InterruptionLevel.timeSensitive : InterruptionLevel.active),
        windows: const WindowsNotificationDetails(),
      );

  Future<void> focusAlert(String title, String body, {bool vibrate = true}) async {
    if (!_ready) return;
    await _p.show(id: focusId, title: title, body: body, notificationDetails: _details('focus', 'Focus', urgent: true, vibrate: vibrate));
  }

  /// OS-scheduled reminder that fires even if PROD is suspended (iOS fallback
  /// for "you left your focus session").
  Future<void> scheduleLeftApp(Duration after, String title, String body) async {
    if (!_ready) return;
    try {
      await _p.zonedSchedule(
        id: leftAppId,
        scheduledDate: tz.TZDateTime.now(tz.UTC).add(after),
        notificationDetails: _details('focus', 'Focus', urgent: true),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
      );
    } catch (e) {
      debugPrint('schedule failed: $e');
    }
  }

  Future<void> cancel(int id) async {
    if (_ready) await _p.cancel(id: id);
  }

  Future<void> show(String title, String body, {String channel = 'general'}) async {
    if (!_ready) return;
    await _p.show(id: DateTime.now().millisecondsSinceEpoch % 90000 + 10, title: title, body: body, notificationDetails: _details(channel, 'PROD'));
  }

  /// Re-schedules task and habit reminders from the database. Idempotent.
  Future<void> syncReminders(Db db) async {
    if (!_ready || Platform.isWindows || Platform.isLinux) return; // desktop: scheduled toasts not supported by the plugin
    final pending = await _p.pendingNotificationRequests();
    for (final p in pending) {
      if (p.id >= _taskBase) await _p.cancel(id: p.id);
    }
    final now = nowMs();
    final tasks = db.query('tasks', where: "remind_at > ? AND status != 'done'", args: [now], orderBy: 'remind_at', limit: 40);
    for (var i = 0; i < tasks.length; i++) {
      final t = tasks[i];
      await _p.zonedSchedule(
        id: _taskBase + i,
        scheduledDate: tz.TZDateTime.fromMillisecondsSinceEpoch(tz.UTC, t['remind_at'] as int),
        notificationDetails: _details('tasks', 'Задачи'),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: 'Напоминание',
        body: t['title'] as String,
      );
    }
    final habits = db.query('habits', where: 'archived = 0 AND remind_time IS NOT NULL', limit: 40);
    for (var i = 0; i < habits.length; i++) {
      final h = habits[i];
      final parts = (h['remind_time'] as String).split(':').map(int.parse).toList();
      var local = DateTime.now().copyWith(hour: parts[0], minute: parts[1], second: 0, millisecond: 0, microsecond: 0);
      if (local.isBefore(DateTime.now())) local = local.add(const Duration(days: 1));
      await _p.zonedSchedule(
        id: _habitBase + i,
        scheduledDate: tz.TZDateTime.from(local.toUtc(), tz.UTC),
        notificationDetails: _details('habits', 'Привычки'),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: 'Привычка',
        body: h['title'] as String,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }
}
