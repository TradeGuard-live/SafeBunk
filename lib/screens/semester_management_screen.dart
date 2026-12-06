import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/safebunk_store.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/status_pill.dart';

class SemesterManagementScreen extends StatelessWidget {
  const SemesterManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final sb = context.sbTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Semester Management')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_semester_mgmt',
        onPressed: () => _showCreateSemesterDialog(context, store),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Semester'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: store.semesters.length,
        itemBuilder: (context, index) {
          final sem = store.semesters[index];
          final active = sem.id == store.activeSemester?.id;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.all(14),
              title: Text(
                sem.name,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                '${TimeUtils.formatDisplayDate(sem.startDate)} – ${TimeUtils.formatDisplayDate(sem.endDate)}',
                style: TextStyle(color: sb.mutedTextColor, fontSize: 12.5),
              ),
              trailing: active
                  ? StatusBadge(
                      label: 'Active',
                      color: sb.safeColor,
                      backgroundColor: sb.safeBgColor,
                    )
                  : FilledButton.tonal(
                      onPressed: () => store.activateSemester(sem.id),
                      child: const Text('Switch'),
                    ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showCreateSemesterDialog(
    BuildContext context,
    SafeBunkStore store,
  ) async {
    final nameCtrl = TextEditingController();
    DateTime start = DateTime.now();
    DateTime end = DateTime(start.year, start.month + 5, start.day);

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Create Semester'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Semester Name *',
                  hintText: 'e.g., Semester 4 (Spring 2027)',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: start,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) setDlg(() => start = picked);
                      },
                      child: Text(
                        'Start: ${TimeUtils.formatShortDate(TimeUtils.formatDateKey(start))}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: end,
                          firstDate: start,
                          lastDate: DateTime(2036),
                        );
                        if (picked != null) setDlg(() => end = picked);
                      },
                      child: Text(
                        'End: ${TimeUtils.formatShortDate(TimeUtils.formatDateKey(end))}',
                      ),
                    ),
                  ),
                ],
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
                if (nameCtrl.text.trim().isEmpty) return;
                await store.createSemester(
                  name: nameCtrl.text,
                  startDate: TimeUtils.formatDateKey(start),
                  endDate: TimeUtils.formatDateKey(end),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}
