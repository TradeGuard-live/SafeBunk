import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safebunk/data/database_helper.dart';
import 'package:safebunk/data/safebunk_repository.dart';
import 'package:safebunk/main.dart';
import 'package:safebunk/models/enums.dart';
import 'package:safebunk/providers/safebunk_store.dart';
import 'package:safebunk/providers/theme_provider.dart';
import 'package:safebunk/screens/insights_screen.dart';
import 'package:safebunk/services/attendance_engine.dart';
import 'package:safebunk/services/biometric_auth_service.dart';
import 'package:safebunk/services/cloud_sync_service.dart';
import 'package:safebunk/services/notification_service.dart';
import 'package:safebunk/utils/time_utils.dart';
import 'package:safebunk/widgets/cold_start_splash.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  Future<(ThemeProvider, SafeBunkStore)> createHarness({
    required Future<BiometricAuthResult> Function() authFn,
  }) async {
    SharedPreferences.setMockInitialValues({});
    ColdStartSplashTracker.markPlayed();
    final dbHelper = DatabaseHelper(
      databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      databasePathOverride: inMemoryDatabasePath,
    );
    final repo = SafeBunkRepository(dbHelper);
    final tp = ThemeProvider();
    final store = SafeBunkStore(
      repository: repo,
      notificationService: NotificationService(),
      cloudSyncService: CloudSyncService(repo),
      biometricAuthService: BiometricAuthService(
        overrideAuthenticator: authFn,
      ),
    );
    await store.initialize();
    return (tp, store);
  }

  test('proxy lectures count as attended in stats, heatmap, and streaks',
      () async {
    final (_, store) = await createHarness(
      authFn: () async => const BiometricAuthResult(authenticated: true),
    );

    final subj = await store.saveSubject(
      name: 'Computer Graphics',
      shortName: 'CG',
      colorValue: 0xFF0E9F6E,
    );
    final todayKey = TimeUtils.formatDateKey(DateTime.now());

    await store.addExtraOrManualLecture(
      subjectId: subj.id,
      dateKey: todayKey,
      startTimeMinutes: 540,
      endTimeMinutes: 600,
      type: LectureType.theory,
      initialStatus: AttendanceStatus.present,
    );
    await store.addExtraOrManualLecture(
      subjectId: subj.id,
      dateKey: todayKey,
      startTimeMinutes: 600,
      endTimeMinutes: 660,
      type: LectureType.theory,
      initialStatus: AttendanceStatus.proxy,
    );
    await store.addExtraOrManualLecture(
      subjectId: subj.id,
      dateKey: todayKey,
      startTimeMinutes: 660,
      endTimeMinutes: 720,
      type: LectureType.theory,
      initialStatus: AttendanceStatus.absent,
    );

    final stats = store.summaryForSubject(subj.id)!.overallStats;
    expect(stats.conducted, 3);
    expect(stats.attended, 2); // 1 present + 1 proxy
    expect(stats.proxy, 1);
    expect(stats.missed, 1);
    expect(stats.percentage, closeTo(66.666, 0.01));

    final day = store.calendarHeatmap[todayKey]!;
    expect(day.present, 2);
    expect(day.proxy, 1);
    expect(day.absent, 1);

    final streak = AttendanceEngine.computeStreaks(store.allLectureDetails);
    expect(streak.longestStreak, 2);

    await store.repository.dbHelper.close();
  });

  testWidgets(
      'hides proxy in Normal Mode, unlocks via biometric Super Mode, and auto-locks on pause',
      (tester) async {
    bool allowAuth = false;
    final (tp, store) = await tester.runAsync(
      () => createHarness(
        authFn: () async => allowAuth
            ? const BiometricAuthResult(authenticated: true)
            : const BiometricAuthResult(
                authenticated: false,
                message: 'Fingerprint cancelled',
              ),
      ),
    ) as (ThemeProvider, SafeBunkStore);

    final helper = store.repository.dbHelper;
    addTearDown(() => tester.runAsync(helper.close));

    await tester.runAsync(() async {
      final subj = await store.saveSubject(
        name: 'Signals & Systems',
        shortName: 'SS',
        colorValue: 0xFF3B82F6,
      );
      final todayKey = TimeUtils.formatDateKey(DateTime.now());
      await store.addExtraOrManualLecture(
        subjectId: subj.id,
        dateKey: todayKey,
        startTimeMinutes: 540,
        endTimeMinutes: 600,
        type: LectureType.theory,
        initialStatus: AttendanceStatus.proxy,
        proxyBy: 'Rahul',
      );
    });

    await tester.pumpWidget(SafeBunkApp(themeProvider: tp, store: store));
    await tester.pumpAndSettle();

    // Normal Mode: proxy is disguised as Present and no Proxy UI or name is visible.
    expect(store.superModeEnabled, isFalse);
    expect(find.text('Present'), findsOneWidget);
    expect(find.text('Proxy'), findsNothing);
    expect(find.text('Pr'), findsNothing);
    expect(find.textContaining('proxy'), findsNothing);
    expect(find.textContaining('Rahul'), findsNothing);
    expect(find.text('100.0%'), findsOneWidget);

    // Failed biometric attempt stays in Normal Mode.
    await tester.tap(find.byTooltip('Unlock Super Mode'));
    await tester.pumpAndSettle();
    expect(store.superModeEnabled, isFalse);
    expect(find.text('Fingerprint cancelled'), findsOneWidget);
    expect(find.text('Proxy'), findsNothing);

    // Successful biometric attempt unlocks Super Mode.
    allowAuth = true;
    await tester.tap(find.byTooltip('Unlock Super Mode'));
    await tester.pumpAndSettle();
    expect(store.superModeEnabled, isTrue);
    expect(find.text('Super Mode'), findsOneWidget);
    expect(find.text('Proxy'), findsOneWidget);
    expect(find.text('Pr'), findsOneWidget);
    expect(find.textContaining('1 proxy'), findsOneWidget);
    expect(find.textContaining('Proxy by Rahul'), findsOneWidget);

    // Insights tab shows Proxies By Person with exact count in Super Mode.
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    final insightsScroll = find.descendant(
      of: find.byType(InsightsScreen),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Proxies By Person'),
      150,
      scrollable: insightsScroll.first,
    );
    await tester.ensureVisible(find.text('Rahul'));
    await tester.pumpAndSettle();
    expect(find.text('Proxies By Person'), findsOneWidget);
    expect(find.text('Rahul'), findsOneWidget);
    await tester.tap(find.text('Rahul'));
    await tester.pumpAndSettle();
    expect(find.text('1 proxy lecture'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // `inactive` (e.g., system prompt dialog) must NOT lock Super Mode.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(store.superModeEnabled, isTrue);

    // `hidden` -> `paused` (app backgrounded/minimized) auto-locks back to Normal Mode.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(store.superModeEnabled, isFalse);

    // Reopening from RAM (`hidden` -> `inactive` -> `resumed`) renders Normal Mode.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(store.superModeEnabled, isFalse);
    expect(find.text('Proxies By Person'), findsNothing);
    expect(find.textContaining('Rahul'), findsNothing);

    // Return to Home tab and verify Normal Mode hides everything.
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Super Mode'), findsNothing);
    expect(find.text('Proxy'), findsNothing);
    expect(find.text('Pr'), findsNothing);
    expect(find.textContaining('Rahul'), findsNothing);
    expect(find.text('Present'), findsOneWidget);
  });

  test('tracks proxy counts per person and clears proxyBy when status changes',
      () async {
    final (_, store) = await createHarness(
      authFn: () async => const BiometricAuthResult(authenticated: true),
    );
    final subj = await store.saveSubject(
      name: 'Compiler Design',
      shortName: 'CD',
      colorValue: 0xFF0E9F6E,
    );
    final todayKey = TimeUtils.formatDateKey(DateTime.now());

    final l1 = await store.addExtraOrManualLecture(
      subjectId: subj.id,
      dateKey: todayKey,
      startTimeMinutes: 540,
      endTimeMinutes: 600,
      type: LectureType.theory,
      initialStatus: AttendanceStatus.proxy,
      proxyBy: 'Rahul',
    );
    final l2 = await store.addExtraOrManualLecture(
      subjectId: subj.id,
      dateKey: todayKey,
      startTimeMinutes: 600,
      endTimeMinutes: 660,
      type: LectureType.theory,
      initialStatus: AttendanceStatus.proxy,
      proxyBy: 'rahul',
    );
    await store.addExtraOrManualLecture(
      subjectId: subj.id,
      dateKey: todayKey,
      startTimeMinutes: 660,
      endTimeMinutes: 720,
      type: LectureType.theory,
      initialStatus: AttendanceStatus.proxy,
      proxyBy: 'Aman',
    );

    expect(store.knownProxyNames, ['Rahul', 'Aman']);
    final summaries = store.proxyHelperSummaries;
    expect(summaries.length, 2);
    expect(summaries[0].name, 'Rahul');
    expect(summaries[0].count, 2);
    expect(summaries[1].name, 'Aman');
    expect(summaries[1].count, 1);

    // Changing status away from proxy clears proxyBy cleanly
    await store.markLectureAttendance(l1.id, AttendanceStatus.present);
    expect(store.proxyHelperSummaries[0].name, 'Aman');
    expect(store.proxyHelperSummaries[0].count, 1);
    expect(store.proxyHelperSummaries[1].name, 'rahul');
    expect(store.proxyHelperSummaries[1].count, 1);

    await store.markLectureAttendance(l2.id, AttendanceStatus.absent);
    expect(store.knownProxyNames, ['Aman']);

    await store.repository.dbHelper.close();
  });
}
