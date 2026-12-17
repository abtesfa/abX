import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../utility/presentation/utility_screens.dart';
import '../../notes/presentation/notes_screen.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../utility/presentation/ai_assistant_screen.dart';
import '../../library/presentation/library_screen.dart';
import '../../photos/presentation/photos_screen.dart';
import '../../media/presentation/videos_screen.dart';
import '../../tasks/presentation/tasks_screen.dart';
import '../../bookmarks/presentation/bookmarks_screen.dart';
import '../../profile/presentation/profile_menu.dart';

// ------------------------------------------------------------
// CANVAS SETTINGS
// ------------------------------------------------------------

const double _canvasW = 1200;
const double _canvasH = 900;

const double _minZoom = 0.3;
const double _maxZoom = 2.6;

// Centre of the hub (Dashboard) on the world canvas.
const Offset _hubCenter = Offset(600, 440);

// ------------------------------------------------------------
// COLORS
// ------------------------------------------------------------

const Color _orange = Color(0xFFFF7417);
const Color _orangeLight = Color(0xFFFFA45E);
const Color _background = Color(0xFF050608);
const Color _chrome = Color(0xFF0A0B0D);

// ------------------------------------------------------------
// PANEL MODEL
// ------------------------------------------------------------

class _Island {
  const _Island(
    this.id,
    this.title,
    this.icon,
    this.description,
    this.children,
  );

  final String id;
  final String title;
  final IconData icon;
  final String description;
  final List<_Island> children;
}

// ------------------------------------------------------------
// WORLD DATA
// ------------------------------------------------------------

