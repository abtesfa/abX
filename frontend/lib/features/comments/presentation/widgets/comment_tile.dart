import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../domain/comment_model.dart';

class CommentTile extends StatelessWidget {
  const CommentTile({
    super.key,
    required this.comment,
    required this.replies,
    required this.repliesByParent,
    required this.currentUserId,
    required this.onReply,
    required this.onEdit,
    required this.onDelete,
    this.depth = 0,
  });

  final CommentModel comment;
  final List<CommentModel> replies;
  final Map<String, List<CommentModel>> repliesByParent;
  final String? currentUserId;
  final ValueChanged<CommentModel> onReply;
  final ValueChanged<CommentModel> onEdit;
  final ValueChanged<CommentModel> onDelete;
  final int depth;

  String _dateLabel(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day}/${local.month}/${local.year} at $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final isMine = currentUserId != null &&
        comment.authorId == currentUserId;

    return Padding(
      padding: EdgeInsets.only(left: depth == 0 ? 0 : 18, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.paleCoral,
                      child: Text(
                        comment.authorName.isEmpty
                            ? '?'
                            : comment.authorName[0].toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.coralDark,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        comment.authorName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (isMine)
                      PopupMenuButton<String>(
                        tooltip: 'Comment actions',
                        padding: EdgeInsets.zero,
                        onSelected: (value) {
                          if (value == 'edit') {
                            onEdit(comment);
                          } else if (value == 'delete') {
                            onDelete(comment);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit'),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete'),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SelectableText(comment.body),
                const SizedBox(height: 7),
                Text(
                  comment.updatedAt == null
                      ? _dateLabel(comment.createdAt)
                      : 'Edited ${_dateLabel(comment.updatedAt!)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
                if (depth < 4)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => onReply(comment),
                      icon: const Icon(Icons.reply, size: 17),
                      label: Text(
                        replies.isEmpty
                            ? 'Reply'
                            : 'Reply · ${replies.length}',
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (replies.isNotEmpty)
            ...replies.map(
              (reply) => CommentTile(
                key: ValueKey(reply.id),
                comment: reply,
                replies: repliesByParent[reply.id] ?? const [],
                repliesByParent: repliesByParent,
                currentUserId: currentUserId,
                onReply: onReply,
                onEdit: onEdit,
                onDelete: onDelete,
                depth: depth + 1,
              ),
            ),
        ],
      ),
    );
  }
}
