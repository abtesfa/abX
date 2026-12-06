
import 'dart:async';

import 'package:flutter/material.dart';

import '../../features/reading_sessions/data/reading_session_local_data_source.dart';
import '../../features/reading_sessions/domain/reading_session_model.dart';
import '../theme/app_colors.dart';

class ReadingSessionControls extends StatefulWidget {
  const ReadingSessionControls({
    super.key,
    this.taskId,
    this.linkedItemId,
    this.linkedItemType,
  });

  final String? taskId;
  final String? linkedItemId;
  final String? linkedItemType;

  @override
  State<ReadingSessionControls> createState() =>
      _ReadingSessionControlsState();
}

class _ReadingSessionControlsState extends State<ReadingSessionControls> {
  final ReadingSessionLocalDataSource _source =
      ReadingSessionLocalDataSource();

  ReadingSessionModel? _session;
  List<ReadingSessionModel> _history = [];

  Timer? _ticker;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final session = await _source.getActiveSession(
        linkedItemId: widget.linkedItemId,
        taskId: widget.taskId,
      );

      final history = widget.linkedItemId == null
          ? await _source.getAllSessions()
          : await _source.getSessionsForItem(widget.linkedItemId!);

      if (!mounted) return;

      setState(() {
        _session = session;
        _history = history;
        _loading = false;
      });

      _updateTicker();
    } catch (error) {
      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load reading sessions: $error')),
      );
    }
  }

  void _updateTicker() {
    _ticker?.cancel();

    if (_session?.isRunning == true) {
      _ticker = Timer.periodic(
        const Duration(seconds: 1),
        (_) {
          if (mounted) setState(() {});
        },
      );
    }
  }

  Future<void> _start() async {
    try {
      final id = await _source.startSession(
        taskId: widget.taskId,
        linkedItemId: widget.linkedItemId,
        linkedItemType: widget.linkedItemType,
      );

      await _load();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reading session started: $id')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  Future<void> _pause() async {
    final session = _session;
    if (session == null) return;

    try {
      await _source.pauseSession(session.id);
      await _load();
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _resume() async {
    final session = _session;
    if (session == null) return;

    try {
      await _source.resumeSession(session.id);
      await _load();
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _finish() async {
    final session = _session;
    if (session == null) return;

    try {
      await _source.finishSession(session.id);
      await _load();
    } catch (error) {
      _showError(error);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$error')),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final session = _session;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.timer_outlined, color: AppColors.coral),
            SizedBox(width: 8),
            Text(
              'Reading time',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Text(
                session?.formattedDuration ?? '0s',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  color: AppColors.coral,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                session == null
                    ? 'No active reading session'
                    : session.isRunning
                        ? 'Reading in progress'
                        : 'Reading paused',
                style: const TextStyle(color: AppColors.secondary),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (session == null)
                    FilledButton.icon(
                      onPressed: _start,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Start reading'),
                    ),
                  if (session?.isRunning == true)
                    OutlinedButton.icon(
                      onPressed: _pause,
                      icon: const Icon(Icons.pause),
                      label: const Text('Pause'),
                    ),
                  if (session?.isPaused == true)
                    FilledButton.icon(
                      onPressed: _resume,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Resume'),
                    ),
                  if (session != null)
                    TextButton.icon(
                      onPressed: _finish,
                      icon: const Icon(Icons.stop),
                      label: const Text('Finish'),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Session history',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (_history.isEmpty)
          const Text(
            'Your completed reading sessions will appear here.',
            style: TextStyle(color: AppColors.secondary),
          )
        else
          ..._history.map(
            (item) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.history,
                color: AppColors.coral,
              ),
              title: Text(item.formattedDuration),
              subtitle: Text(
                '${item.createdAt.toLocal()} • ${item.status}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
      ],
    );
  }
}
