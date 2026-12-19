import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../database/local_database.dart';
import '../notifications/notification_service.dart';
import '../../features/profile/data/profile_service.dart';

class SyncReport {
  const SyncReport({
    required this.uploaded,
    required this.downloaded,
    this.failures = const <String, String>{},
  });

  final int uploaded;
  final int downloaded;
  final Map<String, String> failures;

  bool get hasFailures => failures.isNotEmpty;
}

class SyncService {
  final Uuid _uuid = const Uuid();
  static bool _syncing = false;

  Future<bool> get isOnline async {
    final result = await Connectivity().checkConnectivity();

    return result.any((connection) => connection != ConnectivityResult.none);
  }

  Future<bool> pingServer() async {
    try {
      final response = await http
          .get(Uri.parse('${AppConfig.apiBaseUrl}/health'))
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
      'collections',
      'vaults',
      'folders',
      'reminders',
      'reading_sessions',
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

  Future<SyncReport> syncAll() async {
    if (_syncing) {
      return const SyncReport(uploaded: 0, downloaded: 0);
    }

    _syncing = true;

    try {
      if (!await isOnline || !await pingServer()) {
        throw Exception(
          'The server is unavailable. Changes remain saved locally.',
        );
      }

      final token = await ProfileService.token();

      if (token == null || token.isEmpty) {
        throw Exception(
          'Your session is not ready. Reconnect to the internet or sign in again before syncing.',
        );
      }

      var uploaded = 0;
      var downloaded = 0;
      final failures = <String, String>{};

      Future<void> runStep(
        String name,
        Future<int> Function() action, {
        required bool upload,
      }) async {
        try {
          final count = await action();
          if (upload) {
            uploaded += count;
          } else {
            downloaded += count;
          }
        } catch (error, stackTrace) {
          failures[name] = error.toString();
          debugPrint('Sync category "$name" failed: $error');
          debugPrintStack(stackTrace: stackTrace);
        }
      }

      // Uploads: preserve dependency order.
      await runStep('Upload vaults', () => _pushVaults(token), upload: true);
      await runStep('Upload folders', () => _pushFolders(token), upload: true);
      await runStep(
        'Upload vault members',
        () => _pushVaultMembers(token),
        upload: true,
      );
      await runStep(
        'Upload notes',
        () => _pushRows('notes', 'notes/sync', token, _notePayload),
        upload: true,
      );
      await runStep(
        'Upload tasks',
        () => _pushRows('tasks', 'tasks/sync', token, _taskPayload),
        upload: true,
      );
      await runStep(
        'Upload reading sessions',
        () => _pushReadingSessions(token),
        upload: true,
      );
      await runStep(
        'Upload reminders',
        () => _pushReminders(token),
        upload: true,
      );
      await runStep(
        'Upload bookmarks',
        () => _pushRows('bookmarks', 'bookmarks/sync', token, _bookmarkPayload),
        upload: true,
      );
      await runStep('Upload files', () => _pushFiles(token), upload: true);
      await runStep(
        'Upload collections',
        () => _pushCollections(token),
        upload: true,
      );
      await runStep(
        'Upload comments',
        () => _pushRows('comments', 'comments/sync', token, _commentPayload),
        upload: true,
      );

      // Downloads: continue even if an earlier category fails.
      await runStep('Download vaults', () => _pullVaults(token), upload: false);
      await runStep(
        'Download folders',
        () => _pullFolders(token),
        upload: false,
      );
      await runStep(
        'Download notes',
        () => _pullRows('notes', 'notes/sync', token, _noteFromRemote),
        upload: false,
      );
      await runStep(
        'Download tasks',
        () => _pullRows('tasks', 'tasks/sync', token, _taskFromRemote),
        upload: false,
      );
      await runStep(
        'Download reading sessions',
        () => _pullReadingSessions(token),
        upload: false,
      );
      await runStep(
        'Download reminders',
        () => _pullReminders(token),
        upload: false,
      );
      await runStep(
        'Download bookmarks',
        () => _pullRows(
          'bookmarks',
          'bookmarks/sync',
          token,
          _bookmarkFromRemote,
        ),
        upload: false,
      );
      await runStep('Download files', () => _pullFiles(token), upload: false);
      await runStep(
        'Download collections',
        () => _pullCollections(token),
        upload: false,
      );
      await runStep(
        'Download vault members',
        () => _pullVaultMembers(token),
        upload: false,
      );
      await runStep(
        'Download comments',
        () => _pullRows('comments', 'comments/sync', token, _commentFromRemote),
        upload: false,
      );

      return SyncReport(
        uploaded: uploaded,
        downloaded: downloaded,
        failures: failures,
      );
    } finally {
      _syncing = false;
    }
  }
  // ------------------------------------------------------------
  // TIMESTAMP NORMALIZATION
  // ------------------------------------------------------------

  String? _syncTimestamp(Object? value) {
    if (value == null) return null;

    final text = value.toString().trim();

    if (text.isEmpty) return null;

    final parsed = DateTime.tryParse(text);

    if (parsed == null) {
      throw FormatException('Invalid timestamp for synchronization: $text');
    }

    return parsed.toUtc().toIso8601String();
  }

  // ------------------------------------------------------------
  // READING SESSIONS
  // ------------------------------------------------------------

  Future<int> _pushReadingSessions(String token) async {
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      'reading_sessions',
      where: "sync_status = 'pending'",
      orderBy: 'started_at ASC',
    );

    var uploaded = 0;

    for (final row in rows) {
      final response = await http
          .post(
            Uri.parse('${AppConfig.apiBaseUrl}/reading-sessions/sync'),
            headers: _jsonHeaders(token),
            body: jsonEncode({
              'id': row['id'],
              'taskId': row['task_id'],
              'linkedItemId': row['linked_item_id'],
              'linkedItemType': row['linked_item_type'],
              'startedAt': row['started_at'],
              'endedAt': row['ended_at'],
              'durationSeconds': row['duration_seconds'] ?? 0,
              'status': row['status'] ?? 'running',
            }),
          )
          .timeout(const Duration(seconds: 30));

      _requireSuccess(response, 'reading-sessions/sync');

      await db.update(
        'reading_sessions',
        {'sync_status': 'synced'},
        where: 'id = ?',
        whereArgs: [row['id']],
      );

      uploaded++;
    }

    return uploaded;
  }

  Future<int> _pullReadingSessions(String token) async {
    final response = await http
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}/reading-sessions/sync'),
          headers: _jsonHeaders(token),
        )
        .timeout(const Duration(seconds: 30));

