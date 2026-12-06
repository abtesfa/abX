import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/local_database.dart';
import '../../../core/services/import_export_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';
import '../../comments/data/comment_local_data_source.dart';
import '../../comments/domain/comment_model.dart';
import '../../comments/presentation/widgets/comment_count_button.dart';
import '../../content/presentation/content_detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  final String initialCategory;

  const LibraryScreen({
    super.key,
    this.initialCategory = 'All',
  });

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final service = ImportExportService();
  final searchController = TextEditingController();

  String selectedCategory = 'All';
  String searchQuery = '';
  Future<List<Map<String, Object?>>>? filesFuture;

  final categories = [
    'All',
    'Personal',
    'Work',
    'Study',
    'Favorites',
    'PDF',
    'Word',
    'Excel',
    'Presentation',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    selectedCategory = widget.initialCategory;
    _refresh();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    filesFuture = _loadFiles();
  }

  Future<List<Map<String, Object?>>> _loadFiles() async {
    final db = await LocalDatabase.instance.database;

    return db.query(
      'vault_files',
      where: "is_deleted = 0 AND category != 'photo' AND category != 'video'",
      orderBy: 'updated_at DESC',
    );
  }

  String _extension(Map<String, Object?> file) {
    final name = (file['name'] ?? '').toString();
    return name.contains('.') ? name.split('.').last.toLowerCase() : '';
  }

  String _fileType(Map<String, Object?> file) {
    final extension = _extension(file);

    if (['pdf'].contains(extension)) return 'PDF';

    if (['doc', 'docx', 'odt', 'rtf'].contains(extension)) {
      return 'Word';
    }

    if (['xls', 'xlsx', 'csv', 'ods'].contains(extension)) {
      return 'Excel';
    }

    if (['ppt', 'pptx', 'odp'].contains(extension)) {
      return 'Presentation';
    }

    return 'Other';
  }

  IconData _fileIcon(Map<String, Object?> file) {
    switch (_fileType(file)) {
      case 'PDF':
        return Icons.picture_as_pdf_rounded;
      case 'Word':
        return Icons.description_rounded;
      case 'Excel':
        return Icons.table_chart_rounded;
      case 'Presentation':
        return Icons.slideshow_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  Color _fileColor(Map<String, Object?> file) {
    switch (_fileType(file)) {
      case 'PDF':
        return const Color(0xFFE45C55);
      case 'Word':
        return const Color(0xFF2875E8);
      case 'Excel':
        return const Color(0xFF29965B);
      case 'Presentation':
        return const Color(0xFFF47750);
      default:
        return AppColors.coral;
    }
  }

  bool _isFavorite(Map<String, Object?> file) {
    return file['is_favorite'] == 1 || file['is_favorite'] == true;
  }

  List<Map<String, Object?>> _filterFiles(
    List<Map<String, Object?>> files,
  ) {
    return files.where((file) {
      final name = (file['name'] ?? '').toString().toLowerCase();
      final subcategory = (file['subcategory'] ?? '').toString().toLowerCase();

      bool matchesCategory;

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
          matchesCategory = _isFavorite(file);
          break;
        case 'PDF':
        case 'Word':
        case 'Excel':
        case 'Presentation':
        case 'Other':
          matchesCategory = _fileType(file) == selectedCategory;
          break;
        default:
          matchesCategory = true;
      }

      final matchesSearch = name.contains(searchQuery.toLowerCase().trim());

      return matchesCategory && matchesSearch;
    }).toList();
  }

  Future<String?> _chooseCategory() {
    const options = <({
      String name,
      String detail,
      IconData icon,
      Color color,
    })>[
      (
        name: 'All',
        detail: 'No category label',
        icon: Icons.folder_open_rounded,
        color: AppColors.info
      ),
      (
        name: 'Personal',
        detail: 'Personal files',
        icon: Icons.person_outline_rounded,
        color: AppColors.coral
      ),
      (
        name: 'Work',
        detail: 'Work documents',
        icon: Icons.work_outline_rounded,
        color: AppColors.info
      ),
      (
        name: 'Study',
        detail: 'Study materials',
        icon: Icons.school_outlined,
        color: AppColors.success
      ),
      (
        name: 'Favorites',
        detail: 'Add to favorites',
        icon: Icons.favorite_rounded,
        color: Color(0xFFE45C55)
      ),
      (
        name: 'PDF',
        detail: 'PDF documents',
        icon: Icons.picture_as_pdf_rounded,
        color: Color(0xFFE45C55)
      ),
      (
        name: 'Word',
        detail: 'Word documents',
        icon: Icons.description_rounded,
        color: Color(0xFF2875E8)
      ),
      (
        name: 'Excel',
        detail: 'Spreadsheets',
        icon: Icons.table_chart_rounded,
        color: Color(0xFF29965B)
      ),
      (
        name: 'Presentation',
        detail: 'Slides and presentations',
        icon: Icons.slideshow_rounded,
        color: Color(0xFFF47750)
      ),
      (
        name: 'Other',
        detail: 'Other file types',
        icon: Icons.insert_drive_file_rounded,
        color: AppColors.secondary
      ),
    ];
    var selected = 'All';

    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SizedBox(
                width: double.infinity,
                height: MediaQuery.sizeOf(context).height * 0.82,
                child: Material(
                  color: AppColors.surfaceAlt,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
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
                        padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Import documents',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Choose a category for your files',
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
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            mainAxisExtent: 82,
                          ),
                          itemCount: options.length,
                          itemBuilder: (context, index) {
                            final option = options[index];
                            final isSelected = selected == option.name;

                            return Material(
                              color: isSelected
                                  ? option.color.withValues(alpha: 0.12)
                                  : AppColors.white,
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => setSheetState(
                                  () => selected = option.name,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isSelected
                                          ? option.color
                                          : AppColors.border,
                                      width: isSelected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: option.color.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(11),
                                        ),
                                        child: Icon(
                                          option.icon,
                                          color: option.color,
                                          size: 21,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              option.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.ink,
                                              ),
                                            ),
                                            Text(
                                              option.detail,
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
                                      if (isSelected)
                                        Icon(
                                          Icons.check_circle_rounded,
                                          color: option.color,
                                          size: 18,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(context),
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
                                onPressed: () =>
                                    Navigator.pop(context, selected),
                                icon: const Icon(Icons.upload_file_rounded),
                                label: const Text('Choose files'),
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
  }

  Future<void> import() async {
    final category = await _chooseCategory();
    if (category == null || !mounted) return;

    final files = await service.importFiles();
    if (files.isEmpty) return;

    final db = await LocalDatabase.instance.database;

    for (final file in files) {
      await db.insert('vault_files', {
        'id': const Uuid().v4(),
        'name': file.uri.pathSegments.last,
        'path': file.path,
        'mime_type': null,
        'size_bytes': await file.length(),
        'category': 'document',
        'subcategory':
            category == 'All' || category == 'Favorites' ? null : category,
        'is_deleted': 0,
        'is_favorite': category == 'Favorites' ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      });
    }

    if (!mounted) return;

    setState(_refresh);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${files.length} file(s) imported successfully'),
      ),
    );
  }

  Future<void> _openFile(String id) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ContentDetailScreen(
          itemId: id,
          itemType: 'document',
        ),
      ),
    );

    if (mounted) setState(_refresh);
  }

  Future<void> _toggleFavorite(
    Map<String, Object?> file,
  ) async {
    final db = await LocalDatabase.instance.database;
    final current = _isFavorite(file);

    await db.update(
      'vault_files',
      {
        'is_favorite': current ? 0 : 1,
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [file['id']],
    );

    if (mounted) setState(_refresh);
  }

  Future<void> _delete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Move to recycle bin?'),
        content: const Text(
          'This document will be moved to your recycle bin.',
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
      whereArgs: [id],
    );

    if (mounted) {
      setState(_refresh);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Document moved to recycle bin'),
        ),
      );
    }
  }

  Future<void> _openComments(String id) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DocumentCommentsSheet(documentId: id),
    );

    if (mounted) setState(() {});
  }

  Widget _buildFilters() {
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
              setState(() => selectedCategory = category);
            },
            selectedColor: AppColors.coral,
            showCheckmark: false,
            labelStyle: TextStyle(
              fontSize: 13,
              color: selected ? Colors.white : null,
            ),
          );
        },
      ),
    );
  }

  Widget _buildFileCard(Map<String, Object?> file) {
    final id = file['id'] as String;
    final name = (file['name'] ?? 'Untitled').toString();
    final color = _fileColor(file);
    final isFavorite = _isFavorite(file);

    final size =
        file['size_bytes'] is num ? (file['size_bytes'] as num).toInt() : 0;

    final sizeText = size >= 1024 * 1024
        ? '${(size / (1024 * 1024)).toStringAsFixed(1)} MB'
        : size >= 1024
            ? '${(size / 1024).toStringAsFixed(1)} KB'
            : '$size bytes';

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: InkWell(
        onTap: () => _openFile(id),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      _fileIcon(file),
                      color: color,
                      size: 24,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: isFavorite ? 'Remove favorite' : 'Add favorite',
                    onPressed: () => _toggleFavorite(file),
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite ? Colors.red : Colors.grey,
                      size: 20,
                    ),
                  ),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    iconSize: 20,
                    onSelected: (value) async {
                      if (value == 'share') {
                        await service.shareFile('${file['path']}');
                      } else if (value == 'favorite') {
                        await _toggleFavorite(file);
                      } else if (value == 'delete') {
                        await _delete(id);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'share',
                        child: Text('Share'),
                      ),
                      PopupMenuItem(
                        value: 'favorite',
                        child: Text(
                          isFavorite ? 'Remove favorite' : 'Add favorite',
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
              const Spacer(),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_fileType(file)} • $sizeText',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 32,
                child: CommentCountButton(
                  itemId: id,
                  itemType: 'document',
                  onPressed: () => _openComments(id),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.folder_open_outlined,
              size: 60,
              color: AppColors.coral.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 15),
            Text(
              searchQuery.isNotEmpty
                  ? 'No matching documents'
                  : 'No documents found',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Import files to build your document library.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: import,
              icon: const Icon(Icons.upload_file),
              label: const Text('Import files'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.coral,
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
        title: 'Documents',
        subtitle: 'Your files and documents',
        action: IconButton(
          tooltip: 'Clear search',
          icon: const Icon(Icons.search),
          onPressed: () {
            showSearch(
              context: context,
              delegate: _DocumentSearchDelegate(
                onSearch: (value) {
                  setState(() => searchQuery = value);
                },
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.coral,
        foregroundColor: AppColors.white,
        onPressed: import,
        icon: const Icon(Icons.upload_file),
        label: const Text('Import files'),
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),
          _buildFilters(),
          const SizedBox(height: 10),
          Expanded(
            child: FutureBuilder<List<Map<String, Object?>>>(
              future: filesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Could not load documents: ${snapshot.error}',
                    ),
                  );
                }

                final allFiles = snapshot.data ?? [];
                final files = _filterFiles(allFiles);

                if (files.isEmpty) return _buildEmptyState();

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;

                    final columns = width >= 1100
                        ? 5
                        : width >= 800
                            ? 4
                            : width >= 550
                                ? 3
                                : 2;

                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.95,
                      ),
                      itemCount: files.length,
                      itemBuilder: (context, index) {
                        return _buildFileCard(files[index]);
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
// DOCUMENT COMMENTS BOTTOM SHEET
// -----------------------------------------------------------------------------

class DocumentCommentsSheet extends StatefulWidget {
  final String documentId;

  const DocumentCommentsSheet({
    super.key,
    required this.documentId,
  });

  @override
  State<DocumentCommentsSheet> createState() => _DocumentCommentsSheetState();
}

class _DocumentCommentsSheetState extends State<DocumentCommentsSheet> {
  final CommentLocalDataSource source = CommentLocalDataSource();
  final TextEditingController controller = TextEditingController();

  static const String localUserId = 'local-user';

  List<CommentModel> comments = [];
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
    try {
      final result = await source.getComments(
        itemId: widget.documentId,
        itemType: 'document',
      );

      if (!mounted) return;

      setState(() {
        comments = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  Future<void> _addComment() async {
    final body = controller.text.trim();

    if (body.isEmpty || sending) return;

    setState(() => sending = true);

    try {
      await source.addComment(
        id: const Uuid().v4(),
        itemId: widget.documentId,
        itemType: 'document',
        body: body,
        authorId: localUserId,
        authorName: 'You',
      );

      controller.clear();
      await _loadComments();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add comment: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _deleteComment(CommentModel comment) async {
    if (comment.authorId != localUserId) return;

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
      await source.deleteComment(
        comment.id,
        authorId: localUserId,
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
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const Icon(Icons.mode_comment_outlined),
                  const SizedBox(width: 10),
                  const Text(
                    'Document comments',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text('${comments.length}'),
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
                  ? const Center(child: CircularProgressIndicator())
                  : comments.isEmpty
                      ? const Center(
                          child: Text(
                            'No comments yet. Be the first to comment.',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: comments.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final comment = comments[index];
                            final isMine = comment.authorId == localUserId;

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
                                    style: const TextStyle(
                                      color: AppColors.coral,
                                    ),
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
                                                ),
                                              ),
                                            ),
                                            if (isMine)
                                              PopupMenuButton<String>(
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
                                                    child: Text('Delete'),
                                                  ),
                                                ],
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 5),
                                        Text(comment.body),
                                        const SizedBox(height: 7),
                                        Text(
                                          '${comment.createdAt.day}/${comment.createdAt.month}/${comment.createdAt.year}',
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
                      controller: controller,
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
                    onPressed: sending ? null : _addComment,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.coral,
                      foregroundColor: Colors.white,
                    ),
                    icon: sending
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

// -----------------------------------------------------------------------------
// SEARCH
// -----------------------------------------------------------------------------

class _DocumentSearchDelegate extends SearchDelegate<String> {
  final ValueChanged<String> onSearch;

  _DocumentSearchDelegate({required this.onSearch});

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      IconButton(
        onPressed: () {
          query = '';
          onSearch('');
        },
        icon: const Icon(Icons.clear),
      ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      onPressed: () => close(context, ''),
      icon: const Icon(Icons.arrow_back),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    onSearch(query);
    close(context, query);
    return const SizedBox.shrink();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.search),
      title: Text('Search for "$query"'),
      onTap: () {
        onSearch(query);
        close(context, query);
      },
    );
  }
}
