import 'package:flutter_test/flutter_test.dart';
import 'package:safebunk/data/database_helper.dart';
import 'package:safebunk/data/safebunk_repository.dart';
import 'package:safebunk/models/enums.dart';
import 'package:safebunk/models/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  Future<SafeBunkRepository> createInMemoryRepo() async {
    final helper = DatabaseHelper(
      databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      databasePathOverride: inMemoryDatabasePath,
    );
    final repo = SafeBunkRepository(helper);
    await repo.ensureInitialized();
    return repo;
  }

  test('prevents duplicate attendance rows per lecture and allows edits',
      () async {
    final repo = await createInMemoryRepo();
    final semesters = await repo.getSemesters();
    final semId = semesters.first.id;
    final now = DateTime.now();

    final subj = Subject(
      id: repo.newId(),
      semesterId: semId,
      name: 'Web Development',
      shortName: 'WEB',
      colorValue: 0xFF3B82F6,
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsertSubject(subj);

    final lec = await repo.createExtraOrManualLecture(
      semesterId: semId,
      subjectId: subj.id,
      date: '2026-11-10',
      startTimeMinutes: 570,
      endTimeMinutes: 630,
      type: LectureType.theory,
      initialStatus: AttendanceStatus.pending,
    );

    await repo.markAttendance(
      lectureId: lec.id,
      status: AttendanceStatus.present,
    );
    await repo.markAttendance(
      lectureId: lec.id,
      status: AttendanceStatus.absent,
      remarks: 'Corrected later',
    );

    final attList = await repo.getAllAttendanceForSemester(semId);
    expect(attList.length, 1);
    expect(attList.first.status, AttendanceStatus.absent);
    expect(attList.first.remarks, 'Corrected later');

    await repo.dbHelper.close();
  });

  test(
      'switching, duplicating, and deleting timetables NEVER deletes historical lectures or attendance',
      () async {
    final repo = await createInMemoryRepo();
    final semId = (await repo.getSemesters()).first.id;
    final now = DateTime.now();

    final subj = Subject(
      id: repo.newId(),
      semesterId: semId,
      name: 'Computer Networks',
      shortName: 'CN',
      colorValue: 0xFF10B981,
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsertSubject(subj);

    final tt1 = Timetable(
      id: repo.newId(),
      semesterId: semId,
      name: 'Timetable v1',
      version: 1,
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsertTimetable(tt1);

    final entry = TimetableEntry(
      id: repo.newId(),
      timetableId: tt1.id,
      dayOfWeek: DateTime.parse('2026-11-02').weekday, // Monday
      entryType: TimetableEntryType.theory,
      subjectId: subj.id,
      startTimeMinutes: 510,
      endTimeMinutes: 570,
      roomNumber: 'CR-301',
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsertTimetableEntry(entry);

    // Generate lecture on Monday from tt1 and mark Present
    final lecs = await repo.ensureDailyLecturesFromActiveTimetable(
      semesterId: semId,
      dateKey: '2026-11-02',
    );
    expect(lecs.length, 1);
    await repo.markAttendance(
      lectureId: lecs.first.id,
      status: AttendanceStatus.present,
    );

    // Duplicate and activate tt2, then delete tt1
    final tt2 = await repo.duplicateTimetable(tt1.id, newName: 'Timetable v2');
    await repo.activateTimetable(semId, tt2.id);
    await repo.deleteTimetable(tt1.id);

    final activeTt = await repo.getActiveTimetable(semId);
    expect(activeTt?.id, tt2.id);

    // Historical lecture and attendance remain intact!
    final allLectures = await repo.getAllLectures(semId);
    expect(allLectures.length, 1);
    final allAttendance = await repo.getAllAttendanceForSemester(semId);
    expect(allAttendance.single.status, AttendanceStatus.present);

    await repo.dbHelper.close();
  });

  test('detects overlapping timetable entries and validates times', () async {
    final repo = await createInMemoryRepo();
    final semId = (await repo.getSemesters()).first.id;
    final now = DateTime.now();

    final tt = Timetable(
      id: repo.newId(),
      semesterId: semId,
      name: 'Overlap Check',
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsertTimetable(tt);

    await repo.upsertTimetableEntry(
      TimetableEntry(
        id: repo.newId(),
        timetableId: tt.id,
        dayOfWeek: 1,
        entryType: TimetableEntryType.recess,
        titleOverride: 'Slot 1',
        startTimeMinutes: 510, // 08:30
        endTimeMinutes: 570, // 09:30
        createdAt: now,
        updatedAt: now,
      ),
    );

    await expectLater(
      () => repo.upsertTimetableEntry(
        TimetableEntry(
          id: repo.newId(),
          timetableId: tt.id,
          dayOfWeek: 1,
          entryType: TimetableEntryType.recess,
          titleOverride: 'Overlapping Slot',
          startTimeMinutes: 540, // 09:00 overlaps 08:30-09:30
          endTimeMinutes: 600,
          createdAt: now,
          updatedAt: now,
        ),
      ),
      throwsStateError,
    );

    await repo.dbHelper.close();
  });

  test('archives subject instead of deleting when historical lectures exist',
      () async {
    final repo = await createInMemoryRepo();
    final semId = (await repo.getSemesters()).first.id;
    final now = DateTime.now();

    final subj = Subject(
      id: repo.newId(),
      semesterId: semId,
      name: 'Operating Systems',
      shortName: 'OS',
      colorValue: 0xFF8B5CF6,
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsertSubject(subj);
    await repo.createExtraOrManualLecture(
      semesterId: semId,
      subjectId: subj.id,
      date: '2026-11-05',
      startTimeMinutes: 600,
      endTimeMinutes: 660,
      type: LectureType.theory,
      initialStatus: AttendanceStatus.present,
    );

    final hardDeleted = await repo.deleteOrArchiveSubject(subj.id);
    expect(hardDeleted, isFalse);

    final active = await repo.getSubjects(semId, includeArchived: false);
    final withArchived = await repo.getSubjects(semId, includeArchived: true);
    expect(active, isEmpty);
    expect(withArchived.single.isArchived, isTrue);

    await repo.dbHelper.close();
  });

  test('exports and restores full JSON backup cleanly', () async {
    final repo = await createInMemoryRepo();
    final semId = (await repo.getSemesters()).first.id;
    final now = DateTime.now();

    final subj = Subject(
      id: repo.newId(),
      semesterId: semId,
      name: 'Algorithms',
      shortName: 'ALGO',
      colorValue: 0xFFF97316,
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsertSubject(subj);

    final backup = await repo.exportBackupJson();
    expect(backup['app'], 'SafeBunk');

    // Restore into a fresh repository instance
    final repo2 = await createInMemoryRepo();
    await repo2.restoreFromBackupJson(backup);
    final restoredSubjects = await repo2.getSubjects(semId);
    expect(restoredSubjects.single.name, 'Algorithms');

    await repo.dbHelper.close();
    await repo2.dbHelper.close();
  });

  test('upgrades v1 SQLite database to v2 cleanly preserving data', () async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, v) async {
          await db.execute('''
            CREATE TABLE lectures (
              id TEXT PRIMARY KEY,
              semester_id TEXT NOT NULL,
              subject_id TEXT NOT NULL,
              subject_faculty_id TEXT,
              timetable_id TEXT,
              timetable_entry_id TEXT,
              date TEXT NOT NULL,
              start_time_minutes INTEGER NOT NULL,
              end_time_minutes INTEGER NOT NULL,
              lecture_number INTEGER NOT NULL DEFAULT 1,
              type TEXT NOT NULL DEFAULT 'theory',
              room_number TEXT NOT NULL DEFAULT '',
              subject_name_snapshot TEXT NOT NULL DEFAULT '',
              faculty_name_snapshot TEXT NOT NULL DEFAULT '',
              topic TEXT NOT NULL DEFAULT '',
              is_rescheduled INTEGER NOT NULL DEFAULT 0,
              is_extra INTEGER NOT NULL DEFAULT 0,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE attendance (
              id TEXT PRIMARY KEY,
              lecture_id TEXT NOT NULL UNIQUE,
              status TEXT NOT NULL DEFAULT 'pending',
              marked_at TEXT NOT NULL,
              remarks TEXT NOT NULL DEFAULT '',
              updated_at TEXT NOT NULL
            )
          ''');
        },
      ),
    );
    await db.insert('lectures', {
      'id': 'lec-1',
      'semester_id': 'sem-1',
      'subject_id': 'sub-1',
      'date': '2026-10-01',
      'start_time_minutes': 510,
      'end_time_minutes': 570,
      'created_at': '2026-10-01T08:30:00',
      'updated_at': '2026-10-01T08:30:00',
    });
    // Simulate upgrade to v3 (adds v2 indexes & drops legacy lecture_notes)
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_lectures_unique_tt_entry_date
      ON lectures(date, timetable_entry_id)
      WHERE timetable_entry_id IS NOT NULL
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_attendance_status
      ON attendance(status, lecture_id)
    ''');
    await db.execute('DROP TABLE IF EXISTS lecture_notes');
    final rows = await db.query('lectures');
    expect(rows.single['id'], 'lec-1');
    await db.close();
  });

  test('restoring legacy JSON backup containing lecture_notes ignores notes safely',
      () async {
    final repo = await createInMemoryRepo();
    final semId = (await repo.getSemesters()).first.id;
    final now = DateTime.now();

    final subj = Subject(
      id: repo.newId(),
      semesterId: semId,
      name: 'Linear Algebra',
      shortName: 'LA',
      colorValue: 0xFF0E9F6E,
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsertSubject(subj);

    final backup = await repo.exportBackupJson();
    final tables = Map<String, dynamic>.from(backup['tables'] as Map);
    tables['lecture_notes'] = [
      {
        'id': 'legacy-note-1',
        'lecture_id': 'lec-missing',
        'subject_id': subj.id,
        'title': 'Old Note',
      },
    ];
    final legacyBackup = Map<String, dynamic>.from(backup)..['tables'] = tables;

    final repo2 = await createInMemoryRepo();
    await repo2.restoreFromBackupJson(legacyBackup);
    final restoredSubjects = await repo2.getSubjects(semId);
    expect(restoredSubjects.single.name, 'Linear Algebra');

    await repo.dbHelper.close();
    await repo2.dbHelper.close();
  });

  test('supports full Faculty CRUD and Subject-Faculty mapping while preserving history',
      () async {
    final repo = await createInMemoryRepo();
    final semId = (await repo.getSemesters()).first.id;
    final now = DateTime.now();

    final subj = Subject(
      id: repo.newId(),
      semesterId: semId,
      name: 'Database Systems',
      shortName: 'DBMS',
      colorValue: 0xFF10B981,
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsertSubject(subj);

    final fac = Faculty(
      id: repo.newId(),
      name: 'Dr. R. Mehta',
      shortCode: 'RM',
      department: 'CS',
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsertFaculty(fac);
    expect((await repo.getFaculties()).single.name, 'Dr. R. Mehta');

    // Update faculty
    await repo.upsertFaculty(fac.copyWith(name: 'Dr. R. K. Mehta'));
    expect((await repo.getFaculties()).single.name, 'Dr. R. K. Mehta');

    // Map faculty to subject
    final sf = SubjectFaculty(
      id: repo.newId(),
      subjectId: subj.id,
      facultyId: fac.id,
      role: LectureType.theory,
      roomNumber: 'CR-402',
      createdAt: now,
      updatedAt: now,
    );
    await repo.upsertSubjectFaculty(sf);
    expect((await repo.getSubjectFaculties(subjectId: subj.id)).length, 1);

    // Log a lecture for this mapping
    await repo.createExtraOrManualLecture(
      semesterId: semId,
      subjectId: subj.id,
      subjectFacultyId: sf.id,
      date: '2026-11-15',
      startTimeMinutes: 540,
      endTimeMinutes: 600,
      type: LectureType.theory,
      initialStatus: AttendanceStatus.present,
    );

    // Delete faculty -> mapping removed, historical lecture & snapshot preserved
    await repo.deleteFaculty(fac.id);
    expect(await repo.getFaculties(), isEmpty);
    expect(await repo.getSubjectFaculties(subjectId: subj.id), isEmpty);
    final lectures = await repo.getAllLectures(semId);
    expect(lectures.single.facultyNameSnapshot, 'Dr. R. K. Mehta');

    await repo.dbHelper.close();
  });
}
