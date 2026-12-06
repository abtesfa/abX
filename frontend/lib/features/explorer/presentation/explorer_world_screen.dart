import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/theme/app_colors.dart';
import '../../notes/presentation/notes_screen.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../utility/presentation/ai_assistant_screen.dart';
import '../../library/presentation/library_screen.dart';
import '../../photos/presentation/photos_screen.dart';
import '../../media/presentation/videos_screen.dart';
import '../../tasks/presentation/tasks_screen.dart';
import '../../utility/presentation/utility_screens.dart';
import '../../collections/presentation/collections_screen.dart';
import '../../bookmarks/presentation/bookmarks_screen.dart';
import '../../profile/presentation/profile_menu.dart';

class _Island {
  const _Island(
    this.id,
    this.title,
    this.emoji,
    this.description,
    this.children,
  );

  final String id;
  final String title;
  final String emoji;
  final String description;
  final List<_Island> children;
}

const _world = <_Island>[
  _Island('dashboard', 'Dashboard', '📊', 'Your personal overview', []),
  _Island('notes', 'Notes', '📝', 'Your thoughts and ideas', [
    _Island('all_notes', 'All Notes', '📒', 'Browse every note', []),
    _Island('personal', 'Personal', '🌿', 'Personal notes', []),
    _Island('work', 'Work', '💼', 'Work-related notes', []),
    _Island('study', 'Study', '🎓', 'Learning and research', []),
  ]),
  _Island('videos', 'Videos', '🎬', 'Your video library', [
    _Island('all_videos', 'All Videos', '🎞️', 'Browse your videos', []),
    _Island('personal_videos', 'Personal', '🌿', 'Personal videos', []),
    _Island('work_videos', 'Work', '💼', 'Work-related videos', []),
    _Island('study_videos', 'Study', '🎓', 'Learning and research videos', []),
    _Island('video_favorites', 'Favorites', '⭐', 'Favorite videos', []),
  ]),
  _Island('links', 'Links', '🔗', 'Your saved websites', [
    _Island('all_bookmarks', 'All Links', '🌐', 'Browse all saved links', []),
    _Island('tech_links', 'Tech', '💻', 'Technology and development', []),
    _Island('education_links', 'Education', '🎓', 'Learning and courses', []),
    _Island('tools_links', 'Tools', '🧰', 'Useful online tools', []),
    _Island(
        'social_links', 'Social Media', '👥', 'Social networking websites', []),
    _Island('entertainment_links', 'Entertainment', '🎬',
        'Music and video websites', []),
    _Island('news_links', 'News', '📰', 'News and information', []),
    _Island(
        'shopping_links', 'Shopping', '🛍️', 'Online shopping websites', []),
    _Island(
        'finance_links', 'Finance', '💰', 'Banking and financial websites', []),
    _Island('link_favorites', 'Favorites', '⭐', 'Favorite saved links', []),
  ]),
  _Island('tasks', 'To-Do', '☑️', 'Tasks and reminders', [
    _Island('today', 'Today', '📅', 'Tasks due today', []),
    _Island('upcoming', 'Upcoming', '⏰', 'Upcoming pending tasks', []),
    _Island('completed', 'Completed', '✅', 'Completed tasks', []),
  ]),
  _Island('documents', 'Documents', '📄', 'Your stored documents', [
    _Island('all_files', 'All Files', '📁', 'Browse all documents', []),
    _Island('personal_files', 'Personal', '👤', 'Personal documents', []),
    _Island('work_files', 'Work', '💼', 'Work documents', []),
    _Island('study_files', 'Study', '📚', 'Study documents', []),
    _Island('pdf', 'PDFs', '📕', 'PDF documents', []),
    _Island('word', 'Word Docs', '📝', 'Word documents', []),
    _Island('excel', 'Spreadsheets', '📊', 'Excel spreadsheets', []),
    _Island('file_favorites', 'Favorites', '⭐', 'Favorite documents', []),
  ]),
  _Island('photos', 'Photos', '🖼️', 'Your photo memories', [
    _Island('all_photos', 'All Photos', '📷', 'Browse all photos', []),
    _Island('personal_photos', 'Personal', '👤', 'Personal photos', []),
    _Island('work_photos', 'Work', '💼', 'Work photos', []),
    _Island('study_photos', 'Study', '📚', 'Study photos', []),
    _Island('photo_favorites', 'Favorites', '⭐', 'Favorite photos', []),
    _Island('albums', 'Albums', '🌄', 'Organized photo albums', []),
  ]),
  _Island('ai', 'AI Assistant', '✨', 'Your intelligent assistant', [
    _Island(
        'conversations', 'Conversations', '💬', 'Your AI conversations', []),
    _Island('study_help', 'Study Help', '🎓', 'Get help with learning', []),
    _Island(
        'project_ideas', 'Project Ideas', '💡', 'Explore project ideas', []),
  ]),
];

