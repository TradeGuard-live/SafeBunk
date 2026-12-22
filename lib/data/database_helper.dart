import 'dart:async';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static const int currentSchemaVersion = 4;
  static const String defaultDbName = 'safebunk.db';

  final DatabaseFactory? _customFactory;
  final String? _customPath;
  Database? _database;

  DatabaseHelper({
    DatabaseFactory? databaseFactoryOverride,
    String? databasePathOverride,
  })  : _customFactory = databaseFactoryOverride,
        _customPath = databasePathOverride;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final factory = _customFactory ?? databaseFactory;
    final path = _customPath ?? p.join(await getDatabasesPath(), defaultDbName);

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: currentSchemaVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createV1Schema(db);
    if (version >= 2) {
      await _applyV2Migration(db);
    }
    if (version >= 3) {
      await _applyV3Migration(db);
    }
    if (version >= 4) {
      await _applyV4Migration(db);
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2 && newVersion >= 2) {
      await _applyV2Migration(db);
    }
    if (oldVersion < 3 && newVersion >= 3) {
      await _applyV3Migration(db);
    }
    if (oldVersion < 4 && newVersion >= 4) {
      await _applyV4Migration(db);
    }
  }

  Future<void> _createV1Schema(Database db) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL DEFAULT '',
        institution TEXT NOT NULL DEFAULT '',
        firebase_uid TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE semesters (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 0,
        is_archived INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE subjects (
        id TEXT PRIMARY KEY,
        semester_id TEXT NOT NULL,
        name TEXT NOT NULL,
        short_name TEXT NOT NULL DEFAULT '',
        color_value INTEGER NOT NULL,
        target_percentage REAL,
        description TEXT NOT NULL DEFAULT '',
        sort_order INTEGER NOT NULL DEFAULT 0,
        is_archived INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (semester_id) REFERENCES semesters (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE faculties (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        short_code TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT '',
        department TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE subject_faculties (
        id TEXT PRIMARY KEY,
        subject_id TEXT NOT NULL,
        faculty_id TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'theory',
        lab_name TEXT NOT NULL DEFAULT '',
        room_number TEXT NOT NULL DEFAULT '',
        target_percentage REAL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (subject_id) REFERENCES subjects (id) ON DELETE CASCADE,
        FOREIGN KEY (faculty_id) REFERENCES faculties (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE timetables (
        id TEXT PRIMARY KEY,
        semester_id TEXT NOT NULL,
        name TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        description TEXT NOT NULL DEFAULT '',
        is_active INTEGER NOT NULL DEFAULT 0,
        is_archived INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (semester_id) REFERENCES semesters (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE timetable_entries (
        id TEXT PRIMARY KEY,
        timetable_id TEXT NOT NULL,
        day_of_week INTEGER NOT NULL,
        entry_type TEXT NOT NULL DEFAULT 'theory',
        subject_id TEXT,
        subject_faculty_id TEXT,
        title_override TEXT NOT NULL DEFAULT '',
        start_time_minutes INTEGER NOT NULL,
        end_time_minutes INTEGER NOT NULL,
        room_number TEXT NOT NULL DEFAULT '',
        description TEXT NOT NULL DEFAULT '',
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (timetable_id) REFERENCES timetables (id) ON DELETE CASCADE,
        FOREIGN KEY (subject_id) REFERENCES subjects (id) ON DELETE SET NULL,
        FOREIGN KEY (subject_faculty_id) REFERENCES subject_faculties (id) ON DELETE SET NULL
      )
    ''');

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
        updated_at TEXT NOT NULL,
        FOREIGN KEY (semester_id) REFERENCES semesters (id) ON DELETE CASCADE,
        FOREIGN KEY (subject_id) REFERENCES subjects (id) ON DELETE RESTRICT,
        FOREIGN KEY (subject_faculty_id) REFERENCES subject_faculties (id) ON DELETE SET NULL,
        FOREIGN KEY (timetable_id) REFERENCES timetables (id) ON DELETE SET NULL,
        FOREIGN KEY (timetable_entry_id) REFERENCES timetable_entries (id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE attendance (
        id TEXT PRIMARY KEY,
        lecture_id TEXT NOT NULL UNIQUE,
        status TEXT NOT NULL DEFAULT 'pending',
        marked_at TEXT NOT NULL,
        remarks TEXT NOT NULL DEFAULT '',
        updated_at TEXT NOT NULL,
        FOREIGN KEY (lecture_id) REFERENCES lectures (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE lecture_notes (
        id TEXT PRIMARY KEY,
        lecture_id TEXT NOT NULL,
        subject_id TEXT NOT NULL,
        subject_faculty_id TEXT,
        title TEXT NOT NULL DEFAULT '',
        blocks_json TEXT NOT NULL DEFAULT '[]',
        plain_text TEXT NOT NULL DEFAULT '',
        attachments_json TEXT NOT NULL DEFAULT '[]',
        is_important INTEGER NOT NULL DEFAULT 0,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (lecture_id) REFERENCES lectures (id) ON DELETE CASCADE,
        FOREIGN KEY (subject_id) REFERENCES subjects (id) ON DELETE RESTRICT,
        FOREIGN KEY (subject_faculty_id) REFERENCES subject_faculties (id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE notification_settings (
        id TEXT PRIMARY KEY,
        master_enabled INTEGER NOT NULL DEFAULT 1,
        personality TEXT NOT NULL DEFAULT 'sarcastic',
        categories_json TEXT NOT NULL DEFAULT '{}',
        reminder_minutes_before INTEGER NOT NULL DEFAULT 15,
        daily_digest_minutes INTEGER NOT NULL DEFAULT 465,
        end_of_day_summary_minutes INTEGER NOT NULL DEFAULT 1200,
        quiet_hours_enabled INTEGER NOT NULL DEFAULT 1,
        quiet_start_minutes INTEGER NOT NULL DEFAULT 1350,
        quiet_end_minutes INTEGER NOT NULL DEFAULT 420,
        sound_enabled INTEGER NOT NULL DEFAULT 1,
        vibration_enabled INTEGER NOT NULL DEFAULT 1,
        max_daily_notifications INTEGER NOT NULL DEFAULT 8,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        id TEXT PRIMARY KEY,
        theme_id TEXT NOT NULL DEFAULT 'mint_default',
        default_target_percentage REAL NOT NULL DEFAULT 75.0,
        theory_mode TEXT NOT NULL DEFAULT 'both',
        lab_mode TEXT NOT NULL DEFAULT 'both',
        active_semester_id TEXT,
        auto_generate_daily_lectures INTEGER NOT NULL DEFAULT 1,
        auto_sync_enabled INTEGER NOT NULL DEFAULT 0,
        last_backup_at TEXT,
        last_sync_at TEXT,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute(
        'CREATE INDEX idx_subjects_semester ON subjects(semester_id, is_archived)');
    await db.execute(
        'CREATE INDEX idx_subject_faculties_subject ON subject_faculties(subject_id)');
    await db.execute(
        'CREATE INDEX idx_timetable_entries_tt_day ON timetable_entries(timetable_id, day_of_week)');
    await db.execute(
        'CREATE INDEX idx_lectures_date ON lectures(semester_id, date)');
    await db.execute(
        'CREATE INDEX idx_lectures_subject ON lectures(subject_id, subject_faculty_id)');
    await db.execute(
        'CREATE INDEX idx_notes_subject ON lecture_notes(subject_id, lecture_id)');
  }

  Future<void> _applyV2Migration(Database db) async {
    // V2 adds a unique partial index preventing duplicate auto-generated
    // lectures for the same timetable entry on the same calendar date,
    // and an index on attendance status for fast analytics queries.
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_lectures_unique_tt_entry_date
      ON lectures(date, timetable_entry_id)
      WHERE timetable_entry_id IS NOT NULL
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_attendance_status
      ON attendance(status, lecture_id)
    ''');
  }

  Future<void> _applyV3Migration(Database db) async {
    // V3 safely removes the deprecated lecture_notes module while keeping
    // subjects, faculties, timetables, lectures, and attendance records intact.
    await db.execute('DROP INDEX IF EXISTS idx_notes_subject');
    await db.execute('DROP TABLE IF EXISTS lecture_notes');
  }

  Future<void> _applyV4Migration(Database db) async {
    // V4 adds proxy_by column to track who did a proxy lecture (shown only in Super Mode).
    final cols = await db.rawQuery('PRAGMA table_info(attendance)');
    final hasProxyBy = cols.any((c) => c['name'] == 'proxy_by');
    if (!hasProxyBy) {
      await db.execute(
        "ALTER TABLE attendance ADD COLUMN proxy_by TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}