const _world = <_Island>[
  _Island(
    'dashboard',
    'Dashboard',
    Icons.dashboard_outlined,
    'Your personal overview',
    [],
  ),
  _Island(
    'notes',
    'Notes',
    Icons.note_alt_outlined,
    'Your thoughts and ideas',
    [
      _Island('all_notes', 'All Notes', Icons.library_books_outlined, 'Browse every note', []),
      _Island('personal', 'Personal', Icons.person_outline, 'Personal notes', []),
      _Island('work', 'Work', Icons.work_outline, 'Work-related notes', []),
      _Island('study', 'Study', Icons.school_outlined, 'Learning and research', []),
    ],
  ),
  _Island(
    'videos',
    'Videos',
    Icons.video_library_outlined,
    'Your video library',
    [
      _Island('all_videos', 'All Videos', Icons.video_collection, 'Browse your videos', []),
      _Island('personal_videos', 'Personal', Icons.person_outline, 'Personal videos', []),
      _Island('work_videos', 'Work', Icons.work_outline, 'Work-related videos', []),
      _Island('study_videos', 'Study', Icons.school_outlined, 'Learning and research videos', []),
      _Island('video_favorites', 'Favorites', Icons.star_outline, 'Favorite videos', []),
    ],
  ),
  _Island(
    'links',
    'Links',
    Icons.link,
    'Your saved websites',
    [
      _Island('all_bookmarks', 'All Links', Icons.language, 'Browse all saved links', []),
      _Island('tech_links', 'Tech', Icons.computer_outlined, 'Technology and development', []),
      _Island('education_links', 'Education', Icons.school_outlined, 'Learning and courses', []),
      _Island('tools_links', 'Tools', Icons.build_outlined, 'Useful online tools', []),
      _Island('social_links', 'Social Media', Icons.people_outline, 'Social networking websites', []),
      _Island('entertainment_links', 'Entertainment', Icons.movie_outlined, 'Music and video websites', []),
      _Island('news_links', 'News', Icons.newspaper_outlined, 'News and information', []),
      _Island('shopping_links', 'Shopping', Icons.shopping_bag_outlined, 'Online shopping websites', []),
      _Island('finance_links', 'Finance', Icons.account_balance_wallet_outlined, 'Banking and financial websites', []),
      _Island('link_favorites', 'Favorites', Icons.star_outline, 'Favorite saved links', []),
    ],
  ),
  _Island(
    'tasks',
    'To-Do',
    Icons.task_alt,
    'Tasks and reminders',
    [
      _Island('all_tasks', 'All Tasks', Icons.checklist, 'Browse every task', []),
      _Island('today', 'Today', Icons.calendar_today_outlined, 'Tasks due today', []),
      _Island('upcoming', 'Upcoming', Icons.schedule, 'Upcoming pending tasks', []),
      _Island('completed', 'Completed', Icons.check_circle_outline, 'Completed tasks', []),
    ],
  ),
   _Island(
    'documents',
    'Documents',
    Icons.folder_open_outlined,
    'Your stored documents',
    [
      _Island('all_files', 'All Files', Icons.folder_outlined, 'Browse all documents', []),
      _Island(
        'folders',
        'Folders',
        Icons.folder_copy_outlined,
        'Organize files into folders',
        [],
      ),
      _Island('personal_files', 'Personal', Icons.person_outline, 'Personal documents', []),
      _Island('work_files', 'Work', Icons.work_outline, 'Work documents', []),
      _Island('study_files', 'Study', Icons.school_outlined, 'Study documents', []),
      _Island('pdf', 'PDFs', Icons.picture_as_pdf, 'PDF documents', []),
      _Island('word', 'Word Docs', Icons.description_outlined, 'Word documents', []),
      _Island('excel', 'Spreadsheets', Icons.table_chart_outlined, 'Excel spreadsheets', []),
      _Island('file_favorites', 'Favorites', Icons.star_outline, 'Favorite documents', []),
    ],
  ),
  _Island(
    'photos',
    'Photos',
    Icons.photo_library_outlined,
    'Your photo memories',
    [
      _Island('all_photos', 'All Photos', Icons.photo, 'Browse all photos', []),
      _Island('personal_photos', 'Personal', Icons.person_outline, 'Personal photos', []),
      _Island('work_photos', 'Work', Icons.work_outline, 'Work photos', []),
      _Island('study_photos', 'Study', Icons.school_outlined, 'Study photos', []),
      _Island('photo_favorites', 'Favorites', Icons.star_outline, 'Favorite photos', []),
      _Island('albums', 'Albums', Icons.photo_album_outlined, 'Organized photo albums', []),
    ],
  ),
  _Island(
    'ai',
    'AI Assistant',
    Icons.auto_awesome,
    'Your intelligent assistant',
    [
      _Island('conversations', 'Conversations', Icons.chat_bubble_outline, 'Your AI conversations', []),
      _Island('study_help', 'Study Help', Icons.school_outlined, 'Get help with learning', []),
      _Island('project_ideas', 'Project Ideas', Icons.lightbulb_outline, 'Explore project ideas', []),
    ],
  ),
];

// ------------------------------------------------------------
// WORLD LAYOUT (panel centres, arranged in a ring around the hub)
// ------------------------------------------------------------

const Map<String, Offset> _worldCenters = {
  'dashboard': _hubCenter,
  'notes': Offset(330, 190),
  'videos': Offset(870, 190),
  'documents': Offset(170, 400),
  'links': Offset(1030, 420),
  'tasks': Offset(200, 660),
  'photos': Offset(600, 740),
  'ai': Offset(1000, 670),
};

// ------------------------------------------------------------
// PANEL DIMENSIONS
// ------------------------------------------------------------

// The "All ..." panel of every branch is the centre hub, like the Dashboard.
const Set<String> _hubIds = {
  'dashboard',
  'all_notes',
  'all_videos',
  'all_bookmarks',
  'all_tasks',
  'all_files',
  'all_photos',
  'conversations',
};

Size _panelSize(String id) {
  if (_hubIds.contains(id)) return const Size(300, 190);
  return const Size(225, 150);
}