class ExplorerWorldScreen extends StatefulWidget {
  const ExplorerWorldScreen({super.key});

  @override
  State<ExplorerWorldScreen> createState() => _ExplorerWorldScreenState();
}

class _ExplorerWorldScreenState extends State<ExplorerWorldScreen> {
  _Island? selected;

  final List<_Island> history = [];
  final TransformationController transform = TransformationController();

  List<_Island> get visible => selected == null ? _world : selected!.children;

  void open(_Island island) {
    if (island.children.isNotEmpty) {
      setState(() {
        history.add(island);
        selected = island;
      });
      resetMap();
      return;
    }

    _openFeature(island.id);
  }

  void _openFeature(String id) {
    Widget? page;

    switch (id) {
      case 'dashboard':
        page = const DashboardScreen();
        break;
      case 'notes':
      case 'all_notes':
      case 'personal':
      case 'study':
      case 'work':
        page = NotesScreen(
            initialCategory: switch (id) {
          'personal' => 'Personal',
          'work' => 'Work',
          'study' => 'Study',
          _ => 'All'
        });
        break;
      case 'documents':
      case 'all_files':
      case 'personal_files':
      case 'work_files':
      case 'study_files':
      case 'file_favorites':
      case 'pdf':
      case 'word':
      case 'excel':
        page = LibraryScreen(
          initialCategory: switch (id) {
            'personal_files' => 'Personal',
            'work_files' => 'Work',
            'study_files' => 'Study',
            'file_favorites' => 'Favorites',
            'pdf' => 'PDF',
            'word' => 'Word',
            'excel' => 'Excel',
            _ => 'All',
          },
        );
        break;
      case 'all_photos':
      case 'personal_photos':
      case 'work_photos':
      case 'study_photos':
      case 'photo_favorites':
        page = PhotosScreen(
          initialCategory: switch (id) {
            'personal_photos' => 'Personal',
            'work_photos' => 'Work',
            'study_photos' => 'Study',
            'photo_favorites' => 'Favorites',
            _ => 'All',
          },
        );
        break;
      case 'videos':
      case 'all_videos':
      case 'personal_videos':
      case 'work_videos':
      case 'study_videos':
      case 'video_favorites':
        page = VideosScreen(
          initialCategory: switch (id) {
            'personal_videos' => 'Personal',
            'work_videos' => 'Work',
            'study_videos' => 'Study',
            'video_favorites' => 'Favorites',
            _ => 'All',
          },
        );
        break;

      case 'links':
      case 'all_bookmarks':
      case 'tech_links':
      case 'education_links':
      case 'tools_links':
      case 'social_links':
      case 'entertainment_links':
      case 'news_links':
      case 'shopping_links':
      case 'finance_links':
      case 'link_favorites':
        page = BookmarksScreen(
          initialCategory: switch (id) {
            'tech_links' => 'Tech',
            'education_links' => 'Education',
            'tools_links' => 'Tools',
            'social_links' => 'Social Media',
            'entertainment_links' => 'Entertainment',
            'news_links' => 'News',
            'shopping_links' => 'Shopping',
            'finance_links' => 'Finance',
            'link_favorites' => 'Favorites',
            _ => 'All',
          },
        );
        break;

      case 'tasks':
      case 'today':
      case 'upcoming':
      case 'completed':
        page = TasksScreen(
          initialCategory: switch (id) {
            'today' => 'Today',
            'upcoming' => 'Upcoming',
            'completed' => 'Completed',
            _ => 'All',
          },
        );
        break;
      case 'ai':
      case 'conversations':
      case 'study_help':
      case 'project_ideas':
        page = AiAssistantScreen(
          initialMode: switch (id) {
            'study_help' => 'study_help',
            'project_ideas' => 'project_ideas',
            _ => 'conversation',
          },
        );
        break;
    }
    if (page == null) return;

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page!),
    );
  }

  void back() {
    if (history.isEmpty) return;

    setState(() {
      history.removeLast();
      selected = history.isEmpty ? null : history.last;
    });

    resetMap();
  }

  void resetMap() {
    transform.value = Matrix4.identity();
  }

  void scaleMap(double amount) {
    final current = transform.value;
    final currentScale = current.getMaxScaleOnAxis();
    final nextScale = (currentScale * amount).clamp(0.55, 2.6);
    final factor = nextScale / currentScale;
    final matrix = current.clone()..scale(factor);
    transform.value = matrix;
  }

  @override
  void dispose() {
    transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWorld = selected == null;

    return Scaffold(
      backgroundColor: AppColors.explorerSky,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            if (!isWorld) _breadcrumb(),
            Expanded(
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.explorerSky,
                            AppColors.explorerSkyLight,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _CloudPainter(),
                      ),
                    ),
                  ),
                  InteractiveViewer(
                    transformationController: transform,
                    minScale: 0.55,
                    maxScale: 2.6,
                    constrained: false,
                    boundaryMargin: const EdgeInsets.all(220),
                    child: SizedBox(
                      width: 900,
                      height: 620,
                      child: _mapCanvas(isWorld),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 16,
                    child: _mapControls(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      color: AppColors.white.withValues(alpha: 0.94),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        children: [
          IconTheme(
            data: const IconThemeData(color: AppColors.ink),
            child: Row(
              children: [
                Image.asset(
                  'assets/branding/abx_logo.png',
                  width: 76,
                  height: 48,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Text('abX',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: AppColors.coral)),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Explore • Organize • Remember',
                    style: TextStyle(fontSize: 11, color: AppColors.secondary),
                  ),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const UtilityScreen(
                          kind: UtilityKind.sync,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.settings_outlined),
                ),
                const SizedBox(width: 4),
                const ProfileMenu(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _breadcrumb() {
    return Container(
      color: AppColors.white.withValues(alpha: 0.9),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: back,
            icon: const Icon(Icons.arrow_back),
            label: const Text('Back'),
          ),
          const SizedBox(width: 8),
          const Text(
            'World',
            style: TextStyle(color: AppColors.secondary),
          ),
          for (final item in history) ...[
            const Icon(Icons.chevron_right, size: 17),
            Flexible(
              child: Text(
                item.title,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _mapCanvas(bool isWorld) {
    final nodes = isWorld ? _world : visible;

    final positions = isWorld
        ? const [
            Offset(95, 90),
            Offset(365, 65),
            Offset(655, 95),
            Offset(40, 300),
            Offset(690, 300),
            Offset(95, 485),
            Offset(365, 490),
            Offset(655, 485),
          ]
        : List.generate(
            nodes.length,
            (index) => Offset(
              100 + (index % 3) * 290,
              90 + (index ~/ 3) * 220,
            ),
          );

    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _PathPainter(positions),
          ),
        ),
        if (isWorld)
          const Positioned(
            left: 365,
            top: 240,
            child: _VaultCastle(),
          ),
        for (var i = 0; i < nodes.length; i++)
          Positioned(
            left: positions[i].dx,
            top: positions[i].dy,
            child: _IslandButton(
              island: nodes[i],
              onTap: () => open(nodes[i]),
            ),
          ),
      ],
    );
  }

  Widget _mapControls() {
    return Column(
      children: [
        _control(Icons.add, () => scaleMap(1.2), 'Zoom in'),
        _control(Icons.remove, () => scaleMap(0.82), 'Zoom out'),
        const SizedBox(height: 8),
        _control(Icons.center_focus_strong, resetMap, 'Reset map'),
      ],
    );
  }

  Widget _control(
    IconData icon,
    VoidCallback onTap,
    String tooltip,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: AppColors.white,
        elevation: 3,
        borderRadius: BorderRadius.circular(14),
        child: IconButton(
          tooltip: tooltip,
          onPressed: onTap,
          icon: Icon(icon, color: AppColors.explorerText),
        ),
      ),
    );
  }
}

class _IslandButton extends StatefulWidget {
  const _IslandButton({
    required this.island,
    required this.onTap,
  });

  final _Island island;
  final VoidCallback onTap;

  @override
  State<_IslandButton> createState() => _IslandButtonState();
}

class _IslandButtonState extends State<_IslandButton> {
  bool hovered = false;
  bool focused = false;
  bool pressed = false;

  @override
  Widget build(BuildContext context) {
    final active = hovered || focused || pressed;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final animationDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);

    return Semantics(
      button: true,
      label: '${widget.island.title}. ${widget.island.description}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) {
          if (mounted) setState(() => hovered = true);
        },
        onExit: (_) {
          if (mounted) setState(() => hovered = false);
        },
        child: FocusableActionDetector(
          shortcuts: const <ShortcutActivator, Intent>{
            SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          },
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onTap();
                return null;
              },
            ),
          },
          onShowFocusHighlight: (value) {
            if (mounted) setState(() => focused = value);
          },
          child: GestureDetector(
            onTapDown: (_) => setState(() => pressed = true),
            onTapCancel: () => setState(() => pressed = false),
            onTapUp: (_) => setState(() => pressed = false),
            child: AnimatedScale(
              scale: reduceMotion ? 1 : (active ? 1.055 : 1),
              duration: animationDuration,
              curve: Curves.easeOut,
              child: AnimatedContainer(
                duration: animationDuration,
                curve: Curves.easeOut,
                width: 155,
                height: 130,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: AppColors.islandGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: active ? AppColors.coral : AppColors.white,
                    width: active ? 3 : 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.explorerText.withValues(
                        alpha: active ? 0.30 : 0.18,
                      ),
                      blurRadius: active ? 22 : 14,
                      offset: Offset(0, active ? 12 : 8),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(26),
                    onTap: widget.onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(9),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            widget.island.emoji,
                            style: const TextStyle(fontSize: 40),
                          ),
                          Text(
                            widget.island.title,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.explorerText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.island.description,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.secondary,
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
        ),
      ),
    );
  }
}

