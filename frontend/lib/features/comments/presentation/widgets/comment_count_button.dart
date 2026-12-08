import 'package:flutter/material.dart';

import '../../data/comment_local_data_source.dart';

class CommentCountButton extends StatefulWidget {
  const CommentCountButton({
    super.key,
    required this.itemId,
    required this.itemType,
    this.vaultId,
    required this.onPressed,
  });

  final String itemId;
  final String itemType;
  final String? vaultId;
  final Future<void> Function() onPressed;

  @override
  State<CommentCountButton> createState() => _CommentCountButtonState();
}

class _CommentCountButtonState extends State<CommentCountButton> {
  final CommentLocalDataSource _source = CommentLocalDataSource();
  late Future<int> _count;

  @override
  void initState() {
    super.initState();
    _loadCount();
  }

  @override
  void didUpdateWidget(covariant CommentCountButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemId != widget.itemId ||
        oldWidget.itemType != widget.itemType ||
        oldWidget.vaultId != widget.vaultId) {
      _loadCount();
    }
  }

  void _loadCount() {
    _count = _source.countComments(
      itemId: widget.itemId,
      itemType: widget.itemType,
      vaultId: widget.vaultId,
    );
  }

  Future<void> _openDiscussion() async {
    await widget.onPressed();
    if (mounted) setState(_loadCount);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: _count,
      builder: (context, snapshot) {
        return IconButton(
          tooltip: 'Open comments (${snapshot.data ?? 0})',
          onPressed: _openDiscussion,
          icon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.mode_comment_outlined),
              const SizedBox(width: 3),
              Text('${snapshot.data ?? 0}'),
            ],
          ),
        );
      },
    );
  }
}