// Evenly spaces [n] satellites on an ellipse around the hub.
// The ellipse grows slightly when there are many satellites so panels
// do not overlap (e.g. the Links branch with 9 satellites).
Offset _ringCenter(int i, int n) {
  final start = n.isOdd ? 0.0 : math.pi / n;
  final t = start + i * 2 * math.pi / n;
  final grow = n > 7 ? 1.08 : 1.0;

  return Offset(
    _hubCenter.dx + 430 * grow * math.sin(t),
    _hubCenter.dy - 300 * grow * math.cos(t),
  );
}

// ------------------------------------------------------------
// PANEL 3D TILT (perspective look from the design)
// ------------------------------------------------------------

typedef _Tilt = ({double x, double y, double z});

_Tilt _tiltFor(String id, bool isWorld, Offset center) {
  if (_hubIds.contains(id)) return (x: 0.30, y: 0.0, z: 0.06);

  if (isWorld) {
    switch (id) {
      case 'notes':
      case 'documents':
      case 'tasks':
        return (x: 0.32, y: 0.12, z: 0.15);
      case 'videos':
      case 'links':
      case 'ai':
        return (x: 0.32, y: -0.12, z: 0.12);
      default:
        return (x: 0.32, y: 0.0, z: 0.14);
    }
  }

  // Branch pages: tilt panels toward the hub depending on their side.
  if (center.dx < _hubCenter.dx - 80) {
    return (x: 0.32, y: 0.12, z: 0.15);
  }
  if (center.dx > _hubCenter.dx + 80) {
    return (x: 0.32, y: -0.12, z: 0.12);
  }
  return (x: 0.32, y: 0.0, z: 0.14);
}

// ------------------------------------------------------------
// EXPLORER WORLD SCREEN
// ------------------------------------------------------------

class ExplorerWorldScreen extends StatefulWidget {
  const ExplorerWorldScreen({super.key});

  @override
  State<ExplorerWorldScreen> createState() =>
      _ExplorerWorldScreenState();
}

class _ExplorerWorldScreenState extends State<ExplorerWorldScreen> {
  _Island? selected;

  final List<_Island> history = [];

  final TransformationController transform =
      TransformationController();

  Size _viewport = Size.zero;

  final Map<String, Offset> _custom = {};

  List<_Island> get visible =>
      selected == null ? _world : selected!.children;

  void open(_Island island) {
    if (island.children.isNotEmpty) {
      setState(() {
        history.add(island);
        selected = island;
      });

      _custom.clear();
      resetMap();
      return;
    }

    _openFeature(island.id);
  }

