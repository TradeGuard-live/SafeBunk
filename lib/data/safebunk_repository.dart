import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/enums.dart';
import '../models/models.dart';
import '../utils/time_utils.dart';
import 'database_helper.dart';

class LectureWithDetails {
  final Lecture lecture;
  final AttendanceRecord? attendance;
  final Subject? subject;
  final SubjectFaculty? subjectFaculty;
  final Faculty? faculty;
  final int noteCount;

  const LectureWithDetails({
    required this.lecture,
    this.attendance,
    this.subject,
    this.subjectFaculty,
    this.faculty,
    this.noteCount = 0,
  });

  AttendanceStatus get status => attendance?.status ?? AttendanceStatus.pending;

  String get displaySubjectName =>
      subject?.name ??
      (lecture.subjectNameSnapshot.isNotEmpty
          ? lecture.subjectNameSnapshot
          : 'Subject');

  String get displayFacultyName =>
      faculty?.name ??
      (lecture.facultyNameSnapshot.isNotEmpty
          ? lecture.facultyNameSnapshot
          : 'Unassigned');

  String get displayFacultyCode =>
      faculty?.shortCode ?? lecture.facultyNameSnapshot;
}

class SafeBunkRepository {
  final DatabaseHelper dbHelper;
  final Uuid _uuid = const Uuid();

  SafeBunkRepository(this.dbHelper);

  String newId() => _uuid.v4();

  Future<Database> get _db => dbHelper.database;

