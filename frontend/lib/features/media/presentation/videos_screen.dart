import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/local_database.dart';
import '../../../core/services/import_export_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';
import '../../../shared/widgets/import_category_picker.dart';

class VideosScreen extends StatefulWidget {
  const VideosScreen({
    super.key,
    this.initialCategory = 'All',
  });

  final String initialCategory;

  @override
  State<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState extends State<VideosScreen> {
  late String selectedCategory;

  final TextEditingController searchController = TextEditingController();

  late Future<List<Map<String, Object?>>> videosFuture;

  final List<String> categories = [
    'All',
    'Personal',
    'Work',
    'Study',
    'Favorites',
  ];

  @override
  void initState() {
    super.initState();

    selectedCategory = widget.initialCategory;
    videosFuture = _loadVideos();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;

    setState(() {
      videosFuture = _loadVideos();
    });
  }

  Future<List<Map<String, Object?>>> _loadVideos() async {
    final db = await LocalDatabase.instance.database;

    final conditions = <String>[
      "v.category = 'video'",
      'v.is_deleted = 0',
    ];

    final arguments = <Object?>[];

    if (selectedCategory == 'Favorites') {
      conditions.add('v.is_favorite = 1');
    } else if (selectedCategory != 'All') {
      conditions.add('v.subcategory = ?');
      arguments.add(selectedCategory);
    }

    final searchText = searchController.text.trim();

    if (searchText.isNotEmpty) {
      conditions.add('v.name LIKE ?');
      arguments.add('%$searchText%');
    }

    return db.rawQuery('''
      SELECT
        v.*,
        (
          SELECT COUNT(*)
          FROM comments c
          WHERE c.item_id = v.id
            AND c.item_type = 'video'
            AND c.is_deleted = 0
        ) AS comment_count
      FROM vault_files v
      WHERE ${conditions.join(' AND ')}
      ORDER BY v.updated_at DESC
    ''', arguments);
  }

  Future<void> add() async {
    final selectedSubcategory = await ImportCategoryPicker.show(
      context: context,
      title: 'Import video',
      subtitle: 'Choose a category for your video',
      actionLabel: 'Choose video',
      actionIcon: Icons.video_library_rounded,
      options: mediaImportCategoryOptions,
    );
    if (selectedSubcategory == null || !mounted) return;

    final pick = await FilePicker.platform.pickFiles(
      type: FileType.video,
    );

    if (pick == null || pick.files.single.path == null) return;

    final source = File(pick.files.single.path!);

    if (!await source.exists()) return;

    try {
      final dir = await getApplicationDocumentsDirectory();

      final folder = Directory(
        p.join(dir.path, 'vault_files'),
      );

      await folder.create(recursive: true);

      final target = await source.copy(
        p.join(
          folder.path,
          '${DateTime.now().microsecondsSinceEpoch}_${p.basename(source.path)}',
        ),
      );

      final db = await LocalDatabase.instance.database;

      await db.insert('vault_files', {
        'id': const Uuid().v4(),
        'name': p.basename(source.path),
        'path': target.path,
        'category': 'video',
        'subcategory':
            selectedSubcategory == 'All' || selectedSubcategory == 'Favorites'
                ? null
                : selectedSubcategory,
        'size_bytes': await target.length(),
        'is_favorite': selectedSubcategory == 'Favorites' ? 1 : 0,
        'is_deleted': 0,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      });

      if (!mounted) return;

      setState(() {
        selectedCategory = selectedSubcategory;
        videosFuture = _loadVideos();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Video imported successfully')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not import video: $e')),
      );
    }
  }

