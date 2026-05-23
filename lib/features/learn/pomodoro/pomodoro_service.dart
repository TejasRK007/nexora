import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'models/pomodoro_phase.dart';

/// Firestore + local notifications for Pomodoro productivity.
///
/// Collections:
/// - `focus_sessions` — one doc per completed phase (focus or break)
/// - `pomodoro_stats/{uid}` — aggregate counters and streaks
class PomodoroService {
  PomodoroService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _notificationsReady = false;
  static const _androidChannelId = 'nexora_pomodoro';
  static const _androidChannelName = 'Pomodoro focus';
  static const _notifIdPhaseEnd = 91001;

  /// Call once from [main] after [WidgetsFlutterBinding.ensureInitialized].
  static Future<void> initializeNotifications() async {
    if (kIsWeb || _notificationsReady) return;
    try {
      tzdata.initializeTimeZones();
      String name;
      try {
        name = await FlutterTimezone.getLocalTimezone();
      } catch (_) {
        name = 'UTC';
      }
      try {
        tz.setLocalLocation(tz.getLocation(name));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }

      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings();
      const init = InitializationSettings(android: android, iOS: ios);
      await _plugin.initialize(init);

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _plugin
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      }

      if (defaultTargetPlatform == TargetPlatform.android) {
        final channel = AndroidNotificationChannel(
          _androidChannelId,
          _androidChannelName,
          description: 'Focus session and break reminders',
          importance: Importance.high,
        );
        await _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(channel);
      }
      _notificationsReady = true;
    } catch (e) {
      debugPrint('[PomodoroService] Notification init failed: $e');
    }
  }

  Future<void> cancelScheduledPhaseEnd() async {
    if (!_notificationsReady) return;
    try {
      await _plugin.cancel(_notifIdPhaseEnd);
    } catch (_) {}
  }

  /// Schedule a local notification when the current phase should end (best-effort when backgrounded).
  Future<void> schedulePhaseEndNotification({
    required DateTime endsAt,
    required String title,
    required String body,
  }) async {
    if (kIsWeb || !_notificationsReady) return;
    try {
      await cancelScheduledPhaseEnd();
      final when = tz.TZDateTime.from(endsAt, tz.local);
      const android = AndroidNotificationDetails(
        _androidChannelId,
        _androidChannelName,
        channelDescription: 'Pomodoro phase completion',
        importance: Importance.high,
        priority: Priority.high,
      );
      const ios = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );
      const details = NotificationDetails(android: android, iOS: ios);
      await _plugin.zonedSchedule(
        _notifIdPhaseEnd,
        title,
        body,
        when,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('[PomodoroService] schedule failed: $e');
    }
  }

  /// Immediate heads-up (e.g. when app is foreground).
  Future<void> showTransientNotification(String title, String body) async {
    if (kIsWeb || !_notificationsReady) return;
    try {
      const android = AndroidNotificationDetails(
        _androidChannelId,
        _androidChannelName,
        channelDescription: 'Pomodoro',
        importance: Importance.defaultImportance,
      );
      const ios = DarwinNotificationDetails();
      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title,
        body,
        const NotificationDetails(android: android, iOS: ios),
      );
    } catch (_) {}
  }

  Future<void> logFocusSession({
    required String uid,
    required PomodoroPhase completedPhase,
    required int plannedDurationSec,
    required int actualElapsedSec,
    required int cycleIndex,
  }) async {
    try {
      await _db.collection('focus_sessions').add({
        'uid': uid,
        'phase': completedPhase.name,
        'plannedDurationSec': plannedDurationSec,
        'actualElapsedSec': actualElapsedSec,
        'cycleIndex': cycleIndex,
        'endedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[PomodoroService] logFocusSession: $e');
    }
  }

  /// Updates `pomodoro_stats/{uid}` after a completed **focus** pomodoro (25 min block).
  Future<void> mergeStatsAfterFocusSession({
    required String uid,
    required int focusDurationSec,
  }) async {
    final doc = _db.collection('pomodoro_stats').doc(uid);
    final today = _dayKey(DateTime.now());

    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(doc);
        final data = snap.data() ?? {};
        final lastDay = data['lastActiveDay'] as String? ?? '';
        final streak = (data['currentStreak'] as num?)?.toInt() ?? 0;

        int newStreak = streak;
        if (lastDay.isEmpty) {
          newStreak = 1;
        } else if (lastDay == today) {
          newStreak = streak;
        } else {
          final last = _parseDay(lastDay);
          final cur = _parseDay(today);
          if (last != null && cur != null) {
            final diff = cur.difference(last).inDays;
            if (diff == 1) {
              newStreak = streak + 1;
            } else {
              newStreak = 1;
            }
          } else {
            newStreak = 1;
          }
        }

        final dailyKey = 'dailyFocusSec_$today';
        final prevDaily = (data[dailyKey] as num?)?.toInt() ?? 0;

        tx.set(
          doc,
          {
            'uid': uid,
            'totalFocusSeconds': FieldValue.increment(focusDurationSec),
            'completedFocusSessions': FieldValue.increment(1),
            'lastActiveDay': today,
            'currentStreak': newStreak,
            dailyKey: prevDaily + focusDurationSec,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      });
    } catch (e) {
      debugPrint('[PomodoroService] mergeStats: $e');
    }
  }

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime? _parseDay(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (y == null || m == null || day == null) return null;
    return DateTime(y, m, day);
  }
}
