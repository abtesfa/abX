import 'dart:io';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class AbxVideoPlayerScreen extends StatefulWidget {
  const AbxVideoPlayerScreen({super.key, required this.path, required this.title});

  final String path;
  final String title;

  @override
  State<AbxVideoPlayerScreen> createState() => _AbxVideoPlayerScreenState();
}

class _AbxVideoPlayerScreenState extends State<AbxVideoPlayerScreen> {
  late final Player _player;
  late final VideoController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _player = Player();
    _controller = VideoController(_player);
    _openVideo();
  }

  Future<void> _openVideo() async {
    try {
      final uri = Uri.tryParse(widget.path);
      final isRemote = uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
      if (!isRemote && !await File(widget.path).exists()) {
        if (mounted) setState(() => _error = 'The video file is not available on this device. Sync or download it first.');
        return;
      }
      await _player.open(Media(widget.path));
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      backgroundColor: Colors.black,
      body: Center(
        child: _error != null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Could not play this video.\n$_error', textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white)),
              )
            : AspectRatio(
                aspectRatio: 16 / 9,
                child: Video(controller: _controller),
              ),
      ),
    );
  }
}