    final remoteRows = _decodeList(response, 'reading-sessions/sync');
    final db = await LocalDatabase.instance.database;

    var downloaded = 0;

    for (final remote in remoteRows) {
      final id = remote['id']?.toString();

      if (id == null || id.isEmpty) continue;

      final local = await db.query(
        'reading_sessions',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (local.isNotEmpty && local.first['sync_status'] == 'pending') {
        continue;
      }

      await db.insert('reading_sessions', {
        'id': id,
        'task_id': remote['taskId']?.toString(),
        'linked_item_id': remote['linkedItemId']?.toString(),
        'linked_item_type': remote['linkedItemType']?.toString(),
        'started_at': remote['startedAt']?.toString(),
        'ended_at': remote['endedAt']?.toString(),
        'duration_seconds': (remote['durationSeconds'] as num?)?.toInt() ?? 0,
        'status': remote['status']?.toString() ?? 'completed',
        'created_at':
            remote['createdAt']?.toString() ?? DateTime.now().toIso8601String(),
        'updated_at':
            remote['updatedAt']?.toString() ?? DateTime.now().toIso8601String(),
        'sync_status': 'synced',
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      downloaded++;
    }

    return downloaded;
  }

  // ------------------------------------------------------------
  // REMINDERS
  // ------------------------------------------------------------

  Future<int> _pushReminders(String token) async {
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      'reminders',
      where: "sync_status = 'pending'",
      orderBy: 'updated_at ASC',
    );

    var uploaded = 0;

    for (final row in rows) {
      final response = await http
          .post(
            Uri.parse('${AppConfig.apiBaseUrl}/reminders/sync'),
            headers: _jsonHeaders(token),
            body: jsonEncode({
              'id': row['id'],
              'taskId': row['task_id'],
              'scheduledAt': row['scheduled_at'],
              'enabled': _asBool(row['enabled']),
            }),
          )
          .timeout(const Duration(seconds: 30));

      _requireSuccess(response, 'reminders/sync');

      await db.update(
        'reminders',
        {'sync_status': 'synced'},
        where: 'id = ?',
        whereArgs: [row['id']],
      );

      uploaded++;
    }

    return uploaded;
  }

  Future<int> _pullReminders(String token) async {
    final response = await http
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}/reminders/sync'),
          headers: _jsonHeaders(token),
        )
        .timeout(const Duration(seconds: 30));

