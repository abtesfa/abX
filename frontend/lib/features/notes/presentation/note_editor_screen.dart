import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../data/note_local_data_source.dart';

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.noteId,
    this.dialog = false,
  });

  final String? noteId;
  final bool dialog;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final NoteLocalDataSource _source = NoteLocalDataSource();

  final TextEditingController title = TextEditingController();
  final TextEditingController content = TextEditingController();

  String selectedCategory = 'Personal';

  final List<String> categories = [
    'Personal',
    'Work',
    'Study',
  ];

  bool saving = false;
  bool loading = false;

  bool get isEditing => widget.noteId != null;

  @override
  void initState() {
    super.initState();

    if (isEditing) {
      _loadNote();
    }
  }

  // Load existing note and its saved category.
  Future<void> _loadNote() async {
    setState(() => loading = true);

    try {
      final note = await _source.getById(widget.noteId!);

      if (note != null) {
        title.text = note['title'] as String? ?? '';
        content.text = note['content'] as String? ?? '';

        final savedCategory = note['category'] as String? ?? 'Personal';

        if (categories.contains(savedCategory)) {
          selectedCategory = savedCategory;
        }
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load note: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  // Save a new note or update an existing note.
  Future<void> save() async {
    if (saving || loading) return;

    setState(() => saving = true);

    try {
      await _source.save(
        id: widget.noteId ?? const Uuid().v4(),
        title: title.text.trim().isEmpty ? 'Untitled note' : title.text.trim(),
        content: content.text,
        category: selectedCategory,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
                ? 'Note updated successfully.'
                : 'Note saved successfully.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save note: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  void dispose() {
    title.dispose();
    content.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontSize: 12,
        color: AppColors.secondary,
      ),
      prefixIcon: Icon(
        icon,
        size: 19,
        color: AppColors.coral,
      ),
      filled: true,
      fillColor: AppColors.surfaceAlt,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: AppColors.secondary.withValues(alpha: 0.18),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: AppColors.secondary.withValues(alpha: 0.18),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: AppColors.coral,
          width: 1.5,
        ),
      ),
    );
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Personal':
        return Icons.person_outline;
      case 'Work':
        return Icons.work_outline;
      case 'Study':
        return Icons.school_outlined;
      default:
        return Icons.folder_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final editor = Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        elevation: 0,
        title: Text(
          isEditing ? 'Edit note' : 'Add note',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: widget.dialog
            ? IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              )
            : null,
        actions: [
          IconButton(
            tooltip: 'Save note',
            onPressed: saving || loading ? null : save,
            icon: Icon(
              Icons.check_circle_outline,
              color: AppColors.coral,
            ),
          ),
          if (!widget.dialog) const AbxAppBarActions(),
        ],
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Text(
                    'Write something down',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    'Keep your thoughts and ideas organized.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.secondary,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Category heading
                  Text(
                    'NOTE CATEGORY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppColors.ink,
                    ),
                  ),

                  const SizedBox(height: 9),

                  // Category dropdown
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.secondary.withValues(alpha: 0.18),
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedCategory,
                        isExpanded: true,
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.coral,
                        ),
                        items: categories.map((item) {
                          return DropdownMenuItem<String>(
                            value: item,
                            child: Row(
                              children: [
                                Icon(
                                  _categoryIcon(item),
                                  size: 19,
                                  color: AppColors.coral,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  item,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              selectedCategory = value;
                            });
                          }
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Title heading
                  Text(
                    'NOTE TITLE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppColors.ink,
                    ),
                  ),

                  const SizedBox(height: 9),

                  // Title field
                  TextField(
                    controller: title,
                    textCapitalization: TextCapitalization.sentences,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                    decoration: _inputDecoration(
                      hint: 'Enter note title...',
                      icon: Icons.title,
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Content heading
                  Text(
                    'NOTE CONTENT',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppColors.ink,
                        ),
                  ),

                  const SizedBox(height: 9),

                  // Content field
                  TextField(
                    controller: content,
                    minLines: 10,
                    maxLines: 18,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    textAlignVertical: TextAlignVertical.top,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: AppColors.ink,
                    ),
                    decoration: _inputDecoration(
                      hint: 'Start writing your note here...',
                      icon: Icons.edit_note,
                    ).copyWith(
                      alignLabelWithHint: true,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Save button
                  SizedBox(
                    width: double.infinity,
                    child: PrimaryButton(
                      label: saving
                          ? 'Saving...'
                          : isEditing
                              ? 'Update note'
                              : 'Save note',
                      icon: Icons.save_outlined,
                      onPressed: saving || loading ? null : save,
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
    );

    if (!widget.dialog) return editor;

    return Dialog(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 560,
        height: MediaQuery.sizeOf(context).height * 0.86,
        child: editor,
      ),
    );
  }
}
