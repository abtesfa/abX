import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/local_database.dart';
import '../../../core/services/import_export_service.dart';
import '../../../core/services/sync_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../content/presentation/content_detail_screen.dart';

enum UtilityKind {
  search,
  folders,
  favorites,
  recycleBin,
  import,
  export,
  sync,
  share,
}

class _VaultEntry {
  const _VaultEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.table,
    required this.itemType,
  });

  final String id;
  final String title;
  final String subtitle;
  final String table;
  final String itemType;
}

class UtilityScreen extends StatefulWidget {
  const UtilityScreen({super.key, required this.kind, this.initialQuery = ''});

  final UtilityKind kind;
  final String initialQuery;

  @override
  State<UtilityScreen> createState() => _UtilityScreenState();
}

class _UtilityScreenState extends State<UtilityScreen> {
  String query = '';
  late final TextEditingController _searchController;
  String status = 'Checking connection...';
  bool loading = false;
  String? _currentFolderId;
  String? _currentFolderName;

  @override
  void initState() {
    super.initState();
    query = widget.initialQuery;
    _searchController = TextEditingController(text: query);
    _refreshStatus();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get title => switch (widget.kind) {
    UtilityKind.search => 'Search your vault',
    UtilityKind.folders => 'My Folders',
    UtilityKind.favorites => 'Favorites',
    UtilityKind.recycleBin => 'Recycle Bin',
    UtilityKind.import => 'Import files',
    UtilityKind.export => 'Export your vault',
    UtilityKind.sync => 'Backup & Sync',
    UtilityKind.share => 'Share',
  };

  Future<void> _refreshStatus() async {
    final value = await SyncService().syncStatus();

    if (mounted) {
      setState(() => status = value);
    }
  }

  Future<void> _syncNow() async {
    if (loading) return;
    setState(() => loading = true);

    try {
      final report = await SyncService().syncAll();
      await _refreshStatus();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sync complete: ${report.uploaded} uploaded, '
            '${report.downloaded} downloaded.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Sync failed: $error')));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<List<_VaultEntry>> _loadEntries({
    required bool favorites,
    required bool deleted,
  }) async {
    final db = await LocalDatabase.instance.database;
    final entries = <_VaultEntry>[];

    final noteWhere = favorites
        ? 'is_favorite = 1 AND is_deleted = 0'
        : deleted
        ? 'is_deleted = 1'
        : 'is_deleted = 0 AND (title LIKE ? OR content LIKE ?)';

    final noteArgs = favorites || deleted ? null : ['%$query%', '%$query%'];

    final notes = await db.query(
      'notes',
      where: noteWhere,
      whereArgs: noteArgs,
      orderBy: 'updated_at DESC',
    );

    entries.addAll(
      notes.map(
        (item) => _VaultEntry(
          id: item['id'] as String,
          title: item['title'] as String,
          subtitle: 'Note',
          table: 'notes',
          itemType: 'note',
        ),
      ),
    );

    final fileWhere = favorites
        ? 'is_favorite = 1 AND is_deleted = 0'
        : deleted
        ? 'is_deleted = 1'
        : 'is_deleted = 0 AND name LIKE ?';

    final fileArgs = favorites || deleted ? null : ['%$query%'];

    final files = await db.query(
      'vault_files',
      where: fileWhere,
      whereArgs: fileArgs,
      orderBy: 'updated_at DESC',
    );

    entries.addAll(
      files.map(
        (item) => _VaultEntry(
          id: item['id'] as String,
          title: item['name'] as String,
          subtitle: item['category'] as String,
          table: 'vault_files',
          itemType: item['category'] as String,
        ),
      ),
    );

    final bookmarkWhere = favorites
        ? 'is_favorite = 1 AND is_deleted = 0'
        : deleted
        ? 'is_deleted = 1'
        : 'is_deleted = 0 AND (title LIKE ? OR url LIKE ?)';

    final bookmarkArgs = favorites || deleted ? null : ['%$query%', '%$query%'];

    final bookmarks = await db.query(
      'bookmarks',
      where: bookmarkWhere,
      whereArgs: bookmarkArgs,
      orderBy: 'created_at DESC',
    );

    entries.addAll(
      bookmarks.map(
        (item) => _VaultEntry(
          id: item['id'] as String,
          title: item['title'] as String,
          subtitle: item['url'] as String,
          table: 'bookmarks',
          itemType: 'bookmark',
        ),
      ),
    );

    return entries;
  }

