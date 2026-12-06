import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/enums.dart';
import '../models/models.dart';

class NotificationMessagePayload {
  final String title;
  final String body;
  final NotificationCategory category;

  const NotificationMessagePayload({
    required this.title,
    required this.body,
    required this.category,
  });
}

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  // Deduplication tracking for current session (key -> timestamp)
  final Map<String, DateTime> _sentKeys = {};
  int _sentTodayCount = 0;
  String _sentDayKey = '';

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(initSettings);
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init skipped: $e');
    }
  }

  Future<bool> requestPermissions() async {
    if (!_initialized) await initialize();
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (_) {
      return false;
    }
  }

  static bool isWithinQuietHours(
    NotificationSettings settings,
    DateTime when,
  ) {
    if (!settings.quietHoursEnabled) return false;
    final mins = when.hour * 60 + when.minute;
    final start = settings.quietStartMinutes;
    final end = settings.quietEndMinutes;
    if (start == end) return false;
    if (start < end) {
      return mins >= start && mins < end;
    }
    // Overnight window, e.g. 22:30 (1350) -> 07:00 (420)
    return mins >= start || mins < end;
  }

  bool canDispatch({
    required NotificationSettings settings,
    required NotificationCategory category,
    required String dedupKey,
    DateTime? now,
    Duration dedupCooldown = const Duration(hours: 6),
  }) {
    final current = now ?? DateTime.now();
    if (!settings.isCategoryEnabled(category)) return false;
    if (isWithinQuietHours(settings, current)) return false;

    final dayKey =
        '${current.year}-${current.month.toString().padLeft(2, '0')}-${current.day.toString().padLeft(2, '0')}';
    if (_sentDayKey != dayKey) {
      _sentDayKey = dayKey;
      _sentTodayCount = 0;
    }
    if (_sentTodayCount >= settings.maxDailyNotifications) return false;

    final prev = _sentKeys[dedupKey];
    if (prev != null && current.difference(prev) < dedupCooldown) {
      return false;
    }
    return true;
  }

  void recordDispatched(String dedupKey, {DateTime? now}) {
    final current = now ?? DateTime.now();
    _sentKeys[dedupKey] = current;
    _sentTodayCount++;
  }

  static NotificationMessagePayload buildMessage({
    required NotificationCategory category,
    required NotificationPersonality personality,
    String subjectName = 'your class',
    String room = '',
    double percentage = 72.0,
    int needed = 2,
    int safeBunks = 3,
    int streak = 5,
    int pendingCount = 2,
  }) {
    final roomSuffix = room.isNotEmpty ? ' in $room' : '';
    final pctStr = '${percentage.toStringAsFixed(1)}%';

    switch (category) {
      case NotificationCategory.upcomingLecture:
        return switch (personality) {
          NotificationPersonality.sarcastic => NotificationMessagePayload(
              category: category,
              title: '$subjectName starts soon$roomSuffix',
              body:
                  'Look who might actually show up today. Grab your bag before attendance cries.',
            ),
          NotificationPersonality.friendly => NotificationMessagePayload(
              category: category,
              title: 'Heads up: $subjectName soon',
              body:
                  'Your $subjectName lecture starts shortly$roomSuffix. You got this!',
            ),
          NotificationPersonality.strict => NotificationMessagePayload(
              category: category,
              title: 'Lecture Alert: $subjectName',
              body:
                  'Report to$roomSuffix on time. Unexcused absences directly impact eligibility.',
            ),
          NotificationPersonality.motivational => NotificationMessagePayload(
              category: category,
              title: 'Next Up: $subjectName',
              body:
                  'One more lecture attended$roomSuffix — your future self approves!',
            ),
        };

      case NotificationCategory.dailyTimetable:
        return switch (personality) {
          NotificationPersonality.sarcastic => NotificationMessagePayload(
              category: category,
              title: 'Today’s Survival Schedule',
              body:
                  'Another day, another set of lectures. Check today’s timetable before wandering into the wrong room.',
            ),
          NotificationPersonality.friendly => NotificationMessagePayload(
              category: category,
              title: 'Good morning! Today’s timetable',
              body:
                  'Your daily class schedule is ready. Tap to preview rooms and timings.',
            ),
          NotificationPersonality.strict => NotificationMessagePayload(
              category: category,
              title: 'Daily Schedule Briefing',
              body:
                  'Review all scheduled lectures for today and mark attendance promptly.',
            ),
          NotificationPersonality.motivational => NotificationMessagePayload(
              category: category,
              title: 'Fresh Day, Fresh Focus',
              body:
                  'Your schedule is lined up for today. Show up, take crisp notes, and win the day!',
            ),
        };

      case NotificationCategory.lowAttendance:
        return switch (personality) {
          NotificationPersonality.sarcastic => NotificationMessagePayload(
              category: category,
              title: '$subjectName is at $pctStr',
              body:
                  'Your attendance is crying. Please attend the next $needed lecture${needed == 1 ? '' : 's'}.',
            ),
          NotificationPersonality.friendly => NotificationMessagePayload(
              category: category,
              title: '$subjectName dipped to $pctStr',
              body:
                  'Just $needed more lecture${needed == 1 ? '' : 's'} will bring you back on track!',
            ),
          NotificationPersonality.strict => NotificationMessagePayload(
              category: category,
              title: 'Low Attendance Warning: $subjectName',
              body:
                  'Current attendance is $pctStr. Attend the next $needed consecutive lectures immediately.',
            ),
          NotificationPersonality.motivational => NotificationMessagePayload(
              category: category,
              title: 'Comeback Time in $subjectName',
              body:
                  'At $pctStr right now — $needed focused classes and you’re back in the green!',
            ),
        };

      case NotificationCategory.criticalAttendance:
        return switch (personality) {
          NotificationPersonality.sarcastic => NotificationMessagePayload(
              category: category,
              title: 'SOS: $subjectName at $pctStr!',
              body:
                  'Another bunk? Your professor must be missing you (and not in a good way).',
            ),
          NotificationPersonality.friendly => NotificationMessagePayload(
              category: category,
              title: 'Important: $subjectName needs attention',
              body:
                  '$subjectName is at $pctStr. Try not to miss the next $needed lectures.',
            ),
          NotificationPersonality.strict => NotificationMessagePayload(
              category: category,
              title: 'CRITICAL ELIGIBILITY RISK: $subjectName',
              body:
                  'Attendance dropped to $pctStr. Missing more classes risks exam debarment.',
            ),
          NotificationPersonality.motivational => NotificationMessagePayload(
              category: category,
              title: 'Turnaround Starts Now: $subjectName',
              body:
                  'Currently $pctStr. Lock in for the next $needed classes — you can still rescue this!',
            ),
        };

      case NotificationCategory.safeBunkWarning:
        return switch (personality) {
          NotificationPersonality.sarcastic => NotificationMessagePayload(
              category: category,
              title: 'Safe Bunk Meter: $subjectName',
              body: safeBunks > 0
                  ? 'You have $safeBunks safe bunk${safeBunks == 1 ? '' : 's'} left. Spend them wisely, strategist.'
                  : 'Zero safe bunks left in $subjectName. Sit tight in the front row!',
            ),
          NotificationPersonality.friendly => NotificationMessagePayload(
              category: category,
              title: 'Buffer update for $subjectName',
              body: safeBunks > 0
                  ? 'You can safely miss up to $safeBunks lecture${safeBunks == 1 ? '' : 's'} and stay eligible.'
                  : 'No buffer left in $subjectName — attending the next class keeps you safe.',
            ),
          NotificationPersonality.strict => NotificationMessagePayload(
              category: category,
              title: 'Attendance Margin Alert: $subjectName',
              body: safeBunks > 0
                  ? 'Remaining permitted absences: $safeBunks.'
                  : 'Margin exhausted (0 remaining). Attendance mandatory.',
            ),
          NotificationPersonality.motivational => NotificationMessagePayload(
              category: category,
              title: 'Buffer Check: $subjectName',
              body: safeBunks > 0
                  ? '$safeBunks safe bunk${safeBunks == 1 ? '' : 's'} banked! Keep stacking your margin.'
                  : 'Zero buffer right now — one strong streak builds your cushion right back.',
            ),
        };

      case NotificationCategory.streak:
        return switch (personality) {
          NotificationPersonality.sarcastic => NotificationMessagePayload(
              category: category,
              title: '$streak-Lecture Streak!',
              body:
                  'Look who’s becoming a sincere student! Even your alarm clock is shocked.',
            ),
          NotificationPersonality.friendly => NotificationMessagePayload(
              category: category,
              title: 'Awesome $streak-lecture streak!',
              body: 'You’ve attended $streak lectures in a row. Keep it rolling!',
            ),
          NotificationPersonality.strict => NotificationMessagePayload(
              category: category,
              title: 'Consistency Recorded: $streak Lectures',
              body: '$streak consecutive lectures attended. Maintain this standard.',
            ),
          NotificationPersonality.motivational => NotificationMessagePayload(
              category: category,
              title: '$streak in a Row — Unstoppable!',
              body:
                  'One more lecture attended. Your future self approves of this $streak-class streak!',
            ),
        };

      case NotificationCategory.endOfDaySummary:
        return switch (personality) {
          NotificationPersonality.sarcastic => NotificationMessagePayload(
              category: category,
              title: 'End-of-Day Attendance Audit',
              body: pendingCount > 0
                  ? '$pendingCount lecture${pendingCount == 1 ? '' : 's'} still unmarked today. Don’t leave SafeBunk guessing.'
                  : 'All classes logged for today. Gold star for basic adulting!',
            ),
          NotificationPersonality.friendly => NotificationMessagePayload(
              category: category,
              title: 'Daily Wrap-Up',
              body: pendingCount > 0
                  ? 'You have $pendingCount unmarked class${pendingCount == 1 ? '' : 'es'} today. Tap to update.'
                  : 'Everything is logged for today. Have a restful evening!',
            ),
          NotificationPersonality.strict => NotificationMessagePayload(
              category: category,
              title: 'Daily Attendance Reconciliation',
              body: pendingCount > 0
                  ? '$pendingCount pending attendance entries require confirmation.'
                  : 'Daily attendance log complete.',
            ),
          NotificationPersonality.motivational => NotificationMessagePayload(
              category: category,
              title: 'Today’s Progress Check',
              body: pendingCount > 0
                  ? 'Wrap up your $pendingCount remaining class log${pendingCount == 1 ? '' : 's'} and celebrate the win!'
                  : '100% of today’s schedule logged. Momentum builds mastery!',
            ),
        };

      case NotificationCategory.missingNotes:
        return switch (personality) {
          NotificationPersonality.sarcastic => NotificationMessagePayload(
              category: category,
              title: 'Empty Notebook Alert: $subjectName',
              body:
                  'You attended $subjectName but wrote zero notes. Telepathic exam prep?',
            ),
          NotificationPersonality.friendly => NotificationMessagePayload(
              category: category,
              title: 'Add notes for $subjectName?',
              body:
                  'Capture key takeaways from today’s $subjectName class while it’s fresh!',
            ),
          NotificationPersonality.strict => NotificationMessagePayload(
              category: category,
              title: 'Missing Lecture Documentation',
              body:
                  'No notes recorded for $subjectName. Document lecture topics promptly.',
            ),
          NotificationPersonality.motivational => NotificationMessagePayload(
              category: category,
              title: 'Lock In Your Learning: $subjectName',
              body:
                  'Two minutes of bullet notes for $subjectName today saves hours before finals!',
            ),
        };

      case NotificationCategory.timetableActivated:
        return switch (personality) {
          NotificationPersonality.sarcastic => NotificationMessagePayload(
              category: category,
              title: 'New Timetable Active',
              body:
                  'Schedule switched! Don’t worry, your past bunks are safely preserved in history.',
            ),
          NotificationPersonality.friendly => NotificationMessagePayload(
              category: category,
              title: 'Timetable updated',
              body:
                  'Your newly activated timetable is live. All historical attendance remains untouched.',
            ),
          NotificationPersonality.strict => NotificationMessagePayload(
              category: category,
              title: 'Active Timetable Changed',
              body:
                  'New timetable template activated. Historical lecture logs remain archived intact.',
            ),
          NotificationPersonality.motivational => NotificationMessagePayload(
              category: category,
              title: 'New Routine Unlocked!',
              body:
                  'Fresh timetable activated cleanly — your past records are safe and sound.',
            ),
        };
    }
  }

  Future<void> showImmediate({
    required int id,
    required NotificationMessagePayload payload,
    required NotificationSettings settings,
    required String dedupKey,
  }) async {
    if (!canDispatch(
      settings: settings,
      category: payload.category,
      dedupKey: dedupKey,
    )) {
      return;
    }
    if (!_initialized) await initialize();
    try {
      final androidDetails = AndroidNotificationDetails(
        'safebunk_${payload.category.value}',
        payload.category.label,
        channelDescription: 'SafeBunk smart study & attendance notifications',
        importance: Importance.high,
        priority: Priority.high,
        playSound: settings.soundEnabled,
        enableVibration: settings.vibrationEnabled,
      );
      await _plugin.show(
        id,
        payload.title,
        payload.body,
        NotificationDetails(android: androidDetails),
      );
      recordDispatched(dedupKey);
    } catch (e) {
      debugPrint('Notification show skipped: $e');
    }
  }

  Future<void> scheduleAt({
    required int id,
    required DateTime scheduledTime,
    required NotificationMessagePayload payload,
    required NotificationSettings settings,
  }) async {
    if (!settings.isCategoryEnabled(payload.category)) return;
    if (isWithinQuietHours(settings, scheduledTime)) return;
    if (scheduledTime.isBefore(DateTime.now())) return;
    if (!_initialized) await initialize();
    try {
      final tzTime = tz.TZDateTime.from(scheduledTime, tz.local);
      final androidDetails = AndroidNotificationDetails(
        'safebunk_${payload.category.value}',
        payload.category.label,
        channelDescription: 'SafeBunk scheduled lecture reminder',
        importance: Importance.high,
        priority: Priority.high,
        playSound: settings.soundEnabled,
        enableVibration: settings.vibrationEnabled,
      );
      await _plugin.zonedSchedule(
        id,
        payload.title,
        payload.body,
        tzTime,
        NotificationDetails(android: androidDetails),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Notification schedule skipped: $e');
    }
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
