
import 'package:uuid/uuid.dart';

import '../../../core/database/local_database.dart';
import '../domain/reading_session_model.dart';

class ReadingSessionLocalDataSource {
  final Uuid _uuid = const Uuid();

  Future<ReadingSessionModel?> getActiveSession({
    String? linkedItemId,
    String? taskId,
  }) async {
    final db = await LocalDatabase.instance.database;

    String where = "status IN ('running', 'paused')";
    final args = <Object?>[];

    if (linkedItemId != null) {
      where += ' AND linked_item_id = ?';
      args.add(linkedItemId);
    } else if (taskId != null) {
      where += ' AND task_id = ?';
      args.add(taskId);
    }

    final rows = await db.query(
      'reading_sessions',
      where: where,
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'created_at DESC',
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return ReadingSessionModel.fromMap(rows.first);
  }

  Future<String> startSession({
    String? taskId,
    String? linkedItemId,
    String? linkedItemType,
  }) async {
    if (linkedItemType != null && linkedItemId == null) {
      throw ArgumentError(
        'A linked item type requires a linked item ID.',
      );
    }
    if (taskId == null && linkedItemId == null) {
      throw ArgumentError(
        'A reading session must be linked to a task or a content item.',
      );
    }

    final db = await LocalDatabase.instance.database;
    final now = DateTime.now();
    final id = _uuid.v4();

    await db.transaction((txn) async {
      if (linkedItemId != null || taskId != null) {
        final conditions = <String>[];
        final args = <Object?>[];

        if (linkedItemId != null) {
          conditions.add('linked_item_id = ?');
          args.add(linkedItemId);
        }

        if (taskId != null) {
          conditions.add('task_id = ?');
          args.add(taskId);
        }

        final existing = await txn.query(
          'reading_sessions',
          columns: ['id'],
          where: "status = 'running' AND (${conditions.join(' OR ')})",
          whereArgs: args,
          limit: 1,
        );

        if (existing.isNotEmpty) {
          throw StateError(
            'A reading session for this task or item is already running.',
          );
        }
      }

      await txn.insert('reading_sessions', {
        'id': id,
        'task_id': taskId,
        'linked_item_id': linkedItemId,
        'linked_item_type': linkedItemType,
        'started_at': now.toIso8601String(),
        'ended_at': null,
        'duration_seconds': 0,
        'status': 'running',
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
        'sync_status': 'pending',
      });
    });

    return id;
  }

  Future<void> pauseSession(String sessionId) async {
    final db = await LocalDatabase.instance.database;
    final now = DateTime.now();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'reading_sessions',
        where: "id = ? AND status = 'running'",
        whereArgs: [sessionId],
        limit: 1,
      );

      if (rows.isEmpty) {
        throw StateError('No running reading session was found.');
      }

      final row = rows.first;
      final segmentStart =
          DateTime.parse(row['started_at'] as String);
      final accumulated =
          (row['duration_seconds'] as int?) ?? 0;

      final segmentSeconds = now
          .difference(segmentStart)
          .inSeconds
          .clamp(0, 86400 * 365);

      await txn.update(
        'reading_sessions',
        {
          'duration_seconds': accumulated + segmentSeconds,
          'status': 'paused',
          'updated_at': now.toIso8601String(),
          'sync_status': 'pending',
        },
        where: 'id = ?',
        whereArgs: [sessionId],
      );
    });
  }

  Future<void> resumeSession(String sessionId) async {
    final db = await LocalDatabase.instance.database;
    final now = DateTime.now();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'reading_sessions',
        where: "id = ? AND status = 'paused'",
        whereArgs: [sessionId],
        limit: 1,
      );

      if (rows.isEmpty) {
        throw StateError('No paused reading session was found.');
      }

      final row = rows.first;
      final linkedItemId = row['linked_item_id'] as String?;
      final taskId = row['task_id'] as String?;

      if (linkedItemId != null || taskId != null) {
        final conditions = <String>[];
        final args = <Object?>[];

        if (linkedItemId != null) {
          conditions.add('linked_item_id = ?');
          args.add(linkedItemId);
        }

        if (taskId != null) {
          conditions.add('task_id = ?');
          args.add(taskId);
        }

        final otherRunning = await txn.query(
          'reading_sessions',
          columns: ['id'],
          where: '''
            status = 'running'
            AND id != ?
            AND (${conditions.join(' OR ')})
          ''',
          whereArgs: [sessionId, ...args],
          limit: 1,
        );

        if (otherRunning.isNotEmpty) {
          throw StateError(
            'Another session for this task or item is already running.',
          );
        }
      }

      await txn.update(
        'reading_sessions',
        {
          'started_at': now.toIso8601String(),
          'status': 'running',
          'updated_at': now.toIso8601String(),
          'sync_status': 'pending',
        },
        where: 'id = ?',
        whereArgs: [sessionId],
      );
    });
  }

  Future<void> finishSession(String sessionId) async {
    final db = await LocalDatabase.instance.database;
    final now = DateTime.now();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'reading_sessions',
        where: "id = ? AND status IN ('running', 'paused')",
        whereArgs: [sessionId],
        limit: 1,
      );

      if (rows.isEmpty) {
        throw StateError('No active reading session was found.');
      }

      final row = rows.first;
      var accumulated =
          (row['duration_seconds'] as int?) ?? 0;

      if (row['status'] == 'running') {
        final segmentStart =
            DateTime.parse(row['started_at'] as String);

        accumulated += now
            .difference(segmentStart)
            .inSeconds
            .clamp(0, 86400 * 365);
      }

      await txn.update(
        'reading_sessions',
        {
          'duration_seconds': accumulated,
          'ended_at': now.toIso8601String(),
          'status': 'completed',
          'updated_at': now.toIso8601String(),
          'sync_status': 'pending',
        },
        where: 'id = ?',
        whereArgs: [sessionId],
      );
    });
  }

  Future<List<ReadingSessionModel>> getSessionsForItem(
    String linkedItemId,
  ) async {
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      'reading_sessions',
      where: 'linked_item_id = ?',
      whereArgs: [linkedItemId],
      orderBy: 'created_at DESC',
    );

    return rows.map(ReadingSessionModel.fromMap).toList();
  }

  Future<List<ReadingSessionModel>> getAllSessions() async {
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      'reading_sessions',
      orderBy: 'created_at DESC',
    );

    return rows.map(ReadingSessionModel.fromMap).toList();
  }

  Future<int> getTotalReadingSeconds(String linkedItemId) async {
    final db = await LocalDatabase.instance.database;

    final result = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(duration_seconds), 0) AS total
      FROM reading_sessions
      WHERE linked_item_id = ?
      AND status = 'completed'
      ''',
      [linkedItemId],
    );

    return (result.first['total'] as int?) ?? 0;
  }
}
