import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../notifications/notification_service.dart';

class LocalDatabase {
  LocalDatabase._();

  static final LocalDatabase instance = LocalDatabase._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final dir = await getApplicationDocumentsDirectory();
    final databasePath = p.join(dir.path, 'my_vault.db');

    _database = await openDatabase(
      databasePath,
      version: 17, // AI history ownership and account isolation
      onCreate: (db, version) async {
        await _create(db);
        await _upgradeToV4(db);
        await _upgradeToV5(db);
        await _upgradeToV6(db);
        await _upgradeToV10(db);
        await _upgradeToV11(db);
        await _upgradeToV12(db);
        await _upgradeToV13(db);
        await _upgradeToV14(db);
        await _upgradeToV15(db);
        await _upgradeToV16(db);
        await _upgradeToV17(db);
        await _seedDemoDataIfEmpty(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createShared(db);
        }

        if (oldVersion < 3) {
          await _upgradeToV3(db);
        }

        if (oldVersion < 4) {
          await _upgradeToV4(db);
        }

        if (oldVersion < 5) {
          await _upgradeToV5(db);
        }

        if (oldVersion < 6) {
          await _upgradeToV6(db);
        }

        if (oldVersion < 8) {
          await _addColumnIfMissing(
            db,
            'notes',
            'category',
            "TEXT NOT NULL DEFAULT 'Personal'",
          );
        }

        if (oldVersion < 9) {
          await _addColumnIfMissing(
            db,
            'vault_files',
            'subcategory',
            "TEXT NOT NULL DEFAULT 'Personal'",
          );
        }

        if (oldVersion < 10) {
          await _upgradeToV10(db);
        }

        if (oldVersion < 11) {
          await _upgradeToV11(db);
        }

        if (oldVersion < 12) {
          await _upgradeToV12(db);
        }

        if (oldVersion < 13) {
          await _upgradeToV13(db);
        }

        // NEW: Add missing description column to existing notes tables.
        if (oldVersion < 14) {
          await _upgradeToV14(db);
        }

        if (oldVersion < 15) {
          await _upgradeToV15(db);
        }
        // ============================================================
        // VERSION 16 MIGRATION: VAULT FILE DESCRIPTION
        // ============================================================
        if (oldVersion < 16) {
          await _upgradeToV16(db);
        }
        if (oldVersion < 17) {
          await _upgradeToV17(db);
        }

        if (oldVersion < 7) {
          await _seedDemoDataIfEmpty(db);
        }
      },
    );

