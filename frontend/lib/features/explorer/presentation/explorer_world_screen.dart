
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
import '../../bookmarks/presentation/bookmarks_screen.dart';
import '../../profile/presentation/profile_menu.dart';

// ---- Size settings (change here) ----
const double _islandW = 100;
const double _islandH = 86;
const double _canvasW = 900;
const double _canvasH = 620;
const double _castleW = 130;
const double _castleH = 115;
const double _minZoom = 0.3;
const double _maxZoom = 2.6;

// ---- Icon color ----
const Color _islandIconColor = Color(0xFFFF7417);
// -------------------------------------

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
      _Island(
        'all_notes',
        'All Notes',
        Icons.library_books_outlined,
        'Browse every note',
        [],
      ),
      _Island(
        'personal',
        'Personal',
        Icons.person_outline,
        'Personal notes',
        [],
      ),
      _Island(
        'work',
        'Work',
        Icons.work_outline,
        'Work-related notes',
        [],
      ),
      _Island(
        'study',
        'Study',
        Icons.school_outlined,
        'Learning and research',
        [],
      ),
    ],
  ),

  _Island(
    'videos',
    'Videos',
    Icons.video_library_outlined,
    'Your video library',
    [
      _Island(
        'all_videos',
        'All Videos',
        Icons.video_collection,
        'Browse your videos',
        [],
      ),
      _Island(
        'personal_videos',
        'Personal',
        Icons.person_outline,
        'Personal videos',
        [],
      ),
      _Island(
        'work_videos',
        'Work',
        Icons.work_outline,
        'Work-related videos',
        [],
      ),
      _Island(
        'study_videos',
        'Study',
        Icons.school_outlined,
        'Learning and research videos',
        [],
      ),
      _Island(
        'video_favorites',
        'Favorites',
        Icons.star_outline,
        'Favorite videos',
        [],
      ),
    ],
  ),

  _Island(
    'links',
    'Links',
    Icons.link,
    'Your saved websites',
    [
      _Island(
        'all_bookmarks',
        'All Links',
        Icons.language,
        'Browse all saved links',
        [],
      ),
      _Island(
        'tech_links',
        'Tech',
        Icons.computer_outlined,
        'Technology and development',
        [],
      ),
      _Island(
        'education_links',
        'Education',
        Icons.school_outlined,
        'Learning and courses',
        [],
      ),
      _Island(
        'tools_links',
        'Tools',
        Icons.build_outlined,
        'Useful online tools',
        [],
      ),
      _Island(
        'social_links',
        'Social Media',
        Icons.people_outline,
        'Social networking websites',
        [],
      ),
      _Island(
        'entertainment_links',
        'Entertainment',
        Icons.movie_outlined,
        'Music and video websites',
        [],
      ),
      _Island(
        'news_links',
        'News',
        Icons.newspaper_outlined,
        'News and information',
        [],
      ),
      _Island(
        'shopping_links',
        'Shopping',
        Icons.shopping_bag_outlined,
        'Online shopping websites',
        [],
      ),
      _Island(
        'finance_links',
        'Finance',
        Icons.account_balance_wallet_outlined,
        'Banking and financial websites',
        [],
      ),
      _Island(
        'link_favorites',
        'Favorites',
        Icons.star_outline,
        'Favorite saved links',
        [],
      ),
    ],
  ),

  _Island(
    'tasks',
    'To-Do',
    Icons.task_alt,
    'Tasks and reminders',
    [
      _Island(
        'today',
        'Today',
        Icons.calendar_today_outlined,
        'Tasks due today',
        [],
      ),
      _Island(
        'upcoming',
        'Upcoming',
        Icons.schedule,
        'Upcoming pending tasks',
        [],
      ),
      _Island(
        'completed',
        'Completed',
        Icons.check_circle_outline,
        'Completed tasks',
        [],
      ),
    ],
  ),

  _Island(
    'documents',
    'Documents',
    Icons.folder_open_outlined,
    'Your stored documents',
    [
      _Island(
        'all_files',
        'All Files',
        Icons.folder_outlined,
        'Browse all documents',
        [],
      ),
      _Island(
        'personal_files',
        'Personal',
        Icons.person_outline,
        'Personal documents',
        [],
      ),
      _Island(
        'work_files',
        'Work',
        Icons.work_outline,
        'Work documents',
        [],
      ),
      _Island(
        'study_files',
        'Study',
        Icons.school_outlined,
        'Study documents',
        [],
      ),
      _Island(
        'pdf',
        'PDFs',
        Icons.picture_as_pdf,
        'PDF documents',
        [],
      ),
      _Island(
        'word',
        'Word Docs',
        Icons.description_outlined,
        'Word documents',
        [],
      ),
      _Island(
        'excel',
        'Spreadsheets',
        Icons.table_chart_outlined,
        'Excel spreadsheets',
        [],
      ),
      _Island(
        'file_favorites',
        'Favorites',
        Icons.star_outline,
        'Favorite documents',
        [],
      ),
    ],
  ),

  _Island(
    'photos',
    'Photos',
    Icons.photo_library_outlined,
    'Your photo memories',
    [
      _Island(
        'all_photos',
        'All Photos',
        Icons.photo,
        'Browse all photos',
        [],
      ),
      _Island(
        'personal_photos',
        'Personal',
        Icons.person_outline,
        'Personal photos',
        [],
      ),
      _Island(
        'work_photos',
        'Work',
        Icons.work_outline,
        'Work photos',
        [],
      ),
      _Island(
        'study_photos',
        'Study',
        Icons.school_outlined,
        'Study photos',
        [],
      ),
      _Island(
        'photo_favorites',
        'Favorites',
        Icons.star_outline,
        'Favorite photos',
        [],
      ),
      _Island(
        'albums',
        'Albums',
        Icons.photo_album_outlined,
        'Organized photo albums',
        [],
      ),
    ],
  ),

  _Island(
    'ai',
    'AI Assistant',
    Icons.auto_awesome,
    'Your intelligent assistant',
    [
      _Island(
        'conversations',
        'Conversations',
        Icons.chat_bubble_outline,
        'Your AI conversations',
        [],
      ),
      _Island(
        'study_help',
        'Study Help',
        Icons.school_outlined,
        'Get help with learning',
        [],
      ),
      _Island(
        'project_ideas',
        'Project Ideas',
        Icons.lightbulb_outline,
        'Explore project ideas',
        [],
      ),
    ],
  ),
];

