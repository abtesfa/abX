
class TaskModel {
  const TaskModel({
    required this.id,
    required this.title,
    this.description,
    this.dueAt,
    this.completed = false,
    this.linkedItemId,
    this.linkedItemType,
    this.vaultId,
    this.priority = 'normal',
    this.estimatedDurationMinutes,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String? description;
  final DateTime? dueAt;
  final bool completed;
  final String? linkedItemId;
  final String? linkedItemType;
  final String? vaultId;
  final String priority;
  final int? estimatedDurationMinutes;
  final DateTime createdAt;

  bool get isLinkedToContent => linkedItemId != null;

  factory TaskModel.fromMap(Map<String, Object?> map) {
    return TaskModel(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String?,
      dueAt: map['due_at'] == null
          ? null
          : DateTime.parse(map['due_at'] as String),
      completed: (map['completed'] as int? ?? 0) == 1,
      linkedItemId: map['linked_item_id'] as String?,
      linkedItemType: map['linked_item_type'] as String?,
      vaultId: map['vault_id'] as String?,
      priority: map['priority'] as String? ?? 'normal',
      estimatedDurationMinutes:
          map['estimated_duration_minutes'] as int?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'due_at': dueAt?.toIso8601String(),
      'completed': completed ? 1 : 0,
      'linked_item_id': linkedItemId,
      'linked_item_type': linkedItemType,
      'vault_id': vaultId,
      'priority': priority,
      'estimated_duration_minutes': estimatedDurationMinutes,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
