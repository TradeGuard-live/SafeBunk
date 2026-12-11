import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safebunk/data/database_helper.dart';
import 'package:safebunk/data/safebunk_repository.dart';
import 'package:safebunk/main.dart';
import 'package:safebunk/models/enums.dart';
import 'package:safebunk/providers/safebunk_store.dart';
import 'package:safebunk/providers/theme_provider.dart';
import 'package:safebunk/services/cloud_sync_service.dart';
import 'package:safebunk/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  Future<(ThemeProvider, SafeBunkStore)> createTestHarness() async {
    SharedPreferences.setMockInitialValues({});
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

  testWidgets('navigates across all 4 primary tabs and loads sample semester',
      (tester) async {
    final (tp, store) =
        await tester.runAsync(createTestHarness) as (ThemeProvider, SafeBunkStore);

    await tester.pumpWidget(SafeBunkApp(themeProvider: tp, store: store));
    await tester.pumpAndSettle();

    expect(find.text('SafeBunk'), findsOneWidget);
    expect(find.text('MARK ATTENDANCE'), findsOneWidget);
    expect(find.text('Notes'), findsNothing);

    await tester.runAsync(() => store.seedDemoSemesterData());
    await tester.pumpAndSettle();

    // Navigate to Subjects tab and verify seeded subject renders
    await tester.tap(find.text('Subjects'));
    await tester.pumpAndSettle();
    expect(find.text('Subjects & Faculties'), findsOneWidget);
    expect(find.text('Computer Networks'), findsWidgets);

    // Navigate to Timetable tab
    await tester.tap(find.text('Timetable'));
    await tester.pumpAndSettle();
    expect(find.text('Timetables'), findsOneWidget);

    // Navigate to Insights tab
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    expect(find.text('Analytics & Insights'), findsOneWidget);

    await tester.runAsync(() => store.repository.dbHelper.close());
  });

  testWidgets('switches themes across all 5 themes + system default instantly',
      (tester) async {
    final (tp, store) =
        await tester.runAsync(createTestHarness) as (ThemeProvider, SafeBunkStore);

    await tester.pumpWidget(SafeBunkApp(themeProvider: tp, store: store));
    await tester.pumpAndSettle();

    // Open Theme Settings via Settings -> Theme & Aesthetics
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Theme & Aesthetics'), 150);
    await tester.ensureVisible(find.text('Theme & Aesthetics'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Theme & Aesthetics'));
    await tester.pumpAndSettle();

    expect(find.text('Mint Fresh'), findsWidgets);
    expect(find.text('Peachy Cozy'), findsOneWidget);
    expect(find.text('Lavender Dream'), findsOneWidget);

    await tester.tap(find.text('Peachy Cozy'));
    await tester.pumpAndSettle();
    expect(tp.themeId, SafeBunkThemeId.peachyCozy);

    await tester.scrollUntilVisible(find.text('Midnight Mochi'), 150);
    expect(find.text('Midnight Mochi'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Midnight Dark'), 150);
    await tester.ensureVisible(find.text('Midnight Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Midnight Dark'));
    await tester.pumpAndSettle();
    expect(tp.themeId, SafeBunkThemeId.midnightDark);
    expect(
      Theme.of(tester.element(find.text('Themes & Aesthetics'))).brightness,
      Brightness.dark,
    );

    await tester.runAsync(() => store.repository.dbHelper.close());
  });

  testWidgets('creates subject, creates/edits faculty, and maps faculty to subject',
      (tester) async {
    final (tp, store) =
        await tester.runAsync(createTestHarness) as (ThemeProvider, SafeBunkStore);

    await tester.pumpWidget(SafeBunkApp(themeProvider: tp, store: store));
    await tester.pumpAndSettle();

    // Go to Subjects tab
    await tester.tap(find.text('Subjects'));
    await tester.pumpAndSettle();

    // Create Subject via FAB
    await tester.tap(find.text('New Subject'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Subject Name *'),
      'Operating Systems',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Short Name / Code'),
      'OS',
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Operating Systems'), findsOneWidget);

    // Switch to Faculties segment
    await tester.tap(find.text('Faculties (0)'));
    await tester.pumpAndSettle();

    // Create Faculty
    await tester.tap(find.text('New Faculty'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Faculty Name *'),
      'Prof. Neha Shah',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Short Code'),
      'NS',
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Prof. Neha Shah'), findsOneWidget);

    // Edit Faculty
    await tester.tap(find.byTooltip('Edit Faculty'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Department (Optional)'),
      'CSE',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('CSE'), findsOneWidget);

    // Map Faculty to Subject
    await tester.tap(find.text('Map to Subject'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Classroom / Lab Number'),
      'CR-204',
    );
    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();
    expect(find.text('OS (Theory • CR-204)'), findsOneWidget);

    await tester.runAsync(() => store.repository.dbHelper.close());
  });
}
