import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../database/local_database.dart';

class SyncReport {
  const SyncReport({required this.uploaded, required this.downloaded});

  final int uploaded;
  final int downloaded;
}

class SyncService {
  static const _tokenKey = 'abx_access_token';
  final Uuid _uuid = const Uuid();
  static bool _syncing = false;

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
      'bookmarks',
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

  Future<SyncReport> syncAll() async {
    if (_syncing) return const SyncReport(uploaded: 0, downloaded: 0);
    _syncing = true;

    try {
      if (!await isOnline || !await pingServer()) {
        throw Exception(
            'The server is unavailable. Changes remain saved locally.');
      }

      final preferences = await SharedPreferences.getInstance();
      final token = preferences.getString(_tokenKey);
      if (token == null || token.isEmpty) {
        throw Exception('Sign in before syncing your vault.');
      }

      var uploaded = 0;
      uploaded += await _pushRows('notes', 'notes/sync', token, _notePayload);
      uploaded += await _pushRows('tasks', 'tasks/sync', token, _taskPayload);
      uploaded += await _pushRows(
        'bookmarks',
        'bookmarks/sync',
        token,
        _bookmarkPayload,
      );
      uploaded += await _pushFiles(token);
      uploaded += await _pushRows(
        'comments',
        'comments/sync',
        token,
        _commentPayload,
      );

      var downloaded = 0;
      downloaded += await _pullRows(
        'notes',
        'notes/sync',
        token,
        _noteFromRemote,
      );
      downloaded += await _pullRows(
        'tasks',
        'tasks/sync',
        token,
        _taskFromRemote,
      );
      downloaded += await _pullRows(
        'bookmarks',
        'bookmarks/sync',
        token,
        _bookmarkFromRemote,
      );
      downloaded += await _pullFiles(token);
      downloaded += await _pullRows(
        'comments',
        'comments/sync',
        token,
        _commentFromRemote,
      );

      return SyncReport(uploaded: uploaded, downloaded: downloaded);
    } finally {
      _syncing = false;
    }
  }

  Future<int> _pushRows(
    String table,
    String endpoint,
    String token,
    Map<String, Object?> Function(Map<String, Object?>) toPayload,
  ) async {
    final db = await LocalDatabase.instance.database;
    final pending = await db.query(
      table,
      where: "sync_status = 'pending'",
      orderBy: 'updated_at ASC',
    );
    var uploaded = 0;

    for (final row in pending) {
      final response = await http
          .post(
            Uri.parse('${AppConfig.apiBaseUrl}/$endpoint'),
            headers: _jsonHeaders(token),
            body: jsonEncode(toPayload(row)),
          )
          .timeout(const Duration(seconds: 30));
      _requireSuccess(response, endpoint);
      await db.update(
        table,
        {'sync_status': 'synced'},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
      uploaded++;
    }

    return uploaded;
  }

  Future<int> _pushFiles(String token) async {
    final db = await LocalDatabase.instance.database;
    final pending = await db.query(
      'vault_files',
      where: "sync_status = 'pending'",
      orderBy: 'updated_at ASC',
    );
    var uploaded = 0;

    for (final row in pending) {
      final name = '${row['name'] ?? 'Untitled'}';
      final path = '${row['path'] ?? ''}';
      final metadata = {
        'id': row['id'],
        'itemType': row['category'] ?? 'document',
        'title': name,
        'fileName': name,
        'mimeType': row['mime_type'],
        'sizeBytes': row['size_bytes'] ?? 0,
        'folderId': row['folder_id'],
        'vaultId': row['vault_id'],
        'subcategory': row['subcategory'],
        'description': row['description'],
        'favorite': _asBool(row['is_favorite']),
        'deleted': _asBool(row['is_deleted']),
        'createdAt': row['created_at'] ?? row['updated_at'],
        'updatedAt': row['updated_at'] ?? DateTime.now().toIso8601String(),
      };

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConfig.apiBaseUrl}/files/sync'),
      )..headers['Authorization'] = 'Bearer $token';
      request.files.add(
        http.MultipartFile.fromString(
          'metadata',
          jsonEncode(metadata),
          contentType: MediaType('application', 'json'),
        ),
      );

      if (path.isNotEmpty) {
        final localFile = File(path);
        if (await localFile.exists()) {
          request.files.add(await http.MultipartFile.fromPath('file', path));
        }
      }

      final streamed = await request.send().timeout(const Duration(minutes: 2));
      final response = await http.Response.fromStream(streamed);
      _requireSuccess(response, 'files/sync');
      await db.update(
        'vault_files',
        {'sync_status': 'synced'},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
      uploaded++;
    }

    return uploaded;
  }

