import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/notifications/notification_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';
import '../../../shared/widgets/reading_session_controls.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../content/presentation/content_detail_screen.dart';
import '../data/task_local_data_source.dart';
import '../domain/task_model.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({
    super.key,
    this.initialCategory = 'All',
  });

  final String initialCategory;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final TaskLocalDataSource _dataSource = TaskLocalDataSource();

  late Future<List<TaskModel>> _tasksFuture;
  late String _selectedCategory;

  final List<String> _categories = [
    'All',
    'Today',
    'Upcoming',
    'Completed',
  ];

  @override
  void initState() {
    super.initState();

    _selectedCategory = widget.initialCategory;
    _refreshTasks();
  }

  void _refreshTasks() {
    _tasksFuture = _dataSource.getTasks();
  }

  // ---------------------------------------------------------
  // TASK FILTERING
  // ---------------------------------------------------------

  List<TaskModel> _filterTasks(List<TaskModel> tasks) {
    final now = DateTime.now();

    final todayStart = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final tomorrowStart = todayStart.add(
      const Duration(days: 1),
    );

    switch (_selectedCategory) {
      case 'Today':
        return tasks.where((task) {
          if (task.completed || task.dueAt == null) {
            return false;
          }

          final dueAt = task.dueAt!;

          return !dueAt.isBefore(todayStart) && dueAt.isBefore(tomorrowStart);
        }).toList();

      case 'Upcoming':
        return tasks.where((task) {
          if (task.completed || task.dueAt == null) {
            return false;
          }

          return !task.dueAt!.isBefore(tomorrowStart);
        }).toList();

      case 'Completed':
        return tasks.where((task) => task.completed).toList();

      default:
        return tasks;
    }
  }

  // ---------------------------------------------------------
  // CATEGORY FILTER UI
  // ---------------------------------------------------------

  Widget _buildCategoryFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categories.map((category) {
          final selected = _selectedCategory == category;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(category),
              selected: selected,
              selectedColor: AppColors.paleCoral,
              backgroundColor: AppColors.surfaceAlt,
              side: BorderSide(
                color: selected ? AppColors.coral : AppColors.border,
              ),
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                color: selected ? AppColors.coral : AppColors.ink,
              ),
              onSelected: (_) {
                setState(() {
                  _selectedCategory = category;
                });
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  // ---------------------------------------------------------
  // ADD TASK
  // ---------------------------------------------------------

  Future<void> _addTask() async {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();

    DateTime dueAt = DateTime.now().add(
      const Duration(hours: 1),
    );

    int leadMinutes = 10;
    int estimatedMinutes = 30;
    String priority = 'normal';
    String? validationError;

    final draft = await showDialog<_TaskDraft>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: 540,
                  maxHeight: 760,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.ink.withValues(alpha: 0.12),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // HEADER
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: AppColors.coral.withValues(alpha: 0.08),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.coral,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: const Icon(
                              Icons.add_task_rounded,
                              color: Colors.white,
                              size: 25,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Create a task',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Organize your work and stay on track',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            onPressed: () {
                              Navigator.pop(dialogContext);
                            },
                            icon: Icon(
                              Icons.close_rounded,
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // FORM CONTENT
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          22,
                          20,
                          22,
                          12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _TaskFormSectionTitle(
                              title: 'Task information',
                              subtitle: 'What do you need to accomplish?',
                              icon: Icons.edit_note_rounded,
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: titleController,
                              autofocus: true,
                              style: const TextStyle(fontSize: 14),
                              decoration: _taskInputDecoration(
                                label: 'Task title',
                                hint: 'e.g. Finish project documentation',
                                icon: Icons.task_alt_rounded,
                              ),
                              onChanged: (_) {
                                if (validationError != null) {
                                  setDialogState(() {
                                    validationError = null;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: descriptionController,
                              maxLines: 3,
                              minLines: 2,
                              style: const TextStyle(fontSize: 13),
                              decoration: _taskInputDecoration(
                                label: 'Description',
                                hint: 'Add some details (optional)',
                                icon: Icons.notes_rounded,
                              ),
                            ),
                            const SizedBox(height: 24),
                            const _TaskFormSectionTitle(
                              title: 'Schedule',
                              subtitle: 'Choose when this task is due',
                              icon: Icons.calendar_month_rounded,
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: _TaskDateTimeCard(
                                    icon: Icons.calendar_today_rounded,
                                    label: 'Due date',
                                    value:
                                        '${dueAt.day.toString().padLeft(2, '0')}/'
                                        '${dueAt.month.toString().padLeft(2, '0')}/'
                                        '${dueAt.year}',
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
                                        final now = DateTime.now();

                                        var selectedDueAt = DateTime(
                                          selected.year,
                                          selected.month,
                                          selected.day,
                                          dueAt.hour,
                                          dueAt.minute,
                                        );

                                        // If today's preserved time has passed, choose one hour from now.
                                        if (!selectedDueAt.isAfter(now)) {
                                          selectedDueAt = now.add(const Duration(hours: 1));
                                        }

                                        setDialogState(() {
                                          dueAt = selectedDueAt;
                                          validationError = null;
                                        });
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _TaskDateTimeCard(
                                    icon: Icons.access_time_rounded,
                                    label: 'Due time',
                                    value: TimeOfDay.fromDateTime(
                                      dueAt,
                                    ).format(dialogContext),
                                    onTap: () async {
                                      final selected = await showTimePicker(
                                        context: dialogContext,
                                        initialTime:
                                            TimeOfDay.fromDateTime(dueAt),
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
                                          validationError = null;
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            const _TaskFormSectionTitle(
                              title: 'Task settings',
                              subtitle: 'Set priority and time requirements',
                              icon: Icons.tune_rounded,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Priority',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 9),
                            Row(
                              children: [
                                _TaskPriorityOption(
                                  label: 'Low',
                                  value: 'low',
                                  color: AppColors.success,
                                  selected: priority == 'low',
                                  onTap: () {
                                    setDialogState(() {
                                      priority = 'low';
                                    });
                                  },
                                ),
                                const SizedBox(width: 8),
                                _TaskPriorityOption(
                                  label: 'Normal',
                                  value: 'normal',
                                  color: AppColors.info,
                                  selected: priority == 'normal',
                                  onTap: () {
                                    setDialogState(() {
                                      priority = 'normal';
                                    });
                                  },
                                ),
                                const SizedBox(width: 8),
                                _TaskPriorityOption(
                                  label: 'High',
                                  value: 'high',
                                  color: AppColors.danger,
                                  selected: priority == 'high',
                                  onTap: () {
                                    setDialogState(() {
                                      priority = 'high';
                                    });
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            DropdownButtonFormField<int>(
                              initialValue: estimatedMinutes,
                              isExpanded: true,
                              decoration: _taskInputDecoration(
                                label: 'Estimated duration',
                                icon: Icons.hourglass_bottom_rounded,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 15,
                                  child: Text('15 minutes'),
                                ),
                                DropdownMenuItem(
                                  value: 30,
                                  child: Text('30 minutes'),
                                ),
                                DropdownMenuItem(
                                  value: 60,
                                  child: Text('1 hour'),
                                ),
                                DropdownMenuItem(
                                  value: 90,
                                  child: Text('1.5 hours'),
                                ),
                                DropdownMenuItem(
                                  value: 120,
                                  child: Text('2 hours'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    estimatedMinutes = value;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<int>(
                              initialValue: leadMinutes,
                              isExpanded: true,
                              decoration: _taskInputDecoration(
                                label: 'Reminder',
                                icon: Icons.notifications_active_outlined,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 0,
                                  child: Text('At due time'),
                                ),
                                DropdownMenuItem(
                                  value: 5,
                                  child: Text('5 minutes before'),
                                ),
                                DropdownMenuItem(
                                  value: 10,
                                  child: Text('10 minutes before'),
                                ),
                                DropdownMenuItem(
                                  value: 30,
                                  child: Text('30 minutes before'),
                                ),
                                DropdownMenuItem(
                                  value: 60,
                                  child: Text('1 hour before'),
                                ),
                                DropdownMenuItem(
                                  value: 1440,
                                  child: Text('1 day before'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    leadMinutes = value;
                                  });
                                }
                              },
                            ),
                            if (validationError != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.danger.withValues(
                                    alpha: 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      color: AppColors.danger,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        validationError!,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.danger,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // FOOTER BUTTONS
                    Container(
                      padding: const EdgeInsets.fromLTRB(
                        22,
                        14,
                        22,
                        20,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: AppColors.border,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.pop(dialogContext);
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.ink,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                side: BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              onPressed: () {
                                final title = titleController.text.trim();

                                if (title.isEmpty) {
                                  setDialogState(() {
                                    validationError =
                                        'Please enter a task title.';
                                  });
                                  return;
                                }

                                if (!dueAt.isAfter(DateTime.now())) {
                                  setDialogState(() {
                                    validationError =
                                        'Please select a future date and time.';
                                  });
                                  return;
                                }

                                Navigator.pop(
                                  dialogContext,
                                  _TaskDraft(
                                    title: title,
                                    description:
                                        descriptionController.text.trim(),
                                    dueAt: dueAt,
                                    leadMinutes: leadMinutes,
                                    priority: priority,
                                    estimatedMinutes: estimatedMinutes,
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.add_task_rounded,
                                size: 18,
                              ),
                              label: const Text(
                                'Create task',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.coral,
                                foregroundColor: AppColors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();

    if (!mounted || draft == null) return;

    final notificationAt = draft.dueAt.subtract(
      Duration(minutes: draft.leadMinutes),
    );

    final shouldCreateReminder = notificationAt.isAfter(DateTime.now());

    final notificationId = DateTime.now().microsecondsSinceEpoch.remainder(
          2147483647,
        );

    try {
      await _dataSource.createTask(
        title: draft.title,
        description: draft.description.isEmpty ? null : draft.description,
        dueAt: draft.dueAt,
        priority: draft.priority,
        estimatedDurationMinutes: draft.estimatedMinutes,
        notificationAt: shouldCreateReminder ? notificationAt : null,
        leadMinutes: draft.leadMinutes,
        notificationId: shouldCreateReminder ? notificationId : null,
      );

      var notificationScheduled = false;

      if (shouldCreateReminder && Platform.isAndroid) {
        try {
          await NotificationService.instance.schedule(
            notificationId,
            draft.title,
            'Your abX task is due soon.',
            notificationAt,
          );

          notificationScheduled = true;
        } catch (error) {
          // Keep the reminder enabled in SQLite. Sync will retry scheduling
          // when the app next reaches the server or the user retries sync.
          debugPrint('Notification scheduling failed: $error');
        }
      }

      if (!mounted) return;

      setState(_refreshTasks);

      final message = !shouldCreateReminder
          ? 'Task saved. Its reminder time has already passed.'
          : notificationScheduled
              ? 'Task saved and reminder scheduled.'
              : Platform.isAndroid
                  ? 'Task saved. The reminder is stored and will be retried when available.'
                  : 'Task saved. Scheduled notifications are currently supported on Android only.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (error) {
      debugPrint('Task creation failed: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save task: $error')),
      );
    }
  }

  // ---------------------------------------------------------
  // COMPLETE / UNCOMPLETE TASK
  // ---------------------------------------------------------

  Future<void> _toggleTask(
    TaskModel task,
    bool completed,
  ) async {
    final notificationIds = await _dataSource.setCompleted(
      task.id,
      completed,
    );

    for (final id in notificationIds) {
      await NotificationService.instance.cancel(id);
    }

    if (!mounted) return;

    setState(_refreshTasks);
  }

  // ---------------------------------------------------------
  // DELETE TASK
  // ---------------------------------------------------------

  Future<void> _deleteTask(TaskModel task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('Delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context, true);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final notificationIds = await _dataSource.deleteTask(task.id);

    for (final id in notificationIds) {
      await NotificationService.instance.cancel(id);
    }

    if (!mounted) return;

    setState(_refreshTasks);
  }

  // ---------------------------------------------------------
  // READING TIMER
  // ---------------------------------------------------------

  Future<void> _showReadingTimer(TaskModel task) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: ReadingSessionControls(
            taskId: task.id,
            linkedItemId: task.linkedItemId,
            linkedItemType: task.linkedItemType,
          ),
        ),
      ),
    );

    if (mounted) {
      setState(_refreshTasks);
    }
  }

  // ---------------------------------------------------------
  // OPEN LINKED CONTENT
  // ---------------------------------------------------------

  Future<void> _openLinkedContent(TaskModel task) async {
    if (task.linkedItemId == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ContentDetailScreen(
          itemId: task.linkedItemId!,
          itemType: task.linkedItemType ?? 'document',
        ),
      ),
    );

    if (mounted) {
      setState(_refreshTasks);
    }
  }

  // ---------------------------------------------------------
  // EMPTY STATE
  // ---------------------------------------------------------

  Widget _buildEmptyState() {
    String message;

    switch (_selectedCategory) {
      case 'Today':
        message = 'You have no tasks due today.';
        break;
      case 'Upcoming':
        message = 'You have no upcoming tasks.';
        break;
      case 'Completed':
        message = 'You have not completed any tasks yet.';
        break;
      default:
        message = 'Tasks matching this category will appear here.';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 45),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.task_alt_rounded,
              size: 48,
              color: AppColors.secondary,
            ),
            const SizedBox(height: 12),
            Text(
              'No $_selectedCategory tasks',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // MAIN SCREEN
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AbxAppBar(
        title: 'To-Do',
        subtitle: 'Plan and track your tasks',
        action: IconButton(
          tooltip: 'Refresh tasks',
          onPressed: () {
            setState(_refreshTasks);
          },
          icon: Icon(
            Icons.refresh,
            color: AppColors.ink,
          ),
        ),
      ),
      floatingActionButton: AccentActionButton(
        label: 'Add task',
        icon: Icons.add,
        onPressed: _addTask,
      ),
      body: FutureBuilder<List<TaskModel>>(
        future: _tasksFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Could not load tasks: ${snapshot.error}',
              ),
            );
          }

          final allTasks = snapshot.data ?? [];

          final tasks = _filterTasks(allTasks);

          final pending = allTasks.where((task) => !task.completed).length;

          final completed = allTasks.where((task) => task.completed).length;

          return RefreshIndicator(
            onRefresh: () async {
              final future = _dataSource.getTasks();

              setState(() {
                _tasksFuture = future;
              });

              await future;
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                16,
                12,
                16,
                100,
              ),
              children: [
                // CATEGORY FILTERS
                _buildCategoryFilters(),

                const SizedBox(height: 16),

                // TASK SUMMARY
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Expanded(
                          child: _TaskSummary(
                            label: 'Remaining',
                            count: pending,
                            icon: Icons.pending_actions,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 48,
                          color: AppColors.border,
                        ),
                        Expanded(
                          child: _TaskSummary(
                            label: 'Completed',
                            count: completed,
                            icon: Icons.task_alt,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // TASK LIST TITLE
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Your tasks',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      '${tasks.length} tasks',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // EMPTY DATABASE: SHOW SAMPLE PREVIEW
                if (allTasks.isEmpty && _selectedCategory == 'All')
                  const _TaskSamplePreview()

                // NO TASKS IN SELECTED CATEGORY
                else if (tasks.isEmpty)
                  _buildEmptyState()

                // DISPLAY FILTERED TASKS
                else
                  ...tasks.map(
                    (task) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _TaskCard(
                        task: task,
                        onChanged: (value) {
                          _toggleTask(task, value);
                        },
                        onDelete: () {
                          _deleteTask(task);
                        },
                        onTimer: () {
                          _showReadingTimer(task);
                        },
                        onOpenContent: task.linkedItemId == null
                            ? null
                            : () {
                                _openLinkedContent(task);
                              },
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

InputDecoration _taskInputDecoration({
  required String label,
  String? hint,
  required IconData icon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(
      icon,
      size: 19,
      color: AppColors.secondary,
    ),
    filled: true,
    fillColor: AppColors.ink.withValues(alpha: 0.025),
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 14,
      vertical: 15,
    ),
    labelStyle: TextStyle(
      fontSize: 12,
      color: AppColors.secondary,
    ),
    hintStyle: TextStyle(
      fontSize: 12,
      color: AppColors.secondary,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(
        color: AppColors.coral,
        width: 1.5,
      ),
    ),
  );
}

class _TaskFormSectionTitle extends StatelessWidget {
  const _TaskFormSectionTitle({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 35,
          height: 35,
          decoration: BoxDecoration(
            color: AppColors.coral.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            size: 19,
            color: AppColors.coral,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TaskDateTimeCard extends StatelessWidget {
  const _TaskDateTimeCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.ink.withValues(alpha: 0.025),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: AppColors.coral,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 17,
                  color: AppColors.secondary,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskPriorityOption extends StatelessWidget {
  const _TaskPriorityOption({
    required this.label,
    required this.value,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(
            vertical: 12,
            horizontal: 5,
          ),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.10)
                : AppColors.ink.withValues(alpha: 0.025),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : AppColors.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    color: selected ? color : AppColors.ink,
                  ),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 3),
                Icon(
                  Icons.check_circle,
                  size: 13,
                  color: color,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================
// TASK SUMMARY
// =============================================================

class _TaskSummary extends StatelessWidget {
  const _TaskSummary({
    required this.label,
    required this.count,
    required this.icon,
  });

  final String label;
  final int count;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          icon,
          color: AppColors.coral,
          size: 25,
        ),
        const SizedBox(height: 6),
        Text(
          '$count',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: AppColors.secondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

// =============================================================
// TASK CARD
// =============================================================

class _TaskCard extends StatefulWidget {
  const _TaskCard({
    required this.task,
    required this.onChanged,
    required this.onDelete,
    required this.onTimer,
    this.onOpenContent,
  });

  final TaskModel task;
  final ValueChanged<bool> onChanged;
  final VoidCallback onDelete;
  final VoidCallback onTimer;
  final VoidCallback? onOpenContent;

  @override
  State<_TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<_TaskCard> {
  bool _hovered = false;

  Color get _priorityColor {
    return switch (widget.task.priority) {
      'high' => AppColors.danger,
      'low' => AppColors.success,
      _ => AppColors.info,
    };
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;

    return MouseRegion(
      onEnter: (_) {
        if (mounted) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (mounted) setState(() => _hovered = false);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _hovered ? AppColors.coralBorder : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(
                alpha: _hovered ? 0.09 : 0.025,
              ),
              blurRadius: _hovered ? 15 : 5,
              offset: Offset(
                0,
                _hovered ? 6 : 2,
              ),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
          child: Row(
            children: [
              Checkbox(
                value: task.completed,
                activeColor: AppColors.coral,
                onChanged: (value) {
                  if (value != null) {
                    widget.onChanged(value);
                  }
                },
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        decoration:
                            task.completed ? TextDecoration.lineThrough : null,
                        color: task.completed
                            ? AppColors.secondary
                            : AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 7,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          task.priority.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: _priorityColor,
                          ),
                        ),
                        if (task.estimatedDurationMinutes != null)
                          Text(
                            '${task.estimatedDurationMinutes} min estimate',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.secondary,
                            ),
                          ),
                      ],
                    ),
                    if (task.dueAt != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        '${task.dueAt!.day}/${task.dueAt!.month}/${task.dueAt!.year} · '
                        '${TimeOfDay.fromDateTime(task.dueAt!).format(context)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                    if (task.linkedItemId != null) ...[
                      const SizedBox(height: 5),
                      InkWell(
                        onTap: widget.onOpenContent,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.link,
                              size: 14,
                              color: AppColors.coral,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Open linked ${task.linkedItemType ?? 'item'}',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.coral,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Reading timer',
                    onPressed: widget.onTimer,
                    icon: Icon(
                      Icons.timer_outlined,
                      color: AppColors.coral,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete task',
                    onPressed: widget.onDelete,
                    icon: Icon(
                      Icons.delete_outline,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================
// TASK DRAFT
// =============================================================

class _TaskDraft {
  const _TaskDraft({
    required this.title,
    required this.description,
    required this.dueAt,
    required this.leadMinutes,
    required this.priority,
    required this.estimatedMinutes,
  });

  final String title;
  final String description;
  final DateTime dueAt;
  final int leadMinutes;
  final String priority;
  final int estimatedMinutes;
}

// =============================================================
// SAMPLE PREVIEW (shown when there are no tasks yet)
// =============================================================

class _TaskSamplePreview extends StatelessWidget {
  const _TaskSamplePreview();

  static const _items = <(String, String, IconData, Color)>[
    (
      'Finish AI integration',
      'Today • 9:00 PM • High priority',
      Icons.flag_rounded,
      Color(0xFFE45C55),
    ),
    (
      'Update documentation',
      'Today • 7:00 PM • Medium priority',
      Icons.description_rounded,
      Color(0xFFF47750),
    ),
    (
      'Plan next release',
      'Tomorrow • Low priority',
      Icons.event_note_rounded,
      Color(0xFF08B6A5),
    ),
    (
      'Design review',
      'Friday • 10:00 AM',
      Icons.design_services_rounded,
      Color(0xFF8952B9),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sample tasks to preview your planner',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.secondary,
          ),
        ),
        const SizedBox(height: 10),
        for (final item in _items)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(item.$3, color: item.$4),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.$1,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.$2,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}