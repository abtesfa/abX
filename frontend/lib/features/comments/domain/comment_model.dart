
class CommentModel {
  final String id;
  final String itemId;
  final String itemType;
  final String? vaultId;
  final String? authorId;
  final String authorName;
  final String body;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? parentCommentId;
  final int version;

  const CommentModel({
    required this.id,
    required this.itemId,
    required this.itemType,
    this.vaultId,
    this.authorId,
    required this.authorName,
    required this.body,
    required this.createdAt,
    this.updatedAt,
    this.parentCommentId,
    this.version = 1,
  });

  factory CommentModel.fromMap(Map<String, Object?> map) {
    return CommentModel(
      id: map['id'] as String,
      itemId: map['item_id'] as String,
      itemType: map['item_type'] as String,
      vaultId: map['vault_id'] as String?,
      authorId: map['author_id'] as String?,
      authorName: map['author_name'] as String? ?? 'You',
      body: map['body'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: map['updated_at'] == null
          ? null
          : DateTime.parse(map['updated_at'] as String),
      parentCommentId: map['parent_comment_id'] as String?,
      version: map['version'] as int? ?? 1,
    );
  }
}