  // ----------------------------------------------------------
  // NAVIGATION
  // ----------------------------------------------------------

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
            _ => 'All',
          },
        );
        break;
      case 'folders':
        page = const UtilityScreen(kind: UtilityKind.folders);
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
      case 'albums':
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
      case 'all_tasks':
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
      _custom.clear();
    });

    resetMap();
  }

  // ----------------------------------------------------------
  // ZOOM AND POSITIONING
  // ----------------------------------------------------------

  void resetMap() {
    if (_viewport.width <= 0 || _viewport.height <= 0) {
      transform.value = Matrix4.identity();
      return;
    }

    final fit = math.min(
      _viewport.width / _canvasW,
      _viewport.height / _canvasH,
    );

    final s = fit.clamp(_minZoom, 1.0).toDouble();

    final dx = (_viewport.width - _canvasW * s) / 2;
    final dy = (_viewport.height - _canvasH * s) / 2;

    transform.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0.0, 1.0)
      ..scaleByDouble(s, s, 1.0, 1.0);
  }

  void scaleMap(double amount) {
    final current = transform.value;
    final currentScale = current.getMaxScaleOnAxis();

    final nextScale =
        (currentScale * amount).clamp(_minZoom, _maxZoom).toDouble();

    final factor = nextScale / currentScale;

    final fx = _viewport.width / 2;
    final fy = _viewport.height / 2;

    transform.value = Matrix4.identity()
      ..translateByDouble(fx, fy, 0.0, 1.0)
      ..scaleByDouble(factor, factor, 1.0, 1.0)
      ..translateByDouble(-fx, -fy, 0.0, 1.0)
      ..multiply(current);
  }

  void _dragIsland(String id, Offset current, Offset delta) {
    final zoom = transform.value.getMaxScaleOnAxis();

    final size = _panelSize(id);
    final next = _custom[id] ?? current;
    final moved = next + delta / zoom;

    final x = moved.dx.clamp(
      0.0,
      _canvasW - size.width,
    ).toDouble();

    final y = moved.dy.clamp(
      0.0,
      _canvasH - size.height,
    ).toDouble();

    setState(() {
      _custom[id] = Offset(x, y);
    });
  }

  void _resetLayout() {
    setState(() => _custom.clear());
    resetMap();
  }

  @override
  void dispose() {
    transform.dispose();
    super.dispose();
  }

  // ----------------------------------------------------------
  // MAIN BUILD
  // ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final isWorld = selected == null;

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            _header(),

            if (!isWorld) _breadcrumb(),

            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );

                  if (_viewport != size) {
                    _viewport = size;

                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) resetMap();
                    });
                  }

                  return Stack(
                    children: [
                      const Positioned.fill(
                        child: ColoredBox(
                          color: _background,
                        ),
                      ),

                      Positioned.fill(
                        child: InteractiveViewer(
                          transformationController: transform,
                          minScale: _minZoom,
                          maxScale: _maxZoom,
                          panEnabled: true,
                          constrained: false,
                          boundaryMargin: const EdgeInsets.symmetric(
                            horizontal: _canvasW,
                            vertical: _canvasH,
                          ),
                          child: SizedBox(
                            width: _canvasW,
                            height: _canvasH,
                            child: _mapCanvas(isWorld),
                          ),
                        ),
                      ),

                      Positioned(
                        right: 12,
                        top: 16,
                        child: _mapControls(),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // HEADER
  // ----------------------------------------------------------

  Widget _header() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xFF0B0C0E),
        border: Border(
          bottom: BorderSide(color: Color(0x40FF7417), width: 1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 12),
        child: Row(
          children: [
            Image.asset(
              'assets/branding/abx_logo.png',
              width: 76,
              height: 48,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox(
                width: 76,
                height: 48,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'abX',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: _orange,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 10),

            // Thin divider between logo and title.
            Container(
              width: 1,
              height: 32,
              color: Colors.white.withValues(alpha: 0.35),
            ),

            const SizedBox(width: 12),

            const Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EXPLORER WORLD',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Explore • Organize • Remember',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      color: Color(0xFFB0B5BA),
                    ),
                  ),
                ],
              ),
            ),

            IconButton(
              tooltip: 'Settings',
              onPressed: () =>
                  Navigator.of(context).pushNamed('/settings'),
              icon: const Icon(
                Icons.settings_outlined,
                color: _orange,
              ),
            ),

            const SizedBox(width: 4),
            const ProfileMenu(),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // BREADCRUMB
  // ----------------------------------------------------------

  Widget _breadcrumb() {
    return Container(
      color: _chrome,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: back,
            icon: const Icon(Icons.arrow_back, color: _orange),
            label: const Text(
              'Back',
              style: TextStyle(color: _orange),
            ),
          ),

          const SizedBox(width: 8),

          const Text(
            'World',
            style: TextStyle(color: Color(0xFF9AA0A6)),
          ),

          for (final item in history) ...[
            const Icon(
              Icons.chevron_right,
              size: 17,
              color: _orange,
            ),

            Flexible(
              child: Text(
                item.title,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ----------------------------------------------------------
  // MAP CANVAS
  // ----------------------------------------------------------

  Widget _mapCanvas(bool isWorld) {
    final nodes = isWorld ? _world : visible;

    // Everything that isn't the branch hub orbits around it.
    final satellites =
        nodes.where((n) => !_hubIds.contains(n.id)).toList();

    Offset defaultPosition(_Island node) {
      final size = _panelSize(node.id);

      final Offset center;
      if (isWorld) {
        center = _worldCenters[node.id] ?? _hubCenter;
      } else if (_hubIds.contains(node.id)) {
        center = _hubCenter; // "All ..." / Conversations
      } else {
        center = _ringCenter(
          satellites.indexOf(node),
          satellites.length,
        );
      }

      return Offset(
        center.dx - size.width / 2,
        center.dy - size.height / 2,
      );
    }

    final positions = <Offset>[
      for (final node in nodes)
        _custom[node.id] ?? defaultPosition(node),
    ];

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Dark circuit-board background.
        const Positioned.fill(
          child: CustomPaint(
            painter: _CircuitPainter(),
          ),
        ),

        // Glowing concentric rings around the hub.
        const Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _RingsPainter(center: _hubCenter),
            ),
          ),
        ),

        // Floating 3D screen panels.
        for (var i = 0; i < nodes.length; i++)
          Positioned(
            key: ValueKey(nodes[i].id),
            left: positions[i].dx,
            top: positions[i].dy,
            child: _IslandButton(
              island: nodes[i],
              size: _panelSize(nodes[i].id),
              tilt: _tiltFor(
                nodes[i].id,
                isWorld,
                positions[i] +
                    Offset(
                      _panelSize(nodes[i].id).width / 2,
                      _panelSize(nodes[i].id).height / 2,
                    ),
              ),
              onTap: () => open(nodes[i]),
              onDrag: (delta) => _dragIsland(
                nodes[i].id,
                positions[i],
                delta,
              ),
            ),
          ),
      ],
    );
  }

  // ----------------------------------------------------------
  // MAP CONTROLS
  // ----------------------------------------------------------

  Widget _mapControls() {
    return Column(
      children: [
        _control(Icons.add, () => scaleMap(1.2), 'Zoom in'),
        _control(Icons.remove, () => scaleMap(0.82), 'Zoom out'),
        const SizedBox(height: 8),
        _control(Icons.center_focus_strong, resetMap, 'Reset view'),
        _control(Icons.restart_alt, _resetLayout, 'Reset panel positions'),
      ],
    );
  }

  Widget _control(
    IconData icon,
    VoidCallback onTap,
    String tooltip,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: const Color(0xFF16181B),
        elevation: 8,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: _orange.withValues(alpha: 0.55),
            ),
          ),
          child: IconButton(
            tooltip: tooltip,
            onPressed: onTap,
            constraints: const BoxConstraints(
              minWidth: 48,
              minHeight: 48,
            ),
            icon: Icon(
              icon,
              color: _orange,
              size: 23,
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// CIRCUIT BOARD BACKGROUND
// ------------------------------------------------------------

class _CircuitPainter extends CustomPainter {
  const _CircuitPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(28);

    final linePaint = Paint()
      ..color = const Color(0xFF8A8A8A).withValues(alpha: 0.13)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final orangePaint = Paint()
      ..color = _orange.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Soft centre lighting.
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          _orange.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.5, size.height * 0.5),
          radius: size.width * 0.55,
        ),
      );

    canvas.drawRect(Offset.zero & size, glowPaint);

    // Circuit traces: straight runs joined by 45° bends.
    for (int i = 0; i < 34; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;

      final dir = random.nextBool() ? 1.0 : -1.0;
      final vDir = random.nextBool() ? 1.0 : -1.0;

      final run1 = 60 + random.nextDouble() * 140;
      final diag = 22 + random.nextDouble() * 45;
      final run2 = 40 + random.nextDouble() * 120;

      final endX = x + dir * (run1 + diag + run2);
      final endY = y + vDir * diag;

      final path = Path()
        ..moveTo(x, y)
        ..lineTo(x + dir * run1, y)
        ..lineTo(x + dir * (run1 + diag), endY)
        ..lineTo(endX, endY);

      final isOrange = i % 5 == 0;

      canvas.drawPath(path, isOrange ? orangePaint : linePaint);

      final nodePaint = Paint()
        ..color = (isOrange ? _orange : Colors.white)
            .withValues(alpha: 0.22);

      canvas.drawCircle(Offset(x, y), 2.4, nodePaint);
      canvas.drawCircle(Offset(endX, endY), 2.4, nodePaint);
    }

    // Glowing orange particles.
    final particlePaint = Paint()
      ..color = _orange.withValues(alpha: 0.75)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    for (int i = 0; i < 12; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        1.6 + random.nextDouble() * 1.8,
        particlePaint,
      );
    }

    // Very subtle background points.
    final dotPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10);

    for (int i = 0; i < 75; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        random.nextDouble() * 1.5 + 0.3,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CircuitPainter oldDelegate) => false;
}