class _VaultCastle extends StatelessWidget {
  const _VaultCastle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      height: 150,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppColors.brandGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(35),
        border: Border.all(color: AppColors.white, width: 4),
        boxShadow: [
          BoxShadow(
            color: AppColors.coral.withValues(alpha: 0.30),
            blurRadius: 25,
          ),
        ],
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shield_moon_outlined,
            color: AppColors.white,
            size: 58,
          ),
          Text(
            'abX WORLD',
            style: TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          Text(
            'Explorer World',
            style: TextStyle(color: AppColors.white),
          ),
        ],
      ),
    );
  }
}

class _PathPainter extends CustomPainter {
  const _PathPainter(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final pathPaint = Paint()
      ..color = AppColors.explorerPath
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..color = AppColors.white.withValues(alpha: 0.85)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    const center = Offset(450, 310);

    for (final point in points) {
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..quadraticBezierTo(
          (center.dx + point.dx) / 2,
          (center.dy + point.dy) / 2 - 30,
          point.dx + 70,
          point.dy + 65,
        );

      canvas.drawPath(path, pathPaint);
      canvas.drawPath(path, glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}

class _CloudPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.white.withValues(alpha: 0.24);

    for (int i = 0; i < 12; i++) {
      final x = (i * 137.0) % size.width;
      final y = (i * 89.0) % size.height;

      canvas.drawCircle(Offset(x, y), 22, paint);
      canvas.drawCircle(Offset(x + 24, y + 4), 18, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CloudPainter oldDelegate) => false;
}
