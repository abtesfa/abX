
import 'package:uuid/uuid.dart';

import '../../../core/database/local_database.dart';
import '../domain/task_model.dart';

class TaskLocalDataSource {
  final Uuid _uuid = const Uuid();

  Future<List<TaskModel>> getTasks({
    bool includeCompleted = true,
    String? vaultId,
  }) async {
    final db = await LocalDatabase.instance.database;

    String where = includeCompleted
        ? 'is_deleted = 0'
        : 'is_deleted = 0 AND completed = 0';

    final args = <Object?>[];

    if (vaultId != null) {
      where += ' AND vault_id = ?';
      args.add(vaultId);
    }

    final rows = await db.query(
      'tasks',
      where: where,
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'completed ASC, due_at ASC, created_at DESC',
    );

    return rows.map(TaskModel.fromMap).toList();
  }

  Future<List<TaskModel>> getTasksForItem(String itemId) async {
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      'tasks',
      where: 'linked_item_id = ? AND is_deleted = 0',
      whereArgs: [itemId],
      orderBy: 'due_at ASC',
    );

    return rows.map(TaskModel.fromMap).toList();
  }

  Future<String> createTask({
    required String title,
    String? description,
    DateTime? dueAt,
    String? linkedItemId,
    String? linkedItemType,
    String? vaultId,
    String priority = 'normal',
    int? estimatedDurationMinutes,
    DateTime? notificationAt,
    int leadMinutes = 10,
    int? notificationId,
  }) async {
    final db = await LocalDatabase.instance.database;

    final now = DateTime.now();
    final taskId = _uuid.v4();

    await db.transaction((txn) async {
      await txn.insert('tasks', {
        'id': taskId,
        'title': title,
        'description': description,
        'due_at': dueAt?.toIso8601String(),
        'completed': 0,
        'linked_item_id': linkedItemId,
        'linked_item_type': linkedItemType,
        'vault_id': vaultId,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
        'priority': priority,
        'estimated_duration_minutes': estimatedDurationMinutes,
        'is_deleted': 0,
        'sync_status': 'pending',
      });

      if (notificationAt != null && notificationId != null) {
        await txn.insert('reminders', {
          'id': _uuid.v4(),
          'task_id': taskId,
          'scheduled_at': notificationAt.toIso8601String(),
          'notification_id': notificationId,
          'enabled': 1,
          'lead_minutes': leadMinutes,
          'updated_at': now.toIso8601String(),
          'sync_status': 'pending',
        });
      }
    });

    return taskId;
  }

  Future<void> updateTask({
    required String taskId,
    required String title,
    String? description,
    DateTime? dueAt,
    String priority = 'normal',
    int? estimatedDurationMinutes,
  }) async {
    final db = await LocalDatabase.instance.database;

    await db.update(
      'tasks',
      {
        'title': title,
        'description': description,
        'due_at': dueAt?.toIso8601String(),
        'priority': priority,
        'estimated_duration_minutes': estimatedDurationMinutes,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ? AND is_deleted = 0',
      whereArgs: [taskId],
    );
  }

  Future<List<int>> setCompleted(
    String taskId,
    bool completed,
  ) async {
    final db = await LocalDatabase.instance.database;

    return db.transaction((txn) async {
      final now = DateTime.now().toIso8601String();

      await txn.update(
        'tasks',
        {
          'completed': completed ? 1 : 0,
          'updated_at': now,
          'sync_status': 'pending',
        },
        where: 'id = ?',
        whereArgs: [taskId],
      );

      if (!completed) return <int>[];

      final reminders = await txn.query(
        'reminders',
        columns: ['notification_id'],
        where: 'task_id = ? AND enabled = 1',
        whereArgs: [taskId],
      );

      await txn.update(
        'reminders',
        {
          'enabled': 0,
          'updated_at': now,
          'sync_status': 'pending',
        },
        where: 'task_id = ?',
        whereArgs: [taskId],
      );

      return reminders
          .map((row) => row['notification_id'] as int)
          .toList();
    });
  }

  Future<void> disableReminder(int notificationId) async {
    final db = await LocalDatabase.instance.database;
    final now = DateTime.now().toIso8601String();

    await db.update(
      'reminders',
      {
        'enabled': 0,
        'updated_at': now,
        'sync_status': 'pending',
      },
      where: 'notification_id = ?',
      whereArgs: [notificationId],
    );
  }

  Future<List<int>> deleteTask(String taskId) async {
    final db = await LocalDatabase.instance.database;

    return db.transaction((txn) async {
      final reminders = await txn.query(
        'reminders',
        columns: ['notification_id'],
        where: 'task_id = ? AND enabled = 1',
        whereArgs: [taskId],
      );

      final now = DateTime.now().toIso8601String();

      await txn.update(
        'tasks',
        {
          'is_deleted': 1,
          'updated_at': now,
          'sync_status': 'pending',
        },
        where: 'id = ?',
        whereArgs: [taskId],
      );

      await txn.update(
        'reminders',
        {
          'enabled': 0,
          'updated_at': now,
          'sync_status': 'pending',
        },
        where: 'task_id = ?',
        whereArgs: [taskId],
      );

      return reminders
          .map((row) => row['notification_id'] as int)
          .toList();
    });
  }
}
