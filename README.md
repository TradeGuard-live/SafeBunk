# SafeBunk — Smart Attendance, Timetable, Lecture Notes & Study Management App

SafeBunk is a production-quality, offline-first Android application built with **Flutter & Dart** and **Material 3**. It combines accurate attendance tracking, multi-faculty & lab breakdowns, versioned timetable management, rich lecture-wise notes with PDF export, smart personality-driven notifications, and instant custom themes.

---

## Key Features

### 1. Offline-First Architecture & Optional Cloud Sync
- **SQLite (`sqflite`)** stores all semesters, subjects, faculties, timetables, lectures, attendance records, notes, and settings locally with foreign keys and indexes.
- Works 100% offline. Optional **Firebase Auth + Cloud Firestore** synchronization (`lib/services/cloud_sync_service.dart`) pushes/pulls local snapshots when configured (`google-services.json`) and connected.
- Full **JSON Backup & Restore** export/import directly from Settings.

### 2. Subject & Multi-Faculty / Multi-Lab Management
- Unlimited subjects per semester with custom colors, short names, descriptions, and per-subject attendance targets.
- Multiple theory faculties and multiple lab faculties/batches per subject; a single faculty can teach across multiple subjects.
- Independent attendance statistics for each faculty and lab.

### 3. Advanced Attendance Calculation Engine (`lib/services/attendance_engine.dart`)
- Default target: `75%`, customizable globally or per subject/faculty.
- Supports **Combined**, **Individual**, and **Both** (default) modes independently for Theory and Lab attendance.
- Exact calculations:
  - Current percentage: `(Attended / Conducted) × 100`
  - Minimum consecutive lectures required to reach target $P$:
    `N = CEILING((P × Conducted - Attended) / (1 - P))`
  - Maximum safe bunks while staying eligible:
    `B = FLOOR((Attended - P × Conducted) / P)`
- Safely handles zero conducted lectures, `100%` targets (including unreachable state when missed > 0), `0%` targets, pending classes, and cancelled classes (**cancelled lectures are never counted as conducted**).
- Interactive **What-If Simulator** and future lecture outlook predictions.

### 4. Multiple Timetable Versioning (`lib/screens/timetable_screen.dart`)
- Create, edit, duplicate, rename, archive, and activate unlimited timetable versions (only one active at a time).
- Supports all 7 days of the week, custom lecture durations, breaks/recess, overlapping slot validation, drag-and-drop rearrangement, Daily View, Weekly Overview, and live/upcoming lecture highlighting.
- **Historical Integrity**: Timetable templates are strictly separated from conducted `lectures`. Switching, editing, or deleting timetables never alters historical attendance or lecture notes.

### 5. Daily Attendance, Historical Editor & Calendar
- Prominent **MARK ATTENDANCE** flow on Home and Daily Attendance screens.
- Supports Present, Absent, Cancelled, and Pending statuses, bulk marking, duplicate attendance prevention (`UNIQUE(lecture_id)`), extra/rescheduled lectures, and a full interactive Attendance Calendar.

### 6. Faculty-wise Lecture History & Rich Lecture Notes
- Navigate `Subjects → Subject → Faculty/Lab` to inspect faculty metrics and chronological lecture history.
- Tap any lecture to manage its attendance and attach rich lecture notes:
  - Headings (`H1`, `H2`), paragraphs, bullet lists, numbered lists, highlight blocks
  - Image & document attachments
  - Search, group by Subject / Faculty / Date / Lecture #, Favorites & Important markers
  - **PDF Export (`lib/services/pdf_export_service.dart`)**: single lecture, multi-lecture across subjects, subject-wide, faculty-specific, or semester attendance summary reports with preview and share.

### 7. Smart Notification Engine (`lib/services/notification_service.dart`)
- 9 independently configurable categories (upcoming lectures, daily briefing, low attendance, critical alerts, safe-bunk warnings, streaks, end-of-day summary, missing notes, timetable activation).
- 4 personalities: **Sarcastic**, **Friendly**, **Strict**, and **Motivational**.
- Quiet hours, sound/vibration toggles, reminder lead time, daily notification caps, and deduplication.

### 8. Custom Themes & Aesthetics (`lib/theme/safebunk_theme.dart`)
- **Mint Fresh** (default SafeBunk mint-green identity)
- **Peachy Cozy**
- **Lavender Dream**
- **Midnight Mochi**
- **Midnight Dark**
- **System Default** (automatically follows Android light/dark mode)

---

## Project Structure

```text
lib/
├── main.dart
├── data/
│   ├── database_helper.dart       # Normalized SQLite schema (12 tables) & migrations
│   └── safebunk_repository.dart   # Transaction-safe CRUD, lecture generation & backup/restore
├── models/
│   ├── enums.dart                 # Domain enums (statuses, modes, themes, personalities)
│   └── models.dart                # Immutable data models with serialization
├── providers/
│   ├── safebunk_store.dart        # Reactive application state & domain actions
│   └── theme_provider.dart        # Instant theme switching & SharedPreferences persistence
├── screens/
│   ├── main_shell.dart            # 5-tab navigation shell
│   ├── home_screen.dart           # Dashboard & today's schedule
│   ├── daily_attendance_screen.dart
│   ├── attendance_calendar_screen.dart
│   ├── subjects_screen.dart
│   ├── subject_detail_screen.dart
│   ├── faculty_history_screen.dart
│   ├── timetable_screen.dart
│   ├── notes_screen.dart
│   ├── lecture_detail_screen.dart
│   ├── note_editor_screen.dart
│   ├── pdf_preview_screen.dart
│   ├── insights_screen.dart
│   ├── theme_settings_screen.dart
│   ├── notification_settings_screen.dart
│   ├── semester_management_screen.dart
│   └── settings_screen.dart
├── services/
│   ├── attendance_engine.dart     # Core math, theory/lab modes, simulator, streaks, heatmap
│   ├── cloud_sync_service.dart    # Optional Firebase Auth & Firestore sync
│   ├── notification_service.dart  # Local notifications, personalities, quiet hours & dedup
│   └── pdf_export_service.dart    # Rich notes & attendance report PDF generation
├── theme/
│   └── safebunk_theme.dart        # Material 3 themes + SafeBunkThemeExtension
├── utils/
│   └── time_utils.dart
└── widgets/
    ├── lecture_schedule_tile.dart
    ├── status_pill.dart
    ├── subject_attendance_card.dart
    └── what_if_simulator_sheet.dart
```

---

## Setup & Verification

### Prerequisites
- Flutter SDK (`3.47+`, Dart `3.13+`)
- Android SDK (compileSdk/targetSdk configured in `android/app/build.gradle.kts`, `minSdk = 23`, core library desugaring enabled)

### Install & Run
```bash
flutter pub get
flutter run
```

### Run Static Analysis & Tests
```bash
flutter analyze
flutter test
```

### Build Android APK
```bash
flutter build apk --debug
```

### Optional: Enable Firebase Cloud Sync
1. Create a Firebase project and enable **Email/Password Authentication** and **Cloud Firestore**.
2. Place your `google-services.json` inside `android/app/`.
3. The app automatically detects Firebase initialization on startup while preserving full offline-first behavior without it.
