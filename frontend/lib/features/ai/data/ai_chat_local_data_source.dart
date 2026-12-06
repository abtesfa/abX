
import '../../../core/database/local_database.dart';

class AiChatLocalDataSource {
  AiChatLocalDataSource._();

  static final AiChatLocalDataSource instance =
      AiChatLocalDataSource._();

  Future<String> createConversation({
    required String mode,
    String title = 'New conversation',
  }) async {
    final db = await LocalDatabase.instance.database;
    final now = DateTime.now().toIso8601String();
    final id = DateTime.now().microsecondsSinceEpoch.toString();

    await db.insert('ai_conversations', {
      'id': id,
      'title': title,
      'mode': mode,
      'created_at': now,
      'updated_at': now,
      'is_archived': 0,
    });

    return id;
  }

  Future<List<Map<String, dynamic>>> getConversations() async {
    final db = await LocalDatabase.instance.database;

    return db.query(
      'ai_conversations',
      where: 'is_archived = ?',
      whereArgs: [0],
      orderBy: 'updated_at DESC',
    );
  }

  Future<Map<String, dynamic>?> getConversation(
    String conversationId,
  ) async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'ai_conversations',
      where: 'id = ?',
      whereArgs: [conversationId],
      limit: 1,
    );

    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, dynamic>>> getMessages(
    String conversationId,
  ) async {
    final db = await LocalDatabase.instance.database;

    return db.query(
      'ai_messages',
      where: 'conversation_id = ?',
      whereArgs: [conversationId],
      orderBy: 'created_at ASC',
    );
  }

  Future<void> addMessage({
    required String conversationId,
    required String role,
    required String content,
  }) async {
    final db = await LocalDatabase.instance.database;
    final now = DateTime.now().toIso8601String();
    final id = DateTime.now().microsecondsSinceEpoch.toString();

    await db.insert('ai_messages', {
      'id': id,
      'conversation_id': conversationId,
      'role': role,
      'content': content,
      'created_at': now,
    });

    await db.update(
      'ai_conversations',
      {'updated_at': now},
      where: 'id = ?',
      whereArgs: [conversationId],
    );
  }

  Future<void> updateTitle({
    required String conversationId,
    required String title,
  }) async {
    final db = await LocalDatabase.instance.database;

    await db.update(
      'ai_conversations',
      {
        'title': title,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [conversationId],
    );
  }

  Future<void> deleteConversation(String conversationId) async {
    final db = await LocalDatabase.instance.database;

    await db.transaction((txn) async {
      await txn.delete(
        'ai_messages',
        where: 'conversation_id = ?',
        whereArgs: [conversationId],
      );

      await txn.delete(
        'ai_conversations',
        where: 'id = ?',
        whereArgs: [conversationId],
      );
    });
  }
}
