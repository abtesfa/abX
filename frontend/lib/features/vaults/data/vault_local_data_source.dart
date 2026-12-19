import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/local_database.dart';

class VaultLocalDataSource {
  final Uuid _uuid = const Uuid();

  static const String personalVaultName = 'My Personal Vault – Personal';

  Future<void> ensurePersonalVault() async {
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      'vaults',
      where: 'is_personal = 1 AND is_deleted = 0',
      orderBy: 'created_at ASC',
      limit: 1,
    );

    final now = DateTime.now().toIso8601String();

    if (rows.isNotEmpty) {
      // Preserve the existing vault ID and all content linked to it.
      final existing = rows.first;
      if (existing['name'] != personalVaultName) {
        await db.update(
          'vaults',
          {
            'name': personalVaultName,
            'description': 'Your private personal vault',
            'updated_at': now,
            'sync_status': 'pending',
          },
          where: 'id = ?',
          whereArgs: [existing['id']],
        );
      }
      return;
    }

    await db.insert('vaults', {
      'id': _uuid.v4(),
      'name': personalVaultName,
      'description': 'Your private personal vault',
      'owner_id': null,
      'is_personal': 1,
      'created_at': now,
      'updated_at': now,
      'is_deleted': 0,
      'sync_status': 'pending',
    });
  }

  Future<List<Map<String, Object?>>> getVaults() async {
    final db = await LocalDatabase.instance.database;

    return db.query(
      'vaults',
      where: 'is_deleted = 0',
      orderBy: 'is_personal DESC, created_at ASC',
    );
  }

  Future<String> createVault({
    required String name,
    String? description,
    bool isPersonal = false,
  }) async {
    final db = await LocalDatabase.instance.database;

    if (isPersonal) {
      await ensurePersonalVault();

      final existing = await db.query(
        'vaults',
        columns: ['id'],
        where: 'is_personal = 1 AND is_deleted = 0',
        orderBy: 'created_at ASC',
        limit: 1,
      );

      if (existing.isNotEmpty) {
        return existing.first['id'] as String;
      }
    }

    final now = DateTime.now().toIso8601String();
    final id = _uuid.v4();

    await db.insert('vaults', {
      'id': id,
      'name': name.trim(),
      'description': description?.trim(),
      'owner_id': null,
      'is_personal': isPersonal ? 1 : 0,
      'created_at': now,
      'updated_at': now,
      'is_deleted': 0,
      'sync_status': 'pending',
    });

    return id;
  }

  Future<List<Map<String, Object?>>> getMembers(String vaultId) async {
    final db = await LocalDatabase.instance.database;

    return db.query(
      'vault_members',
      where: 'vault_id = ?',
      whereArgs: [vaultId],
      orderBy: 'added_at ASC',
    );
  }

  Future<void> addMember({
    required String vaultId,
    required String userId,
    String role = 'viewer',
  }) async {
    final db = await LocalDatabase.instance.database;
    final now = DateTime.now().toIso8601String();

    await db.insert('vault_members', {
      'id': _uuid.v4(),
      'vault_id': vaultId,
      'user_id': userId.trim(),
      'role': role,
      'status': 'invited',
      'added_at': now,
      'updated_at': now,
      'sync_status': 'pending',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateMemberRole({
    required String memberId,
    required String role,
  }) async {
    final db = await LocalDatabase.instance.database;

    await db.update(
      'vault_members',
      {
        'role': role,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [memberId],
    );
  }

  Future<void> removeMember(String memberId) async {
    final db = await LocalDatabase.instance.database;

    await db.update(
      'vault_members',
      {
        'status': 'removed',
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [memberId],
    );
  }

  Future<void> assignContentToVault({
    required String itemId,
    required String itemType,
    String? vaultId,
  }) async {
    final table = switch (itemType) {
      'note' => 'notes',
      'task' => 'tasks',
      'collection' => 'collections',
      'bookmark' => 'bookmarks',
      'document' || 'photo' || 'video' || 'file' => 'vault_files',
      _ => throw ArgumentError('Unsupported content type: $itemType'),
    };

    final db = await LocalDatabase.instance.database;

    await db.update(
      table,
      {
        'vault_id': vaultId,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [itemId],
    );
  }

  Future<void> deleteVault(String vaultId) async {
    final db = await LocalDatabase.instance.database;

    await db.transaction((txn) async {
      final now = DateTime.now().toIso8601String();

      // Confirm this is an existing shared vault.
      final sourceVault = await txn.query(
        'vaults',
        columns: ['id', 'is_personal'],
        where: 'id = ?',
        whereArgs: [vaultId],
        limit: 1,
      );

      if (sourceVault.isEmpty) {
        throw StateError('Vault not found.');
      }

      if (sourceVault.first['is_personal'] == 1) {
        throw StateError('The Personal Vault cannot be deleted.');
      }

      // Find the existing Personal Vault.
      final personalVaults = await txn.query(
        'vaults',
        columns: ['id'],
        where: 'is_personal = 1 AND is_deleted = 0',
        orderBy: 'created_at ASC',
        limit: 1,
      );

      late final String personalVaultId;

      if (personalVaults.isNotEmpty) {
        personalVaultId = personalVaults.first['id'] as String;
      } else {
        // Create a Personal Vault if one does not exist.
        personalVaultId = _uuid.v4();

        await txn.insert('vaults', {
          'id': personalVaultId,
          'name': personalVaultName,
          'description': 'Your private personal vault',
          'owner_id': null,
          'is_personal': 1,
          'created_at': now,
          'updated_at': now,
          'is_deleted': 0,
          'sync_status': 'pending',
        });
      }

      // Move all content records without deleting or recreating them.
      for (final table in [
        'notes',
        'vault_files',
        'tasks',
        'folders',
        'collections',
        'bookmarks',
        'comments',
      ]) {
        await txn.update(
          table,
          {
            'vault_id': personalVaultId,
            'updated_at': now,
            'sync_status': 'pending',
          },
          where: 'vault_id = ?',
          whereArgs: [vaultId],
        );
      }

      // Mark the shared vault for deletion after moving its content.
      await txn.update(
        'vaults',
        {'is_deleted': 1, 'updated_at': now, 'sync_status': 'pending'},
        where: 'id = ? AND is_personal = 0',
        whereArgs: [vaultId],
      );

      // Mark its memberships as removed.
      await txn.update(
        'vault_members',
        {'status': 'removed', 'updated_at': now, 'sync_status': 'pending'},
        where: 'vault_id = ?',
        whereArgs: [vaultId],
      );
    });
  }
}
