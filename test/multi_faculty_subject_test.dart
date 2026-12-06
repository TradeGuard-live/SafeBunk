import 'package:flutter_test/flutter_test.dart';
import 'package:safebunk/data/database_helper.dart';
import 'package:safebunk/data/safebunk_repository.dart';
import 'package:safebunk/main.dart';
import 'package:safebunk/models/enums.dart';
import 'package:safebunk/providers/safebunk_store.dart';
import 'package:safebunk/providers/theme_provider.dart';
import 'package:safebunk/services/cloud_sync_service.dart';
import 'package:safebunk/services/notification_service.dart';
import 'package:safebunk/widgets/cold_start_splash.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  Future<(ThemeProvider, SafeBunkStore)> createHarness() async {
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
    );
    await store.initialize();
    return (tp, store);
  }

  test('supports 2 lecture faculties + 1 lab faculty and quick-marks lab role',
      () async {
    final (_, store) = await createHarness();

    final subj = await store.saveSubject(
      name: 'Database Management Systems',
      shortName: 'DBMS',
      colorValue: 0xFF0EA5E9,
    );

    final sfTheory1 = await store.assignFacultyToSubject(
      subjectId: subj.id,
      newFacultyName: 'Prof. R. Patel',
      newFacultyCode: 'RP',
      role: LectureType.theory,
      roomNumber: 'CR-101',
    );
    final sfTheory2 = await store.assignFacultyToSubject(
      subjectId: subj.id,
      newFacultyName: 'Prof. S. Mehta',
      newFacultyCode: 'SM',
      role: LectureType.theory,
      roomNumber: 'CR-102',
    );
    final sfLab = await store.assignFacultyToSubject(
      subjectId: subj.id,
      newFacultyName: 'Prof. K. Joshi',
      newFacultyCode: 'KJ',
      role: LectureType.lab,
      labName: 'DBMS Lab',
      roomNumber: 'LAB-3',
    );

    await store.quickMarkSubject(
      subj.id,
      AttendanceStatus.present,
      subjectFacultyId: sfTheory1.id,
    );
    await store.quickMarkSubject(
      subj.id,
      AttendanceStatus.absent,
      subjectFacultyId: sfTheory2.id,
    );
    await store.quickMarkSubject(
      subj.id,
      AttendanceStatus.present,
      subjectFacultyId: sfLab.id,
    );

    final summary = store.summaryForSubject(subj.id)!;
    expect(summary.theoryBreakdowns.length, 2);
    expect(summary.labBreakdowns.length, 1);
    expect(summary.combinedTheoryStats!.conducted, 2);
    expect(summary.combinedTheoryStats!.attended, 1);
    expect(summary.combinedLabStats!.conducted, 1);
    expect(summary.combinedLabStats!.attended, 1);
    expect(summary.overallStats.conducted, 3);
    expect(summary.overallStats.attended, 2);

    final labLectures = store.lectures
        .where((l) => l.subjectFacultyId == sfLab.id)
        .toList();
    expect(labLectures.length, 1);
    expect(labLectures.first.type, LectureType.lab);
    expect(labLectures.first.roomNumber, 'LAB-3');

    await store.repository.dbHelper.close();
  });

  testWidgets('quick-mark picker lets user choose between 2 lecture + 1 lab faculty',
      (tester) async {
    final (tp, store) = await tester.runAsync(createHarness)
        as (ThemeProvider, SafeBunkStore);

    await tester.runAsync(() async {
      final subj = await store.saveSubject(
        name: 'Operating Systems',
        shortName: 'OS',
        colorValue: 0xFF10B981,
      );
      await store.assignFacultyToSubject(
        subjectId: subj.id,
        newFacultyName: 'Prof. A. Verma',
        newFacultyCode: 'AV',
        role: LectureType.theory,
      );
      await store.assignFacultyToSubject(
        subjectId: subj.id,
        newFacultyName: 'Prof. B. Nair',
        newFacultyCode: 'BN',
        role: LectureType.theory,
      );
      await store.assignFacultyToSubject(
        subjectId: subj.id,
        newFacultyName: 'Prof. C. Rao',
        newFacultyCode: 'CR',
        role: LectureType.lab,
        labName: 'OS Kernel Lab',
      );
    });

    await tester.pumpWidget(SafeBunkApp(themeProvider: tp, store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Subjects'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Present').last);
    await tester.pumpAndSettle();

    expect(find.text('Prof. A. Verma'), findsOneWidget);
    expect(find.text('Prof. B. Nair'), findsOneWidget);
    expect(find.text('Prof. C. Rao'), findsOneWidget);
    expect(find.textContaining('OS Kernel Lab'), findsOneWidget);

    await tester.tap(find.text('Prof. B. Nair'));
    await tester.pumpAndSettle();

    final summary = store.summaryForSubject(store.subjects.first.id)!;
    expect(summary.theoryBreakdowns.length, 2);
    expect(
      summary.theoryBreakdowns
          .firstWhere((b) => b.faculty?.name == 'Prof. B. Nair')
          .stats
          .attended,
      1,
    );

    await tester.runAsync(() => store.repository.dbHelper.close());
  });
}