// ------------------------------------------------------------
// CONCENTRIC RINGS AROUND THE HUB
// ------------------------------------------------------------

class _RingsPainter extends CustomPainter {
  const _RingsPainter({required this.center});

  final Offset center;

  static const double _squash = 0.62;

  @override
  void paint(Canvas canvas, Size size) {
    // Hub glow.
    final glowRect = Rect.fromCenter(
      center: center,
      width: 760,
      height: 520,
    );

    canvas.drawOval(
      glowRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _orange.withValues(alpha: 0.12),
            _orange.withValues(alpha: 0.03),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(glowRect),
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(0.06);

    void ring(
      double r,
      Paint paint, {
      double start = 0,
      double sweep = math.pi * 2,
    }) {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset.zero,
          width: r * 2,
          height: r * 2 * _squash,
        ),
        start,
        sweep,
        false,
        paint,
      );
    }

    final faint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final faintOrange = Paint()
      ..color = _orange.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Outer faint rings.
    ring(500, faint);
    ring(430, faint);
    ring(365, faintOrange);

    // Bright glowing arcs on the inner ring.
    final arcGlow = Paint()
      ..color = _orange.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final arcCore = Paint()
      ..color = _orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    const arcs = <List<double>>[
      [math.pi * 0.58, math.pi * 0.52], // bottom-left
      [math.pi * 1.12, math.pi * 0.62], // top
      [-math.pi * 0.14, math.pi * 0.26], // right
    ];

