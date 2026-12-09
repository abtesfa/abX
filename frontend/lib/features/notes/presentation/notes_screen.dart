import 'package:flutter/material.dart';

import '../../../core/database/local_database.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../content/presentation/content_detail_screen.dart';
import 'note_editor_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key, this.initialCategory = 'All'});

  final String initialCategory;

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String query = '';
  late String category;

  @override
  void initState() {
    super.initState();
    category = widget.initialCategory;
  }

  // Load notes and their real comment counts.

  Future<List<Map<String, Object?>>> load() async {
    final db = await LocalDatabase.instance.database;

    final rows = await db.query(
      'notes',
      where: '''
      is_deleted = 0
      AND (title LIKE ? OR content LIKE ?)
      ${category == 'All' ? '' : 'AND category = ?'}
    ''',
      whereArgs: category == 'All'
          ? ['%$query%', '%$query%']
          : ['%$query%', '%$query%', category],
      orderBy: 'updated_at DESC',
    );

    final result = <Map<String, Object?>>[];

    for (final note in rows) {
      final comments = await db.rawQuery(
        '''
      SELECT COUNT(*) AS count
      FROM comments
      WHERE item_id = ?
        AND item_type = 'note'
        AND is_deleted = 0
      ''',
        [note['id']],
      );

      result.add({
        ...note,
        'comment_count': comments.first['count'] as int? ?? 0,
      });
    }

    return result;
  }

  Future<void> _openNote(String id) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ContentDetailScreen(
          itemId: id,
          itemType: 'note',
        ),
      ),
    );

    if (mounted) setState(() {});
  }

  // Favorite and delete actions.
  Future<void> _changeNote(String id, String action) async {
    final db = await LocalDatabase.instance.database;

    if (action == 'delete') {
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

    if (action == 'favorite') {
      final rows = await db.query(
        'notes',
        columns: ['is_favorite'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (rows.isNotEmpty) {
        final current = (rows.first['is_favorite'] as int? ?? 0) == 1;

        await db.update(
          'notes',
          {
            'is_favorite': current ? 0 : 1,
            'updated_at': DateTime.now().toIso8601String(),
            'sync_status': 'pending',
          },
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }

    if (mounted) setState(() {});
  }

  // Load comments belonging to one note.
  Future<List<Map<String, Object?>>> _loadComments(
    String noteId,
  ) async {
    final db = await LocalDatabase.instance.database;

    return db.query(
      'comments',
      where: '''
        item_id = ?
        AND item_type = 'note'
        AND is_deleted = 0
      ''',
      whereArgs: [noteId],
      orderBy: 'created_at ASC',
    );
  }

  // Open the working comments panel.
  Future<void> _showComments(
    Map<String, Object?> note,
  ) async {
    final noteId = note['id'] as String;
    final controller = TextEditingController();

    var commentsFuture = _loadComments(noteId);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            Future<void> submitComment() async {
              final body = controller.text.trim();

              if (body.isEmpty) return;

              final db = await LocalDatabase.instance.database;
              final now = DateTime.now().toIso8601String();

              await db.insert('comments', {
                'id': DateTime.now().microsecondsSinceEpoch.toString(),
                'item_id': noteId,
                'item_type': 'note',
                'vault_id': null,
                'author_id': 'local-user',
                'author_name': 'You',
                'body': body,
                'created_at': now,
                'updated_at': now,
                'parent_comment_id': null,
                'deleted_at': null,
                'version': 1,
                'is_deleted': 0,
                'sync_status': 'pending',
              });

              controller.clear();

              setSheetState(() {
                commentsFuture = _loadComments(noteId);
              });

              if (mounted) setState(() {});
            }

            Future<void> deleteComment(
              Map<String, Object?> comment,
            ) async {
              final db = await LocalDatabase.instance.database;
              final now = DateTime.now().toIso8601String();

              await db.update(
                'comments',
                {
                  'is_deleted': 1,
                  'deleted_at': now,
                  'updated_at': now,
                  'sync_status': 'pending',
                },
                where: 'id = ?',
                whereArgs: [comment['id']],
              );

              setSheetState(() {
                commentsFuture = _loadComments(noteId);
              });

              if (mounted) setState(() {});
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Container(
                  height: MediaQuery.of(context).size.height * 0.72,
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),

                      // Bottom sheet handle.
                      Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          20,
                          18,
                          12,
                          14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.paleCoral,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.chat_bubble_outline,
                                color: AppColors.coral,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Comments',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${note['title']}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.secondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),

                      const Divider(height: 1),

                      // Existing comments.
                      Expanded(
                        child: FutureBuilder<List<Map<String, Object?>>>(
                          future: commentsFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            final comments = snapshot.data ?? [];

                            if (comments.isEmpty) {
                              return Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.forum_outlined,
                                      size: 42,
                                      color: AppColors.secondary
                                          .withValues(alpha: 0.5),
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'No comments yet',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      'Start the conversation.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.secondary,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            return ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: comments.length,
                              itemBuilder: (context, index) {
                                final comment = comments[index];

                                final author =
                                    '${comment['author_name'] ?? 'You'}';

                                final isMine =
                                    comment['author_id'] == 'local-user';

                                final createdAt = DateTime.tryParse(
                                  '${comment['created_at']}',
                                );

                                final timeLabel = createdAt == null
                                    ? ''
                                    : '${createdAt.day}/'
                                        '${createdAt.month}/'
                                        '${createdAt.year}';

                                return Container(
                                  margin: const EdgeInsets.only(
                                    bottom: 12,
                                  ),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardColor,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.secondary
                                          .withValues(alpha: 0.12),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 15,
                                            backgroundColor:
                                                AppColors.paleCoral,
                                            child: Icon(
                                              Icons.person_outline,
                                              color: AppColors.coral,
                                              size: 17,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              author,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            timeLabel,
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: AppColors.secondary,
                                            ),
                                          ),
                                          if (isMine)
                                            PopupMenuButton<String>(
                                              padding: EdgeInsets.zero,
                                              iconSize: 18,
                                              onSelected: (value) {
                                                if (value == 'delete') {
                                                  deleteComment(comment);
                                                }
                                              },
                                              itemBuilder: (_) => const [
                                                PopupMenuItem(
                                                  value: 'delete',
                                                  child: Text(
                                                    'Delete comment',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        '${comment['body']}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),

                      // Write and submit a comment.
                      Container(
                        padding: const EdgeInsets.fromLTRB(
                          16,
                          12,
                          16,
                          16,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          border: Border(
                            top: BorderSide(
                              color:
                                  AppColors.secondary.withValues(alpha: 0.15),
                            ),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: controller,
                                minLines: 1,
                                maxLines: 4,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: InputDecoration(
                                  hintText: 'Write a comment...',
                                  hintStyle: const TextStyle(
                                    fontSize: 12,
                                  ),
                                  filled: true,
                                  fillColor:
                                      Theme.of(context).scaffoldBackgroundColor,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filled(
                              onPressed: submitComment,
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.coral,
                                foregroundColor: AppColors.white,
                              ),
                              icon: const Icon(Icons.send_rounded),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    controller.dispose();

    if (mounted) setState(() {});
  }

  // Attractive note grid.
  Widget _buildNoteGrid(List<Map<String, Object?>> notes) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 600
                ? 3
                : 2;

        return GridView.builder(
          padding: const EdgeInsets.only(bottom: 96),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent: 174,
          ),
          itemCount: notes.length,
          itemBuilder: (context, index) {
            final note = notes[index];
            final id = note['id'] as String;
            final favorite = (note['is_favorite'] as int? ?? 0) == 1;
            final count = note['comment_count'] as int? ?? 0;

            return Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.secondary.withValues(alpha: 0.12),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Icon and menu.
                  Row(
                    children: [
                      Icon(
                        Icons.sticky_note_2_outlined,
                        color: AppColors.coral,
                        size: 19,
                      ),
                      const Spacer(),
                      if (favorite)
                        Icon(
                          Icons.favorite,
                          size: 13,
                          color: AppColors.coral,
                        ),
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        iconSize: 18,
                        onSelected: (value) => _changeNote(id, value),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'favorite',
                            child: Text(
                              favorite ? 'Remove favorite' : 'Add to favorites',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              'Move to recycle bin',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  // Title.
                  GestureDetector(
                    onTap: () => _openNote(id),
                    child: Text(
                      '${note['title']}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Content.
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _openNote(id),
                      child: Text(
                        '${note['content']}',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: AppColors.secondary,
                        ),
                      ),
                    ),
                  ),

                  const Divider(height: 1),

                  const SizedBox(height: 10),

                  // Working comments button and count.
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _showComments(note),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 5,
                        horizontal: 2,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 15,
                            color: AppColors.coral,
                          ),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              'Comments',
                              style: TextStyle(fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.paleCoral,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$count',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.coral,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AbxAppBar(
        title: 'Notes',
        subtitle: 'Capture and organize ideas',
      ),
      floatingActionButton: AccentActionButton(
        label: 'Add note',
        icon: Icons.add,
        onPressed: () async {
          await showDialog<bool>(
            context: context,
            builder: (_) => const NoteEditorScreen(dialog: true),
          );
          if (mounted) setState(() {});
        },
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Categories.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Personal', 'Work', 'Study']
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            item,
                            style: const TextStyle(fontSize: 12),
                          ),
                          selected: category == item,
                          selectedColor: AppColors.paleCoral,
                          labelStyle: TextStyle(
                            color: category == item
                                ? AppColors.coral
                                : AppColors.secondary,
                            fontWeight: category == item
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                          side: BorderSide(
                            color: category == item
                                ? AppColors.coral
                                : AppColors.border,
                          ),
                          onSelected: (_) {
                            setState(() => category = item);
                          },
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),

            const SizedBox(height: 10),

            // Search.
            VaultSearchField(
              hint: 'Search notes...',
              onChanged: (value) {
                setState(() => query = value);
              },
            ),

            const SizedBox(height: 12),

            Expanded(
              child: FutureBuilder<List<Map<String, Object?>>>(
                future: load(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Unable to load notes: ${snapshot.error}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  }

                  final notes = snapshot.data ?? [];

                  if (notes.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.sticky_note_2_outlined,
                            size: 45,
                            color: AppColors.secondary,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'No notes found',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Create a note to get started.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return _buildNoteGrid(notes);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
