
import 'package:sqflite/sqflite.dart';
import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../../core/database/local_database.dart';
import '../domain/comment_model.dart';

class CommentLocalDataSource {
  Future<Database> get _db async {
    return LocalDatabase.instance.database;
  }

  Future<List<CommentModel>> getComments({
    required String itemId,
    required String itemType,
    String? vaultId,
    bool newestFirst = false,
  }) async {
    final db = await _db;

    final rows = await db.query(
      'comments',
      where: '''
        item_id = ?
        AND item_type = ?
        AND is_deleted = 0
        AND vault_id IS ?
      ''',
      whereArgs: [itemId, itemType, vaultId],
      orderBy: 'created_at ${newestFirst ? 'DESC' : 'ASC'}',
    );

    return rows.map(CommentModel.fromMap).toList();
  }

  Future<int> countComments({
    required String itemId,
    required String itemType,
    String? vaultId,
  }) async {
    final db = await _db;
    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) AS count
      FROM comments
      WHERE item_id = ? AND item_type = ? AND is_deleted = 0
        AND vault_id IS ?
      ''',
      [itemId, itemType, vaultId],
    );
    return result.first['count'] as int? ?? 0;
  }

  Future<void> addComment({
    required String id,
    required String itemId,
    required String itemType,
    required String body,
    String? vaultId,
    String? authorId,
    String authorName = 'You',
    String? parentCommentId,
  }) async {
    final cleanBody = _validatedBody(body);

    final db = await _db;
    final now = DateTime.now().toIso8601String();

    await db.transaction((transaction) async {
      if (parentCommentId != null) {
        final parent = await transaction.query(
          'comments',
          columns: ['id'],
          where: '''
            id = ? AND item_id = ? AND item_type = ?
            AND vault_id IS ? AND is_deleted = 0
          ''',
          whereArgs: [parentCommentId, itemId, itemType, vaultId],
          limit: 1,
        );
        if (parent.isEmpty) {
          throw ArgumentError('The comment being replied to was not found.');
        }
      }

      await transaction.insert(
        'comments',
        {
          'id': id,
          'item_id': itemId,
          'item_type': itemType,
          'vault_id': vaultId,
          'author_id': authorId,
          'author_name': authorName,
          'body': cleanBody,
          'parent_comment_id': parentCommentId,
          'created_at': now,
          'updated_at': now,
          'is_deleted': 0,
          'version': 1,
          'sync_status': 'pending',
        },
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      await _enqueue(transaction, id, 'create', {
        'id': id,
        'item_id': itemId,
        'item_type': itemType,
        'vault_id': vaultId,
        'author_id': authorId,
        'author_name': authorName,
        'body': cleanBody,
        'parent_comment_id': parentCommentId,
        'created_at': now,
        'updated_at': now,
        'version': 1,
      });
    });
  }

  Future<void> updateComment({
    required String id,
    required String body,
    required String authorId,
  }) async {
    final cleanBody = _validatedBody(body);

    final db = await _db;
    final now = DateTime.now().toIso8601String();

    await db.transaction((transaction) async {
      final changed = await transaction.rawUpdate(
        '''
        UPDATE comments
        SET body = ?, updated_at = ?, sync_status = 'pending',
            version = version + 1
        WHERE id = ? AND author_id = ? AND is_deleted = 0
        ''',
        [cleanBody, now, id, authorId],
      );
      if (changed == 0) {
        throw StateError('This comment cannot be edited by the current user.');
      }
      await _enqueue(transaction, id, 'update', {
        'id': id,
        'body': cleanBody,
        'updated_at': now,
      });
    });
  }

  Future<void> deleteComment(String id, {required String authorId}) async {
    final db = await _db;
    final now = DateTime.now().toIso8601String();

    await db.transaction((transaction) async {
      final changed = await transaction.rawUpdate(
        '''
        UPDATE comments
        SET is_deleted = 1, deleted_at = ?, updated_at = ?,
            sync_status = 'pending', version = version + 1
        WHERE id = ? AND author_id = ? AND is_deleted = 0
        ''',
        [now, now, id, authorId],
      );
      if (changed == 0) {
        throw StateError('This comment cannot be deleted by the current user.');
      }
      await _enqueue(transaction, id, 'delete', {
        'id': id,
        'deleted_at': now,
        'updated_at': now,
      });
    });
  }

  String _validatedBody(String body) {
    final cleanBody = body.trim();
    if (cleanBody.isEmpty) {
      throw ArgumentError('A comment cannot be empty.');
    }
    if (cleanBody.length > 4000) {
      throw ArgumentError('Comments must be 4000 characters or fewer.');
    }
    return cleanBody;
  }

  Future<void> _enqueue(
    Transaction transaction,
    String commentId,
    String operation,
    Map<String, Object?> payload,
  ) async {
    final now = DateTime.now().toIso8601String();
    await transaction.insert('sync_queue', {
      'id': const Uuid().v4(),
      'entity_type': 'comment',
      'entity_id': commentId,
      'operation': operation,
      'payload': jsonEncode(payload),
      'status': 'pending',
      'retry_count': 0,
      'last_error': null,
      'created_at': now,
      'updated_at': now,
    });
  }
}
