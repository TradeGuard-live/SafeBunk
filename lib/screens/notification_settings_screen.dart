import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../providers/safebunk_store.dart';
import '../services/notification_service.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  NotificationCategory _previewCategory = NotificationCategory.lowAttendance;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final settings = store.notificationSettings;
    final sb = context.sbTheme;
    final cs = context.colors;

    final preview = NotificationService.buildMessage(
      category: _previewCategory,
      personality: settings.personality,
      subjectName: 'Computer Networks',
      room: 'CR-301',
      percentage: 68.5,
      needed: 3,
      safeBunks: 2,
      streak: 7,
      pendingCount: 2,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Notifications'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await store.notificationService.requestPermissions();
              await store.notificationService.showImmediate(
                id: 99999,
                payload: preview,
                settings: settings,
                dedupKey: 'test_${DateTime.now().millisecondsSinceEpoch}',
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Preview dispatched: "${preview.title}"'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.notifications_active_outlined, size: 18),
            label: const Text('Test'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          Card(
            child: SwitchListTile(
              title: const Text(
                'Enable SafeBunk Notifications',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: const Text(
                'Master toggle with anti-spam & quiet-hours protection',
              ),
              value: settings.masterEnabled,
              onChanged: (v) => store.updateNotificationSettings(
                settings.copyWith(masterEnabled: v),
              ),
            ),
          ),

          const SizedBox(height: 16),

          Text(
            'Notification Personality',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.1,
            children: NotificationPersonality.values.map((p) {
              final selected = settings.personality == p;
              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: selected ? cs.primary : sb.cardBorderColor,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => store.updateNotificationSettings(
                    settings.copyWith(personality: p),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          p.label,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: selected ? cs.primary : cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          p.tagline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: sb.mutedTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 14),

          // Live Personality Preview Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: sb.accentSoftColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cs.primary.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'LIVE MESSAGE PREVIEW',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: cs.primary,
                      ),
                    ),
                    DropdownButton<NotificationCategory>(
                      value: _previewCategory,
                      isDense: true,
                      underline: const SizedBox.shrink(),
                      items: NotificationCategory.values
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(
                                  c.label,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _previewCategory = v);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  preview.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  preview.body,
                  style: TextStyle(color: sb.mutedTextColor, fontSize: 13),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          Text(
            'Notification Categories',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: NotificationCategory.values.map((cat) {
                final enabled = settings.categoryEnabled[cat] ?? true;
                return SwitchListTile(
                  title: Text(
                    cat.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  value: enabled,
                  onChanged: settings.masterEnabled
                      ? (v) {
                          final nextMap =
                              Map<NotificationCategory, bool>.from(
                            settings.categoryEnabled,
                          )..[cat] = v;
                          store.updateNotificationSettings(
                            settings.copyWith(categoryEnabled: nextMap),
                          );
                        }
                      : null,
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 18),

          Text(
            'Timing, Quiet Hours & Anti-Spam',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('Upcoming Lecture Lead Time'),
                  subtitle: Text(
                    'Remind ${settings.reminderMinutesBefore} minutes before class',
                  ),
                  trailing: DropdownButton<int>(
                    value: settings.reminderMinutesBefore,
                    items: [5, 10, 15, 20, 30, 45, 60]
                        .map((m) => DropdownMenuItem(
                              value: m,
                              child: Text('$m min'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        store.updateNotificationSettings(
                          settings.copyWith(reminderMinutesBefore: v),
                        );
                      }
                    },
                  ),
                ),
                SwitchListTile(
                  title: const Text('Sound'),
                  value: settings.soundEnabled,
                  onChanged: (v) => store.updateNotificationSettings(
                    settings.copyWith(soundEnabled: v),
                  ),
                ),
                SwitchListTile(
                  title: const Text('Vibration'),
                  value: settings.vibrationEnabled,
                  onChanged: (v) => store.updateNotificationSettings(
                    settings.copyWith(vibrationEnabled: v),
                  ),
                ),
                SwitchListTile(
                  title: const Text('Quiet Hours'),
                  subtitle: Text(
                    'Silence notifications ${TimeUtils.formatMinutes(settings.quietStartMinutes)} – ${TimeUtils.formatMinutes(settings.quietEndMinutes)}',
                  ),
                  value: settings.quietHoursEnabled,
                  onChanged: (v) => store.updateNotificationSettings(
                    settings.copyWith(quietHoursEnabled: v),
                  ),
                ),
                if (settings.quietHoursEnabled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay(
                                  hour: settings.quietStartMinutes ~/ 60,
                                  minute: settings.quietStartMinutes % 60,
                                ),
                              );
                              if (picked != null) {
                                await store.updateNotificationSettings(
                                  settings.copyWith(
                                    quietStartMinutes:
                                        picked.hour * 60 + picked.minute,
                                  ),
                                );
                              }
                            },
                            child: Text(
                              'Start: ${TimeUtils.formatMinutes(settings.quietStartMinutes)}',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay(
                                  hour: settings.quietEndMinutes ~/ 60,
                                  minute: settings.quietEndMinutes % 60,
                                ),
                              );
                              if (picked != null) {
                                await store.updateNotificationSettings(
                                  settings.copyWith(
                                    quietEndMinutes:
                                        picked.hour * 60 + picked.minute,
                                  ),
                                );
                              }
                            },
                            child: Text(
                              'End: ${TimeUtils.formatMinutes(settings.quietEndMinutes)}',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ListTile(
                  title: const Text('Max Daily Notifications'),
                  subtitle: Text(
                    'Cap at ${settings.maxDailyNotifications} alerts per day to avoid spam',
                  ),
                  trailing: DropdownButton<int>(
                    value: settings.maxDailyNotifications,
                    items: [3, 5, 8, 12, 20]
                        .map((n) => DropdownMenuItem(
                              value: n,
                              child: Text('$n / day'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        store.updateNotificationSettings(
                          settings.copyWith(maxDailyNotifications: v),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