    return _database!;
  }

  // ============================================================
  // CREATE TABLES
  // ============================================================

  Future<void> _create(Database db) async {
    await db.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'Personal',
        description TEXT,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT,
        updated_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE TABLE vault_files (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        path TEXT NOT NULL,
        mime_type TEXT,
        size_bytes INTEGER NOT NULL DEFAULT 0,
        category TEXT NOT NULL,
        subcategory TEXT NOT NULL DEFAULT 'Personal',
        description TEXT,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await _createShared(db);
  }

  // ============================================================
  // SHARED TABLES
  // ============================================================

  Future<void> _createShared(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS folders (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        parent_id TEXT,
        created_at TEXT NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS comments (
        id TEXT PRIMARY KEY,
        item_id TEXT NOT NULL,
        item_type TEXT NOT NULL,
        vault_id TEXT,
        author_id TEXT,
        author_name TEXT NOT NULL DEFAULT 'You',
        body TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT,
        parent_comment_id TEXT,
        deleted_at TEXT,
        version INTEGER NOT NULL DEFAULT 1,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_comments_item
      ON comments(item_id, item_type, is_deleted)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_comments_vault
      ON comments(vault_id)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tasks (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        due_at TEXT,
        completed INTEGER NOT NULL DEFAULT 0,
        linked_item_id TEXT,
        linked_item_type TEXT,
        created_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS reminders (
        id TEXT PRIMARY KEY,
        task_id TEXT NOT NULL,
        scheduled_at TEXT NOT NULL,
        notification_id INTEGER NOT NULL,
        enabled INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS collections (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS collection_items (
        collection_id TEXT NOT NULL,
        item_id TEXT NOT NULL,
        item_type TEXT NOT NULL,
        PRIMARY KEY (collection_id, item_id, item_type)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS bookmarks (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        url TEXT NOT NULL,
        description TEXT,
        category TEXT NOT NULL DEFAULT 'Other',
        created_at TEXT NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  // ============================================================
  // VERSION 3 MIGRATION
  // ============================================================

  Future<void> _upgradeToV3(Database db) async {
    await _addColumnIfMissing(db, 'comments', 'vault_id', 'TEXT');
    await _addColumnIfMissing(db, 'comments', 'author_id', 'TEXT');

    await _addColumnIfMissing(
      db,
      'comments',
      'author_name',
      "TEXT NOT NULL DEFAULT 'You'",
    );

    await _addColumnIfMissing(db, 'comments', 'updated_at', 'TEXT');

    await _addColumnIfMissing(
      db,
      'comments',
      'is_deleted',
      'INTEGER NOT NULL DEFAULT 0',
    );

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_comments_item
      ON comments(item_id, item_type, is_deleted)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_comments_vault
      ON comments(vault_id)
    ''');
  }

  // ============================================================
  // VERSION 4 MIGRATION
  // ============================================================

  Future<void> _upgradeToV4(Database db) async {
    await _addColumnIfMissing(
      db,
      'tasks',
      'priority',
      "TEXT NOT NULL DEFAULT 'normal'",
    );

    await _addColumnIfMissing(
      db,
      'tasks',
      'estimated_duration_minutes',
      'INTEGER',
    );

    await _addColumnIfMissing(db, 'tasks', 'updated_at', 'TEXT');

    await _addColumnIfMissing(
      db,
      'tasks',
      'is_deleted',
      'INTEGER NOT NULL DEFAULT 0',
    );

    await _addColumnIfMissing(
      db,
      'reminders',
      'lead_minutes',
      'INTEGER NOT NULL DEFAULT 10',
    );

    await _addColumnIfMissing(db, 'reminders', 'updated_at', 'TEXT');

    await _addColumnIfMissing(
      db,
      'reminders',
      'sync_status',
      "TEXT NOT NULL DEFAULT 'pending'",
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS reading_sessions (
        id TEXT PRIMARY KEY,
        task_id TEXT,
        linked_item_id TEXT,
        linked_item_type TEXT,
        started_at TEXT NOT NULL,
        ended_at TEXT,
        duration_seconds INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'running',
        created_at TEXT NOT NULL,
        updated_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_tasks_due
      ON tasks(due_at, completed, is_deleted)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_reminders_task
      ON reminders(task_id, enabled)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_reading_sessions_task
      ON reading_sessions(task_id, started_at)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_reading_sessions_item
      ON reading_sessions(linked_item_id, linked_item_type)
    ''');
  }

  // ============================================================
  // VERSION 5 MIGRATION
  // ============================================================

  Future<void> _upgradeToV5(Database db) async {
    for (final table in [
      'notes',
      'vault_files',
      'tasks',
      'folders',
      'collections',
      'bookmarks',
    ]) {
      await _addColumnIfMissing(db, table, 'vault_id', 'TEXT');
    }

    for (final table in ['folders', 'collections', 'bookmarks']) {
      await _addColumnIfMissing(db, table, 'updated_at', 'TEXT');

      await _addColumnIfMissing(
        db,
        table,
        'sync_status',
        "TEXT NOT NULL DEFAULT 'pending'",
      );
    }

    await _addColumnIfMissing(
      db,
      'collections',
      'is_deleted',
      'INTEGER NOT NULL DEFAULT 0',
    );

    await _addColumnIfMissing(
      db,
      'bookmarks',
      'is_deleted',
      'INTEGER NOT NULL DEFAULT 0',
    );

    await _addColumnIfMissing(db, 'collection_items', 'created_at', 'TEXT');

    await _addColumnIfMissing(
      db,
      'collection_items',
      'sync_status',
      "TEXT NOT NULL DEFAULT 'pending'",
    );

    await _rebuildReadingSessions(db);

    await db.execute('''
      CREATE TABLE IF NOT EXISTS vaults (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        owner_id TEXT,
        is_personal INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS vault_members (
        id TEXT PRIMARY KEY,
        vault_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'member',
        status TEXT NOT NULL DEFAULT 'active',
        added_at TEXT NOT NULL,
        updated_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        UNIQUE(vault_id, user_id)
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_vault_members_user
      ON vault_members(user_id, status)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_vault_members_vault
      ON vault_members(vault_id, status)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue (
        id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        payload TEXT,
        status TEXT NOT NULL DEFAULT 'pending',
        retry_count INTEGER NOT NULL DEFAULT 0,
        last_error TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_sync_queue_status
      ON sync_queue(status, created_at)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_conflicts (
        id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        local_payload TEXT,
        remote_payload TEXT,
        resolution TEXT,
        status TEXT NOT NULL DEFAULT 'unresolved',
        created_at TEXT NOT NULL,
        resolved_at TEXT
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_sync_conflicts_status
      ON sync_conflicts(status, created_at)
    ''');
  }

  // ============================================================
  // VERSION 6 MIGRATION
  // ============================================================

  Future<void> _upgradeToV6(Database db) async {
    await _addColumnIfMissing(db, 'comments', 'parent_comment_id', 'TEXT');
    await _addColumnIfMissing(db, 'comments', 'deleted_at', 'TEXT');

    await _addColumnIfMissing(
      db,
      'comments',
      'version',
      'INTEGER NOT NULL DEFAULT 1',
    );

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_comments_parent
      ON comments(parent_comment_id, is_deleted, created_at)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_comments_sync
      ON comments(sync_status, updated_at)
    ''');
  }

  // ============================================================
  // VERSION 10 MIGRATION
  // ============================================================

  Future<void> _upgradeToV10(Database db) async {
    await _addColumnIfMissing(
      db,
      'bookmarks',
      'category',
      "TEXT NOT NULL DEFAULT 'Other'",
    );
  }

  // ============================================================
  // VERSION 11 MIGRATION: AI CONVERSATIONS
  // ============================================================

  Future<void> _upgradeToV11(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ai_conversations (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL DEFAULT 'New conversation',
        mode TEXT NOT NULL DEFAULT 'conversation',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ai_messages (
        id TEXT PRIMARY KEY,
        conversation_id TEXT NOT NULL,
        role TEXT NOT NULL,
        content TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_ai_conversations_updated
      ON ai_conversations(updated_at)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_ai_messages_conversation
      ON ai_messages(conversation_id, created_at)
    ''');
  }

  // ============================================================
  // VERSION 15 MIGRATION: AI CONVERSATION ACCOUNT OWNERSHIP
  // ============================================================

  Future<void> _upgradeToV15(Database db) async {
    await _addColumnIfMissing(db, 'ai_conversations', 'user_id', 'TEXT NULL');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_ai_conversations_user_updated
      ON ai_conversations(user_id, updated_at)
    ''');
  }
  // ============================================================
  // VERSION 16 MIGRATION: VAULT FILE DESCRIPTION
  // ============================================================

  Future<void> _upgradeToV16(Database db) async {
    await _addColumnIfMissing(db, 'vault_files', 'description', 'TEXT');
  }
  // ============================================================
  // VERSION 17 MIGRATION: FILE-FOLDER RELATIONSHIPS
  // ============================================================

  Future<void> _upgradeToV17(Database db) async {
    await _addColumnIfMissing(db, 'vault_files', 'folder_id', 'TEXT');

    await db.execute('''
    CREATE INDEX IF NOT EXISTS idx_vault_files_folder
    ON vault_files(folder_id)
  ''');
  }
  // ============================================================
  // VERSION 12 MIGRATION
  // ============================================================

  Future<void> _upgradeToV12(Database db) async {
    await _addColumnIfMissing(db, 'reading_sessions', 'updated_at', 'TEXT');

    await _addColumnIfMissing(
      db,
      'reading_sessions',
      'sync_status',
      "TEXT NOT NULL DEFAULT 'pending'",
    );

    final columns = await db.rawQuery('PRAGMA table_info(reading_sessions)');

    final requiredNullable = {'task_id', 'linked_item_id', 'linked_item_type'};

    final hasRequiredNotNull = columns.any(
      (column) =>
          requiredNullable.contains(column['name']) &&
          (column['notnull'] as int? ?? 0) == 1,
    );

    if (hasRequiredNotNull) {
      await db.execute('''
        CREATE TABLE reading_sessions_v12 (
          id TEXT PRIMARY KEY,
          task_id TEXT,
          linked_item_id TEXT,
          linked_item_type TEXT,
          started_at TEXT NOT NULL,
          ended_at TEXT,
          duration_seconds INTEGER NOT NULL DEFAULT 0,
          status TEXT NOT NULL DEFAULT 'running',
          created_at TEXT NOT NULL,
          updated_at TEXT,
          sync_status TEXT NOT NULL DEFAULT 'pending'
        )
      ''');

      await db.execute('''
        INSERT INTO reading_sessions_v12 (
          id, task_id, linked_item_id, linked_item_type, started_at,
          ended_at, duration_seconds, status, created_at, updated_at,
          sync_status
        )
        SELECT
          id, task_id, linked_item_id, linked_item_type, started_at,
          ended_at, duration_seconds, status, created_at, updated_at,
          sync_status
        FROM reading_sessions
      ''');

      await db.execute('DROP TABLE reading_sessions');

      await db.execute(
        'ALTER TABLE reading_sessions_v12 RENAME TO reading_sessions',
      );

      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_reading_sessions_task
        ON reading_sessions(task_id, started_at)
      ''');
    }
  }

  // ============================================================
  // VERSION 13 MIGRATION
  // ============================================================

  Future<void> _upgradeToV13(Database db) async {
    await _addColumnIfMissing(db, 'notes', 'created_at', 'TEXT');

    final now = DateTime.now().toIso8601String();

    await db.update('notes', {'created_at': now}, where: 'created_at IS NULL');
  }

  // ============================================================
  // VERSION 14 MIGRATION: NOTES DESCRIPTION
  // ============================================================

  Future<void> _upgradeToV14(Database db) async {
    // Existing databases may not have this column.
    // Add it only when it is missing.
    await _addColumnIfMissing(db, 'notes', 'description', 'TEXT');
  }

  // ============================================================
  // DEMO DATA
  // ============================================================

  Future<void> _seedDemoDataIfEmpty(Database db) async {
    final tables = ['notes', 'vault_files', 'tasks', 'bookmarks'];

    for (final table in tables) {
      final rows = await db.rawQuery('SELECT COUNT(*) AS count FROM $table');

      if ((rows.first['count'] as int? ?? 0) > 0) {
        return;
      }
    }

    final now = DateTime.now();
    final batch = db.batch();

    const bookmarkCategories = [
      'Tech',
      'Education',
      'Tools',
      'Social Media',
      'Entertainment',
      'News',
      'Shopping',
      'Finance',
      'Other',
      'Tech',
    ];

    for (var index = 1; index <= 10; index++) {
      final suffix = index.toString().padLeft(2, '0');

      final timestamp = now.subtract(Duration(days: index)).toIso8601String();

      final noteId = 'demo-note-$suffix';

      final category = index % 3 == 0
          ? 'Study'
          : index % 3 == 1
          ? 'Personal'
          : 'Work';

      batch.insert('notes', {
        'id': noteId,
        'title': 'Sample note $index',
        'content':
            'This is sample note $index. Edit it or create your own note.',
        'category': category,
        'description': 'abX demo content',
        'is_favorite': 0,
        'is_deleted': 0,
        'updated_at': timestamp,
        'sync_status': 'synced',
      });

      batch.insert('tasks', {
        'id': 'demo-task-$suffix',
        'title': 'Sample task $index',
        'description': 'A sample task you can edit or complete.',
        'due_at': now.add(Duration(days: index)).toIso8601String(),
        'completed': 0,
        'linked_item_id': noteId,
        'linked_item_type': 'note',
        'created_at': timestamp,
        'updated_at': timestamp,
        'priority': 'normal',
        'is_deleted': 0,
        'sync_status': 'synced',
      });

      batch.insert('bookmarks', {
        'id': 'demo-bookmark-$suffix',
        'title': 'Sample bookmark $index',
        'url': 'https://example.com/sample-$index',
        'description': 'A sample saved link for abX.',
        'category': bookmarkCategories[index - 1],
        'created_at': timestamp,
        'updated_at': timestamp,
        'is_favorite': 0,
        'is_deleted': 0,
        'sync_status': 'synced',
        'vault_id': null,
      });

      batch.insert('comments', {
        'id': 'demo-comment-$suffix',
        'item_id': noteId,
        'item_type': 'note',
        'vault_id': null,
        'author_id': 'local-user',
        'author_name': 'You',
        'body': 'Sample discussion for note $index.',
        'created_at': timestamp,
        'updated_at': null,
        'parent_comment_id': null,
        'deleted_at': null,
        'version': 1,
        'is_deleted': 0,
        'sync_status': 'synced',
      });

      batch.insert('collections', {
        'id': 'demo-collection-$suffix',
        'name': 'Sample collection $index',
        'description': 'A sample collection for organizing saved content.',
        'created_at': timestamp,
        'updated_at': timestamp,
        'is_deleted': 0,
        'sync_status': 'synced',
      });

      batch.insert('folders', {
        'id': 'demo-folder-$suffix',
        'name': 'Sample folder $index',
        'parent_id': null,
        'created_at': timestamp,
        'updated_at': timestamp,
        'is_deleted': 0,
        'sync_status': 'synced',
      });
    }

    for (final category in ['document', 'photo', 'video']) {
      for (var index = 1; index <= 10; index++) {
        final suffix = index.toString().padLeft(2, '0');

        final timestamp = now.subtract(Duration(days: index)).toIso8601String();

        final videoSubcategory = index % 3 == 0
            ? 'Study'
            : index % 3 == 1
            ? 'Personal'
            : 'Work';

        batch.insert('vault_files', {
          'id': 'demo-$category-$suffix',
          'name': 'Sample $category $index',
          'path': '',
          'mime_type': null,
          'size_bytes': 0,
          'category': category,
          'subcategory': category == 'video' ? videoSubcategory : 'Personal',
          'description':
              'Sample $category entry. Replace with an imported file.',
          'is_favorite': 0,
          'is_deleted': 0,
          'updated_at': timestamp,
          'sync_status': 'synced',
        });
      }
    }

    await batch.commit(noResult: true);
  }

  // ============================================================
  // REBUILD READING SESSIONS
  // ============================================================

  Future<void> _rebuildReadingSessions(Database db) async {
    final info = await db.rawQuery('PRAGMA table_info(reading_sessions)');

    if (info.isEmpty) return;

    final columns = {for (final row in info) row['name'] as String: row};

    final taskRequired = (columns['task_id']?['notnull'] as int? ?? 0) == 1;

    final itemRequired =
        (columns['linked_item_id']?['notnull'] as int? ?? 0) == 1;

    final typeRequired =
        (columns['linked_item_type']?['notnull'] as int? ?? 0) == 1;

    if (!taskRequired && !itemRequired && !typeRequired) {
      return;
    }

    await db.execute('''
      ALTER TABLE reading_sessions
      RENAME TO reading_sessions_old
    ''');

    await db.execute('''
      CREATE TABLE reading_sessions (
        id TEXT PRIMARY KEY,
        task_id TEXT,
        linked_item_id TEXT,
        linked_item_type TEXT,
        started_at TEXT NOT NULL,
        ended_at TEXT,
        duration_seconds INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'running',
        created_at TEXT NOT NULL,
        updated_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      INSERT INTO reading_sessions (
        id, task_id, linked_item_id, linked_item_type, started_at,
        ended_at, duration_seconds, status, created_at, updated_at,
        sync_status
      )
      SELECT
        id, task_id, linked_item_id, linked_item_type, started_at,
        ended_at, duration_seconds, status, created_at, updated_at,
        sync_status
      FROM reading_sessions_old
    ''');

    await db.execute('DROP TABLE reading_sessions_old');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_reading_sessions_task
      ON reading_sessions(task_id, started_at)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_reading_sessions_item
      ON reading_sessions(linked_item_id, linked_item_type)
    ''');
  }

  // ============================================================
  // ADD COLUMN SAFELY
  // ============================================================

  Future<void> _addColumnIfMissing(
    Database db,
    String table,
    String column,
    String definition,
  ) async {
    final result = await db.rawQuery('PRAGMA table_info($table)');

    final columns = result.map((item) => item['name'] as String).toSet();

    if (!columns.contains(column)) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
    }
  }

  /// Clears locally stored user content after a confirmed account deletion.
  /// The database schema and migration history are preserved.
  Future<void> clearAllUserData() async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.execute('UPDATE comments SET parent_comment_id = NULL');

      const tables = [
        'ai_messages',
        'comments',
        'reminders',
        'collection_items',
        'sync_conflicts',
        'sync_queue',
        'reading_sessions',
        'bookmarks',
        'notes',
        'vault_files',
        'folders',
        'tasks',
        'collections',
        'vault_members',
        'vaults',
        'ai_conversations',
      ];

      for (final table in tables) {
        await txn.delete(table);
      }
    });

    final documents = await getApplicationDocumentsDirectory();

    final contentDirectory = Directory(p.join(documents.path, 'vault_files'));

    if (await contentDirectory.exists()) {
      await contentDirectory.delete(recursive: true);
    }

    await NotificationService.instance.cancelAll();
  }
}