  /// Ensures initial default user, semester, settings, and notification settings exist.
  Future<void> ensureInitialized() async {
    final db = await _db;
    final now = DateTime.now();

    final users = await db.query('users', limit: 1);
    String userId;
    if (users.isEmpty) {
      userId = newId();
      await db.insert(
        'users',
        UserProfile(
          id: userId,
          name: 'Student',
          createdAt: now,
          updatedAt: now,
        ).toMap(),
      );
    } else {
      userId = users.first['id'] as String;
    }

    final semesters = await db.query('semesters', limit: 1);
    String activeSemesterId;
    if (semesters.isEmpty) {
      activeSemesterId = newId();
      final start = DateTime(now.year, now.month, 1);
      final end = DateTime(now.year, now.month + 5, 1);
      await db.insert(
        'semesters',
        Semester(
          id: activeSemesterId,
          userId: userId,
          name: 'Semester 1',
          startDate: TimeUtils.formatDateKey(start),
          endDate: TimeUtils.formatDateKey(end),
          isActive: true,
          createdAt: now,
          updatedAt: now,
        ).toMap(),
      );
    } else {
      final active = await db.query(
        'semesters',
        where: 'is_active = 1',
        limit: 1,
      );
      activeSemesterId = (active.isNotEmpty
          ? active.first['id']
          : semesters.first['id']) as String;
    }

    final appSettingsRows = await db.query(
      'app_settings',
      where: 'id = ?',
      whereArgs: ['default'],
    );
    if (appSettingsRows.isEmpty) {
      await db.insert(
        'app_settings',
        AppSettings.defaults()
            .copyWith(activeSemesterId: activeSemesterId, updatedAt: now)
            .toMap(),
      );
    }

    final notifRows = await db.query(
      'notification_settings',
      where: 'id = ?',
      whereArgs: ['default'],
    );
    if (notifRows.isEmpty) {
      await db.insert(
        'notification_settings',
        NotificationSettings.defaults().toMap(),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // User & Settings
  // ---------------------------------------------------------------------------

  Future<UserProfile> getUserProfile() async {
    final db = await _db;
    final rows = await db.query('users', limit: 1);
    if (rows.isEmpty) {
      await ensureInitialized();
      final fresh = await db.query('users', limit: 1);
      return UserProfile.fromMap(fresh.first);
    }
    return UserProfile.fromMap(rows.first);
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    final db = await _db;
    await db.insert(
      'users',
      profile.copyWith(updatedAt: DateTime.now()).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<AppSettings> getAppSettings() async {
    final db = await _db;
    final rows = await db.query(
      'app_settings',
      where: 'id = ?',
      whereArgs: ['default'],
    );
    if (rows.isEmpty) {
      await ensureInitialized();
      return getAppSettings();
    }
    return AppSettings.fromMap(rows.first);
  }

  Future<void> saveAppSettings(AppSettings settings) async {
    final db = await _db;
    await db.insert(
      'app_settings',
      settings.copyWith(updatedAt: DateTime.now()).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<NotificationSettings> getNotificationSettings() async {
    final db = await _db;
    final rows = await db.query(
      'notification_settings',
      where: 'id = ?',
      whereArgs: ['default'],
    );
    if (rows.isEmpty) {
      final defaults = NotificationSettings.defaults();
      await db.insert('notification_settings', defaults.toMap());
      return defaults;
    }
    return NotificationSettings.fromMap(rows.first);
  }

  Future<void> saveNotificationSettings(NotificationSettings settings) async {
    final db = await _db;
    await db.insert(
      'notification_settings',
      settings.copyWith(updatedAt: DateTime.now()).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------------------
  // Semesters
  // ---------------------------------------------------------------------------

  Future<List<Semester>> getSemesters({bool includeArchived = true}) async {
    final db = await _db;
    final rows = await db.query(
      'semesters',
      where: includeArchived ? null : 'is_archived = 0',
      orderBy: 'is_active DESC, created_at DESC',
    );
    return rows.map(Semester.fromMap).toList();
  }

  Future<void> upsertSemester(Semester semester) async {
    final db = await _db;
    await db.transaction((txn) async {
      if (semester.isActive) {
        await txn.update('semesters', {'is_active': 0});
      }
      await txn.insert(
        'semesters',
        semester.copyWith(updatedAt: DateTime.now()).toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (semester.isActive) {
        await txn.update(
          'app_settings',
          {
            'active_semester_id': semester.id,
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: ['default'],
        );
      }
    });
  }

  Future<void> activateSemester(String semesterId) async {
    final db = await _db;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.update('semesters', {'is_active': 0, 'updated_at': now});
      await txn.update(
        'semesters',
        {'is_active': 1, 'is_archived': 0, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [semesterId],
      );
      await txn.update(
        'app_settings',
        {'active_semester_id': semesterId, 'updated_at': now},
        where: 'id = ?',
        whereArgs: ['default'],
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Subjects, Faculties & Subject-Faculty Mappings
  // ---------------------------------------------------------------------------

  Future<List<Subject>> getSubjects(
    String semesterId, {
    bool includeArchived = false,
  }) async {
    final db = await _db;
    final rows = await db.query(
      'subjects',
      where: includeArchived
          ? 'semester_id = ?'
          : 'semester_id = ? AND is_archived = 0',
      whereArgs: [semesterId],
      orderBy: 'sort_order ASC, name ASC',
    );
    return rows.map(Subject.fromMap).toList();
  }

  Future<void> upsertSubject(Subject subject) async {
    final db = await _db;
    await db.insert(
      'subjects',
      subject.copyWith(updatedAt: DateTime.now()).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Safely deletes a subject only if it has no historical lectures/notes;
  /// otherwise archives it so historical attendance & notes are never silently lost.
  Future<bool> deleteOrArchiveSubject(String subjectId) async {
    final db = await _db;
    final lectureCount = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM lectures WHERE subject_id = ?',
            [subjectId],
          ),
        ) ??
        0;
    if (lectureCount > 0) {
      await db.update(
        'subjects',
        {'is_archived': 1, 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [subjectId],
      );
      return false; // archived instead of deleted
    }
    await db.delete('subjects', where: 'id = ?', whereArgs: [subjectId]);
    return true; // hard deleted
  }

  Future<List<Faculty>> getFaculties() async {
    final db = await _db;
    final rows = await db.query('faculties', orderBy: 'name ASC');
    return rows.map(Faculty.fromMap).toList();
  }

  Future<void> upsertFaculty(Faculty faculty) async {
    final db = await _db;
    await db.insert(
      'faculties',
      faculty.copyWith(updatedAt: DateTime.now()).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteFacultyIfUnused(String facultyId) async {
    final db = await _db;
    final links = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM subject_faculties WHERE faculty_id = ?',
            [facultyId],
          ),
        ) ??
        0;
    if (links == 0) {
      await db.delete('faculties', where: 'id = ?', whereArgs: [facultyId]);
    }
  }

  /// Safely deletes a faculty and its subject mappings inside a transaction.
  /// Historical lectures, attendance, and notes remain preserved via
  /// ON DELETE SET NULL and snapshot fields.
  Future<void> deleteFaculty(String facultyId) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'subject_faculties',
        where: 'faculty_id = ?',
        whereArgs: [facultyId],
      );
      await txn.delete(
        'faculties',
        where: 'id = ?',
        whereArgs: [facultyId],
      );
    });
  }

  Future<List<SubjectFaculty>> getSubjectFaculties({
    String? subjectId,
    String? semesterId,
  }) async {
    final db = await _db;
    if (subjectId != null) {
      final rows = await db.query(
        'subject_faculties',
        where: 'subject_id = ?',
        whereArgs: [subjectId],
        orderBy: 'role ASC, created_at ASC',
      );
      return rows.map(SubjectFaculty.fromMap).toList();
    }
    if (semesterId != null) {
      final rows = await db.rawQuery('''
        SELECT sf.* FROM subject_faculties sf
        INNER JOIN subjects s ON sf.subject_id = s.id
        WHERE s.semester_id = ?
        ORDER BY sf.role ASC, sf.created_at ASC
      ''', [semesterId]);
      return rows.map(SubjectFaculty.fromMap).toList();
    }
    final rows = await db.query('subject_faculties');
    return rows.map(SubjectFaculty.fromMap).toList();
  }

  Future<void> upsertSubjectFaculty(SubjectFaculty sf) async {
    final db = await _db;
    await db.insert(
      'subject_faculties',
      sf.copyWith(updatedAt: DateTime.now()).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteSubjectFaculty(String subjectFacultyId) async {
    final db = await _db;
    // Lectures and notes use ON DELETE SET NULL on subject_faculty_id,
    // preserving historical lectures, attendance, and notes!
    await db.delete(
      'subject_faculties',
      where: 'id = ?',
      whereArgs: [subjectFacultyId],
    );
  }

  // ---------------------------------------------------------------------------
  // Timetables & Versioning (Strictly separated from historical lectures)
  // ---------------------------------------------------------------------------

  Future<List<Timetable>> getTimetables(
    String semesterId, {
    bool includeArchived = true,
  }) async {
    final db = await _db;
    final rows = await db.query(
      'timetables',
      where: includeArchived
          ? 'semester_id = ?'
          : 'semester_id = ? AND is_archived = 0',
      whereArgs: [semesterId],
      orderBy: 'is_active DESC, is_archived ASC, version DESC, updated_at DESC',
    );
    return rows.map(Timetable.fromMap).toList();
  }

  Future<Timetable?> getActiveTimetable(String semesterId) async {
    final db = await _db;
    final rows = await db.query(
      'timetables',
      where: 'semester_id = ? AND is_active = 1 AND is_archived = 0',
      whereArgs: [semesterId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Timetable.fromMap(rows.first);
  }

  Future<void> upsertTimetable(Timetable timetable) async {
    final db = await _db;
    await db.transaction((txn) async {
      if (timetable.isActive) {
        await txn.update(
          'timetables',
          {'is_active': 0, 'updated_at': DateTime.now().toIso8601String()},
          where: 'semester_id = ?',
          whereArgs: [timetable.semesterId],
        );
      }
      await txn.insert(
        'timetables',
        timetable.copyWith(updatedAt: DateTime.now()).toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  /// Activates one timetable and deactivates all others in that semester.
  /// NEVER modifies historical lectures, attendance, or notes.
  Future<void> activateTimetable(String semesterId, String timetableId) async {
    final db = await _db;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.update(
        'timetables',
        {'is_active': 0, 'updated_at': now},
        where: 'semester_id = ?',
        whereArgs: [semesterId],
      );
      await txn.update(
        'timetables',
        {'is_active': 1, 'is_archived': 0, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [timetableId],
      );
    });
  }

  Future<Timetable> duplicateTimetable(
    String sourceTimetableId, {
    String? newName,
  }) async {
    final db = await _db;
    final rows = await db.query(
      'timetables',
      where: 'id = ?',
      whereArgs: [sourceTimetableId],
    );
    if (rows.isEmpty) {
      throw StateError('Timetable not found: $sourceTimetableId');
    }
    final source = Timetable.fromMap(rows.first);
    final allInSem = await getTimetables(source.semesterId);
    final maxVersion = allInSem.fold<int>(
      0,
      (prev, item) => item.version > prev ? item.version : prev,
    );
    final now = DateTime.now();
    final copyId = newId();
    final copied = Timetable(
      id: copyId,
      semesterId: source.semesterId,
      name: newName ?? '${source.name} (Copy)',
      version: maxVersion + 1,
      description: source.description,
      isActive: false,
      isArchived: false,
      createdAt: now,
      updatedAt: now,
    );

    final sourceEntries = await getTimetableEntries(sourceTimetableId);
    await db.transaction((txn) async {
      await txn.insert('timetables', copied.toMap());
      for (final entry in sourceEntries) {
        await txn.insert(
          'timetable_entries',
          entry
              .copyWith(
                id: newId(),
                timetableId: copyId,
                createdAt: now,
                updatedAt: now,
              )
              .toMap(),
        );
      }
    });
    return copied;
  }

  Future<void> archiveTimetable(String timetableId, bool archived) async {
    final db = await _db;
    await db.update(
      'timetables',
      {
        'is_archived': archived ? 1 : 0,
        if (archived) 'is_active': 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [timetableId],
    );
  }

  Future<void> deleteTimetable(String timetableId) async {
    final db = await _db;
    // Lectures reference timetables(id) with ON DELETE SET NULL,
    // so deleting a timetable template preserves all conducted lectures & notes.
    await db.delete('timetables', where: 'id = ?', whereArgs: [timetableId]);
  }

  Future<List<TimetableEntry>> getTimetableEntries(
    String timetableId, {
    int? dayOfWeek,
  }) async {
    final db = await _db;
    final rows = await db.query(
      'timetable_entries',
      where: dayOfWeek != null
          ? 'timetable_id = ? AND day_of_week = ?'
          : 'timetable_id = ?',
      whereArgs: dayOfWeek != null ? [timetableId, dayOfWeek] : [timetableId],
      orderBy: 'day_of_week ASC, start_time_minutes ASC, sort_order ASC',
    );
    return rows.map(TimetableEntry.fromMap).toList();
  }

  Future<void> upsertTimetableEntry(TimetableEntry entry) async {
    if (entry.endTimeMinutes <= entry.startTimeMinutes) {
      throw ArgumentError('End time must be after start time.');
    }
    final existing = await getTimetableEntries(
      entry.timetableId,
      dayOfWeek: entry.dayOfWeek,
    );
    for (final other in existing) {
      if (entry.overlapsWith(other)) {
        throw StateError(
          'Overlapping schedule detected (${TimeUtils.formatTimeRange(other.startTimeMinutes, other.endTimeMinutes)}).',
        );
      }
    }
    final db = await _db;
    await db.insert(
      'timetable_entries',
      entry.copyWith(updatedAt: DateTime.now()).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteTimetableEntry(String entryId) async {
    final db = await _db;
    await db.delete(
      'timetable_entries',
      where: 'id = ?',
      whereArgs: [entryId],
    );
  }

  /// Reorders entries on a day by swapping/assigning sequential time slots
  /// while keeping each entry's duration and preserving order.
  Future<void> reorderDayEntries(
    String timetableId,
    int dayOfWeek,
    List<TimetableEntry> reordered,
  ) async {
    if (reordered.isEmpty) return;
    final db = await _db;
    final now = DateTime.now();
    // Anchor start time at the earliest original start time of the day
    final originalSorted = List<TimetableEntry>.from(reordered)
      ..sort((a, b) => a.startTimeMinutes.compareTo(b.startTimeMinutes));
    int cursor = originalSorted.first.startTimeMinutes;

    await db.transaction((txn) async {
      for (int i = 0; i < reordered.length; i++) {
        final item = reordered[i];
        final duration = item.durationMinutes > 0 ? item.durationMinutes : 60;
        final nextEnd = (cursor + duration).clamp(1, 1439);
        await txn.update(
          'timetable_entries',
          {
            'start_time_minutes': cursor,
            'end_time_minutes': nextEnd,
            'sort_order': i,
            'updated_at': now.toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [item.id],
        );
        cursor = nextEnd;
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Lectures & Attendance (Historical Integrity + Duplicate Prevention)
  // ---------------------------------------------------------------------------

  /// Generates daily lecture instances from the active timetable for [dateKey]
  /// if they do not already exist. Does NOT overwrite existing or edited lectures,
  /// and never deletes historical lectures from previous timetables.
  Future<List<Lecture>> ensureDailyLecturesFromActiveTimetable({
    required String semesterId,
    required String dateKey,
  }) async {
    final activeTt = await getActiveTimetable(semesterId);
    if (activeTt == null) return getLecturesForDate(semesterId, dateKey);

    final dt = TimeUtils.parseDateKey(dateKey);
    final entries = await getTimetableEntries(
      activeTt.id,
      dayOfWeek: dt.weekday,
    );
    final db = await _db;
    final existing = await getLecturesForDate(semesterId, dateKey);
    final existingEntryIds = existing
        .map((l) => l.timetableEntryId)
        .whereType<String>()
        .toSet();

    final subjects = await getSubjects(semesterId, includeArchived: true);
    final subjectMap = {for (final s in subjects) s.id: s};
    final sfList = await getSubjectFaculties(semesterId: semesterId);
    final sfMap = {for (final sf in sfList) sf.id: sf};
    final faculties = await getFaculties();
    final facultyMap = {for (final f in faculties) f.id: f};

    final now = DateTime.now();

    await db.transaction((txn) async {
      for (final entry in entries) {
        if (entry.entryType == TimetableEntryType.recess ||
            entry.subjectId == null) {
          continue;
        }
        if (existingEntryIds.contains(entry.id)) {
          continue;
        }
        final subject = subjectMap[entry.subjectId];
        if (subject == null) continue;
        final sf = entry.subjectFacultyId != null
            ? sfMap[entry.subjectFacultyId]
            : null;
        final faculty = sf != null ? facultyMap[sf.facultyId] : null;

        final nextNum = await _nextLectureNumberTxn(
          txn,
          semesterId,
          subject.id,
          entry.subjectFacultyId,
        );

        final lectureId = newId();
        final lecture = Lecture(
          id: lectureId,
          semesterId: semesterId,
          subjectId: subject.id,
          subjectFacultyId: entry.subjectFacultyId,
          timetableId: activeTt.id,
          timetableEntryId: entry.id,
          date: dateKey,
          startTimeMinutes: entry.startTimeMinutes,
          endTimeMinutes: entry.endTimeMinutes,
          lectureNumber: nextNum,
          type: entry.entryType == TimetableEntryType.lab
              ? LectureType.lab
              : LectureType.theory,
          roomNumber: entry.roomNumber.isNotEmpty
              ? entry.roomNumber
              : (sf?.roomNumber ?? ''),
          subjectNameSnapshot: subject.name,
          facultyNameSnapshot: faculty?.name ?? '',
          topic: entry.description,
          createdAt: now,
          updatedAt: now,
        );
        await txn.insert(
          'lectures',
          lecture.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        await txn.insert(
          'attendance',
          AttendanceRecord(
            id: newId(),
            lectureId: lectureId,
            status: AttendanceStatus.pending,
            markedAt: now,
            updatedAt: now,
          ).toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });

    return getLecturesForDate(semesterId, dateKey);
  }

  Future<int> _nextLectureNumberTxn(
    Transaction txn,
    String semesterId,
    String subjectId,
    String? subjectFacultyId,
  ) async {
    final rows = subjectFacultyId != null
        ? await txn.rawQuery(
            'SELECT COALESCE(MAX(lecture_number), 0) AS m FROM lectures WHERE semester_id = ? AND subject_id = ? AND subject_faculty_id = ?',
            [semesterId, subjectId, subjectFacultyId],
          )
        : await txn.rawQuery(
            'SELECT COALESCE(MAX(lecture_number), 0) AS m FROM lectures WHERE semester_id = ? AND subject_id = ?',
            [semesterId, subjectId],
          );
    return ((rows.first['m'] as int?) ?? 0) + 1;
  }

  Future<Lecture> createExtraOrManualLecture({
    required String semesterId,
    required String subjectId,
    String? subjectFacultyId,
    required String date,
    required int startTimeMinutes,
    required int endTimeMinutes,
    required LectureType type,
    String roomNumber = '',
    String topic = '',
    AttendanceStatus initialStatus = AttendanceStatus.pending,
    bool isRescheduled = false,
  }) async {
    final db = await _db;
    final now = DateTime.now();

    final subjectRows =
        await db.query('subjects', where: 'id = ?', whereArgs: [subjectId]);
    final subjectName = subjectRows.isNotEmpty
        ? (subjectRows.first['name'] as String? ?? '')
        : '';

    String facultyName = '';
    if (subjectFacultyId != null) {
      final fRows = await db.rawQuery('''
        SELECT f.name FROM faculties f
        INNER JOIN subject_faculties sf ON sf.faculty_id = f.id
        WHERE sf.id = ?
      ''', [subjectFacultyId]);
      if (fRows.isNotEmpty) {
        facultyName = (fRows.first['name'] as String?) ?? '';
      }
    }

    late Lecture created;
    await db.transaction((txn) async {
      final numVal = await _nextLectureNumberTxn(
        txn,
        semesterId,
        subjectId,
        subjectFacultyId,
      );
      created = Lecture(
        id: newId(),
        semesterId: semesterId,
        subjectId: subjectId,
        subjectFacultyId: subjectFacultyId,
        date: date,
        startTimeMinutes: startTimeMinutes,
        endTimeMinutes: endTimeMinutes,
        lectureNumber: numVal,
        type: type,
        roomNumber: roomNumber,
        subjectNameSnapshot: subjectName,
        facultyNameSnapshot: facultyName,
        topic: topic,
        isRescheduled: isRescheduled,
        isExtra: true,
        createdAt: now,
        updatedAt: now,
      );
      await txn.insert('lectures', created.toMap());
      await txn.insert(
        'attendance',
        AttendanceRecord(
          id: newId(),
          lectureId: created.id,
          status: initialStatus,
          markedAt: now,
          updatedAt: now,
        ).toMap(),
      );
    });
    return created;
  }

  Future<void> updateLecture(Lecture lecture) async {
    final db = await _db;
    await db.update(
      'lectures',
      lecture.copyWith(updatedAt: DateTime.now()).toMap(),
      where: 'id = ?',
      whereArgs: [lecture.id],
    );
  }

  Future<void> deleteLecture(String lectureId) async {
    final db = await _db;
    await db.delete('lectures', where: 'id = ?', whereArgs: [lectureId]);
  }

  Future<List<Lecture>> getLecturesForDate(
      String semesterId, String dateKey) async {
    final db = await _db;
    final rows = await db.query(
      'lectures',
      where: 'semester_id = ? AND date = ?',
      whereArgs: [semesterId, dateKey],
      orderBy: 'start_time_minutes ASC, created_at ASC',
    );
    return rows.map(Lecture.fromMap).toList();
  }

  Future<List<Lecture>> getAllLectures(String semesterId) async {
    final db = await _db;
    final rows = await db.query(
      'lectures',
      where: 'semester_id = ?',
      whereArgs: [semesterId],
      orderBy: 'date DESC, start_time_minutes DESC',
    );
    return rows.map(Lecture.fromMap).toList();
  }

  Future<List<AttendanceRecord>> getAllAttendanceForSemester(
      String semesterId) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT a.* FROM attendance a
      INNER JOIN lectures l ON a.lecture_id = l.id
      WHERE l.semester_id = ?
    ''', [semesterId]);
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  /// Marks or updates attendance for [lectureId] without ever creating a duplicate row.
  Future<AttendanceRecord> markAttendance({
    required String lectureId,
    required AttendanceStatus status,
    String remarks = '',
  }) async {
    final db = await _db;
    final now = DateTime.now();
    final existing = await db.query(
      'attendance',
      where: 'lecture_id = ?',
      whereArgs: [lectureId],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      final updated = AttendanceRecord.fromMap(existing.first).copyWith(
        status: status,
        markedAt: now,
        remarks: remarks,
        updatedAt: now,
      );
      await db.update(
        'attendance',
        updated.toMap(),
        where: 'lecture_id = ?',
        whereArgs: [lectureId],
      );
      return updated;
    }

    final created = AttendanceRecord(
      id: newId(),
      lectureId: lectureId,
      status: status,
      markedAt: now,
      remarks: remarks,
      updatedAt: now,
    );
    await db.insert(
      'attendance',
      created.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return created;
  }

  Future<void> markBulkAttendance(
    List<String> lectureIds,
    AttendanceStatus status,
  ) async {
    final db = await _db;
    final now = DateTime.now();
    await db.transaction((txn) async {
      for (final lectureId in lectureIds) {
        final existing = await txn.query(
          'attendance',
          where: 'lecture_id = ?',
          whereArgs: [lectureId],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          await txn.update(
            'attendance',
            {
              'status': status.value,
              'marked_at': now.toIso8601String(),
              'updated_at': now.toIso8601String(),
            },
            where: 'lecture_id = ?',
            whereArgs: [lectureId],
          );
        } else {
          await txn.insert(
            'attendance',
            AttendanceRecord(
              id: newId(),
              lectureId: lectureId,
              status: status,
              markedAt: now,
              updatedAt: now,
            ).toMap(),
          );
        }
      }
    });
  }

  /// Quick subject-level attendance action (creates an ad-hoc lecture for today
  /// or updates today's latest pending lecture for that subject).
  Future<Lecture> quickMarkSubjectAttendance({
    required String semesterId,
    required String subjectId,
    String? subjectFacultyId,
    required AttendanceStatus status,
    String? dateKey,
  }) async {
    final targetDate = dateKey ?? TimeUtils.formatDateKey(DateTime.now());
    final lectures = await getLecturesForDate(semesterId, targetDate);
    final pendingMatch = lectures.where((l) {
      if (l.subjectId != subjectId) return false;
      if (subjectFacultyId != null && l.subjectFacultyId != subjectFacultyId) {
        return false;
      }
      return true;
    }).toList();

    if (pendingMatch.isNotEmpty) {
      final db = await _db;
      for (final lec in pendingMatch) {
        final attRows = await db.query(
          'attendance',
          where: 'lecture_id = ?',
          whereArgs: [lec.id],
          limit: 1,
        );
        final currentStatus = attRows.isNotEmpty
            ? AttendanceStatus.fromString(attRows.first['status'] as String?)
            : AttendanceStatus.pending;
        if (currentStatus == AttendanceStatus.pending) {
          await markAttendance(lectureId: lec.id, status: status);
          return lec;
        }
      }
    }

    var lectureType = LectureType.theory;
    var roomNumber = '';
    if (subjectFacultyId != null) {
      final db = await _db;
      final sfRows = await db.query(
        'subject_faculties',
        columns: ['role', 'room_number'],
        where: 'id = ?',
        whereArgs: [subjectFacultyId],
        limit: 1,
      );
      if (sfRows.isNotEmpty) {
        lectureType = LectureType.fromString(sfRows.first['role'] as String?);
        roomNumber = (sfRows.first['room_number'] as String?) ?? '';
      }
    }

    final now = DateTime.now();
    final startMin = TimeUtils.minutesFromDateTime(now);
    final endMin = (startMin + 60).clamp(1, 1439);
    return createExtraOrManualLecture(
      semesterId: semesterId,
      subjectId: subjectId,
      subjectFacultyId: subjectFacultyId,
      date: targetDate,
      startTimeMinutes: startMin,
      endTimeMinutes: endMin,
      type: lectureType,
      roomNumber: roomNumber,
      initialStatus: status,
    );
  }

  // ---------------------------------------------------------------------------
  // Lecture Notes
  // ---------------------------------------------------------------------------

  Future<List<LectureNote>> getNotesForSemester(String semesterId) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT n.* FROM lecture_notes n
      INNER JOIN lectures l ON n.lecture_id = l.id
      WHERE l.semester_id = ?
      ORDER BY n.updated_at DESC
    ''', [semesterId]);
    return rows.map(LectureNote.fromMap).toList();
  }

  Future<List<LectureNote>> getNotesForLecture(String lectureId) async {
    final db = await _db;
    final rows = await db.query(
      'lecture_notes',
      where: 'lecture_id = ?',
      whereArgs: [lectureId],
      orderBy: 'updated_at DESC',
    );
    return rows.map(LectureNote.fromMap).toList();
  }

  Future<void> upsertLectureNote(LectureNote note) async {
    final db = await _db;
    final computedPlain = note.plainText.isNotEmpty
        ? note.plainText
        : LectureNote.computePlainText(note.blocks);
    await db.insert(
      'lecture_notes',
      note
          .copyWith(plainText: computedPlain, updatedAt: DateTime.now())
          .toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteLectureNote(String noteId) async {
    final db = await _db;
    await db.delete('lecture_notes', where: 'id = ?', whereArgs: [noteId]);
  }

  // ---------------------------------------------------------------------------
  // Backup & Restore (Full JSON Snapshot)
  // ---------------------------------------------------------------------------

  static const List<String> _backupTableOrder = [
    'users',
    'semesters',
    'subjects',
    'faculties',
    'subject_faculties',
    'timetables',
    'timetable_entries',
    'lectures',
    'attendance',
    'lecture_notes',
    'notification_settings',
    'app_settings',
  ];

  Future<Map<String, dynamic>> exportBackupJson() async {
    final db = await _db;
    final tables = <String, List<Map<String, dynamic>>>{};
    for (final table in _backupTableOrder) {
      tables[table] = await db.query(table);
    }
    final now = DateTime.now();
    await db.update(
      'app_settings',
      {'last_backup_at': now.toIso8601String()},
      where: 'id = ?',
      whereArgs: ['default'],
    );
    return {
      'app': 'SafeBunk',
      'schemaVersion': DatabaseHelper.currentSchemaVersion,
      'exportedAt': now.toIso8601String(),
      'tables': tables,
    };
  }

  Future<String> exportBackupString() async {
    final data = await exportBackupJson();
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  Future<void> restoreFromBackupJson(Map<String, dynamic> backup) async {
    if (backup['app'] != 'SafeBunk' || backup['tables'] is! Map) {
      throw const FormatException('Invalid SafeBunk backup file.');
    }
    final tables = backup['tables'] as Map<String, dynamic>;
    final db = await _db;
    await db.transaction((txn) async {
      await txn.execute('PRAGMA foreign_keys = OFF');
      try {
        for (final table in _backupTableOrder.reversed) {
          await txn.delete(table);
        }
        for (final table in _backupTableOrder) {
          final rows = (tables[table] as List<dynamic>?) ?? const [];
          for (final raw in rows) {
            await txn.insert(
              table,
              Map<String, dynamic>.from(raw as Map),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      } finally {
        await txn.execute('PRAGMA foreign_keys = ON');
      }
    });
  }
}
