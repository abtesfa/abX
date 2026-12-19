import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../core/database/local_database.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';
import '../../../shared/widgets/import_category_picker.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../comments/data/comment_local_data_source.dart';
import '../../comments/domain/comment_model.dart';
import '../../comments/presentation/widgets/comment_count_button.dart';
import '../../viewers/presentation/content_viewer_router.dart';

class PhotosScreen extends StatefulWidget {
  final String initialCategory;

  const PhotosScreen({
    super.key,
    this.initialCategory = 'All',
  });

  @override
  State<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends State<PhotosScreen> {
  String selectedCategory = 'All';
  String searchQuery = '';
  bool isSearching = false;

  Future<List<Map<String, Object?>>>? _photosFuture;

  final TextEditingController _searchController = TextEditingController();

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
    _refreshPhotos();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refreshPhotos() {
    _photosFuture = _loadPhotos();
  }

  Future<List<Map<String, Object?>>> _loadPhotos() async {
    final db = await LocalDatabase.instance.database;

    return db.query(
      'vault_files',
      where: "category = ? AND is_deleted = 0",
      whereArgs: ['photo'],
      orderBy: 'updated_at DESC',
    );
  }

  List<Map<String, Object?>> _filterPhotos(
    List<Map<String, Object?>> photos,
  ) {
    return photos.where((photo) {
      final subcategory = (photo['subcategory'] ?? '').toString().toLowerCase();

      final name = (photo['name'] ?? '').toString().toLowerCase();

      final isFavorite =
          photo['is_favorite'] == 1 || photo['is_favorite'] == true;

      bool matchesCategory = true;

      switch (selectedCategory) {
        case 'Personal':
          matchesCategory = subcategory == 'personal';
          break;
        case 'Work':
          matchesCategory = subcategory == 'work';
          break;
        case 'Study':
          matchesCategory = subcategory == 'study';
          break;
        case 'Favorites':
          matchesCategory = isFavorite;
          break;
        default:
          matchesCategory = true;
      }

      final matchesSearch = name.contains(searchQuery.toLowerCase().trim());

      return matchesCategory && matchesSearch;
    }).toList();
  }

  Future<String?> _chooseCategory() {
    return ImportCategoryPicker.show(
      context: context,
      title: 'Import photos',
      subtitle: 'Choose a category for your photos',
      actionLabel: 'Choose photos',
      actionIcon: Icons.photo_library_outlined,
      options: mediaImportCategoryOptions,
    );
  }

  Future<void> importPhoto() async {
    final category = await _chooseCategory();
    if (category == null || !mounted) return;

    final picked = await ImagePicker().pickMultiImage();
    if (picked.isEmpty) return;

    final dir = await getApplicationDocumentsDirectory();

    final targetDir = Directory(
      p.join(dir.path, 'vault_files'),
    );

    await targetDir.create(recursive: true);

    final db = await LocalDatabase.instance.database;

    for (final image in picked) {
      final target = File(
        p.join(
          targetDir.path,
          '${DateTime.now().microsecondsSinceEpoch}_${p.basename(image.path)}',
        ),
      );

      final copied = await File(image.path).copy(target.path);

      await db.insert('vault_files', {
        'id': const Uuid().v4(),
        'name': p.basename(copied.path),
        'path': copied.path,
        'category': 'photo',
        'subcategory':
            category == 'All' || category == 'Favorites' ? 'Personal' : category,
        'size_bytes': await copied.length(),
        'updated_at': DateTime.now().toIso8601String(),
        'is_deleted': 0,
        'is_favorite': category == 'Favorites' ? 1 : 0,
        'sync_status': 'pending',
      });
    }

    if (!mounted) return;

    setState(() {
      selectedCategory = category;
      _refreshPhotos();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${picked.length} photo(s) imported successfully'),
      ),
    );
  }

  Future<void> _openPhoto(String id) async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'vault_files',
      where: "category = ? AND is_deleted = 0",
      whereArgs: ['photo'],
      orderBy: 'updated_at DESC',
    );
    final paths = rows
        .map((row) => row['path']?.toString() ?? '')
        .where((path) => path.isNotEmpty)
        .toList();
    final selected = rows.indexWhere((row) => row['id']?.toString() == id);
    final selectedPath = selected >= 0 ? rows[selected]['path']?.toString() : null;
    final viewerIndex = selectedPath == null ? 0 : paths.indexOf(selectedPath);

    if (!mounted || paths.isEmpty) return;
    await ContentViewerRouter.openPhoto(
      context,
      paths: paths,
      index: viewerIndex < 0 ? 0 : viewerIndex,
      title: rows[selected >= 0 ? selected : 0]['name']?.toString() ?? 'Photos',
    );

