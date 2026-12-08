import '../../../core/database/local_database.dart';

class NoteLocalDataSource {
  Future<List<Map<String, Object?>>> all({
    bool includeDeleted = false,
  }) async {
    final db = await LocalDatabase.instance.database;

    return db.query(
      'notes',
      where: includeDeleted ? null : 'is_deleted = 0',
      orderBy: 'updated_at DESC',
    );
  }

  Future<Map<String, Object?>?> getById(String id) async {
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    return rows.isEmpty ? null : rows.first;
  }

  Future<void> save({
    required String id,
    required String title,
    required String content,
    String category = 'Personal',
  }) async {
    final db = await LocalDatabase.instance.database;
    final now = DateTime.now().toIso8601String();

    final existing = await db.query(
      'notes',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      await db.update(
        'notes',
        {
          'title': title,
          'content': content,
          'category': category,
          'updated_at': now,
          'is_deleted': 0,
          'sync_status': 'pending',
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    } else {
      await db.insert('notes', {
        'id': id,
        'title': title,
        'content': content,
        'category': category,
        'description': null,
        'is_favorite': 0,
        'is_deleted': 0,
        'created_at': now,
        'updated_at': now,
        'sync_status': 'pending',
        'vault_id': null,
      });
    }
  }

  Future<void> softDelete(String id) async {
    final db = await LocalDatabase.instance.database;

    await db.update(
      'notes',
      {
        'is_deleted': 1,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> setFavorite(String id, bool value) async {
    final db = await LocalDatabase.instance.database;

    await db.update(
      'notes',
      {
        'is_favorite': value ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