    final remoteRows = _decodeList(response, 'reminders/sync');
    final db = await LocalDatabase.instance.database;

    var downloaded = 0;

    for (final remote in remoteRows) {
      final id = remote['id']?.toString();

      if (id == null || id.isEmpty) continue;

      final local = await db.query(
        'reminders',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (local.isNotEmpty && local.first['sync_status'] == 'pending') {
        continue;
      }

      final notificationId = local.isNotEmpty
          ? local.first['notification_id']
          : id.hashCode & 0x7fffffff;

      final leadMinutes = local.isNotEmpty ? local.first['lead_minutes'] : 10;

      await db.insert('reminders', {
        'id': id,
        'task_id': remote['taskId']?.toString(),
        'scheduled_at': remote['scheduledAt']?.toString(),
        'notification_id': notificationId,
        'enabled': _asBool(remote['enabled']) ? 1 : 0,
        'lead_minutes': leadMinutes,
        'updated_at':
            remote['createdAt']?.toString() ?? DateTime.now().toIso8601String(),
        'sync_status': 'synced',
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      if (Platform.isAndroid) {
        final scheduledAt = DateTime.tryParse(
          remote['scheduledAt']?.toString() ?? '',
        );

        try {
          if (_asBool(remote['enabled']) &&
              scheduledAt != null &&
              scheduledAt.isAfter(DateTime.now())) {
            final taskRows = await db.query(
              'tasks',
              columns: ['title'],
              where: 'id = ?',
              whereArgs: [remote['taskId']],
              limit: 1,
            );

            final taskTitle = taskRows.isEmpty
                ? 'Task reminder'
                : taskRows.first['title']?.toString() ?? 'Task reminder';

            await NotificationService.instance.schedule(
              notificationId as int,
              'abX task reminder',
              taskTitle,
              scheduledAt,
            );
          } else {
            await NotificationService.instance.cancel(notificationId as int);
          }
        } catch (_) {
          // Reminder data still syncs even if this device cannot schedule it.
        }
      }

      downloaded++;
    }

    return downloaded;
  }

  // ------------------------------------------------------------
  // VAULTS
  // ------------------------------------------------------------

  Future<int> _pushVaults(String token) async {
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      'vaults',
      where: "sync_status = 'pending'",
      orderBy: 'updated_at ASC',
    );

    var uploaded = 0;

    for (final row in rows) {
      final response = await http
          .post(
            Uri.parse('${AppConfig.apiBaseUrl}/vaults/sync'),
            headers: _jsonHeaders(token),
            body: jsonEncode({
              'id': row['id'],
              'name': row['name'],
              'description': row['description'],
              'isPersonal': _asBool(row['is_personal']),
              'deleted': _asBool(row['is_deleted']),
              'createdAt': row['created_at'],
              'updatedAt': row['updated_at'],
            }),
          )
          .timeout(const Duration(seconds: 30));

      _requireSuccess(response, 'vaults/sync');

      await db.update(
        'vaults',
        {'sync_status': 'synced'},
        where: 'id = ?',
        whereArgs: [row['id']],
      );

      uploaded++;
    }

    return uploaded;
  }

  Future<int> _pushFolders(String token) async {
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      'folders',
      where: "sync_status = 'pending'",
      orderBy: 'updated_at ASC',
    );

    final remaining = List<Map<String, Object?>>.from(rows);
    final pendingIds = rows.map((row) => row['id'].toString()).toSet();
    final uploadedIds = <String>{};

    var uploaded = 0;

    while (remaining.isNotEmpty) {
      final readyIndex = remaining.indexWhere((row) {
        // Deleted folders do not require an active parent on the server.
        if (_asBool(row['is_deleted'])) return true;

        final parentId = row['parent_id']?.toString();

        // Root folders and folders whose parents are already synced
        // can be uploaded immediately.
        if (parentId == null || parentId.isEmpty) return true;

        return !pendingIds.contains(parentId) || uploadedIds.contains(parentId);
      });

      if (readyIndex == -1) {
        throw StateError(
          'Cannot synchronize folders because a pending folder '
          'has a circular or unresolved parent dependency.',
        );
      }

      final row = remaining.removeAt(readyIndex);
      final folderId = row['id'].toString();

      final response = await http
          .post(
            Uri.parse('${AppConfig.apiBaseUrl}/folders/sync'),
            headers: _jsonHeaders(token),
            body: jsonEncode({
              'id': row['id'],
              'name': row['name'],
              'parentId': row['parent_id'],
              'vaultId': row['vault_id'],
              'deleted': _asBool(row['is_deleted']),
              'createdAt': row['created_at'],
              'updatedAt': row['updated_at'],
            }),
          )
          .timeout(const Duration(seconds: 30));

      _requireSuccess(response, 'folders/sync');

      await db.update(
        'folders',
        {'sync_status': 'synced'},
        where: 'id = ?',
        whereArgs: [row['id']],
      );

      uploadedIds.add(folderId);
      uploaded++;
    }

    return uploaded;
  }