    if (mounted) setState(_refreshPhotos);
  }

  Future<void> _toggleFavorite(
    Map<String, Object?> photo,
  ) async {
    final db = await LocalDatabase.instance.database;

    final current = photo['is_favorite'] == 1 || photo['is_favorite'] == true;

    await db.update(
      'vault_files',
      {
        'is_favorite': current ? 0 : 1,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [photo['id']],
    );

    if (mounted) {
      setState(_refreshPhotos);
    }
  }

  Future<void> _moveToRecycleBin(
    Map<String, Object?> photo,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Move to recycle bin?'),
        content: const Text(
          'This photo will be moved to your recycle bin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Move'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final db = await LocalDatabase.instance.database;

    await db.update(
      'vault_files',
      {
        'is_deleted': 1,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [photo['id']],
    );

    if (mounted) {
      setState(_refreshPhotos);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo moved to recycle bin')),
      );
    }
  }

  Future<void> _openComments(String photoId) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PhotoCommentsSheet(
        photoId: photoId,
      ),
    );

    if (mounted) {
      setState(() {});
    }
  }

  Widget _buildCategoryFilters() {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final selected = selectedCategory == category;

          return ChoiceChip(
            label: Text(category),
            selected: selected,
            onSelected: (_) {
              setState(() {
                selectedCategory = category;
              });
            },
            selectedColor: AppColors.paleCoral,
            backgroundColor: Theme.of(context).cardColor,
            labelStyle: TextStyle(
              fontSize: 13,
              color: selected ? AppColors.coral : AppColors.secondary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            ),
            showCheckmark: false,
            side: BorderSide(
              color: selected ? AppColors.coral : AppColors.border,
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          setState(() {
            searchQuery = value;
          });
        },
        decoration: InputDecoration(
          hintText: 'Search photos...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      searchQuery = '';
                    });
                  },
                  icon: const Icon(Icons.close),
                )
              : null,
          filled: true,
          fillColor: Theme.of(context).cardColor,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoCard(Map<String, Object?> photo) {
    final file = File('${photo['path']}');

    final isFavorite =
        photo['is_favorite'] == 1 || photo['is_favorite'] == true;

    final id = photo['id'] as String;

    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: () => _openPhoto(id),
            child: file.existsSync()
                ? Image.file(
                    file,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _imagePlaceholder(),
                  )
                : _imagePlaceholder(),
          ),

          // Favorite button
          Positioned(
            top: 5,
            left: 5,
            child: _photoActionButton(
              icon: isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? Colors.red : Colors.white,
              onTap: () => _toggleFavorite(photo),
            ),
          ),

          // More actions
          Positioned(
            top: 5,
            right: 5,
            child: PopupMenuButton<String>(
              tooltip: 'Photo options',
              icon: const Icon(
                Icons.more_vert,
                color: Colors.white,
              ),
              color: Theme.of(context).cardColor,
              onSelected: (value) {
                if (value == 'favorite') {
                  _toggleFavorite(photo);
                } else if (value == 'delete') {
                  _moveToRecycleBin(photo);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'favorite',
                  child: Row(
                    children: [
                      Icon(
                        isFavorite ? Icons.favorite_border : Icons.favorite,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        isFavorite ? 'Remove favorite' : 'Add to favorites',
                      ),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: Colors.red),
                      SizedBox(width: 10),
                      Text('Move to recycle bin'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Comments count
          Positioned(
            right: 5,
            bottom: 5,
            child: Material(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(20),
              child: CommentCountButton(
                itemId: id,
                itemType: 'photo',
                onPressed: () => _openComments(id),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _photoActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.black.withValues(alpha: 0.35),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(
            icon,
            size: 18,
            color: color,
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: AppColors.paleCoral,
      child: Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: AppColors.coral,
          size: 30,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 65,
              color: AppColors.coral.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 16),
            Text(
              searchQuery.isNotEmpty ? 'No matching photos' : 'No photos found',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              searchQuery.isNotEmpty
                  ? 'Try another search.'
                  : 'Import photos to build your gallery.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 18),
            if (searchQuery.isEmpty)
              FilledButton.icon(
                onPressed: importPhoto,
                icon: const Icon(Icons.add_photo_alternate),
                label: const Text('Import photos'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.paleCoral,
                  foregroundColor: AppColors.coral,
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
      appBar: AbxAppBar(
        title: 'Photos',
        subtitle: 'Your photo memories',
        action: IconButton(
          tooltip: 'Search photos',
          onPressed: () {
            setState(() {
              isSearching = !isSearching;
              if (!isSearching) {
                searchQuery = '';
                _searchController.clear();
              }
            });
          },
          icon: Icon(
            isSearching ? Icons.close : Icons.search,
          ),
        ),
      ),
      floatingActionButton: AccentActionButton(
        label: 'Import photos',
        icon: Icons.add_photo_alternate,
        onPressed: importPhoto,
      ),
      body: Column(
        children: [
          if (isSearching) _buildSearchField(),
          const SizedBox(height: 10),
          _buildCategoryFilters(),
          const SizedBox(height: 10),
          Expanded(
            child: FutureBuilder<List<Map<String, Object?>>>(
              future: _photosFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Could not load photos: ${snapshot.error}'),
                  );
                }

                final allPhotos = snapshot.data ?? [];
                final photos = _filterPhotos(allPhotos);

                if (photos.isEmpty) {
                  return _buildEmptyState();
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;

                    final crossAxisCount = width >= 1300
                        ? 6
                        : width >= 950
                            ? 5
                            : width >= 650
                                ? 4
                                : width >= 400
                                    ? 3
                                    : 2;

                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.05,
                      ),
                      itemCount: photos.length,
                      itemBuilder: (context, index) {
                        return _buildPhotoCard(photos[index]);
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
// PHOTO COMMENTS BOTTOM SHEET
// -----------------------------------------------------------------------------

class PhotoCommentsSheet extends StatefulWidget {
  final String photoId;

  const PhotoCommentsSheet({
    super.key,
    required this.photoId,
  });

  @override
  State<PhotoCommentsSheet> createState() => _PhotoCommentsSheetState();
}

class _PhotoCommentsSheetState extends State<PhotoCommentsSheet> {
  final CommentLocalDataSource _source = CommentLocalDataSource();
  final TextEditingController _commentController = TextEditingController();

  List<CommentModel> comments = [];
  bool isLoading = true;
  bool isSending = false;

  static const String _localUserId = 'local-user';

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() {
      isLoading = true;
    });

    try {
      final result = await _source.getComments(
        itemId: widget.photoId,
        itemType: 'photo',
      );

      if (!mounted) return;

      setState(() {
        comments = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _addComment() async {
    final body = _commentController.text.trim();

    if (body.isEmpty || isSending) return;

    setState(() {
      isSending = true;
    });

    try {
      await _source.addComment(
        id: const Uuid().v4(),
        itemId: widget.photoId,
        itemType: 'photo',
        body: body,
        authorId: _localUserId,
        authorName: 'You',
      );

      _commentController.clear();

      await _loadComments();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add comment: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isSending = false;
        });
      }
    }
  }

  Future<void> _deleteComment(CommentModel comment) async {
    if (comment.authorId != _localUserId) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete comment?'),
        content: const Text(
          'Are you sure you want to delete this comment?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _source.deleteComment(
        comment.id,
        authorId: _localUserId,
      );

      await _loadComments();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete comment: $e')),
        );
      }
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();

    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return 'Today ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }

    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: Row(
                children: [
                  const Icon(Icons.mode_comment_outlined),
                  const SizedBox(width: 10),
                  const Text(
                    'Photo comments',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${comments.length}',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.w600,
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
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : comments.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline,
                                size: 45,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 12),
                              Text(
                                'No comments yet',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 5),
                              Text(
                                'Be the first to comment on this photo.',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: comments.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            final comment = comments[index];
                            final isMine = comment.authorId == _localUserId;

                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 19,
                                  backgroundColor:
                                      AppColors.coral.withValues(alpha: 0.13),
                                  child: Text(
                                    comment.authorName.isNotEmpty
                                        ? comment.authorName[0].toUpperCase()
                                        : 'U',
                                    style: TextStyle(
                                      color: AppColors.coral,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).cardColor,
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                comment.authorName,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            if (isMine)
                                              PopupMenuButton<String>(
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(),
                                                icon: const Icon(
                                                  Icons.more_horiz,
                                                  size: 20,
                                                ),
                                                onSelected: (value) {
                                                  if (value == 'delete') {
                                                    _deleteComment(comment);
                                                  }
                                                },
                                                itemBuilder: (_) => const [
                                                  PopupMenuItem(
                                                    value: 'delete',
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.delete_outline,
                                                          color: Colors.red,
                                                          size: 19,
                                                        ),
                                                        SizedBox(width: 8),
                                                        Text('Delete'),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          comment.body,
                                          style: const TextStyle(
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 7),
                                        Text(
                                          _formatDate(comment.createdAt),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 4000,
                      decoration: InputDecoration(
                        hintText: 'Write a comment...',
                        counterText: '',
                        filled: true,
                        fillColor: Theme.of(context).cardColor,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: isSending ? null : _addComment,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.coral,
                      foregroundColor: Colors.white,
                    ),
                    icon: isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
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