  Future<void> _toggleFavorite(
    Map<String, Object?> video,
  ) async {
    final db = await LocalDatabase.instance.database;

    final current = (video['is_favorite'] as int?) ?? 0;
    final next = current == 1 ? 0 : 1;

    await db.update(
      'vault_files',
      {
        'is_favorite': next,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [video['id']],
    );

    _refresh();
  }

  Future<void> _delete(String id) async {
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

    _refresh();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Video moved to recycle bin'),
      ),
    );
  }

  Future<void> _openDetails(String id) async {
    // Opens the existing content details screen if needed.
    // Video playback is available from the video card menu.
    final db = await LocalDatabase.instance.database;

    final result = await db.query(
      'vault_files',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty || !mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VideoPlayerScreen(
          path: '${result.first['path']}',
        ),
      ),
    );
  }

  Future<void> _openComments(
    Map<String, Object?> video,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VideoCommentsSheet(
        videoId: '${video['id']}',
        videoName: '${video['name']}',
      ),
    );

    _refresh();
  }

  String _formatSize(Object? bytes) {
    final size = (bytes as num?)?.toDouble() ?? 0;

    if (size < 1024) return '${size.toInt()} B';
    if (size < 1024 * 1024) {
      return '${(size / 1024).toStringAsFixed(1)} KB';
    }
    if (size < 1024 * 1024 * 1024) {
      return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    return '${(size / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  Widget _categoryFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: categories.map((category) {
          final selected = selectedCategory == category;

          return Padding(
            padding: const EdgeInsets.only(right: 7),
            child: ChoiceChip(
              label: Text(
                category,
                style: const TextStyle(fontSize: 12),
              ),
              selected: selected,
              onSelected: (_) {
                setState(() {
                  selectedCategory = category;
                  videosFuture = _loadVideos();
                });
              },
              selectedColor: AppColors.coral.withValues(alpha: 0.16),
              backgroundColor: AppColors.surfaceAlt,
              side: BorderSide(
                color: selected ? AppColors.coral : Colors.transparent,
              ),
              labelStyle: TextStyle(
                color: selected ? AppColors.coral : AppColors.secondary,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
              showCheckmark: false,
              padding: const EdgeInsets.symmetric(horizontal: 7),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: TextField(
        controller: searchController,
        onChanged: (_) {
          setState(() {
            videosFuture = _loadVideos();
          });
        },
        style: const TextStyle(fontSize: 12),
        decoration: InputDecoration(
          hintText: 'Search videos...',
          hintStyle: const TextStyle(fontSize: 12),
          prefixIcon: const Icon(Icons.search, size: 19),
          suffixIcon: searchController.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close, size: 17),
                  onPressed: () {
                    searchController.clear();
                    _refresh();
                  },
                ),
          filled: true,
          fillColor: AppColors.surfaceAlt,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _videoCard(Map<String, Object?> video) {
    final isFavorite = (video['is_favorite'] as int? ?? 0) == 1;
    final commentCount = (video['comment_count'] as int?) ?? 0;

    return Card(
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _openDetails('${video['id']}'),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: AppColors.surfaceAlt,
                    child: const Icon(
                      Icons.video_library_rounded,
                      size: 43,
                      color: AppColors.coral,
                    ),
                  ),
                  Positioned(
                    right: 5,
                    top: 5,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.9),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _toggleFavorite(video),
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite
                                ? AppColors.coral
                                : AppColors.secondary,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 17,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(7, 7, 3, 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${video['name']}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  onSelected: (value) async {
                    if (value == 'play') {
                      await _openDetails('${video['id']}');
                    } else if (value == 'share') {
                      await ImportExportService().shareFile(
                        '${video['path']}',
                      );
                    } else if (value == 'favorite') {
                      await _toggleFavorite(video);
                    } else if (value == 'delete') {
                      await _delete('${video['id']}');
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'play',
                      child: Text('Play video'),
                    ),
                    const PopupMenuItem(
                      value: 'share',
                      child: Text('Share'),
                    ),
                    PopupMenuItem(
                      value: 'favorite',
                      child: Text(
                        isFavorite ? 'Remove favorite' : 'Add to favorites',
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Move to recycle bin'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(7, 0, 7, 7),
            child: Text(
              '${video['subcategory'] ?? 'Personal'} • ${_formatSize(video['size_bytes'])}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.secondary,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(7, 0, 7, 7),
            child: InkWell(
              onTap: () => _openComments(video),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.chat_bubble_outline,
                    size: 13,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$commentCount Comments',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.video_library_outlined,
              size: 58,
              color: AppColors.secondary.withValues(alpha: 0.55),
            ),
            const SizedBox(height: 12),
            Text(
              searchController.text.isNotEmpty
                  ? 'No videos found'
                  : 'No videos in $selectedCategory',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Import a video to start building your library.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AbxAppBar(
        title: 'Videos',
        subtitle: 'Your saved video library',
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.coral,
        foregroundColor: AppColors.white,
        onPressed: add,
        icon: const Icon(Icons.video_library_rounded),
        label: const Text('Import video'),
      ),
      body: Column(
        children: [
          _searchField(),
          _categoryFilters(),
          const SizedBox(height: 7),
          Expanded(
            child: FutureBuilder<List<Map<String, Object?>>>(
              future: videosFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Could not load videos:\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  );
                }

                final items = snapshot.data ?? [];

                if (items.isEmpty) return _emptyState();

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;

                    final columns = width >= 1000
                        ? 4
                        : width >= 650
                            ? 3
                            : width >= 400
                                ? 2
                                : 2;

                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
                      itemCount: items.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 9,
                        mainAxisSpacing: 9,
                        mainAxisExtent: 205,
                      ),
                      itemBuilder: (context, index) {
                        return _videoCard(items[index]);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// VIDEO COMMENTS BOTTOM SHEET
// -----------------------------------------------------------------------------

class VideoCommentsSheet extends StatefulWidget {
  const VideoCommentsSheet({
    super.key,
    required this.videoId,
    required this.videoName,
  });

  final String videoId;
  final String videoName;

  @override
  State<VideoCommentsSheet> createState() => _VideoCommentsSheetState();
}

class _VideoCommentsSheetState extends State<VideoCommentsSheet> {
  final TextEditingController controller = TextEditingController();

  List<Map<String, Object?>> comments = [];
  bool loading = true;
  bool sending = false;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    final db = await LocalDatabase.instance.database;

    final result = await db.query(
      'comments',
      where: '''
        item_id = ?
        AND item_type = 'video'
        AND is_deleted = 0
      ''',
      whereArgs: [widget.videoId],
      orderBy: 'created_at DESC',
    );

    if (!mounted) return;

    setState(() {
      comments = result;
      loading = false;
    });
  }

  Future<void> _submitComment() async {
    final body = controller.text.trim();

    if (body.isEmpty || sending) return;

    setState(() => sending = true);

    try {
      final db = await LocalDatabase.instance.database;
      final now = DateTime.now().toIso8601String();

      await db.insert('comments', {
        'id': const Uuid().v4(),
        'item_id': widget.videoId,
        'item_type': 'video',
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
      await _loadComments();
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _deleteComment(String id) async {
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
      whereArgs: [id],
    );

    await _loadComments();
  }

  String _formatDate(Object? value) {
    if (value == null) return '';

    final date = DateTime.tryParse('$value');

    if (date == null) return '';

    final local = date.toLocal();

    return '${local.day}/${local.month}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 10, 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.chat_bubble_outline,
                    color: AppColors.coral,
                  ),
                  const SizedBox(width: 9),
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
                          widget.videoName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: loading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : comments.isEmpty
                      ? const Center(
                          child: Text(
                            'No comments yet. Start the conversation!',
                            style: TextStyle(fontSize: 12),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: comments.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final comment = comments[index];
                            final isMine = comment['author_id'] == 'local-user';

                            return Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceAlt,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const CircleAvatar(
                                    radius: 16,
                                    child: Icon(
                                      Icons.person,
                                      size: 17,
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${comment['author_name'] ?? 'You'}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${comment['body']}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          _formatDate(
                                            comment['created_at'],
                                          ),
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: AppColors.secondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isMine)
                                    PopupMenuButton<String>(
                                      padding: EdgeInsets.zero,
                                      iconSize: 17,
                                      onSelected: (value) {
                                        if (value == 'delete') {
                                          _deleteComment(
                                            '${comment['id']}',
                                          );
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
                            );
                          },
                        ),
            ),
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.fromLTRB(
                12,
                10,
                12,
                MediaQuery.of(context).viewInsets.bottom + 10,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      style: const TextStyle(fontSize: 12),
                      decoration: InputDecoration(
                        hintText: 'Write a comment...',
                        hintStyle: const TextStyle(fontSize: 12),
                        filled: true,
                        fillColor: AppColors.surfaceAlt,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _submitComment(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: AppColors.coral,
                    child: IconButton(
                      onPressed: sending ? null : _submitComment,
                      icon: sending
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.send,
                              color: Colors.white,
                              size: 18,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// VIDEO PLAYER
// -----------------------------------------------------------------------------

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({
    super.key,
    required this.path,
  });

  final String path;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final VideoPlayerController controller;
  bool initialized = false;
  String? error;

  @override
  void initState() {
    super.initState();

    controller = VideoPlayerController.file(File(widget.path));

    controller.initialize().then((_) {
      if (!mounted) return;

      setState(() {
        initialized = true;
      });
    }).catchError((e) {
      if (!mounted) return;

      setState(() {
        error = '$e';
      });
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Video player',
          style: TextStyle(fontSize: 15),
        ),
      ),
      body: Center(
        child: error != null
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Could not play this video:\n$error',
                  textAlign: TextAlign.center,
                ),
              )
            : !initialized
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AspectRatio(
                        aspectRatio: controller.value.aspectRatio,
                        child: VideoPlayer(controller),
                      ),
                      const SizedBox(height: 12),
                      IconButton(
                        onPressed: () {
                          setState(() {
                            if (controller.value.isPlaying) {
                              controller.pause();
                            } else {
                              controller.play();
                            }
                          });
                        },
                        icon: Icon(
                          controller.value.isPlaying
                              ? Icons.pause_circle
                              : Icons.play_circle,
                          size: 48,
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
