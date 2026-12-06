import 'package:flutter/material.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';
import '../../library/presentation/library_screen.dart';
import '../../media/presentation/videos_screen.dart';
import '../../utility/presentation/utility_screens.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 760;

    return Scaffold(
      appBar: const AbxAppBar(
        title: 'Dashboard',
        subtitle: 'Your digital workspace',
      ),
      backgroundColor: const Color(0xFFF5FAFA),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Good morning 👋',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF10243E),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Here’s an overview of your digital workspace.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: 18),

          // Dashboard metric grid
          GridView.count(
            crossAxisCount: width >= 900 ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: width >= 900 ? 2.3 : 1.75,
            children: const [
              _MetricCard(
                icon: Icons.description_rounded,
                value: '128',
                label: 'Total notes',
                color: Color(0xFF08B6A5),
                tint: Color(0xFFE2F8F5),
                change: '+12%',
              ),
              _MetricCard(
                icon: Icons.check_circle_rounded,
                value: '42',
                label: 'Tasks completed',
                color: Color(0xFFF47750),
                tint: Color(0xFFFFEEE8),
                change: '+8%',
              ),
              _MetricCard(
                icon: Icons.play_circle_fill_rounded,
                value: '18',
                label: 'Saved videos',
                color: Color(0xFF2875E8),
                tint: Color(0xFFEAF2FF),
                change: '+15%',
              ),
              _MetricCard(
                icon: Icons.folder_rounded,
                value: '35',
                label: 'Documents',
                color: Color(0xFF8952B9),
                tint: Color(0xFFF3EAFE),
                change: '+10%',
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Expanded(flex: 2, child: _ActivityCard()),
                SizedBox(width: 12),
                Expanded(child: _DistributionCard()),
              ],
            )
          else ...[
            const _ActivityCard(),
            const SizedBox(height: 12),
            const _DistributionCard(),
          ],

          const SizedBox(height: 12),

          if (wide)
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _TaskProgressCard()),
                SizedBox(width: 12),
                Expanded(child: _StorageCard()),
                SizedBox(width: 12),
                Expanded(child: _RecentCard()),
              ],
            )
          else ...[
            const _TaskProgressCard(),
            const SizedBox(height: 12),
            const _StorageCard(),
            const SizedBox(height: 12),
            const _RecentCard(),
          ],

          const SizedBox(height: 12),
          const _ProductivityCard(),
          const SizedBox(height: 20),

          const Text(
            'Quick access',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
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
      ),
    );
  }
}

// METRIC CARDS
class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.tint,
    required this.change,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final Color tint;
  final String change;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      color: tint,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: color == const Color(0xFFF47750)
                        ? const Color(0xFF87351F)
                        : const Color(0xFF142D4D),
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.ink,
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

