import '../../../core/database/local_database.dart';
import '../../profile/data/profile_service.dart';

class AiChatLocalDataSource {
  AiChatLocalDataSource._();

  static final AiChatLocalDataSource instance = AiChatLocalDataSource._();

  Future<String> _requiredUserId() async {
    final userId = await ProfileService.currentUserId();
    if (userId == null || userId.isEmpty) {
      throw StateError('Sign in to save and view your AI conversations.');
    }
    return userId;
  }

  Future<String> createConversation({
    required String mode,
    String title = 'New conversation',
  }) async {
    final db = await LocalDatabase.instance.database;
    final userId = await _requiredUserId();
    final now = DateTime.now().toIso8601String();
    final id = DateTime.now().microsecondsSinceEpoch.toString();

    await db.insert('ai_conversations', {
      'id': id,
      'user_id': userId,
      'title': title,
      'mode': mode,
      'created_at': now,
      'updated_at': now,
      'is_archived': 0,
    });

    return id;
  }

  Future<void> _claimLegacyConversations(String userId) async {
    final db = await LocalDatabase.instance.database;
    // Older versions did not store an account owner. Claim unassigned
    // local conversations once, without changing their IDs or messages.
    await db.update(
      'ai_conversations',
      {'user_id': userId},
      where: 'user_id IS NULL',
    );
  }

  Future<List<Map<String, dynamic>>> getConversations() async {
    final db = await LocalDatabase.instance.database;
    final userId = await _requiredUserId();
    await _claimLegacyConversations(userId);

    return db.query(
      'ai_conversations',
      where: 'user_id = ? AND is_archived = ?',
      whereArgs: [userId, 0],
      orderBy: 'updated_at DESC',
    );
  }

  Future<Map<String, dynamic>?> getConversation(
    String conversationId,
  ) async {
    final db = await LocalDatabase.instance.database;
    final userId = await _requiredUserId();
    await _claimLegacyConversations(userId);

    final rows = await db.query(
      'ai_conversations',
      where: 'id = ? AND user_id = ?',
      whereArgs: [conversationId, userId],
      limit: 1,
    );

    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, dynamic>>> getMessages(
    String conversationId,
  ) async {
    final db = await LocalDatabase.instance.database;
    final conversation = await getConversation(conversationId);
    if (conversation == null) return [];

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
    final conversation = await getConversation(conversationId);
    if (conversation == null) {
      throw StateError('Conversation not found for the signed-in account.');
    }

    final now = DateTime.now().toIso8601String();
    final id = DateTime.now().microsecondsSinceEpoch.toString();

    await db.transaction((txn) async {
      await txn.insert('ai_messages', {
        'id': id,
        'conversation_id': conversationId,
        'role': role,
        'content': content,
        'created_at': now,
      });

      await txn.update(
        'ai_conversations',
        {'updated_at': now},
        where: 'id = ? AND user_id = ?',
        whereArgs: [conversationId, conversation['user_id']],
      );
    });
  }

  Future<void> updateTitle({
    required String conversationId,
    required String title,
  }) async {
    final db = await LocalDatabase.instance.database;
    final userId = await _requiredUserId();

    await db.update(
      'ai_conversations',
      {
        'title': title,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [conversationId, userId],
    );
  }

  Future<void> deleteConversation(String conversationId) async {
    final db = await LocalDatabase.instance.database;
    final userId = await _requiredUserId();

    await db.transaction((txn) async {
      final owned = await txn.query(
        'ai_conversations',
        columns: ['id'],
        where: 'id = ? AND user_id = ?',
        whereArgs: [conversationId, userId],
        limit: 1,
      );
      if (owned.isEmpty) return;

      await txn.delete(
        'ai_messages',
        where: 'conversation_id = ?',
        whereArgs: [conversationId],
      );

      await txn.delete(
        'ai_conversations',
        where: 'id = ? AND user_id = ?',
        whereArgs: [conversationId, userId],
      );
    });
  }
}