  Future<int> _pullRows(
    String table,
    String endpoint,
    String token,
    Map<String, Object?> Function(Map<String, dynamic>) fromRemote,
  ) async {
    final remoteRows = await _getRows(endpoint, token);
    final db = await LocalDatabase.instance.database;
    var downloaded = 0;

    for (final remote in remoteRows) {
      final id = remote['id']?.toString();
      if (id == null || id.isEmpty) continue;

      final localRows = await db.query(
        table,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      final local = localRows.isEmpty ? null : localRows.first;
      if (!_shouldApplyRemote(local, remote)) continue;

      await db.insert(
        table,
        fromRemote(remote),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      downloaded++;
    }

    return downloaded;
  }

  Future<int> _pullFiles(String token) async {
    final remoteRows = await _getRows('files/sync', token);
    final db = await LocalDatabase.instance.database;
    final directory = await getApplicationDocumentsDirectory();
    final targetDirectory = Directory(p.join(directory.path, 'vault_files'));
    await targetDirectory.create(recursive: true);
    var downloaded = 0;

    for (final remote in remoteRows) {
      final id = remote['id']?.toString();
      if (id == null || id.isEmpty) continue;

      final localRows = await db.query(
        'vault_files',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      final local = localRows.isEmpty ? null : localRows.first;
      if (!_shouldApplyRemote(local, remote) &&
          '${local?['path'] ?? ''}'.isNotEmpty) {
        continue;
      }

      var localPath = '${local?['path'] ?? ''}';
      if (remote['hasContent'] == true) {
        final response = await http
            .get(
              Uri.parse(
                  '${AppConfig.apiBaseUrl}/files/${Uri.encodeComponent(id)}/content'),
              headers: _jsonHeaders(token),
            )
            .timeout(const Duration(minutes: 2));
        _requireSuccess(response, 'files/$id/content');
        final fileName = p.basename(
          '${remote['fileName'] ?? remote['title'] ?? id}',
        );
        localPath = p.join(targetDirectory.path, '${id}_$fileName');
        await File(localPath).writeAsBytes(response.bodyBytes, flush: true);
      }

      await db.insert(
        'vault_files',
        _fileFromRemote(remote, localPath),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      downloaded++;
    }

    return downloaded;
  }

  Future<List<Map<String, dynamic>>> _getRows(
    String endpoint,
    String token,
  ) async {
    final response = await http
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}/$endpoint'),
          headers: _jsonHeaders(token),
        )
        .timeout(const Duration(seconds: 30));
    _requireSuccess(response, endpoint);
    final rows = jsonDecode(response.body) as List<dynamic>;
    return rows.cast<Map<String, dynamic>>();
  }

  Map<String, String> _jsonHeaders(String token) => {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

  void _requireSuccess(http.Response response, String endpoint) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
          'Sync failed for $endpoint (HTTP ${response.statusCode}).');
    }
  }

  bool _shouldApplyRemote(
    Map<String, Object?>? local,
    Map<String, dynamic> remote,
  ) {
    if (local == null) return true;
    if (local['sync_status'] == 'pending') return false;

    final localTime = DateTime.tryParse('${local['updated_at'] ?? ''}');
    final remoteTime = DateTime.tryParse('${remote['updatedAt'] ?? ''}');
    if (localTime == null || remoteTime == null) return true;
    return !remoteTime.isBefore(localTime);
  }

  bool _asBool(Object? value) => value == true || value == 1;

  int _asInt(Object? value, [int fallback = 0]) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? fallback;

  String _timestamp(Object? value) =>
      value?.toString() ?? DateTime.now().toIso8601String();

  Map<String, Object?> _notePayload(Map<String, Object?> row) => {
        'id': row['id'],
        'title': row['title'],
        'content': row['content'],
        'category': row['category'],
        'description': row['description'],
        'favorite': _asBool(row['is_favorite']),
        'deleted': _asBool(row['is_deleted']),
        'vaultId': row['vault_id'],
        'createdAt': row['created_at'],
        'updatedAt': row['updated_at'],
      };

  Map<String, Object?> _taskPayload(Map<String, Object?> row) => {
        'id': row['id'],
        'title': row['title'],
        'description': row['description'],
        'dueAt': row['due_at'],
        'priority': row['priority'] ?? 'normal',
        'estimatedDurationMinutes': row['estimated_duration_minutes'],
        'completed': _asBool(row['completed']),
        'deleted': _asBool(row['is_deleted']),
        'linkedItemId': row['linked_item_id'],
        'linkedItemType': row['linked_item_type'],
        'vaultId': row['vault_id'],
        'createdAt': row['created_at'],
        'updatedAt': row['updated_at'],
      };