// WEEKLY ACTIVITY CHART
class _ActivityCard extends StatelessWidget {
  const _ActivityCard();

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardHeading(
            icon: Icons.bar_chart_rounded,
            title: 'Weekly Activity',
            subtitle: 'Your content additions over the past week',
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 110,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(7, (i) {
                  const values = [8, 13, 6, 17, 11, 20, 14];
                  const days = [
                    'Mon',
                    'Tue',
                    'Wed',
                    'Thu',
                    'Fri',
                    'Sat',
                    'Sun',
                  ];

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '${values[i]}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: values[i] / 20,
                                widthFactor: .55,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFF08B6A5),
                                        Color(0xFF9BE5DC),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            days[i],
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// CONTENT DISTRIBUTION
class _DistributionCard extends StatelessWidget {
  const _DistributionCard();

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardHeading(
            icon: Icons.pie_chart_rounded,
            title: 'Content Distribution',
            subtitle: 'Your saved content',
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                width: 116,
                height: 116,
                child: CustomPaint(
                  painter: _DonutPainter(),
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  children: [
                    _Legend(
                      color: Color(0xFF08B6A5),
                      label: 'Notes',
                      value: '40%',
                    ),
                    _Legend(
                      color: Color(0xFFF47750),
                      label: 'Documents',
                      value: '25%',
                    ),
                    _Legend(
                      color: Color(0xFF2875E8),
                      label: 'Videos',
                      value: '20%',
                    ),
                    _Legend(
                      color: Color(0xFF8952B9),
                      label: 'Links & Photos',
                      value: '15%',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const colors = [
      Color(0xFF08B6A5),
      Color(0xFFF47750),
      Color(0xFF2875E8),
      Color(0xFF8952B9),
    ];

    const values = [40.0, 25.0, 20.0, 15.0];

    var start = -1.5708;
    final rect = Offset.zero & size;

    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / 100 * 6.28318;

      canvas.drawArc(
        rect.deflate(3),
        start,
        sweep,
        false,
        Paint()
          ..color = colors[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 20
          ..strokeCap = StrokeCap.butt,
      );

      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// TASK ANALYTICS
class _TaskProgressCard extends StatelessWidget {
  const _TaskProgressCard();

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardHeading(
            icon: Icons.task_alt_rounded,
            title: 'Task Analytics',
            subtitle: 'Task completion rate',
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: .75,
                        strokeWidth: 10,
                        backgroundColor: const Color(0xFFDDF1EE),
                        color: const Color(0xFF08B6A5),
                      ),
                    ),
                    const Text(
                      '75%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              const Expanded(
                child: Column(
                  children: [
                    _Legend(
                      color: Color(0xFF08B65F),
                      label: 'Completed',
                      value: '42',
                    ),
                    _Legend(
                      color: Color(0xFFFFA629),
                      label: 'Pending',
                      value: '10',
                    ),
                    _Legend(
                      color: Color(0xFFE94B4B),
                      label: 'Overdue',
                      value: '5',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// STORAGE
class _StorageCard extends StatelessWidget {
  const _StorageCard();

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardHeading(
            icon: Icons.storage_rounded,
            title: 'Storage Usage',
            subtitle: 'Your storage space',
          ),
          const SizedBox(height: 22),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: const LinearProgressIndicator(
              value: .68,
              minHeight: 13,
              color: Color(0xFF08B6A5),
              backgroundColor: Color(0xFFE0E5E8),
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Text(
                '68% Used',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Spacer(),
              Text(
                '6.8 GB of 10 GB',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// RECENT ACTIVITY
class _RecentCard extends StatelessWidget {
  const _RecentCard();

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardHeading(
            icon: Icons.bolt_rounded,
            title: 'Recent Activity',
            subtitle: 'Latest actions in your account',
          ),
          const SizedBox(height: 10),
          const _RecentRow(
            icon: Icons.description_rounded,
            color: Color(0xFF08B6A5),
            title: 'Created a new note',
            time: '2m ago',
          ),
          const _RecentRow(
            icon: Icons.check_box_rounded,
            color: Color(0xFFF47750),
            title: 'Completed a task',
            time: '5m ago',
          ),
          const _RecentRow(
            icon: Icons.image_rounded,
            color: Color(0xFF2875E8),
            title: 'Uploaded a photo',
            time: '10m ago',
          ),
        ],
      ),
    );
  }
}

// PRODUCTIVITY
class _ProductivityCard extends StatelessWidget {
  const _ProductivityCard();

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          const Icon(
            Icons.emoji_events_rounded,
            color: Color(0xFFF5AE25),
            size: 36,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Productivity',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Compared to last month',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
          const Text(
            '↗ +18%',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF08A979),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// CARD HEADINGS
class _CardHeading extends StatelessWidget {
  const _CardHeading({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: const Color(0xFF08B6A5),
          size: 25,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: Color(0xFF142D4D),
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// LEGENDS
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
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// RECENT ACTIVITY ROWS
class _RecentRow extends StatelessWidget {
  const _RecentRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.time,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(
            icon,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          Text(
            time,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

// QUICK ACTIONS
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
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        hoverColor: const Color(0xFFE5F8F5),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: AppColors.coralBorder,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// COMMON PANEL
class _Panel extends StatelessWidget {
  const _Panel({
    required this.child,
    this.color = Colors.white,
  });

  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: const Color(0xFFE0ECEA),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x090E3340),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
