import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../core/database/local_database.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';
import '../../library/presentation/library_screen.dart';
import '../../media/presentation/videos_screen.dart';
import '../../utility/presentation/utility_screens.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<_DashboardStats> _statsFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = _loadStats();
  }

  Future<void> _refresh() async {
    setState(() => _statsFuture = _loadStats());
    await _statsFuture;
  }

  Future<_DashboardStats> _loadStats() async {
    final db = await LocalDatabase.instance.database;

    Future<int> count(String table, {String? where, List<Object?>? args}) async {
      final rows = await db.rawQuery(
        'SELECT COUNT(*) AS total FROM $table'
        '${where == null ? '' : ' WHERE $where'}',
        args,
      );
      return (rows.first['total'] as num?)?.toInt() ?? 0;
    }

    final notes = await count('notes', where: 'is_deleted = 0');
    final documents = await count(
      'vault_files',
      where: "category = 'document' AND is_deleted = 0",
    );
    final videos = await count(
      'vault_files',
      where: "category = 'video' AND is_deleted = 0",
    );
    final photos = await count(
      'vault_files',
      where: "category = 'photo' AND is_deleted = 0",
    );
    final links = await count('bookmarks', where: 'is_deleted = 0');
    final totalTasks = await count('tasks', where: 'is_deleted = 0');
    final completedTasks = await count(
      'tasks',
      where: 'is_deleted = 0 AND completed = 1',
    );
    final overdueTasks = await count(
      'tasks',
      where: 'is_deleted = 0 AND completed = 0 '
          'AND due_at IS NOT NULL AND datetime(due_at) < datetime(?)',
      args: [DateTime.now().toIso8601String()],
    );

    final sizeRows = await db.rawQuery(
      'SELECT COALESCE(SUM(size_bytes), 0) AS bytes '
      'FROM vault_files WHERE is_deleted = 0',
    );
    final storageBytes = (sizeRows.first['bytes'] as num?)?.toInt() ?? 0;
    final readingRows = await db.rawQuery(
      "SELECT COALESCE(SUM(duration_seconds), 0) AS seconds "
      "FROM reading_sessions WHERE status = 'completed'",
    );
    final readingMinutes =
        ((readingRows.first['seconds'] as num?)?.toInt() ?? 0) ~/ 60;

    final now = DateTime.now();
    final activity = <int>[];
    final dayLabels = <String>[];
    const tables = ['notes', 'vault_files', 'bookmarks', 'tasks'];

    for (var offset = 6; offset >= 0; offset--) {
      final day = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: offset));
      final dayKey = _dateKey(day);
      var total = 0;
      for (final table in tables) {
        total += await count(
          table,
          where: 'date(updated_at) = date(?) AND is_deleted = 0',
          args: [dayKey],
        );
      }
      total += await count(
        'reading_sessions',
        where: "date(updated_at) = date(?) AND status = 'completed'",
        args: [dayKey],
      );
      activity.add(total);
      dayLabels.add(_weekday(day.weekday));
    }

    final recentRows = await db.rawQuery('''
      SELECT title, updated_at, 'Note' AS kind
      FROM notes
      WHERE is_deleted = 0
      UNION ALL
      SELECT name AS title, updated_at,
        CASE category
          WHEN 'photo' THEN 'Photo'
          WHEN 'video' THEN 'Video'
          ELSE 'Document'
        END AS kind
      FROM vault_files
      WHERE is_deleted = 0
      UNION ALL
      SELECT title, updated_at, 'Link' AS kind
      FROM bookmarks
      WHERE is_deleted = 0
      UNION ALL
      SELECT title, updated_at, 'Task' AS kind
      FROM tasks
      WHERE is_deleted = 0
      ORDER BY updated_at DESC
      LIMIT 5
    ''');

    return _DashboardStats(
      notes: notes,
      documents: documents,
      videos: videos,
      photos: photos,
      links: links,
      totalTasks: totalTasks,
      completedTasks: completedTasks,
      overdueTasks: overdueTasks,
      storageBytes: storageBytes,
      readingMinutes: readingMinutes,
      weeklyActivity: activity,
      weekLabels: dayLabels,
      recent: recentRows,
    );
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _weekday(int weekday) =>
      const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AbxAppBar(
        title: 'Dashboard',
        subtitle: 'Your digital workspace',
        action: IconButton(
          tooltip: 'Refresh analytics',
          onPressed: _refresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ),
      backgroundColor: AppColors.cream,
      body: FutureBuilder<_DashboardStats>(
        future: _statsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _DashboardError(
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
          }
          final stats = snapshot.data ?? _DashboardStats.empty();
          return RefreshIndicator(
            onRefresh: _refresh,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 850;
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'Your workspace at a glance',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Live totals from the content stored in this device.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.secondary,
                          ),
                    ),
                    const SizedBox(height: 16),
                    _MetricGrid(stats: stats),
                    const SizedBox(height: 14),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: _ActivityCard(stats: stats),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 2,
                            child: _DistributionCard(stats: stats),
                          ),
                        ],
                      )
                    else ...[
                      _ActivityCard(stats: stats),
                      const SizedBox(height: 14),
                      _DistributionCard(stats: stats),
                    ],
                    const SizedBox(height: 14),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _TaskProgressCard(stats: stats)),
                          const SizedBox(width: 14),
                          Expanded(child: _StorageCard(stats: stats)),
                          const SizedBox(width: 14),
                          Expanded(child: _RecentCard(items: stats.recent)),
                        ],
                      )
                    else ...[
                      _TaskProgressCard(stats: stats),
                      const SizedBox(height: 14),
                      _StorageCard(stats: stats),
                      const SizedBox(height: 14),
                      _RecentCard(items: stats.recent),
                    ],
                    const SizedBox(height: 18),
                    Text(
                      'Quick access',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _QuickAction(
                          icon: Icons.upload_file_rounded,
                          label: 'Import files',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const UtilityScreen(
                                kind: UtilityKind.import,
                              ),
                            ),
                          ),
                        ),
                        _QuickAction(
                          icon: Icons.video_library_rounded,
                          label: 'Videos',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const VideosScreen(),
                            ),
                          ),
                        ),
                        _QuickAction(
                          icon: Icons.folder_open_rounded,
                          label: 'Documents',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LibraryScreen(),
                            ),
                          ),
                        ),
                        _QuickAction(
                          icon: Icons.sync_rounded,
                          label: 'Backup & sync',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const UtilityScreen(
                                kind: UtilityKind.sync,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _DashboardStats {
  const _DashboardStats({
    required this.notes,
    required this.documents,
    required this.videos,
    required this.photos,
    required this.links,
    required this.totalTasks,
    required this.completedTasks,
    required this.overdueTasks,
    required this.storageBytes,
    required this.readingMinutes,
    required this.weeklyActivity,
    required this.weekLabels,
    required this.recent,
  });

  factory _DashboardStats.empty() => const _DashboardStats(
        notes: 0,
        documents: 0,
        videos: 0,
        photos: 0,
        links: 0,
        totalTasks: 0,
        completedTasks: 0,
        overdueTasks: 0,
        storageBytes: 0,
        readingMinutes: 0,
        weeklyActivity: [0, 0, 0, 0, 0, 0, 0],
        weekLabels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        recent: [],
      );

  final int notes;
  final int documents;
  final int videos;
  final int photos;
  final int links;
  final int totalTasks;
  final int completedTasks;
  final int overdueTasks;
  final int storageBytes;
  final int readingMinutes;
  final List<int> weeklyActivity;
  final List<String> weekLabels;
  final List<Map<String, Object?>> recent;

  int get pendingTasks {
    final pending = totalTasks - completedTasks - overdueTasks;
    return pending > 0 ? pending : 0;
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.stats});

  final _DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      ('Notes', '${stats.notes}', Icons.sticky_note_2_outlined),
      ('Documents', '${stats.documents}', Icons.description_outlined),
      ('Videos', '${stats.videos}', Icons.play_circle_outline),
      ('Photos', '${stats.photos}', Icons.photo_outlined),
      ('Saved links', '${stats.links}', Icons.link_rounded),
      ('Completed tasks', '${stats.completedTasks}', Icons.task_alt_rounded),
      ('Reading time', '${stats.readingMinutes} min', Icons.timer_outlined),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        
       

final columns = constraints.maxWidth >= 1600
    ? 6
    : constraints.maxWidth >= 1200
        ? 5
        : constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 600
                ? 3
                : 2;

return GridView.builder(
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
  itemCount: metrics.length,
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    crossAxisSpacing: 10,
    mainAxisSpacing: 10,
    mainAxisExtent: 115,
  ),
  itemBuilder: (context, index) {
    final metric = metrics[index];

    return _MetricCard(
      label: metric.$1,
      value: metric.$2,
      icon: metric.$3,
    );
  },
);

      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return _Panel(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.secondary,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.stats});

  final _DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final maxValue = stats.weeklyActivity.fold<int>(
      1,
      (previous, value) => previous > value ? previous : value,
    );
    return _Panel(
      title: 'Weekly activity',
      subtitle: 'Updated content across your workspace',
      child: Column(
        children: [
          SizedBox(
            height: 170,
            child: CustomPaint(
              painter: _ActivityPainter(
                values: stats.weeklyActivity,
                labels: stats.weekLabels,
                maxValue: maxValue,
                color: Theme.of(context).colorScheme.primary,
                gridColor: AppColors.border,
                textColor: AppColors.secondary,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${stats.weeklyActivity.fold<int>(0, (a, b) => a + b)} updates in the last 7 days',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.secondary,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityPainter extends CustomPainter {
  const _ActivityPainter({
    required this.values,
    required this.labels,
    required this.maxValue,
    required this.color,
    required this.gridColor,
    required this.textColor,
  });

  final List<int> values;
  final List<String> labels;
  final int maxValue;
  final Color color;
  final Color gridColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 8.0;
    const right = 8.0;
    const top = 10.0;
    const bottom = 28.0;
    final chartHeight = size.height - top - bottom;
    final chartWidth = size.width - left - right;
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final barPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    for (var line = 0; line < 4; line++) {
      final y = top + chartHeight * line / 3;
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), gridPaint);
    }

    final slot = chartWidth / (values.isEmpty ? 1 : values.length);
    final barWidth = math.min(24.0, slot * 0.52).toDouble();
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    for (var i = 0; i < values.length; i++) {
      final ratio = values[i] / maxValue;
      final height = math.max(3.0, chartHeight * ratio).toDouble();
      final x = left + slot * i + (slot - barWidth) / 2;
      final y = top + chartHeight - height;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, height),
        const Radius.circular(6),
      );
      canvas.drawRRect(rect, barPaint);

      textPainter.text = TextSpan(
        text: labels[i],
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(left + slot * i + (slot - textPainter.width) / 2,
            size.height - bottom + 8),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ActivityPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.labels != labels ||
      oldDelegate.maxValue != maxValue ||
      oldDelegate.color != color;
}

class _DistributionCard extends StatelessWidget {
  const _DistributionCard({required this.stats});

  final _DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final colors = [
      Theme.of(context).colorScheme.primary,
      Theme.of(context).colorScheme.secondary,
      Theme.of(context).colorScheme.tertiary,
      AppColors.coralDark,
      AppColors.info,
    ];
    final values = [
      stats.notes,
      stats.documents,
      stats.videos,
      stats.photos,
      stats.links,
    ];
    final labels = ['Notes', 'Documents', 'Videos', 'Photos', 'Links'];
    return _Panel(
      title: 'Content distribution',
      subtitle: 'Your saved content by type',
      child: Row(
        children: [
          SizedBox(
            width: 118,
            height: 118,
            child: CustomPaint(
              painter: _DonutPainter(
                values: values,
                colors: colors,
                background: AppColors.border,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              children: List.generate(labels.length, (index) {
                return _Legend(
                  color: colors[index],
                  label: labels[index],
                  value: '${values[index]}',
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.values,
    required this.colors,
    required this.background,
  });

  final List<int> values;
  final List<Color> colors;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<int>(0, (a, b) => a + b);
    final rect = Offset.zero & size;
    final center = rect.center;
    const stroke = 18.0;
    final circle = rect.deflate(stroke / 2);

    canvas.drawArc(
      circle,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = background
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    if (total == 0) return;

    var start = -math.pi / 2;
    for (var index = 0; index < values.length; index++) {
      if (values[index] == 0) continue;
      final sweep = values[index] / total * math.pi * 2;
      canvas.drawArc(
        circle,
        start,
        sweep,
        false,
        Paint()
          ..color = colors[index]
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.colors != colors;
}

class _TaskProgressCard extends StatelessWidget {
  const _TaskProgressCard({required this.stats});

  final _DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final progress = stats.totalTasks == 0
        ? 0.0
        : stats.completedTasks / stats.totalTasks;
    return _Panel(
      title: 'Task progress',
      subtitle: 'Completion across your tasks',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${(progress * 100).round()}%',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              Text(
                '${stats.completedTasks}/${stats.totalTasks} completed',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              color: Theme.of(context).colorScheme.primary,
              backgroundColor: AppColors.border,
            ),
          ),
          const SizedBox(height: 14),
          _Legend(
            color: AppColors.success,
            label: 'Completed',
            value: '${stats.completedTasks}',
          ),
          _Legend(
            color: AppColors.warning,
            label: 'Pending',
            value: '${stats.pendingTasks}',
          ),
          _Legend(
            color: AppColors.danger,
            label: 'Overdue',
            value: '${stats.overdueTasks}',
          ),
        ],
      ),
    );
  }
}

class _StorageCard extends StatelessWidget {
  const _StorageCard({required this.stats});

  final _DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Local storage',
      subtitle: 'Space used by imported files',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.storage_outlined,
            size: 30,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            _formatBytes(stats.storageBytes),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          Text(
            'Across ${stats.documents + stats.photos + stats.videos} files',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.secondary,
                ),
          ),
        ],
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  const _RecentCard({required this.items});

  final List<Map<String, Object?>> items;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Recent activity',
      subtitle: 'Recently updated items',
      child: items.isEmpty
          ? Text(
              'Your recent activity will appear here after you add content.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          : Column(
              children: items.map((item) {
                final title = item['title']?.toString() ?? 'Untitled';
                final kind = item['kind']?.toString() ?? 'Item';
                final updated = DateTime.tryParse(
                  item['updated_at']?.toString() ?? '',
                );
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 17,
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(
                      _activityIcon(kind),
                      size: 17,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  title: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '$kind • ${updated == null ? 'Recently' : _timeAgo(updated)}',
                  ),
                );
              }).toList(),
            ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Text(
              value,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          hoverColor: AppColors.paleCoral,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            ),
          ),
        ),
      );
}

class _Panel extends StatelessWidget {
  const _Panel({
    this.title,
    this.subtitle,
    required this.child,
  });

  final String? title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null) ...[
                Text(
                  title!,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.secondary,
                        ),
                  ),
                ],
                const SizedBox(height: 14),
              ],
              child,
            ],
          ),
        ),
      );
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.analytics_outlined, size: 42),
              const SizedBox(height: 12),
              const Text('Could not load dashboard analytics.'),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
}

IconData _activityIcon(String kind) => switch (kind) {
      'Note' => Icons.sticky_note_2_outlined,
      'Document' => Icons.description_outlined,
      'Photo' => Icons.photo_outlined,
      'Video' => Icons.play_circle_outline,
      'Link' => Icons.link_outlined,
      _ => Icons.task_alt_outlined,
    };

String _formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

String _timeAgo(DateTime value) {
  final difference = DateTime.now().difference(value);
  if (difference.inMinutes < 1) return 'just now';
  if (difference.inHours < 1) return '${difference.inMinutes}m ago';
  if (difference.inDays < 1) return '${difference.inHours}h ago';
  if (difference.inDays < 7) return '${difference.inDays}d ago';
  return '${value.month}/${value.day}/${value.year}';
}