  Map<String, Object?> _bookmarkPayload(Map<String, Object?> row) => {
        'id': row['id'],
        'title': row['title'],
        'url': row['url'],
        'description': row['description'],
        'category': row['category'] ?? 'Other',
        'isFavorite': _asBool(row['is_favorite']),
        'isDeleted': _asBool(row['is_deleted']),
        'vaultId': row['vault_id'],
        'createdAt': row['created_at'],
        'updatedAt': row['updated_at'],
      };

  Map<String, Object?> _commentPayload(Map<String, Object?> row) => {
        'id': row['id'],
        'itemId': row['item_id'],
        'itemType': row['item_type'],
        'vaultId': row['vault_id'],
        'parentCommentId': row['parent_comment_id'],
        'body': row['body'],
        'createdAt': row['created_at'],
        'updatedAt': row['updated_at'],
        'deletedAt': row['deleted_at'],
        'version': _asInt(row['version'], 1),
      };

  Map<String, Object?> _noteFromRemote(Map<String, dynamic> row) => {
        'id': row['id'],
        'title': row['title'] ?? '',
        'content': row['content'] ?? '',
        'category': row['category'] ?? 'Personal',
        'description': row['description'],
        'is_favorite': row['favorite'] == true ? 1 : 0,
        'is_deleted': row['deleted'] == true ? 1 : 0,
        'vault_id': row['vaultId'],
        'updated_at': _timestamp(row['updatedAt']),
        'sync_status': 'synced',
      };

  Map<String, Object?> _taskFromRemote(Map<String, dynamic> row) => {
        'id': row['id'],
        'title': row['title'] ?? '',
        'description': row['description'],
        'due_at': row['dueAt'],
        'priority': row['priority'] ?? 'normal',
        'estimated_duration_minutes': row['estimatedDurationMinutes'],
        'completed': row['completed'] == true ? 1 : 0,
        'is_deleted': row['deleted'] == true ? 1 : 0,
        'linked_item_id': row['linkedItemId'],
        'linked_item_type': row['linkedItemType'],
        'vault_id': row['vaultId'],
        'created_at': _timestamp(row['createdAt']),
        'updated_at': _timestamp(row['updatedAt']),
        'sync_status': 'synced',
      };

  Map<String, Object?> _bookmarkFromRemote(Map<String, dynamic> row) => {
        'id': row['id'],
        'title': row['title'] ?? '',
        'url': row['url'] ?? '',
        'description': row['description'],
        'category': row['category'] ?? 'Other',
        'is_favorite': row['favorite'] == true ? 1 : 0,
        'is_deleted': row['deleted'] == true ? 1 : 0,
        'vault_id': row['vaultId'],
        'created_at': _timestamp(row['createdAt']),
        'updated_at': _timestamp(row['updatedAt']),
        'sync_status': 'synced',
      };

  Map<String, Object?> _commentFromRemote(Map<String, dynamic> row) => {
        'id': row['id'],
        'item_id': row['itemId'],
        'item_type': row['itemType'],
        'vault_id': row['vaultId'],
        'author_id': '${row['userId'] ?? ''}',
        'author_name': row['authorName'] ?? 'You',
        'body': row['body'] ?? '',
        'created_at': _timestamp(row['createdAt']),
        'updated_at': row['updatedAt'],
        'parent_comment_id': row['parentCommentId'],
        'deleted_at': row['deletedAt'],
        'version': _asInt(row['version'], 1),
        'is_deleted': row['deletedAt'] == null ? 0 : 1,
        'sync_status': 'synced',
      };

  Map<String, Object?> _fileFromRemote(
    Map<String, dynamic> row,
    String localPath,
  ) =>
      {
        'id': row['id'],
        'name': row['fileName'] ?? row['title'] ?? 'Untitled',
        'path': localPath,
        'mime_type': row['mimeType'],
        'size_bytes': _asInt(row['sizeBytes']),
        'category': row['itemType'] ?? 'document',
        'subcategory': row['subcategory'] ?? 'Personal',
        'description': row['description'],
        'is_favorite': row['favorite'] == true ? 1 : 0,
        'is_deleted': row['deleted'] == true ? 1 : 0,
        'folder_id': row['folderId'],
        'vault_id': row['vaultId'],
        'updated_at': _timestamp(row['updatedAt']),
        'sync_status': 'synced',
      };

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
