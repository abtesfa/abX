
class ReadingSessionModel {
  final String id;
  final String? taskId;
  final String? linkedItemId;
  final String? linkedItemType;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationSeconds;
  final String status;
  final DateTime createdAt;

  const ReadingSessionModel({
    required this.id,
    this.taskId,
    this.linkedItemId,
    this.linkedItemType,
    required this.startedAt,
    this.endedAt,
    required this.durationSeconds,
    required this.status,
    required this.createdAt,
  });

  bool get isRunning => status == 'running';
  bool get isPaused => status == 'paused';
  bool get isCompleted => status == 'completed';

  int get currentDurationSeconds {
    if (!isRunning) return durationSeconds;

    final additionalSeconds =
        DateTime.now().difference(startedAt).inSeconds;

    return durationSeconds + additionalSeconds.clamp(0, 86400 * 365);
  }

  String get formattedDuration {
    final seconds = currentDurationSeconds;
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainingSeconds = seconds % 60;

    if (hours > 0) return '${hours}h ${minutes}m';
    if (minutes > 0) return '${minutes}m ${remainingSeconds}s';

    return '${remainingSeconds}s';
  }

  factory ReadingSessionModel.fromMap(Map<String, Object?> map) {
    return ReadingSessionModel(
      id: map['id'] as String,
      taskId: map['task_id'] as String?,
      linkedItemId: map['linked_item_id'] as String?,
      linkedItemType: map['linked_item_type'] as String?,
      startedAt: DateTime.parse(map['started_at'] as String),
      endedAt: map['ended_at'] == null
          ? null
          : DateTime.parse(map['ended_at'] as String),
      durationSeconds: (map['duration_seconds'] as int?) ?? 0,
      status: map['status'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