    for (final a in arcs) {
      ring(305, arcGlow, start: a[0], sweep: a[1]);
      ring(305, arcCore, start: a[0], sweep: a[1]);
    }

    // Thin inner ring.
    ring(
      275,
      Paint()
        ..color = _orange.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RingsPainter oldDelegate) =>
      oldDelegate.center != center;
}

// ------------------------------------------------------------
// FLOATING 3D GLASS PANEL
// ------------------------------------------------------------

class _IslandButton extends StatefulWidget {
  const _IslandButton({
    required this.island,
    required this.size,
    required this.tilt,
    required this.onTap,
    required this.onDrag,
  });

  final _Island island;
  final Size size;
  final _Tilt tilt;
  final VoidCallback onTap;
  final ValueChanged<Offset> onDrag;

  @override
  State<_IslandButton> createState() => _IslandButtonState();
}

class _IslandButtonState extends State<_IslandButton> {
  bool hovered = false;
  bool focused = false;
  bool pressed = false;

  static const double _depth = 9; // visible thickness of the panel
  static const double _radius = 24;

  @override
  Widget build(BuildContext context) {
    final active = hovered || focused || pressed;
    final hero = _hubIds.contains(widget.island.id);
    final panelSize = widget.size;
    final tilt = widget.tilt;

    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);