  Future<int> _pullFolders(String token) async {
    final response = await http
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}/folders/sync'),
          headers: _jsonHeaders(token),
        )
        .timeout(const Duration(seconds: 30));

    final remoteRows = _decodeList(response, 'folders/sync');
    final db = await LocalDatabase.instance.database;

    var downloaded = 0;

    for (final remote in remoteRows) {
      final id = remote['id']?.toString();

      if (id == null || id.isEmpty) continue;

      final local = await db.query(
        'folders',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (local.isNotEmpty && local.first['sync_status'] == 'pending') {
        continue;
      }

      final values = {
        'name': remote['name']?.toString() ?? 'Folder',
        'parent_id': remote['parentId'],
        'vault_id': remote['vaultId'],
        'created_at':
            remote['createdAt']?.toString() ?? DateTime.now().toIso8601String(),
        'updated_at':
            remote['updatedAt']?.toString() ?? DateTime.now().toIso8601String(),
        'is_deleted': _asBool(remote['deleted']) ? 1 : 0,
        'sync_status': 'synced',
      };

      if (local.isEmpty) {
        await db.insert('folders', {'id': id, ...values});
      } else {
        await db.update('folders', values, where: 'id = ?', whereArgs: [id]);
      }

      downloaded++;
    }

    return downloaded;
  }

  Future<int> _pushVaultMembers(String token) async {
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      'vault_members',
      where: "sync_status = 'pending'",
      orderBy: 'updated_at ASC',
    );

    var uploaded = 0;

    for (final row in rows) {
      final vaultId = row['vault_id']?.toString() ?? '';

      final response = await http
          .post(
            Uri.parse('${AppConfig.apiBaseUrl}/vaults/$vaultId/members/sync'),
            headers: _jsonHeaders(token),
            body: jsonEncode({
              'userId': row['user_id']?.toString(),
              'role': row['role'] ?? 'viewer',
              'status': row['status'] ?? 'invited',
            }),
          )
          .timeout(const Duration(seconds: 30));

      _requireSuccess(response, 'vault member sync');

      await db.update(
        'vault_members',
        {'sync_status': 'synced'},
        where: 'id = ?',
        whereArgs: [row['id']],
      );

      uploaded++;
    }

    return uploaded;
  }

  Future<int> _pushCollections(String token) async {
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      'collections',
      where: "sync_status = 'pending'",
      orderBy: 'updated_at ASC',
    );

    var uploaded = 0;

    for (final row in rows) {
      final response = await http
          .post(
            Uri.parse('${AppConfig.apiBaseUrl}/collections/sync'),
            headers: _jsonHeaders(token),
            body: jsonEncode({
              'id': row['id'],
              'name': row['name'],
              'description': row['description'],
              'vaultId': row['vault_id'],
              'deleted': _asBool(row['is_deleted']),
              'createdAt': row['created_at'],
              'updatedAt': row['updated_at'],
            }),
          )
          .timeout(const Duration(seconds: 30));

      _requireSuccess(response, 'collections/sync');

      await db.update(
        'collections',
        {'sync_status': 'synced'},
        where: 'id = ?',
        whereArgs: [row['id']],
      );

      uploaded++;
    }

    return uploaded;
  }

  Future<int> _pullVaults(String token) async {
    final response = await http
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}/vaults/sync'),
          headers: _jsonHeaders(token),
        )
        .timeout(const Duration(seconds: 30));

    final remoteRows = _decodeList(response, 'vaults/sync');
    final db = await LocalDatabase.instance.database;

    var downloaded = 0;

    for (final remote in remoteRows) {
      final id = remote['id']?.toString();

      if (id == null || id.isEmpty) continue;

      final local = await db.query(
        'vaults',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (local.isNotEmpty && local.first['sync_status'] == 'pending') {
        continue;
      }

      final memberStatus = remote['memberStatus']?.toString();

      final inactiveMembership =
          memberStatus != null && memberStatus != 'active';

      final values = {
        'name': remote['name']?.toString() ?? 'Vault',
        'description': remote['description'],
        'owner_id': remote['ownerId']?.toString(),
        'is_personal': _asBool(remote['isPersonal']) ? 1 : 0,
        'created_at':
            remote['createdAt']?.toString() ?? DateTime.now().toIso8601String(),
        'updated_at':
            remote['updatedAt']?.toString() ?? DateTime.now().toIso8601String(),
        'is_deleted': (_asBool(remote['deleted']) || inactiveMembership)
            ? 1
            : 0,
        'sync_status': 'synced',
      };

      if (local.isEmpty) {
        await db.insert('vaults', {'id': id, ...values});
      } else {
        await db.update('vaults', values, where: 'id = ?', whereArgs: [id]);
      }

      downloaded++;
    }

    return downloaded;
  }

  Future<int> _pullVaultMembers(String token) async {
    final db = await LocalDatabase.instance.database;

    final vaults = await db.query('vaults', where: 'is_deleted = 0');

    var downloaded = 0;

    for (final vault in vaults) {
      final vaultId = vault['id'].toString();

      final response = await http
          .get(
            Uri.parse('${AppConfig.apiBaseUrl}/vaults/$vaultId/members/sync'),
            headers: _jsonHeaders(token),
          )
          .timeout(const Duration(seconds: 30));

      _requireSuccess(response, 'vault members sync');

      final members = _decodeList(response, 'vault members sync');

      for (final member in members) {
        final userId = member['userId']?.toString();

        if (userId == null || userId.isEmpty) continue;

        final local = await db.query(
          'vault_members',
          where: 'vault_id = ? AND user_id = ?',
          whereArgs: [vaultId, userId],
          limit: 1,
        );

        if (local.isNotEmpty && local.first['sync_status'] == 'pending') {
          continue;
        }

        final values = {
          'user_id': userId,
          'role': member['role']?.toString() ?? 'viewer',
          'status': member['status']?.toString() ?? 'active',
          'added_at':
              member['addedAt']?.toString() ?? DateTime.now().toIso8601String(),
          'updated_at': member['updatedAt']?.toString(),
          'sync_status': 'synced',
        };

        if (local.isEmpty) {
          await db.insert('vault_members', {
            'id': member['id']?.toString() ?? userId,
            'vault_id': vaultId,
            ...values,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        } else {
          await db.update(
            'vault_members',
            values,
            where: 'vault_id = ? AND user_id = ?',
            whereArgs: [vaultId, userId],
          );
        }

        downloaded++;
      }
    }

    return downloaded;
  }

  Future<int> _pullCollections(String token) async {
    final response = await http
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}/collections/sync'),
          headers: _jsonHeaders(token),
        )
        .timeout(const Duration(seconds: 30));

    final remoteRows = _decodeList(response, 'collections/sync');
    final db = await LocalDatabase.instance.database;

    var downloaded = 0;

    for (final remote in remoteRows) {
      final id = remote['id']?.toString();

      if (id == null || id.isEmpty) continue;

      final local = await db.query(
        'collections',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (local.isNotEmpty && local.first['sync_status'] == 'pending') {
        continue;
      }

      final values = {
        'name': remote['name']?.toString() ?? 'Collection',
        'description': remote['description'],
        'vault_id': remote['vaultId'],
        'created_at':
            remote['createdAt']?.toString() ?? DateTime.now().toIso8601String(),
        'updated_at':
            remote['updatedAt']?.toString() ?? DateTime.now().toIso8601String(),
        'is_deleted': _asBool(remote['deleted']) ? 1 : 0,
        'sync_status': 'synced',
      };

      if (local.isEmpty) {
        await db.insert('collections', {'id': id, ...values});
      } else {
        await db.update(
          'collections',
          values,
          where: 'id = ?',
          whereArgs: [id],
        );
      }

      downloaded++;
    }

    return downloaded;
  }

  List<Map<String, dynamic>> _decodeList(
    http.Response response,
    String endpoint,
  ) {
    _requireSuccess(response, endpoint);

    final decoded = jsonDecode(response.body);

    if (decoded is! List) {
      throw Exception('The server returned an invalid response for $endpoint.');
    }

    return decoded.map((row) => Map<String, dynamic>.from(row as Map)).toList();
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
        } else if (!_asBool(row['is_deleted'])) {
          throw Exception(
            'The local file "$name" is missing. It was not marked as synced.',
          );
        }
      } else if (!_asBool(row['is_deleted'])) {
        throw Exception(
          'The local file path for "$name" is missing. It was not marked as synced.',
        );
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
                '${AppConfig.apiBaseUrl}/files/${Uri.encodeComponent(id)}/content',
              ),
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
      final responseBody = response.body.trim();

      var detail = '';

      if (responseBody.isNotEmpty) {
        try {
          final decoded = jsonDecode(responseBody);

          if (decoded is Map<String, dynamic>) {
            detail = (decoded['message'] ?? decoded['detail'] ?? '').toString();
          } else if (decoded is String) {
            detail = decoded;
          }
        } on FormatException {
          detail = responseBody;
        }
      }

      final suffix = detail.isEmpty ? '' : ' $detail';

      if (response.statusCode == 401) {
        throw Exception(
          'Your session has expired. Sign in again before syncing.$suffix',
        );
      }

      if (response.statusCode == 403) {
        throw Exception(
          'The server denied sync for $endpoint (HTTP 403).$suffix',
        );
      }

      throw Exception(
        'Sync failed for $endpoint (HTTP ${response.statusCode}).$suffix',
      );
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

  // ------------------------------------------------------------
  // OUTGOING PAYLOADS
  // ------------------------------------------------------------

  Map<String, Object?> _notePayload(Map<String, Object?> row) => {
    'id': row['id'],
    'title': row['title'],
    'content': row['content'],
    'category': row['category'],
    'description': row['description'],
    'favorite': _asBool(row['is_favorite']),
    'deleted': _asBool(row['is_deleted']),
    'vaultId': row['vault_id'],
    'createdAt': _syncTimestamp(row['created_at']),
    'updatedAt': _syncTimestamp(row['updated_at']),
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

  // ------------------------------------------------------------
  // INCOMING PAYLOADS
  // ------------------------------------------------------------

  Map<String, Object?> _noteFromRemote(Map<String, dynamic> row) => {
    'id': row['id'],
    'title': row['title'] ?? '',
    'content': row['content'] ?? '',
    'category': row['category'] ?? 'Personal',
    'description': row['description'],
    'is_favorite': row['favorite'] == true ? 1 : 0,
    'is_deleted': row['deleted'] == true ? 1 : 0,
    'vault_id': row['vaultId'],
    'created_at': _timestamp(row['createdAt']),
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
    'title': row['title'],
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
  ) => {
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

  // ------------------------------------------------------------
  // SYNC STATUS
  // ------------------------------------------------------------

  Future<String> syncStatus() async {
    final connected = await isOnline;

    if (!connected) {
      return 'Offline Ã¢â‚¬â€ changes are saved locally.';
    }

    final serverAvailable = await pingServer();

    if (!serverAvailable) {
      return 'Network available Ã¢â‚¬â€ abX server is unreachable.';
    }

    final pending = await pendingChangesCount();

    if (pending == 0) {
      return 'Server reachable Ã¢â‚¬â€ no pending local changes.';
    }

    return 'Server reachable Ã¢â‚¬â€ $pending change(s) waiting for synchronization.';
  }

  // ------------------------------------------------------------
  // SYNC QUEUE
  // ------------------------------------------------------------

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

  Future<List<Map<String, Object?>>> getPendingQueue({int limit = 100}) async {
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

  Future<void> markQueueItemFailed(String id, String error) async {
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
      [error, DateTime.now().toIso8601String(), id],
    );
  }
}
