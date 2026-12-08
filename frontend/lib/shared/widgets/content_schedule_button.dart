
import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/notifications/notification_service.dart';
import '../../features/tasks/data/task_local_data_source.dart';

class ContentScheduleButton extends StatelessWidget {
  const ContentScheduleButton({
    super.key,
    required this.itemId,
    required this.itemType,
    required this.itemTitle,
    this.vaultId,
  });

  final String itemId;
  final String itemType;
  final String itemTitle;
  final String? vaultId;

  Future<void> _schedule(BuildContext context) async {
    final titleController = TextEditingController(
      text: 'Review: $itemTitle',
    );

    DateTime dueAt = DateTime.now().add(const Duration(hours: 1));
    int leadMinutes = 10;

    final result = await showDialog<_ScheduleDraft>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Schedule this content'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Task title',
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_month),
                  title: const Text('Due date'),
                  subtitle: Text(
                    '${dueAt.day}/${dueAt.month}/${dueAt.year}',
                  ),
                  onTap: () async {
                    final selected = await showDatePicker(
                      context: dialogContext,
                      initialDate: dueAt,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(
                        const Duration(days: 3650),
                      ),
                    );

                    if (selected != null) {
                      setDialogState(() {
                        dueAt = DateTime(
                          selected.year,
                          selected.month,
                          selected.day,
                          dueAt.hour,
                          dueAt.minute,
                        );
                      });
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: const Text('Due time'),
                  subtitle: Text(
                    TimeOfDay.fromDateTime(dueAt).format(context),
                  ),
                  onTap: () async {
                    final selected = await showTimePicker(
                      context: dialogContext,
                      initialTime: TimeOfDay.fromDateTime(dueAt),
                    );

                    if (selected != null) {
                      setDialogState(() {
                        dueAt = DateTime(
                          dueAt.year,
                          dueAt.month,
                          dueAt.day,
                          selected.hour,
                          selected.minute,
                        );
                      });
                    }
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: leadMinutes,
                  decoration: const InputDecoration(
                    labelText: 'Remind me before',
                  ),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('At due time')),
                    DropdownMenuItem(value: 5, child: Text('5 minutes')),
                    DropdownMenuItem(value: 10, child: Text('10 minutes')),
                    DropdownMenuItem(value: 30, child: Text('30 minutes')),
                    DropdownMenuItem(value: 60, child: Text('1 hour')),
                    DropdownMenuItem(value: 1440, child: Text('1 day')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => leadMinutes = value);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final title = titleController.text.trim();

                if (title.isEmpty ||
                    !dueAt.isAfter(DateTime.now())) {
                  return;
                }

                Navigator.pop(
                  dialogContext,
                  _ScheduleDraft(
                    title: title,
                    dueAt: dueAt,
                    leadMinutes: leadMinutes,
                  ),
                );
              },
              child: const Text('Create task'),
            ),
          ],
        ),
      ),
    );

    titleController.dispose();

    if (result == null) return;

    final notificationAt = result.dueAt.subtract(
      Duration(minutes: result.leadMinutes),
    );

    final shouldCreateReminder =
        notificationAt.isAfter(DateTime.now());

    final notificationId =
        DateTime.now().microsecondsSinceEpoch.remainder(2147483647);

    final source = TaskLocalDataSource();

    try {
      await source.createTask(
        title: result.title,
        dueAt: result.dueAt,
        linkedItemId: itemId,
        linkedItemType: itemType,
        vaultId: vaultId,
        notificationAt:
            shouldCreateReminder ? notificationAt : null,
        leadMinutes: result.leadMinutes,
        notificationId:
            shouldCreateReminder ? notificationId : null,
      );

      var reminderScheduled = false;

      if (shouldCreateReminder && Platform.isAndroid) {
        try {
          await NotificationService.instance.schedule(
            notificationId,
            'abX reminder',
            result.title,
            notificationAt,
          );

          reminderScheduled = true;
        } catch (_) {
          await source.disableReminder(notificationId);
        }
      } else if (shouldCreateReminder) {
        await source.disableReminder(notificationId);
      }

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !shouldCreateReminder
                ? 'Task created. Its reminder time has passed.'
                : reminderScheduled
                    ? 'Task created and reminder scheduled.'
                    : 'Task created. External notifications are not available on this device.',
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create task: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => _schedule(context),
      icon: const Icon(Icons.calendar_month),
      label: const Text('Add to To-Do'),
    );
  }
}

class _ScheduleDraft {
  const _ScheduleDraft({
    required this.title,
    required this.dueAt,
    required this.leadMinutes,
  });

  final String title;
  final DateTime dueAt;
  final int leadMinutes;
}
