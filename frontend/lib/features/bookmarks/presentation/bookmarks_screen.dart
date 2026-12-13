import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/local_database.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';
import '../../../shared/widgets/abx_mock_preview.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../comments/data/comment_local_data_source.dart';
import '../../comments/domain/comment_model.dart';
import '../../content/presentation/content_detail_screen.dart';
import '../../viewers/presentation/content_viewer_router.dart';

class BookmarksScreen extends StatefulWidget {
  final String initialCategory;

  const BookmarksScreen({
    super.key,
    this.initialCategory = 'All',
  });

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  String query = '';
  late String selectedCategory;

  static const List<String> categories = [
    'Tech',
    'Education',
    'Tools',
    'Social Media',
    'Entertainment',
    'News',
    'Shopping',
    'Finance',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    selectedCategory = widget.initialCategory;
  }

  Future<List<Map<String, Object?>>> _load() async {
    final db = await LocalDatabase.instance.database;

    final conditions = <String>['is_deleted = 0'];
    final args = <Object?>[];

    if (selectedCategory == 'Favorites') {
      conditions.add('is_favorite = 1');
    } else if (selectedCategory != 'All') {
      conditions.add('category = ?');
      args.add(selectedCategory);
    }

    if (query.trim().isNotEmpty) {
      conditions.add('(title LIKE ? OR url LIKE ?)');
      args.add('%${query.trim()}%');
      args.add('%${query.trim()}%');
    }

    return db.query(
      'bookmarks',
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'created_at DESC',
    );
  }

  Future<void> _addBookmark() async {
    final titleController = TextEditingController();
    final urlController = TextEditingController();
    final descriptionController = TextEditingController();

    String selectedLinkCategory =
        categories.contains(selectedCategory) ? selectedCategory : 'Tech';

    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
          final availableHeight =
              MediaQuery.sizeOf(context).height - bottomInset;

          return Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 560,
                    maxHeight: availableHeight * 0.82,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: Material(
                      color: AppColors.surfaceAlt,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 12),
                            Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppColors.border,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 18, 12, 14),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.coral
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Icon(
                                      Icons.add_link_rounded,
                                      color: AppColors.coral,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Save a link',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Keep a useful website in your library',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: AppColors.secondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Close',
                                    onPressed: () =>
                                        Navigator.pop(sheetContext),
                                    icon: const Icon(Icons.close),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                              child: Column(
                                children: [
                                  TextField(
                                    controller: titleController,
                                    autofocus: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Title',
                                      prefixIcon: Icon(Icons.title),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  TextField(
                                    controller: urlController,
                                    keyboardType: TextInputType.url,
                                    decoration: const InputDecoration(
                                      labelText: 'Website URL',
                                      hintText: 'https://example.com',
                                      prefixIcon: Icon(Icons.link),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  DropdownButtonFormField<String>(
                                    initialValue: selectedLinkCategory,
                                    decoration: const InputDecoration(
                                      labelText: 'Category',
                                      prefixIcon: Icon(Icons.category_outlined),
                                    ),
                                    items: categories.map((category) {
                                      return DropdownMenuItem(
                                        value: category,
                                        child: Text(category),
                                      );
                                    }).toList(),
                                    onChanged: (value) {
                                      if (value != null) {
                                        setSheetState(() {
                                          selectedLinkCategory = value;
                                        });
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  TextField(
                                    controller: descriptionController,
                                    maxLines: 3,
                                    decoration: const InputDecoration(
                                      labelText: 'Description (optional)',
                                      prefixIcon:
                                          Icon(Icons.description_outlined),
                                      alignLabelWithHint: true,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () =>
                                          Navigator.pop(sheetContext),
                                      child: const Text('Cancel'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: 2,
                                    child: FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.coral,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                      ),
                                      onPressed: () {
                                        final title =
                                            titleController.text.trim();
                                        var url = urlController.text.trim();

                                        if (title.isEmpty || url.isEmpty) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Enter a title and website URL.',
                                              ),
                                            ),
                                          );
                                          return;
                                        }

                                        if (!url.startsWith('https://') &&
                                            !url.startsWith('http://')) {
                                          url = 'https://$url';
                                        }

                                        final uri = Uri.tryParse(url);

                                        if (uri == null ||
                                            !uri.hasAuthority ||
                                            uri.host.isEmpty) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Enter a valid website URL.',
                                              ),
                                            ),
                                          );
                                          return;
                                        }

                                        Navigator.pop(sheetContext, {
                                          'title': title,
                                          'url': url,
                                          'description':
                                              descriptionController.text.trim(),
                                          'category': selectedLinkCategory,
                                        });
                                      },
                                      icon: const Icon(
                                          Icons.bookmark_add_outlined),
                                      label: const Text('Save link'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );

    titleController.dispose();
    urlController.dispose();
    descriptionController.dispose();

    if (result == null) return;

    final db = await LocalDatabase.instance.database;
    final now = DateTime.now().toIso8601String();

    await db.insert('bookmarks', {
      'id': const Uuid().v4(),
      'title': result['title'],
      'url': result['url'],
      'description': result['description'],
      'category': result['category'],
      'created_at': now,
      'updated_at': now,
      'is_favorite': 0,
      'is_deleted': 0,
      'sync_status': 'pending',
      'vault_id': null,
    });

    if (mounted) {
      setState(() {
        selectedCategory = result['category'] ?? 'All';
      });
    }
  }

  Future<void> _toggleFavorite(Map<String, Object?> item) async {
    final db = await LocalDatabase.instance.database;
    final current = (item['is_favorite'] as int? ?? 0) == 1;

    await db.update(
      'bookmarks',
      {
        'is_favorite': current ? 0 : 1,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [item['id']],
    );

    if (mounted) setState(() {});
  }

  Future<void> _delete(String id) async {
    final db = await LocalDatabase.instance.database;

    await db.update(
      'bookmarks',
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

  Future<void> _copy(String url) async {
    await Clipboard.setData(ClipboardData(text: url));

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Link copied to clipboard.')),
    );
  }

  Future<void> _share(String title, String url) async {
    await Share.share('$title\n$url');
  }

  Future<void> _openBookmark(String id) async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'bookmarks',
      where: 'id = ? AND is_deleted = 0',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty || !mounted) return;
    await ContentViewerRouter.openLink(
      context,
      url: rows.first['url']?.toString() ?? '',
      title: rows.first['title']?.toString() ?? 'Saved link',
    );
    if (mounted) setState(() {});
  }

  Future<void> _openBookmarkDetails(String id) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ContentDetailScreen(itemId: id, itemType: 'bookmark'),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openComments(
    String itemId,
    String title,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BookmarkCommentsSheet(
        itemId: itemId,
        bookmarkTitle: title,
      ),
    );

    if (mounted) setState(() {});
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Tech':
        return Icons.computer;
      case 'Education':
        return Icons.school_outlined;
      case 'Tools':
        return Icons.build_outlined;
      case 'Social Media':
        return Icons.people_outline;
      case 'Entertainment':
        return Icons.movie_outlined;
      case 'News':
        return Icons.newspaper_outlined;
      case 'Shopping':
        return Icons.shopping_bag_outlined;
      case 'Finance':
        return Icons.account_balance_outlined;
      default:
        return Icons.language;
    }
  }