    final perspective = Matrix4.identity()
      ..setEntry(3, 2, 0.0011)
      ..rotateX(tilt.x)
      ..rotateY(tilt.y)
      ..rotateZ(tilt.z);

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
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            onTapDown: (_) => setState(() => pressed = true),
            onTapCancel: () => setState(() => pressed = false),
            onTapUp: (_) => setState(() => pressed = false),
            onPanStart: (_) => setState(() => pressed = true),
            onPanUpdate: (details) => widget.onDrag(details.delta),
            onPanEnd: (_) => setState(() => pressed = false),
            onPanCancel: () => setState(() => pressed = false),
            child: Transform(
              alignment: Alignment.center,
              transform: perspective,
              transformHitTests: false,
              child: AnimatedScale(
                scale: reduceMotion ? 1 : (active ? 1.035 : 1),
                duration: duration,
                curve: Curves.easeOut,
                child: SizedBox(
                  width: panelSize.width,
                  height: panelSize.height,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Glowing orange edge / thickness under the panel.
                      Positioned(
                        left: 0,
                        right: 0,
                        top: _depth,
                        bottom: -_depth,
                        child: AnimatedContainer(
                          duration: duration,
                          curve: Curves.easeOut,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(_radius),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                const Color(0xFF2B1608),
                                _orange.withValues(alpha: 0.95),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _orange.withValues(
                                  alpha: active ? 0.45 : (hero ? 0.30 : 0.20),
                                ),
                                blurRadius: active ? 36 : 24,
                                spreadRadius: active ? 2 : 0,
                              ),
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.75),
                                blurRadius: 26,
                                offset: const Offset(0, 18),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Glass face.
                      Positioned.fill(
                        child: _face(
                          hero: hero,
                          active: active,
                          duration: duration,
                          size: panelSize,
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

  Widget _face({
    required bool hero,
    required bool active,
    required Duration duration,
    required Size size,
  }) {
    final iconSize = hero ? 40.0 : 30.0;
    final titleSize = hero ? 22.0 : 16.0;
    final descSize = hero ? 12.0 : 11.0;
    final arrowBox = hero ? 38.0 : 30.0;
    final pad = hero ? 20.0 : 16.0;

    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOut,
      padding: EdgeInsets.all(active || hero ? 2 : 1.6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        // Bright rim on the lower/right edge, dim on the upper/left.
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _orange.withValues(alpha: 0.25),
            _orange.withValues(alpha: active ? 0.80 : 0.55),
            _orange,
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radius - 2),
          child: Stack(
            children: [
              // Dark glass body.
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF34302D),
                        Color(0xFF1C1A19),
                        Color(0xFF0E0D0D),
                      ],
                    ),
                  ),
                ),
              ),

              // Diagonal glass reflection.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.12),
                        Colors.white.withValues(alpha: 0.03),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.38, 0.62],
                    ),
                  ),
                ),
              ),

              // Warm glow along the bottom edge.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: size.height * 0.35,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        _orange.withValues(alpha: hero ? 0.18 : 0.12),
                      ],
                    ),
                  ),
                ),
              ),

              // Top glass highlight line.
              Positioned(
                left: 18,
                right: 18,
                top: 0,
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.white.withValues(alpha: 0.35),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Content.
              Padding(
                padding: EdgeInsets.all(pad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      widget.island.icon,
                      color: _orange,
                      size: iconSize,
                    ),

                    const Spacer(),

                    Text(
                      widget.island.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: titleSize,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Padding(
                      padding: EdgeInsets.only(right: arrowBox + 8),
                      child: Text(
                        widget.island.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _orangeLight,
                          fontSize: descSize,
                          fontWeight: FontWeight.w500,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Circular arrow button.
              Positioned(
                right: pad - 2,
                bottom: pad - 2,
                child: Container(
                  width: arrowBox,
                  height: arrowBox,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _orange.withValues(alpha: 0.08),
                    border: Border.all(
                      color: _orange,
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _orange.withValues(alpha: 0.35),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.arrow_forward,
                    size: hero ? 19 : 16,
                    color: _orange,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}