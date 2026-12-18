import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

const _messages = [
  ('O Galo está à tua espera! 🐓', 'Your Portuguese lesson is waiting. Keep the streak alive!'),
  ('Não deixes o fogo apagar! 🔥', "Don't let your streak go out. Five minutes is enough."),
  ('Está na hora de praticar! ⏰', 'A short lesson today keeps the words fresh.'),
  ('Vamos lá, só um bocadinho! 💪', 'Just a little bit: a lesson takes about 3 minutes.'),
  ('Saudades tuas! 🥺', 'The Galo misses you. Come back for a quick lesson.'),
  ('Pastel de nata e português? 🥧', 'Reward yourself: finish a lesson first, pastel later.'),
  ('Bora aprender! 🇵🇹', 'Your daily goal is waiting for you.'),
];

/// Local daily reminders. All calls are failure-safe (no plugin in tests).
class Notifier {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation(DateTime.now().timeZoneName));
      } catch (_) {
        tz.setLocalLocation(tz.UTC); // fallback; we schedule absolute instants anyway
      }
      await _plugin.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
      _ready = true;
    } catch (e) {
      debugPrint('Notifier init failed: $e');
    }
  }

  static Future<bool> requestPermission() async {
    try {
      await init();
      final a = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await a?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Schedules the next 7 days (one-off, inexact) at [minutes] since midnight, each with different copy.
  static Future<void> schedule({required bool enabled, required int minutes, required bool skipToday}) async {
    try {
      await init();
      await _plugin.cancelAll();
      if (!enabled) return;
      final now = DateTime.now();
      final r = Random(now.day);
      for (var i = 0; i < 7; i++) {
        final d = DateTime(now.year, now.month, now.day + i, minutes ~/ 60, minutes % 60);
        if (!d.isAfter(now) || (i == 0 && skipToday)) continue;
        final m = _messages[(r.nextInt(_messages.length) + i) % _messages.length];
        await _plugin.zonedSchedule(
          id: i,
          title: m.$1,
          body: m.$2,
          scheduledDate: tz.TZDateTime.from(d, tz.UTC),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails('daily_reminder', 'Daily reminder',
                channelDescription: 'Streak reminders', importance: Importance.high, priority: Priority.high),
          ),
        );
      }
    } catch (e) {
      debugPrint('Notifier schedule failed: $e');
    }
  }
}
