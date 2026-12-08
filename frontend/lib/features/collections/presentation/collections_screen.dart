
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/database/local_database.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';
import '../../../shared/widgets/shared_widgets.dart';

class CollectionsScreen extends StatefulWidget {
  const CollectionsScreen({super.key});

  @override
  State<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends State<CollectionsScreen> {
  Future<List<Map<String, Object?>>> _load() async {
    final db = await LocalDatabase.instance.database;
    return db.query(
      'collections',
      where: 'is_deleted = 0',
      orderBy: 'created_at DESC',
    );
  }

  Future<void> _createCollection() async {
    final controller = TextEditingController();

    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New collection'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Collection name',
            hintText: 'e.g. University Research',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.pop(context, value);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (name == null || name.trim().isEmpty) return;

    final db = await LocalDatabase.instance.database;
    final now = DateTime.now().toIso8601String();

    await db.insert('collections', {
      'id': const Uuid().v4(),
      'name': name.trim(),
      'description': null,
      'created_at': now,
      'updated_at': now,
      'is_deleted': 0,
      'sync_status': 'pending',
      'vault_id': null,
    });

    if (mounted) setState(() {});
  }

  Future<void> _openCollection(Map<String, Object?> collection) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CollectionDetailScreen(
          collectionId: collection['id'] as String,
          collectionName: collection['name'] as String,
        ),
      ),
    );

    if (mounted) setState(() {});
  }

  Future<void> _deleteCollection(String id) async {
    final db = await LocalDatabase.instance.database;

    await db.delete(
      'collection_items',
      where: 'collection_id = ?',
      whereArgs: [id],
    );

    await db.update(
      'collections',
      {
        'is_deleted': 1,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Collections'),
        actions: const [AbxAppBarActions()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createCollection,
        icon: const Icon(Icons.add),
        label: const Text('New collection'),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _load(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final collections = snapshot.data ?? [];

          if (collections.isEmpty) {
            return const EmptyState(
              title: 'No collections yet',
              subtitle:
                  'Create collections to group notes, documents, photos, and other vault content.',
              icon: Icons.collections_bookmark_outlined,
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: collections.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = collections[index];

              return VaultCard(
                child: ListTile(
                  onTap: () => _openCollection(item),
                  leading: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.paleCoral,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.collections_bookmark_outlined,
                      color: AppColors.coral,
                    ),
                  ),
                  title: Text(
                    '${item['name']}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Open collection'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'delete') {
                        await _deleteCollection(item['id'] as String);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete collection'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class CollectionDetailScreen extends StatefulWidget {
  const CollectionDetailScreen({
    super.key,
    required this.collectionId,
    required this.collectionName,
  });

  final String collectionId;
  final String collectionName;

  @override
  State<CollectionDetailScreen> createState() =>
      _CollectionDetailScreenState();
}

class _CollectionDetailScreenState extends State<CollectionDetailScreen> {
  Future<List<Map<String, Object?>>> _loadItems() async {
    final db = await LocalDatabase.instance.database;

    return db.rawQuery(
      '''
      SELECT ci.item_id, ci.item_type,
             COALESCE(n.title, vf.name, b.title, 'Vault item') AS item_name
      FROM collection_items ci
      LEFT JOIN notes n
        ON ci.item_id = n.id AND ci.item_type = 'note'
      LEFT JOIN vault_files vf
        ON ci.item_id = vf.id AND ci.item_type IN ('document', 'photo', 'video')
      LEFT JOIN bookmarks b
        ON ci.item_id = b.id AND ci.item_type = 'bookmark'
      WHERE ci.collection_id = ?
      ORDER BY item_name COLLATE NOCASE
      ''',
      [widget.collectionId],
    );
  }

  Future<void> _addItems() async {
    final db = await LocalDatabase.instance.database;

    final notes = await db.query(
      'notes',
      where: 'is_deleted = 0',
      orderBy: 'updated_at DESC',
    );

    final files = await db.query(
      'vault_files',
      where: 'is_deleted = 0',
      orderBy: 'updated_at DESC',
    );

    final choices = <Map<String, String>>[
      ...notes.map((item) => {
            'id': item['id'] as String,
            'type': 'note',
            'name': item['title'] as String,
          }),
      ...files.map((item) => {
            'id': item['id'] as String,
            'type': item['category'] as String,
            'name': item['name'] as String,
          }),
    ];

    if (!mounted) return;

    final selected = <String>{};

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add vault items'),
          content: SizedBox(
            width: 420,
            height: 420,
            child: choices.isEmpty
                ? const Center(child: Text('No content available yet.'))
                : ListView.builder(
                    itemCount: choices.length,
                    itemBuilder: (context, index) {
                      final item = choices[index];
                      final key = '${item['type']}:${item['id']}';

                      return CheckboxListTile(
                        value: selected.contains(key),
                        title: Text(item['name']!),
                        subtitle: Text(item['type']!),
                        onChanged: (checked) {
                          setDialogState(() {
                            if (checked == true) {
                              selected.add(key);
                            } else {
                              selected.remove(key);
                            }
                          });
                        },
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Add selected'),
            ),
          ],
        ),
      ),
    );

    if (selected.isEmpty) return;

    await db.transaction((txn) async {
      for (final key in selected) {
        final parts = key.split(':');
        await txn.insert(
          'collection_items',
          {
            'collection_id': widget.collectionId,
            'item_id': parts[1],
            'item_type': parts[0],
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });

    if (mounted) setState(() {});
  }

  Future<void> _removeItem(String id, String type) async {
    final db = await LocalDatabase.instance.database;

    await db.delete(
      'collection_items',
      where: 'collection_id = ? AND item_id = ? AND item_type = ?',
      whereArgs: [widget.collectionId, id, type],
    );

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.collectionName),
        actions: const [AbxAppBarActions()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addItems,
        icon: const Icon(Icons.add),
        label: const Text('Add items'),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _loadItems(),
        builder: (context, snapshot) {
          final items = snapshot.data ?? [];

          if (items.isEmpty) {
            return const EmptyState(
              title: 'This collection is empty',
              subtitle: 'Add notes and files to this collection.',
              icon: Icons.inventory_2_outlined,
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];

              return VaultCard(
                child: ListTile(
                  leading: Icon(
                    Icons.insert_drive_file_outlined,
                    color: AppColors.coral,
                  ),
                  title: Text('${item['item_name']}'),
                  subtitle: Text('${item['item_type']}'),
                  trailing: IconButton(
                    tooltip: 'Remove from collection',
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => _removeItem(
                      item['item_id'] as String,
                      item['item_type'] as String,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