  Widget _buildCategoryFilters() {
    final filters = ['All', ...categories, 'Favorites'];

    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = filters[index];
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
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.coral : AppColors.secondary,
            ),
            side: BorderSide(
              color: selected ? AppColors.coral : AppColors.border,
            ),
          );
        },
      ),
    );
  }

  Widget _buildBookmarkCard(Map<String, Object?> item) {
    final id = item['id'] as String;
    final title = item['title'] as String? ?? 'Untitled';
    final url = item['url'] as String? ?? '';
    final category = item['category'] as String? ?? 'Other';
    final isFavorite = (item['is_favorite'] as int? ?? 0) == 1;

    return VaultCard(
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.paleCoral,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _categoryIcon(category),
                    color: AppColors.coral,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () => _openBookmark(id),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          url,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  iconSize: 18,
                  onSelected: (value) async {
                    switch (value) {
                      case 'favorite':
                        await _toggleFavorite(item);
                        break;
                      case 'copy':
                        await _copy(url);
                        break;
                      case 'share':
                        await _share(title, url);
                        break;
                      case 'comments':
                        await _openComments(id, title);
                        break;
                      case 'details':
                        await _openBookmarkDetails(id);
                        break;
                      case 'delete':
                        await _delete(id);
                        break;
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'favorite',
                      child: Text(
                        isFavorite ? 'Remove favorite' : 'Add to favorites',
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'copy',
                      child: Text('Copy link'),
                    ),
                    const PopupMenuItem(
                      value: 'share',
                      child: Text('Share link'),
                    ),
                    const PopupMenuItem(
                      value: 'details',
                      child: Text('Details'),
                    ),
                    const PopupMenuItem(
                      value: 'comments',
                      child: Text('Comments'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete link'),
                    ),
                  ],
                ),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.paleCoral,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    category,
                    style: TextStyle(
                      color: AppColors.coral,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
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
        title: 'Links',
        subtitle: 'Your saved websites',
      ),
      floatingActionButton: AccentActionButton(
        label: 'Save link',
        icon: Icons.add_link,
        onPressed: _addBookmark,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            VaultSearchField(
              hint: 'Search saved links...',
              onChanged: (value) {
                setState(() {
                  query = value;
                });
              },
            ),
            const SizedBox(height: 12),
            _buildCategoryFilters(),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<List<Map<String, Object?>>>(
                future: _load(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Could not load links: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  final items = snapshot.data ?? [];

                  if (items.isEmpty) {
                    if (selectedCategory == 'All' && query.isEmpty) {
                      return AbxMockPreview(
                        title: 'Saved links',
                        subtitle: 'Example websites organized for quick access',
                        grid: true,
                        items: [
                          AbxMockItem(
                            'Google',
                            'https://www.google.AbxMockItemom',
                            Icons.public_rounded,
                            tag: 'Tech • Search',
                          ),
                          AbxMockItem(
                            'YouTube',
                            'https://www.youtube.com',
                            Icons.play_circle_fill_rounded,
                            color: const Color(0xFFF47750),
                            tag: 'Entertainment • Video',
                          ),
                          AbxMockItem(
                            'GitHub',
                            'https://github.com',
                            Icons.code_rounded,
                            color: const Color(0xFF2875E8),
                            tag: 'Tech • Code',
                          ),
                          AbxMockItem(
                            'Figma',
                            'https://www.figma.com',
                            Icons.design_services_rounded,
                            color: const Color(0xFF8952B9),
                            tag: 'Tools • Design',
                          ),
                        ],
                      );
                    }

                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.link_off,
                            size: 48,
                            color: Colors.grey.withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            query.isNotEmpty
                                ? 'No matching links found'
                                : 'No links in $selectedCategory',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Save a link to see it here.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    );
                  }

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;

                      final crossAxisCount = width >= 1000
                          ? 4
                          : width >= 650
                              ? 3
                              : 2;

                      return GridView.builder(
                        padding: const EdgeInsets.only(bottom: 85),
                        itemCount: items.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 112,
                        ),
                        itemBuilder: (context, index) {
                          return _buildBookmarkCard(items[index]);
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// BOOKMARK COMMENTS BOTTOM SHEET
// ============================================================

class BookmarkCommentsSheet extends StatefulWidget {
  final String itemId;
  final String bookmarkTitle;

  const BookmarkCommentsSheet({
    super.key,
    required this.itemId,
    required this.bookmarkTitle,
  });

  @override
  State<BookmarkCommentsSheet> createState() => _BookmarkCommentsSheetState();
}

class _BookmarkCommentsSheetState extends State<BookmarkCommentsSheet> {
  final CommentLocalDataSource _comments = CommentLocalDataSource();

  final TextEditingController _commentController = TextEditingController();

  bool _saving = false;

  Future<List<CommentModel>> _loadComments() {
    return _comments.getComments(
      itemId: widget.itemId,
      itemType: 'bookmark',
      newestFirst: true,
    );
  }

  Future<void> _addComment() async {
    final body = _commentController.text.trim();

    if (body.isEmpty || _saving) return;

    setState(() {
      _saving = true;
    });

    try {
      await _comments.addComment(
        id: const Uuid().v4(),
        itemId: widget.itemId,
        itemType: 'bookmark',
        body: body,
        authorId: 'local-user',
        authorName: 'You',
      );

      _commentController.clear();

      if (mounted) {
        setState(() {});
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not add comment: $error'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  Future<void> _deleteComment(String commentId) async {
    try {
      await _comments.deleteComment(
        commentId,
        authorId: 'local-user',
      );

      if (mounted) {
        setState(() {});
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not delete comment: $error'),
          ),
        );
      }
    }
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();

    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');

    return '$day/$month/${local.year}';
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 12, 12),
            child: Row(
              children: [
                const Icon(Icons.chat_bubble_outline),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Link comments',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        widget.bookmarkTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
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
            child: FutureBuilder<List<CommentModel>>(
              future: _loadComments(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Could not load comments: ${snapshot.error}',
                    ),
                  );
                }

                final comments = snapshot.data ?? [];

                if (comments.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.forum_outlined,
                          size: 42,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'No comments yet',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Start the discussion about this link.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: comments.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final comment = comments[index];
                    final isMine = comment.authorId == 'local-user';

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 18,
                          child: Text(
                            comment.authorName.isNotEmpty
                                ? comment.authorName[0].toUpperCase()
                                : 'U',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        comment.authorName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    if (isMine)
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'Delete comment',
                                        onPressed: () => _deleteComment(
                                          comment.id,
                                        ),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 18,
                                        ),
                                      ),
                                  ],
                                ),
                                Text(
                                  comment.body,
                                  style: const TextStyle(
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _formatDate(comment.createdAt),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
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
                    decoration: InputDecoration(
                      hintText: 'Write a comment...',
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _saving ? null : _addComment,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