  Future<void> _openEntry(_VaultEntry entry) async {
    if (entry.table == 'bookmarks') {
      await Clipboard.setData(ClipboardData(text: entry.subtitle));

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Bookmark link copied.')));
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ContentDetailScreen(itemId: entry.id, itemType: entry.itemType),
      ),
    );

    if (!mounted) return;

    setState(() {});
  }

  Future<void> _restore(_VaultEntry entry) async {
    final db = await LocalDatabase.instance.database;

    await db.update(
      entry.table,
      {'is_deleted': 0, 'sync_status': 'pending'},
      where: 'id = ?',
      whereArgs: [entry.id],
    );

    if (mounted) setState(() {});
  }

  Future<void> _permanentlyDelete(_VaultEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete permanently?'),
        content: Text('"${entry.title}" will be permanently removed from abX.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final db = await LocalDatabase.instance.database;

    await db.delete(entry.table, where: 'id = ?', whereArgs: [entry.id]);

    if (mounted) setState(() {});
  }

  Future<void> _toggleFavorite(_VaultEntry entry) async {
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      entry.table,
      columns: ['is_favorite'],
      where: 'id = ?',
      whereArgs: [entry.id],
      limit: 1,
    );

    if (rows.isEmpty) return;

    final current = (rows.first['is_favorite'] as int? ?? 0) == 1;

    await db.update(
      entry.table,
      {'is_favorite': current ? 0 : 1, 'sync_status': 'pending'},
      where: 'id = ?',
      whereArgs: [entry.id],
    );

    if (mounted) setState(() {});
  }

  Future<void> _importFiles() async {
    if (loading) return;

    setState(() => loading = true);

    try {
      final files = await ImportExportService().importFiles();
      final db = await LocalDatabase.instance.database;

      for (final file in files) {
        final extension = p.extension(file.path).toLowerCase();

        final category = switch (extension) {
          '.mp4' || '.mov' || '.mkv' || '.avi' => 'video',
          '.jpg' || '.jpeg' || '.png' || '.gif' || '.webp' => 'photo',
          _ => 'document',
        };

        await db.insert('vault_files', {
          'id': const Uuid().v4(),
          'name': p.basename(file.path),
          'path': file.path,
          'mime_type': null,
          'size_bytes': await file.length(),
          'category': category,
          'folder_id': _currentFolderId,
          'updated_at': DateTime.now().toIso8601String(),
          'sync_status': 'pending',
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Imported ${files.length} file(s).')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Import failed: $error')));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _exportVault() async {
    try {
      final db = await LocalDatabase.instance.database;

      final notes = await db.query('notes', where: 'is_deleted = 0');

      final files = await db.query('vault_files', where: 'is_deleted = 0');

      final bookmarks = await db.query('bookmarks', where: 'is_deleted = 0');

      final payload = {
        'format': 'my_vault_export',
        'version': 1,
        'exported_at': DateTime.now().toIso8601String(),
        'notes': notes,
        'files': files,
        'bookmarks': bookmarks,
      };

      final directory = await getTemporaryDirectory();
      final exportFile = File(p.join(directory.path, 'my_vault_export.json'));

      await exportFile.writeAsString(
        const JsonEncoder.withIndent('  ').convert(payload),
      );

      await Share.shareXFiles([
        XFile(exportFile.path),
      ], text: 'abX data export');
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Export failed: $error')));
    }
  }

  Future<void> _createFolder() async {
    final controller = TextEditingController();

    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create folder'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Folder name'),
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

    await db.insert('folders', {
      'id': const Uuid().v4(),
      'name': name.trim(),
      'parent_id': _currentFolderId,
      'created_at': now,
      'updated_at': now,
      'is_deleted': 0,
      'sync_status': 'pending',
    });

    if (mounted) setState(() {});
  }

  Future<void> _deleteFolder(String id) async {
    final db = await LocalDatabase.instance.database;

    final childFolders = await db.query(
      'folders',
      columns: ['id'],
      where: 'parent_id = ? AND is_deleted = 0',
      whereArgs: [id],
      limit: 1,
    );

    final childFiles = await db.query(
      'vault_files',
      columns: ['id'],
      where: 'folder_id = ? AND is_deleted = 0',
      whereArgs: [id],
      limit: 1,
    );

    if (childFolders.isNotEmpty || childFiles.isNotEmpty) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This folder contains files or subfolders. '
            'Move or delete them first.',
          ),
        ),
      );
      return;
    }

    await db.update(
      'folders',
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

  Future<List<Map<String, Object?>>> _loadFolders() async {
    final db = await LocalDatabase.instance.database;

    return db.query(
      'folders',
      where: 'is_deleted = 0 AND parent_id IS ?',
      whereArgs: [_currentFolderId],
      orderBy: 'created_at DESC',
    );
  }

  Future<List<Map<String, Object?>>> _loadFolderFiles() async {
    final db = await LocalDatabase.instance.database;

    return db.query(
      'vault_files',
      where: 'is_deleted = 0 AND folder_id IS ?',
      whereArgs: [_currentFolderId],
      orderBy: 'updated_at DESC',
    );
  }

  Future<void> _openFolderFile(Map<String, Object?> file) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ContentDetailScreen(
          itemId: file['id'] as String,
          itemType: file['category'] as String,
        ),
      ),
    );

    if (mounted) setState(() {});
  }

  Future<void> _deleteFolderFile(String id) async {
    final db = await LocalDatabase.instance.database;

    await db.update(
      'vault_files',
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

  Future<void> _moveFolderFile(Map<String, Object?> file) async {
    final db = await LocalDatabase.instance.database;

    final folders = await db.query(
      'folders',
      columns: ['id', 'name'],
      where: 'is_deleted = 0',
      orderBy: 'name ASC',
    );

    if (!mounted) return;

    final availableFolderIds = folders
        .map((folder) => folder['id'] as String)
        .toSet();

    final existingFolderId = file['folder_id'] as String?;

    String selectedFolderId =
        existingFolderId != null &&
            availableFolderIds.contains(existingFolderId)
        ? existingFolderId
        : '';

    final destination = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Move file to folder'),
              content: DropdownButtonFormField<String>(
                initialValue: selectedFolderId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Destination folder',
                ),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Root (no folder)'),
                  ),
                  ...folders.map(
                    (folder) => DropdownMenuItem(
                      value: folder['id'] as String,
                      child: Text('${folder['name']}'),
                    ),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() {
                      selectedFolderId = value;
                    });
                  }
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, selectedFolderId),
                  child: const Text('Move'),
                ),
              ],
            );
          },
        );
      },
    );

    if (destination == null) return;

    await db.update(
      'vault_files',
      {
        'folder_id': destination.isEmpty ? null : destination,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [file['id']],
    );

    if (!mounted) return;

    setState(() {});

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('File moved successfully.')));
  }

  Widget _foldersView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (_currentFolderId != null)
              IconButton(
                tooltip: 'Back to parent folder',
                onPressed: () async {
                  final db = await LocalDatabase.instance.database;

                  final current = await db.query(
                    'folders',
                    where: 'id = ?',
                    whereArgs: [_currentFolderId],
                    limit: 1,
                  );

                  if (current.isEmpty || !mounted) return;

                  final parentId = current.first['parent_id'] as String?;

                  String? parentName;

                  if (parentId != null) {
                    final parent = await db.query(
                      'folders',
                      where: 'id = ?',
                      whereArgs: [parentId],
                      limit: 1,
                    );

                    if (parent.isNotEmpty) {
                      parentName = parent.first['name'] as String?;
                    }
                  }

                  if (!mounted) return;

                  setState(() {
                    _currentFolderId = parentId;
                    _currentFolderName = parentName;
                  });
                },
                icon: const Icon(Icons.arrow_back),
              ),
            Expanded(
              child: Text(
                _currentFolderName ?? 'All folders and files',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _createFolder,
              icon: const Icon(Icons.create_new_folder_outlined),
              label: const Text('New folder'),
            ),
            OutlinedButton.icon(
              onPressed: loading ? null : _importFiles,
              icon: const Icon(Icons.upload_file),
              label: const Text('Import files'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: FutureBuilder<List<Map<String, Object?>>>(
            future: _loadFolders(),
            builder: (context, folderSnapshot) {
              if (folderSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (folderSnapshot.hasError) {
                return Center(
                  child: Text(
                    'Could not load folders: ${folderSnapshot.error}',
                  ),
                );
              }

              final folders = folderSnapshot.data ?? [];

              return FutureBuilder<List<Map<String, Object?>>>(
                future: _loadFolderFiles(),
                builder: (context, fileSnapshot) {
                  if (fileSnapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (fileSnapshot.hasError) {
                    return Center(
                      child: Text(
                        'Could not load files: ${fileSnapshot.error}',
                      ),
                    );
                  }

                  final files = fileSnapshot.data ?? [];

                  if (folders.isEmpty && files.isEmpty) {
                    return const EmptyState(
                      title: 'This folder is empty',
                      subtitle: 'Create a folder or import files here.',
                      icon: Icons.folder_open,
                    );
                  }

                  return ListView(
                    children: [
                      // FOLDERS
                      ...folders.map((folder) {
                        final id = folder['id'] as String;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: VaultCard(
                            child: ListTile(
                              leading: Icon(
                                Icons.folder,
                                color: AppColors.coral,
                                size: 30,
                              ),
                              title: Text('${folder['name']}'),
                              subtitle: const Text('Folder'),
                              onTap: () {
                                setState(() {
                                  _currentFolderId = id;
                                  _currentFolderName = folder['name'] as String;
                                });
                              },
                              trailing: IconButton(
                                tooltip: 'Delete folder',
                                onPressed: () => _deleteFolder(id),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppColors.danger,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),

                      // FILES
                      ...files.map((file) {
                        final id = file['id'] as String;
                        final category =
                            file['category'] as String? ?? 'document';

                        final fileIcon = switch (category) {
                          'photo' => Icons.image_outlined,
                          'video' => Icons.video_file_outlined,
                          _ => Icons.insert_drive_file_outlined,
                        };

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: VaultCard(
                            child: ListTile(
                              leading: Icon(
                                fileIcon,
                                color: AppColors.coral,
                                size: 28,
                              ),
                              title: Text(
                                '${file['name']}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(category.toUpperCase()),
                              onTap: () => _openFolderFile(file),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Move to folder',
                                    onPressed: () => _moveFolderFile(file),
                                    icon: const Icon(
                                      Icons.drive_file_move_outlined,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Move file to recycle bin',
                                    onPressed: () => _deleteFolderFile(id),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: AppColors.danger,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<int> _pendingCount() {
    return SyncService().pendingChangesCount();
  }

  Widget _entriesView({required bool favorites, required bool deleted}) {
    return FutureBuilder<List<_VaultEntry>>(
      future: _loadEntries(favorites: favorites, deleted: deleted),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Unable to load items: ${snapshot.error}'));
        }

        final entries = snapshot.data ?? [];

        if (entries.isEmpty) {
          return EmptyState(
            title: deleted
                ? 'Recycle bin is empty'
                : favorites
                ? 'No favorites yet'
                : 'No matching items',
            subtitle: deleted
                ? 'Deleted items will appear here.'
                : favorites
                ? 'Your favorite items will appear here.'
                : 'Try another search.',
            icon: deleted
                ? Icons.delete_outline
                : favorites
                ? Icons.favorite_border
                : Icons.search,
          );
        }

        return ListView.builder(
          itemCount: entries.length,
          itemBuilder: (context, index) {
            final entry = entries[index];

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: VaultCard(
                child: ListTile(
                  leading: Icon(
                    entry.table == 'notes'
                        ? Icons.note_outlined
                        : entry.table == 'bookmarks'
                        ? Icons.bookmark_outline
                        : Icons.insert_drive_file_outlined,
                    color: AppColors.coral,
                  ),
                  title: Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(entry.subtitle),
                  onTap: deleted ? null : () => _openEntry(entry),
                  trailing: deleted
                      ? Wrap(
                          spacing: 0,
                          children: [
                            IconButton(
                              tooltip: 'Restore',
                              onPressed: () => _restore(entry),
                              icon: const Icon(Icons.restore),
                            ),
                            IconButton(
                              tooltip: 'Delete permanently',
                              onPressed: () => _permanentlyDelete(entry),
                              icon: const Icon(
                                Icons.delete_forever_outlined,
                                color: AppColors.danger,
                              ),
                            ),
                          ],
                        )
                      : IconButton(
                          tooltip: favorites
                              ? 'Remove from favorites'
                              : 'Add to favorites',
                          onPressed: () => _toggleFavorite(entry),
                          icon: Icon(
                            favorites ? Icons.favorite : Icons.favorite_border,
                            color: favorites ? AppColors.danger : null,
                          ),
                        ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _syncView() {
    return FutureBuilder<int>(
      future: _pendingCount(),
      builder: (context, snapshot) {
        final pending = snapshot.data ?? 0;

        return ListView(
          children: [
            VaultCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.cloud_sync_outlined,
                    color: AppColors.coral,
                    size: 38,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    status,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text('$pending local change(s) waiting for synchronization.'),
                  const SizedBox(height: 8),
                  Text(
                    'Changes stay on this device while offline and sync with your account when the server is available.',
                    style: TextStyle(color: AppColors.secondary, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: loading ? null : _syncNow,
                    icon: loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.cloud_sync_outlined),
                    label: Text(loading ? 'Syncing...' : 'Sync now'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _refreshStatus,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Check connection'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final online = await SyncService().pingServer();

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            online
                                ? 'The backend health endpoint responded.'
                                : 'The backend is not reachable.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.wifi),
                    label: const Text('Test backend'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBody() {
    switch (widget.kind) {
      case UtilityKind.search:
        return Column(
          children: [
            VaultSearchField(
              hint: 'Search notes, files, and bookmarks...',
              controller: _searchController,
              onChanged: (value) => setState(() => query = value),
            ),
            const SizedBox(height: 12),
            Expanded(child: _entriesView(favorites: false, deleted: false)),
          ],
        );

      case UtilityKind.favorites:
        return _entriesView(favorites: true, deleted: false);

      case UtilityKind.recycleBin:
        return _entriesView(favorites: false, deleted: true);

      case UtilityKind.folders:
        return _foldersView();

      case UtilityKind.import:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Import documents, photos, videos, and other files into your local vault.',
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: loading ? null : _importFiles,
              icon: const Icon(Icons.upload_file),
              label: Text(loading ? 'Importing...' : 'Choose files'),
            ),
          ],
        );

      case UtilityKind.export:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Export your notes, file metadata, and bookmarks as a JSON file.',
            ),
            const SizedBox(height: 8),
            Text(
              'This export does not yet package the original file contents or provide full restore functionality.',
              style: TextStyle(color: AppColors.secondary, fontSize: 12),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _exportVault,
              icon: const Icon(Icons.ios_share),
              label: const Text('Export vault data'),
            ),
          ],
        );

      case UtilityKind.sync:
        return _syncView();

      case UtilityKind.share:
        return const EmptyState(
          title: 'Select an item to share',
          subtitle: 'Use the share action from an individual content item.',
          icon: Icons.share,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: const [AbxAppBarActions()]),
      body: Padding(padding: const EdgeInsets.all(16), child: _buildBody()),
    );
  }
}
