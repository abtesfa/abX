import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PhotoViewerScreen extends StatefulWidget {
  const PhotoViewerScreen({
    super.key,
    required this.paths,
    required this.initialIndex,
    this.title,
  });

  final List<String> paths;
  final int initialIndex;
  final String? title;

  @override
  State<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends State<PhotoViewerScreen> {
  late final PageController _pageController;
  late int _index;
  final Map<int, int> _quarterTurns = {};
  bool _immersive = false;

  @override
  void initState() {
    super.initState();
    _index = widget.paths.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.paths.length - 1).toInt();
    _pageController = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    if (_immersive) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
  }

  Future<void> _toggleImmersive() async {
    _immersive = !_immersive;
    await SystemChrome.setEnabledSystemUIMode(
      _immersive ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
    if (mounted) setState(() {});
  }

  void _rotate() => setState(() {
        _quarterTurns[_index] = ((_quarterTurns[_index] ?? 0) + 1) % 4;
      });

  @override
  Widget build(BuildContext context) {
    if (widget.paths.isEmpty) {
      return const Scaffold(body: Center(child: Text('No photos to display.')));
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _immersive
          ? null
          : AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              title: Text(widget.title ?? 'Photo ${_index + 1} of ${widget.paths.length}'),
              actions: [
                IconButton(tooltip: 'Rotate photo', onPressed: _rotate, icon: const Icon(Icons.rotate_right)),
                IconButton(tooltip: 'Full screen', onPressed: _toggleImmersive, icon: const Icon(Icons.fullscreen)),
              ],
            ),
      body: Stack(children: [
        PageView.builder(
          controller: _pageController,
          itemCount: widget.paths.length,
          onPageChanged: (value) => setState(() => _index = value),
          itemBuilder: (context, index) {
            final file = File(widget.paths[index]);
            if (!file.existsSync()) {
              return const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white70, size: 64));
            }
            return Center(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 6,
                panEnabled: true,
                scaleEnabled: true,
                trackpadScrollCausesScale: true,
                child: RotatedBox(
                  quarterTurns: _quarterTurns[index] ?? 0,
                  child: Image.file(file, fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: Colors.white70, size: 64)),
                ),
              ),
            );
          },
        ),
        if (_immersive)
          Positioned(
            top: 12,
            right: 12,
            child: SafeArea(
              child: IconButton.filledTonal(
                onPressed: _toggleImmersive,
                icon: const Icon(Icons.fullscreen_exit),
                tooltip: 'Exit full screen',
              ),
            ),
          ),
        if (widget.paths.length > 1)
          Positioned(
            bottom: 18,
            left: 0,
            right: 0,
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  child: Text('${_index + 1} / ${widget.paths.length}', style: const TextStyle(color: Colors.white)),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
