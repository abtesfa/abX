
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../database/local_database.dart';

class SyncService {
  final Uuid _uuid = const Uuid();

  Future<bool> get isOnline async {
    final result = await Connectivity().checkConnectivity();

    return result.any(
      (connection) => connection != ConnectivityResult.none,
    );
  }

  Future<bool> pingServer() async {
    try {
      final response = await http
          .get(
            Uri.parse('${AppConfig.apiBaseUrl}/health'),
          )
          .timeout(const Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<int> pendingChangesCount() async {
    final db = await LocalDatabase.instance.database;

    const tables = [
      'notes',
      'vault_files',
      'tasks',
      'comments',
      'collections',
      'bookmarks',
      'folders',
      'reading_sessions',
      'vaults',
      'vault_members',
    ];

    var total = 0;

    for (final table in tables) {
      final result = await db.rawQuery(
        'SELECT COUNT(*) AS count FROM $table WHERE sync_status = ?',
        ['pending'],
      );

      total += (result.first['count'] as int?) ?? 0;
    }

    return total;
  }

  Future<String> syncStatus() async {
    final connected = await isOnline;

    if (!connected) {
      return 'Offline — changes are saved locally.';
    }

    final serverAvailable = await pingServer();

    if (!serverAvailable) {
      return 'Network available — abX server is unreachable.';
    }

    final pending = await pendingChangesCount();

    if (pending == 0) {
      return 'Server reachable — no pending local changes.';
    }

    return 'Server reachable — $pending change(s) waiting for synchronization.';
  }

  Future<String> enqueueChange({
    required String entityType,
    required String entityId,
    required String operation,
    String? payload,
  }) async {
    final db = await LocalDatabase.instance.database;
    final now = DateTime.now().toIso8601String();
    final id = _uuid.v4();

    await db.insert('sync_queue', {
      'id': id,
      'entity_type': entityType,
      'entity_id': entityId,
      'operation': operation,
      'payload': payload,
      'status': 'pending',
      'retry_count': 0,
      'last_error': null,
      'created_at': now,
      'updated_at': now,
    });

    return id;
  }

  Future<List<Map<String, Object?>>> getPendingQueue({
    int limit = 100,
  }) async {
    final db = await LocalDatabase.instance.database;

    return db.query(
      'sync_queue',
      where: "status = 'pending'",
      orderBy: 'created_at ASC',
      limit: limit,
    );
  }

  Future<void> markQueueItemSynced(String id) async {
    final db = await LocalDatabase.instance.database;

    await db.update(
      'sync_queue',
      {
        'status': 'synced',
        'updated_at': DateTime.now().toIso8601String(),
        'last_error': null,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markQueueItemFailed(
    String id,
    String error,
  ) async {
    final db = await LocalDatabase.instance.database;

    await db.rawUpdate(
      '''
      UPDATE sync_queue
      SET status = 'pending',
          retry_count = retry_count + 1,
          last_error = ?,
          updated_at = ?
      WHERE id = ?
      ''',
      [
        error,
        DateTime.now().toIso8601String(),
        id,
      ],
    );
  }
}