Color _accentForIsland(_Island island) {
  const accents = <String, Color>{
    'dashboard': AppColors.explorerAccent,
    'notes': AppColors.explorerCoral,
    'videos': AppColors.explorerPurple,
    'links': AppColors.explorerCyan,
    'tasks': AppColors.explorerGreen,
    'documents': AppColors.explorerBlue,
    'photos': AppColors.explorerOrange,
    'ai': AppColors.explorerPurpleLight,
  };

  Color? findInBranch(_Island node, Color accent) {
    if (identical(node, island)) return accent;

    for (final child in node.children) {
      final found = findInBranch(child, accent);
      if (found != null) return found;
    }

    return null;
  }

  for (final root in _world) {
    final accent = accents[root.id]!;
    final found = findInBranch(root, accent);

    if (found != null) return found;
  }

  return AppColors.explorerAccent;
}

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

  /// Positions set by dragging, keyed by island id.
  final Map<String, Offset> _custom = {};

  List<_Island> get visible =>
      selected == null ? _world : selected!.children;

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
            _ => 'All',
          },
        );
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

  /// Fits the map into the screen and centers it.
  void resetMap() {
    if (_viewport.width <= 0 || _viewport.height <= 0) {
      transform.value = Matrix4.identity();
      return;
    }

    final fit =
        (_viewport.width / _canvasW) <
                (_viewport.height / _canvasH)
            ? _viewport.width / _canvasW
            : _viewport.height / _canvasH;

    final s = fit.clamp(_minZoom, 1.0).toDouble();

    final dx = (_viewport.width - _canvasW * s) / 2;
    final dy = (_viewport.height - _canvasH * s) / 2;

    transform.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0.0, 1.0)
      ..scaleByDouble(s, s, 1.0, 1.0);
  }

  /// Zooms around the center of the screen.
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

  /// Moves one island while dragging.
  /// [delta] is in screen pixels.
  void _dragIsland(String id, Offset current, Offset delta) {
    final zoom = transform.value.getMaxScaleOnAxis();

    final next = _custom[id] ?? current;
    final moved = next + delta / zoom;

    final x = moved.dx.clamp(0.0, _canvasW - _islandW).toDouble();
    final y = moved.dy.clamp(0.0, _canvasH - _islandH).toDouble();

    setState(() => _custom[id] = Offset(x, y));
  }

  void _resetLayout() {
    setState(() => _custom.clear());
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
      backgroundColor: Colors.black,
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
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black,
                          ),
                        ),
                      ),

                      Positioned.fill(
                        child: InteractiveViewer(
                          transformationController: transform,
                          minScale: _minZoom,
                          maxScale: _maxZoom,
                          panEnabled: true,
                          constrained: false,
                          boundaryMargin:
                              const EdgeInsets.symmetric(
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

  Widget _header() {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        children: [
          IconTheme(
            data: const IconThemeData(color: Colors.white),
            child: Row(
              children: [
                Image.asset(
                  'assets/branding/abx_logo.png',
                  width: 76,
                  height: 48,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Text(
                    'abX',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: AppColors.coral,
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                const Expanded(
                  child: Text(
                    'Explore • Organize • Remember',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFFB3B3B3),
                    ),
                  ),
                ),

                IconButton(
                  tooltip: 'Settings',
                  onPressed: () =>
                      Navigator.of(context).pushNamed('/settings'),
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
      color: Colors.black,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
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
            style: TextStyle(color: Color(0xFFB3B3B3)),
          ),

          for (final item in history) ...[
            const Icon(Icons.chevron_right, size: 17),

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

  Widget _mapCanvas(bool isWorld) {
    final nodes = isWorld ? _world : visible;

    final defaults = isWorld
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

    // Dragged position if there is one, otherwise the default.
    final positions = <Offset>[
      for (var i = 0; i < nodes.length; i++)
        _custom[nodes[i].id] ?? defaults[i],
    ];

    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _PathPainter(positions),
          ),
        ),

        if (isWorld)
          const Positioned(
            left: _canvasW / 2 - _castleW / 2,
            top: _canvasH / 2 - _castleH / 2,
            child: _VaultCastle(),
          ),

        for (var i = 0; i < nodes.length; i++)
          Positioned(
            key: ValueKey(nodes[i].id),
            left: positions[i].dx,
            top: positions[i].dy,
            child: _IslandButton(
              island: nodes[i],
              accent: _accentForIsland(nodes[i]),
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

  Widget _mapControls() {
    return Column(
      children: [
        _control(Icons.add, () => scaleMap(1.2), 'Zoom in'),
        _control(Icons.remove, () => scaleMap(0.82), 'Zoom out'),

        const SizedBox(height: 8),

        _control(
          Icons.center_focus_strong,
          resetMap,
          'Reset map',
        ),

        _control(
          Icons.restart_alt,
          _resetLayout,
          'Reset island positions',
        ),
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
        color: const Color(0xFF071114),
        elevation: 6,
        shadowColor: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(14),
        child: IconButton(
          tooltip: tooltip,
          onPressed: onTap,
          constraints: const BoxConstraints(
            minWidth: 52,
            minHeight: 52,
          ),
          icon: Icon(
            icon,
            color: AppColors.explorerAccent,
            size: 25,
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// ISLAND BUTTON
// ------------------------------------------------------------

class _IslandButton extends StatefulWidget {
  const _IslandButton({
    required this.island,
    required this.accent,
    required this.onTap,
    required this.onDrag,
  });

  final _Island island;
  final Color accent;
  final VoidCallback onTap;
  final ValueChanged<Offset> onDrag;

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

    final animationDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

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
            onPanStart: (_) => setState(() => pressed = true),
            onPanUpdate: (details) =>
                widget.onDrag(details.delta),
            onPanEnd: (_) => setState(() => pressed = false),
            onPanCancel: () => setState(() => pressed = false),
            child: AnimatedScale(
              scale: reduceMotion ? 1 : (active ? 1.055 : 1),
              duration: animationDuration,
              curve: Curves.easeOut,
              child: AnimatedContainer(
                duration: animationDuration,
                curve: Curves.easeOut,
                width: _islandW,
                height: _islandH,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: AppColors.islandGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: widget.accent.withValues(
                      alpha: active ? 0.95 : 0.62,
                    ),
                    width: active ? 2.5 : 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: widget.accent.withValues(
                        alpha: active ? 0.34 : 0.18,
                      ),
                      blurRadius: active ? 22 : 15,
                      spreadRadius: active ? 1 : 0,
                      offset: const Offset(0, 5),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.55),
                      blurRadius: 12,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: widget.onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // All island icons use the same orange.
                          Icon(
                            widget.island.icon,
                            color: _islandIconColor,
                            size: 29,
                          ),

                          Text(
                            widget.island.title,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.explorerAccent,
                            ),
                          ),

                          const SizedBox(height: 3),

                          Text(
                            widget.island.description,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 8.5,
                              color: Colors.white.withValues(alpha: 0.82),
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

// ------------------------------------------------------------
// VAULT CASTLE
// ------------------------------------------------------------

class _VaultCastle extends StatelessWidget {
  const _VaultCastle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _castleW,
      height: _castleH,
      decoration: BoxDecoration(
        color: const Color(0xFF06171A),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: AppColors.explorerAccent,
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.explorerAccent.withValues(alpha: 0.42),
            blurRadius: 28,
            spreadRadius: 2,
          ),
        ],
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shield_moon_outlined,
            color: AppColors.explorerAccent,
            size: 36,
          ),
          Text(
            'abX WORLD',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          Text(
            'Explorer World',
            style: TextStyle(
              color: AppColors.explorerAccent,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// PATH PAINTER
// ------------------------------------------------------------

class _PathPainter extends CustomPainter {
  const _PathPainter(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final pathPaint = Paint()
      ..color = AppColors.explorerPath
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    const center = Offset(
      _canvasW / 2,
      _canvasH / 2,
    );

    for (final point in points) {
      // End of the line = center of the island.
      final end = Offset(
        point.dx + _islandW / 2,
        point.dy + _islandH / 2,
      );

      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..quadraticBezierTo(
          (center.dx + end.dx) / 2,
          (center.dy + end.dy) / 2 - 30,
          end.dx,
          end.dy,
        );

      canvas.drawPath(path, pathPaint);
      canvas.drawPath(path, glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter oldDelegate) => true;
}
