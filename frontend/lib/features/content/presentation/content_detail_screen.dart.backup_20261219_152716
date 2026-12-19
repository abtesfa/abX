
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/database/local_database.dart';
import '../../../core/services/import_export_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';
import '../../../shared/widgets/content_schedule_button.dart';
import '../../../shared/widgets/content_vault_selector.dart';
import '../../../shared/widgets/reading_session_controls.dart';
import '../../comments/presentation/widgets/comments_section.dart';
import '../../notes/presentation/note_editor_screen.dart';
import '../../viewers/presentation/content_viewer_router.dart';

class ContentDetailScreen extends StatefulWidget {
  const ContentDetailScreen({
    super.key,
    required this.itemId,
    required this.itemType,
  });

  final String itemId;
  final String itemType;

  @override
  State<ContentDetailScreen> createState() =>
      _ContentDetailScreenState();
}

class _ContentDetailScreenState extends State<ContentDetailScreen> {
  late Future<Map<String, Object?>?> _itemFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _itemFuture = _getItem();
  }

  Future<Map<String, Object?>?> _getItem() async {
    final db = await LocalDatabase.instance.database;

    if (widget.itemType == 'bookmark') {
      final rows = await db.query(
        'bookmarks',
        where: 'id = ? AND is_deleted = 0',
        whereArgs: [widget.itemId],
        limit: 1,
      );

      return rows.isEmpty ? null : rows.first;
    }

    if (widget.itemType == 'note') {
      final rows = await db.query(
        'notes',
        where: 'id = ? AND is_deleted = 0',
        whereArgs: [widget.itemId],
        limit: 1,
      );

      return rows.isEmpty ? null : rows.first;
    }

    final rows = await db.query(
      'vault_files',
      where: 'id = ? AND is_deleted = 0',
      whereArgs: [widget.itemId],
      limit: 1,
    );

    return rows.isEmpty ? null : rows.first;
  }

  String _title(Map<String, Object?> item) {
    if (widget.itemType == 'note') {
      return item['title'] as String? ?? 'Untitled note';
    }

    if (widget.itemType == 'bookmark') {
      return item['title'] as String? ?? 'Saved link';
    }

    return item['name'] as String? ?? 'Vault item';
  }

  Future<void> _toggleFavorite(Map<String, Object?> item) async {
    final db = await LocalDatabase.instance.database;
    final current = (item['is_favorite'] as int? ?? 0) == 1;

    final table = switch (widget.itemType) {
      'note' => 'notes',
      'bookmark' => 'bookmarks',
      _ => 'vault_files',
    };

    await db.update(
      table,
      {
        'is_favorite': current ? 0 : 1,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [widget.itemId],
    );

    if (mounted) setState(_load);
  }

  Future<void> _share(Map<String, Object?> item) async {
    if (widget.itemType == 'note') {
      final title = _title(item);
      final content = item['content'] as String? ?? '';

      await ImportExportService().shareText(
        '$title\n\n$content',
      );

      return;
    }

    if (widget.itemType == 'bookmark') {
      await ImportExportService().shareText(
        '${_title(item)}\n${item['url'] ?? ''}',
      );
      return;
    }

    final path = item['path'] as String?;

    if (path == null || path.isEmpty) return;

    await ImportExportService().shareFile(path);
  }

  bool _canOpenInViewer(Map<String, Object?> item) {
    if (widget.itemType == 'bookmark') return (item['url'] as String? ?? '').isNotEmpty;
    if (widget.itemType == 'note') return false;
    final path = item['path']?.toString().toLowerCase() ?? '';
    final mime = item['mime_type']?.toString().toLowerCase() ?? '';
    final category = item['category']?.toString().toLowerCase() ?? '';
    return category == 'photo' || category == 'video' ||
        mime.startsWith('image/') || mime.startsWith('video/') ||
        mime == 'application/pdf' || path.endsWith('.pdf');
  }

  Future<void> _openInViewer(Map<String, Object?> item) async {
    await ContentViewerRouter.openItem(
      context,
      itemType: widget.itemType,
      item: item,
    );
  }

  Widget _preview(Map<String, Object?> item) {
    if (widget.itemType == 'note') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: SelectableText(
          item['content'] as String? ?? '',
          style: TextStyle(
            height: 1.7,
            fontSize: 15,
            color: AppColors.ink,
          ),
        ),
      );
    }

    if (widget.itemType == 'bookmark') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.link, size: 38, color: AppColors.coral),
            const SizedBox(height: 12),
            SelectableText(
              item['url'] as String? ?? '',
              style: TextStyle(
                color: AppColors.ink,
                decoration: TextDecoration.underline,
              ),
            ),
            if ((item['description'] as String? ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              SelectableText(item['description'] as String),
            ],
          ],
        ),
      );
    }

    final path = item['path'] as String? ?? '';
    final category = item['category'] as String? ?? 'document';

    if (category == 'photo' && path.isNotEmpty) {
      final file = File(path);

      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.file(
            file,
            width: double.infinity,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => Icon(
              Icons.broken_image_outlined,
              color: AppColors.coral,
              size: 64,
            ),
          ),
        );
      }
    }

    final icon = switch (category) {
      'video' => Icons.video_file_outlined,
      'photo' => Icons.image_outlined,
      _ => Icons.insert_drive_file_outlined,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 64, color: AppColors.coral),
          const SizedBox(height: 12),
          Text(
            _title(item),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            '${item['size_bytes'] ?? 0} bytes',
            style: TextStyle(color: AppColors.secondary),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, Object?>?>(
      future: _itemFuture,
      builder: (context, snapshot) {
        final item = snapshot.data;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              item == null ? 'Content details' : _title(item),
            ),
            actions: [
              if (item != null) ...[
                if (widget.itemType == 'note')
                  IconButton(
                    tooltip: 'Edit note',
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NoteEditorScreen(
                            noteId: widget.itemId,
                          ),
                        ),
                      );

                      if (mounted) setState(_load);
                    },
                    icon: const Icon(Icons.edit_outlined),
                  ),
                IconButton(
                  tooltip: 'Favorite',
                  onPressed: () => _toggleFavorite(item),
                  icon: Icon(
                    (item['is_favorite'] as int? ?? 0) == 1
                        ? Icons.star
                        : Icons.star_border,
                    color: AppColors.coral,
                  ),
                ),
                IconButton(
                  tooltip: 'Share',
                  onPressed: () => _share(item),
                  icon: const Icon(Icons.share_outlined),
                ),
              ],
              const AbxAppBarActions(),
            ],
          ),
          body: snapshot.connectionState == ConnectionState.waiting
              ? const Center(child: CircularProgressIndicator())
              : item == null
                  ? const Center(
                      child: Text('This content could not be found.'),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _preview(item),
                        if (_canOpenInViewer(item)) ...[
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () => _openInViewer(item),
                              icon: Icon(widget.itemType == 'bookmark'
                                  ? Icons.language_rounded
                                  : (item['category'] == 'video'
                                      ? Icons.play_circle_outline
                                      : item['category'] == 'photo'
                                          ? Icons.open_in_full
                                          : Icons.picture_as_pdf_outlined)),
                              label: Text(widget.itemType == 'bookmark'
                                  ? 'Open website'
                                  : (item['category'] == 'video'
                                      ? 'Play video'
                                      : item['category'] == 'photo'
                                          ? 'View photo'
                                          : 'Read PDF')),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        ContentVaultSelector(
                          itemId: widget.itemId,
                          itemType: widget.itemType,
                          currentVaultId:
                              item['vault_id'] as String?,
                          onChanged: () {
                            if (mounted) setState(_load);
                          },
                        ),
                        const SizedBox(height: 18),
                        ContentScheduleButton(
                          itemId: widget.itemId,
                          itemType: widget.itemType,
                          itemTitle: _title(item),
                          vaultId: item['vault_id'] as String?,
                        ),
                        const SizedBox(height: 22),
                        ReadingSessionControls(
                          linkedItemId: widget.itemId,
                          linkedItemType: widget.itemType,
                        ),
                        const SizedBox(height: 24),
                       CommentsSection(
  itemId: widget.itemId,
  itemType: widget.itemType,
  vaultId: item['vault_id'] as String?,
  authorId: 'local-user',
  authorName: 'You',
),
                      ],
                    ),
        );
      },
    );
  }
}
