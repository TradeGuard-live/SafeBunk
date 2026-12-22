import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/enums.dart';
import '../providers/safebunk_store.dart';
import '../providers/theme_provider.dart';
import '../services/pdf_export_service.dart';
import '../theme/safebunk_theme.dart';
import 'notification_settings_screen.dart';
import 'pdf_preview_screen.dart';
import 'semester_management_screen.dart';
import 'theme_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final themeProvider = context.watch<ThemeProvider>();
    final settings = store.appSettings;
    final sb = context.sbTheme;
    final cs = context.colors;
    final sync = store.cloudSyncService;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // 1. Attendance Target
          _SectionHeading('Attendance Target'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Default Target Percentage',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${settings.defaultTargetPercentage.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: cs.primary,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: settings.defaultTargetPercentage,
                    min: 50,
                    max: 100,
                    divisions: 50,
                    label:
                        '${settings.defaultTargetPercentage.toStringAsFixed(0)}%',
                    onChanged: (v) => store.updateAppSettings(
                      settings.copyWith(
                        defaultTargetPercentage: v.roundToDouble(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // 2. Theory & Lab Calculation Preferences
          _SectionHeading('Theory & Lab Calculation'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Theory Attendance Mode',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<TheoryCalculationMode>(
                    initialValue: settings.theoryMode,
                    items: TheoryCalculationMode.values
                        .map((m) => DropdownMenuItem(
                              value: m,
                              child: Text(m.label),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        store.updateAppSettings(
                          settings.copyWith(theoryMode: v),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Lab Attendance Mode',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<LabCalculationMode>(
                    initialValue: settings.labMode,
                    items: LabCalculationMode.values
                        .map((m) => DropdownMenuItem(
                              value: m,
                              child: Text(m.label),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        store.updateAppSettings(settings.copyWith(labMode: v));
                      }
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // 3. Attendance Preferences
          _SectionHeading('Attendance Preferences'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Auto-generate Daily Lectures'),
                  subtitle: const Text(
                    'Create daily classes from active timetable',
                  ),
                  value: settings.autoGenerateDailyLectures,
                  onChanged: (v) => store.updateAppSettings(
                    settings.copyWith(autoGenerateDailyLectures: v),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    store.superModeEnabled
                        ? Icons.lock_open_rounded
                        : Icons.fingerprint_rounded,
                    color: store.superModeEnabled ? sb.proxyColor : cs.primary,
                  ),
                  title: const Text('Super Mode'),
                  subtitle: Text(
                    store.superModeEnabled
                        ? 'Unlocked • Tap to lock back to Normal Mode'
                        : 'Locked • Unlock with fingerprint or device lock',
                  ),
                  trailing: Switch(
                    value: store.superModeEnabled,
                    onChanged: (_) async {
                      final result = await store.toggleSuperMode();
                      if (!context.mounted) return;
                      if (!result.authenticated && result.message != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(result.message!)),
                        );
                      }
                    },
                  ),
                  onTap: () async {
                    final result = await store.toggleSuperMode();
                    if (!context.mounted) return;
                    if (!result.authenticated && result.message != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(result.message!)),
                      );
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.school_outlined, color: cs.primary),
                  title: const Text('Semester Management'),
                  subtitle: Text(store.activeSemester?.name ?? 'Semester'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SemesterManagementScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      Icon(Icons.picture_as_pdf_outlined, color: cs.primary),
                  title: const Text('Export Attendance Report PDF'),
                  subtitle: const Text(
                    'Semester, subject, faculty & lab summary',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    final sem = store.activeSemester;
                    if (sem == null) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PdfPreviewScreen(
                          title: '${sem.name} Report',
                          fileName: 'safebunk_attendance_report.pdf',
                          buildPdf: () =>
                              PdfExportService.generateAttendanceReportPdf(
                            semester: sem,
                            overallStats: store.overallStats,
                            summaries: store.subjectSummaries,
                            streaks: store.streaks,
                            includeProxy: store.superModeEnabled,
                            proxyByPerson: store.superModeEnabled
                                ? store.proxyHelperSummaries
                                    .map((p) => MapEntry(p.name, p.count))
                                    .toList()
                                : const [],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // 4. Timetable Management
          _SectionHeading('Timetable Management'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading:
                      Icon(Icons.calendar_view_week_outlined, color: cs.primary),
                  title: const Text('Active Timetable'),
                  subtitle: Text(
                    store.activeTimetable != null
                        ? '${store.activeTimetable!.name} (v${store.activeTimetable!.version})'
                        : 'No active timetable',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    store.setNavIndex(2);
                    Navigator.pop(context);
                  },
                ),
                if (store.timetables.length > 1) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.swap_horiz_rounded, color: cs.primary),
                    title: const Text('Switch Active Timetable'),
                    subtitle: Text(
                      '${store.timetables.length} saved timetables available',
                    ),
                    onTap: () => _showSwitchTimetableSheet(context, store),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),

          // 5. Notification Preferences
          _SectionHeading('Notification Preferences'),
          Card(
            child: ListTile(
              leading: Icon(
                Icons.notifications_active_outlined,
                color: cs.primary,
              ),
              title: const Text('Smart Notifications'),
              subtitle: Text(
                store.notificationSettings.masterEnabled
                    ? '${store.notificationSettings.personality.label} • Enabled'
                    : 'Notifications paused',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationSettingsScreen(),
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),

          // 6. Theme & Appearance
          _SectionHeading('Theme & Appearance'),
          Card(
            child: ListTile(
              leading: Icon(Icons.palette_outlined, color: cs.primary),
              title: const Text('Theme & Aesthetics'),
              subtitle: Text(themeProvider.themeId.label),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ThemeSettingsScreen(),
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),

          // 7. Backup & Synchronization
          _SectionHeading('Backup & Synchronization'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.backup_outlined, color: cs.primary),
                  title: const Text('Export Local JSON Backup'),
                  subtitle: Text(
                    settings.lastBackupAt != null
                        ? 'Last backed up ${settings.lastBackupAt}'
                        : 'Save complete offline SQLite snapshot',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () async {
                    final jsonStr = await store.exportBackupJsonString();
                    final dir = await getTemporaryDirectory();
                    final file = File('${dir.path}/safebunk_backup.json');
                    await file.writeAsString(jsonStr);
                    await Share.shareXFiles(
                      [XFile(file.path)],
                      subject: 'SafeBunk Offline Backup',
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.restore_rounded, color: cs.primary),
                  title: const Text('Restore from JSON Backup'),
                  subtitle: const Text(
                    'Import a previously exported SafeBunk backup',
                  ),
                  onTap: () async {
                    final picked = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: ['json'],
                    );
                    if (picked == null || picked.files.single.path == null) {
                      return;
                    }
                    try {
                      final raw =
                          await File(picked.files.single.path!).readAsString();
                      final map = jsonDecode(raw) as Map<String, dynamic>;
                      await store.restoreBackupFromMap(map);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Backup restored successfully.'),
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Restore failed: $e')),
                        );
                      }
                    }
                  },
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            sync.isFirebaseAvailable
                                ? Icons.cloud_done_outlined
                                : Icons.cloud_off_rounded,
                            color: sync.isFirebaseAvailable
                                ? sb.safeColor
                                : sb.mutedTextColor,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              sync.isFirebaseAvailable
                                  ? (sync.currentUser != null
                                      ? 'Signed in as ${sync.currentUser!.email}'
                                      : 'Cloud Sync ready — Sign in to enable')
                                  : 'Offline-First Mode Active (Local SQLite)',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sync.isFirebaseAvailable
                            ? 'Your data is saved locally first and synced to Firestore when online.'
                            : 'SafeBunk works 100% offline. Add google-services.json to enable Firebase sync.',
                        style:
                            TextStyle(fontSize: 12.5, color: sb.mutedTextColor),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (sync.currentUser == null)
                            FilledButton.tonal(
                              onPressed: () =>
                                  _showCloudAuthDialog(context, store),
                              child: const Text('Account Sign In'),
                            )
                          else ...[
                            FilledButton(
                              onPressed: () async {
                                final msg =
                                    await sync.pushLocalSnapshotToCloud();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(msg)),
                                  );
                                }
                              },
                              child: const Text('Sync Now'),
                            ),
                            OutlinedButton(
                              onPressed: () async {
                                final msg =
                                    await sync.pullCloudSnapshotToLocal();
                                await store.refresh();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(msg)),
                                  );
                                }
                              },
                              child: const Text('Restore Cloud'),
                            ),
                            TextButton(
                              onPressed: () async {
                                await sync.signOut();
                                await store.refresh();
                              },
                              child: const Text('Sign Out'),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // 8. About SafeBunk
          _SectionHeading('About SafeBunk'),
          Card(
            child: ListTile(
              leading: Icon(Icons.info_outline_rounded, color: cs.primary),
              title: const Text('SafeBunk v1.0.0'),
              subtitle: const Text(
                'Offline-first attendance tracker, safe-bunk calculator, and timetable manager.',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showSwitchTimetableSheet(
    BuildContext context,
    SafeBunkStore store,
  ) async {
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Switch Active Timetable',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...store.timetables.map(
                (t) => ListTile(
                  leading: Icon(
                    t.isActive
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: t.isActive ? Theme.of(ctx).colorScheme.primary : null,
                  ),
                  title: Text(t.name),
                  subtitle: Text('Version ${t.version}'),
                  onTap: () async {
                    await store.activateTimetable(t.id);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCloudAuthDialog(
    BuildContext context,
    SafeBunkStore store,
  ) async {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    bool isRegister = false;
    String? error;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(isRegister ? 'Create Cloud Account' : 'Cloud Sign In'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
              ),
              TextButton(
                onPressed: () => setDlg(() => isRegister = !isRegister),
                child: Text(
                  isRegister
                      ? 'Already have an account? Sign In'
                      : 'Need an account? Register',
                ),
              ),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final err = isRegister
                    ? await store.cloudSyncService
                        .registerWithEmail(emailCtrl.text, passCtrl.text)
                    : await store.cloudSyncService
                        .signInWithEmail(emailCtrl.text, passCtrl.text);
                if (err != null) {
                  setDlg(() => error = err);
                } else {
                  await store.refresh();
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              child: Text(isRegister ? 'Register' : 'Sign In'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;

  const _SectionHeading(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}
