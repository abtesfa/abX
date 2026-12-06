import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../data/comment_local_data_source.dart';
import '../../domain/comment_model.dart';
import 'comment_tile.dart';

class CommentsSection extends StatefulWidget {
  const CommentsSection({
    super.key,
    required this.itemId,
    required this.itemType,
    this.vaultId,
    this.authorId,
    this.authorName = 'You',
  });

  final String itemId;
  final String itemType;
  final String? vaultId;
  final String? authorId;
  final String authorName;

  @override
  State<CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends State<CommentsSection> {
  final CommentLocalDataSource _source = CommentLocalDataSource();
  final TextEditingController _controller = TextEditingController();

  late Future<List<CommentModel>> _comments;
  CommentModel? _replyTo;
  bool _saving = false;
  bool _expanded = true;
  bool _newestFirst = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _comments = _source.getComments(
      itemId: widget.itemId,
      itemType: widget.itemType,
      vaultId: widget.vaultId,
      newestFirst: _newestFirst,
    );
  }

  Future<void> _addComment() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _saving) return;
    if (body.length > 4000) {
      _showMessage('Comments must be 4000 characters or fewer.');
      return;
    }

    setState(() => _saving = true);
    try {
      await _source.addComment(
        id: const Uuid().v4(),
        itemId: widget.itemId,
        itemType: widget.itemType,
        vaultId: widget.vaultId,
        authorId: widget.authorId,
        authorName: widget.authorName,
        body: body,
        parentCommentId: _replyTo?.id,
      );
      _controller.clear();
      if (!mounted) return;
      setState(() {
        _replyTo = null;
        _refresh();
      });
    } catch (error) {
      _showMessage('Could not add comment: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _reply(CommentModel comment) async {
    setState(() => _replyTo = comment);
    await Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 200),
      alignment: 1,
    );
  }

  Future<void> _editComment(CommentModel comment) async {
    final authorId = widget.authorId;
    if (authorId == null) return;

    final controller = TextEditingController(text: comment.body);
    final updated = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit comment'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 4000,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'Write your comment...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty && value.length <= 4000) {
                Navigator.pop(context, value);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated == null) return;

    try {
      await _source.updateComment(
        id: comment.id,
        body: updated,
        authorId: authorId,
      );
      if (mounted) setState(_refresh);
    } catch (error) {
      _showMessage('Could not edit comment: $error');
    }
  }

  Future<void> _deleteComment(CommentModel comment) async {
    final authorId = widget.authorId;
    if (authorId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete comment?'),
        content: const Text('This comment will be removed from the discussion.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _source.deleteComment(comment.id, authorId: authorId);
      if (mounted) setState(_refresh);
    } catch (error) {
      _showMessage('Could not delete comment: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.mode_comment_outlined, color: AppColors.coral),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.vaultId == null ? 'Comments' : 'Shared comments',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              tooltip: _expanded ? 'Collapse comments' : 'Expand comments',
              onPressed: () => setState(() => _expanded = !_expanded),
              icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
            ),
          ],
        ),
        if (_expanded) ...[
          TextField(
            controller: _controller,
            minLines: 2,
            maxLines: 4,
            maxLength: 4000,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: _replyTo == null
                  ? 'Write a comment...'
                  : 'Replying to ${_replyTo!.authorName}...',
              prefixIcon: _replyTo == null
                  ? null
                  : IconButton(
                      tooltip: 'Cancel reply',
                      onPressed: () => setState(() => _replyTo = null),
                      icon: const Icon(Icons.close),
                    ),
              suffixIcon: IconButton(
                tooltip: 'Post comment',
                onPressed: _saving ? null : _addComment,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded, color: AppColors.coral),
              ),
            ),
          ),
          Row(
            children: [
              const Spacer(),
              DropdownButton<bool>(
                value: _newestFirst,
                underline: const SizedBox.shrink(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _newestFirst = value;
                    _refresh();
                  });
                },
                items: const [
                  DropdownMenuItem(value: false, child: Text('Oldest first')),
                  DropdownMenuItem(value: true, child: Text('Newest first')),
                ],
              ),
              IconButton(
                tooltip: 'Refresh comments',
                onPressed: () => setState(_refresh),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<CommentModel>>(
            future: _comments,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Could not load comments.',
                        style: TextStyle(color: AppColors.danger),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(_refresh),
                      child: const Text('Retry'),
                    ),
                  ],
                );
              }

              final allComments = snapshot.data ?? const <CommentModel>[];
              if (allComments.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Text(
                    'No comments yet. Start the conversation.',
                    style: TextStyle(color: AppColors.secondary),
                  ),
                );
              }

              final commentsByParent = <String, List<CommentModel>>{};
              for (final comment in allComments) {
                final parentId = comment.parentCommentId;
                if (parentId != null) {
                  commentsByParent.putIfAbsent(parentId, () => []).add(comment);
                }
              }
              for (final replies in commentsByParent.values) {
                replies.sort((a, b) => _newestFirst
                    ? b.createdAt.compareTo(a.createdAt)
                    : a.createdAt.compareTo(b.createdAt));
              }
              final roots = allComments
                  .where((comment) => comment.parentCommentId == null)
                  .toList()
                ..sort((a, b) => _newestFirst
                    ? b.createdAt.compareTo(a.createdAt)
                    : a.createdAt.compareTo(b.createdAt));

              if (roots.isEmpty) {
                return const Text(
                  'No comments yet. Start the conversation.',
                  style: TextStyle(color: AppColors.secondary),
                );
              }
              return Column(
                children: roots
                    .map(
                      (comment) => CommentTile(
                        key: ValueKey(comment.id),
                        comment: comment,
                        replies: commentsByParent[comment.id] ?? const [],
                        repliesByParent: commentsByParent,
                        currentUserId: widget.authorId,
                        onReply: _reply,
                        onEdit: _editComment,
                        onDelete: _deleteComment,
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ],
    );
  }
}
