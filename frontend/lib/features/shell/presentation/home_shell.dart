import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../../explorer/presentation/explorer_world_screen.dart';
import '../../../core/services/sync_service.dart';

/// The authenticated landing experience is Explorer World.
/// Feature screens are opened from Explorer as independent full-screen routes.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  final SyncService _sync = SyncService();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _retryTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      (results) {
        if (results.any((result) => result != ConnectivityResult.none)) {
          _runSync();
        }
      },
    );
    _retryTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _runSync(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _runSync());
  }

 void _runSync() {
  unawaited(
    _sync.syncAll().catchError((Object error, StackTrace stackTrace) {
      debugPrint('Background sync failed: $error');

      return const SyncReport(
        uploaded: 0,
        downloaded: 0,
      );
    }),
  );
}

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _runSync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription?.cancel();
    _retryTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const ExplorerWorldScreen();
}
