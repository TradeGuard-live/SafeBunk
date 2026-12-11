import 'package:flutter_test/flutter_test.dart';
import 'package:safebunk/models/enums.dart';
import 'package:safebunk/models/models.dart';
import 'package:safebunk/services/attendance_engine.dart';
import 'package:safebunk/services/notification_service.dart';
import 'package:safebunk/services/pdf_export_service.dart';

void main() {
  group('PDF Export Service', () {
    test('generates valid attendance summary report PDF', () async {
      final now = DateTime.now();
      final sem = Semester(
        id: 'sem1',
        userId: 'u1',
        name: 'Semester 5',
        startDate: '2026-07-01',
        endDate: '2026-12-20',
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );
      final overall = AttendanceStats.calculate(attended: 18, missed: 2);
      final bytes = await PdfExportService.generateAttendanceReportPdf(
        semester: sem,
        overallStats: overall,
        summaries: const [],
        streaks: const StreakResult(currentStreak: 5, longestStreak: 8),
      );
      expect(bytes.length, greaterThan(500));
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });
  });

  group('Smart Notification Engine', () {
    test('generates distinct personality messages across all 4 styles', () {
      final sarcastic = NotificationService.buildMessage(
        category: NotificationCategory.lowAttendance,
        personality: NotificationPersonality.sarcastic,
        subjectName: 'Algorithms',
        percentage: 64.0,
        needed: 3,
      );
      final friendly = NotificationService.buildMessage(
        category: NotificationCategory.lowAttendance,
        personality: NotificationPersonality.friendly,
        subjectName: 'Algorithms',
        percentage: 64.0,
        needed: 3,
      );
      final strict = NotificationService.buildMessage(
        category: NotificationCategory.lowAttendance,
        personality: NotificationPersonality.strict,
        subjectName: 'Algorithms',
        percentage: 64.0,
        needed: 3,
      );
      final motivational = NotificationService.buildMessage(
        category: NotificationCategory.lowAttendance,
        personality: NotificationPersonality.motivational,
        subjectName: 'Algorithms',
        percentage: 64.0,
        needed: 3,
      );

      expect(sarcastic.body, contains('crying'));
      expect(friendly.body, contains('on track'));
      expect(strict.title, contains('Low Attendance Warning'));
      expect(motivational.title, contains('Comeback'));
    });

    test('respects overnight quiet hours and deduplicates spam', () {
      final settings = NotificationSettings.defaults().copyWith(
        quietHoursEnabled: true,
        quietStartMinutes: 22 * 60 + 30, // 22:30
        quietEndMinutes: 7 * 60, // 07:00
        maxDailyNotifications: 2,
      );

      expect(
        NotificationService.isWithinQuietHours(
          settings,
          DateTime(2026, 11, 10, 23, 15),
        ),
        isTrue,
      );
      expect(
        NotificationService.isWithinQuietHours(
          settings,
          DateTime(2026, 11, 10, 14, 0),
        ),
        isFalse,
      );

      final svc = NotificationService();
      final daytime = DateTime(2026, 11, 10, 11, 0);
      expect(
        svc.canDispatch(
          settings: settings,
          category: NotificationCategory.lowAttendance,
          dedupKey: 'low_cn',
          now: daytime,
        ),
        isTrue,
      );
      svc.recordDispatched('low_cn', now: daytime);
      // Same key within cooldown is blocked
      expect(
        svc.canDispatch(
          settings: settings,
          category: NotificationCategory.lowAttendance,
          dedupKey: 'low_cn',
          now: daytime.add(const Duration(minutes: 30)),
        ),
        isFalse,
      );
      // Daily cap enforcement
      svc.recordDispatched('low_web', now: daytime);
      expect(
        svc.canDispatch(
          settings: settings,
          category: NotificationCategory.streak,
          dedupKey: 'streak_5',
          now: daytime,
        ),
        isFalse,
      );
    });
  });
}
