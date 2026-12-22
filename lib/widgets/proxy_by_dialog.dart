import 'package:flutter/material.dart';

import '../providers/safebunk_store.dart';
import '../theme/safebunk_theme.dart';
import '../utils/time_utils.dart';

/// Prompts the user (in Super Mode only) to enter or pick the name of the
/// person who did a proxy. Returns `null` if cancelled, or the trimmed name
/// (possibly empty if skipped).
class ProxyByDialog {
  static Future<String?> show(
    BuildContext context,
    SafeBunkStore store, {
    String initialName = '',
    String title = 'Who did this proxy?',
  }) async {
    final controller = TextEditingController(text: initialName);
    final suggestions = store.knownProxyNames;

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Person Name (Optional)',
                    hintText: 'e.g., Rahul',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                if (suggestions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Quick pick',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ctx.sbTheme.mutedTextColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: suggestions.map((name) {
                      final selected = controller.text.trim().toLowerCase() ==
                          name.toLowerCase();
                      return ActionChip(
                        label: Text(name),
                        backgroundColor:
                            selected ? ctx.sbTheme.proxyBgColor : null,
                        onPressed: () {
                          controller.text = name;
                          controller.selection = TextSelection.collapsed(
                            offset: name.length,
                          );
                          setDlg(() {});
                        },
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return result;
  }

  /// Displays all lectures covered by a specific person (Super Mode only).
  static Future<void> showHelperLecturesSheet(
    BuildContext context,
    ProxyHelperSummary summary,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final sb = ctx.sbTheme;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.72,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: sb.proxyBgColor,
                        child: Icon(
                          Icons.how_to_reg_rounded,
                          color: sb.proxyColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              summary.name,
                              style: Theme.of(ctx)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '${summary.count} proxy lecture${summary.count == 1 ? '' : 's'}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: sb.mutedTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...summary.lectures.map((item) {
                    final lec = item.lecture;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      title: Text(
                        item.displaySubjectName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${TimeUtils.formatDisplayDate(lec.date)} • ${TimeUtils.formatTimeRange(lec.startTimeMinutes, lec.endTimeMinutes)} • ${item.displayFacultyName}',
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
