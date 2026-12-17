import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../../../core/services/automatic_sync_settings.dart';
import '../../../core/services/sync_service.dart';
import '../../explorer/presentation/explorer_world_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  final SyncService _sync = SyncService();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _retryTimer;

  bool _automaticSyncEnabled = true;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _loadAutomaticSyncSetting();

    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        _runSync();
      }
    });

    _retryTimer = Timer.periodic(const Duration(minutes: 1), (_) => _runSync());

    WidgetsBinding.instance.addPostFrameCallback((_) => _runSync());
  }

  Future<void> _loadAutomaticSyncSetting() async {
    final enabled = await AutomaticSyncSettings.isEnabled();

    if (!mounted) return;

    setState(() => _automaticSyncEnabled = enabled);

    if (enabled) {
      _runSync();
    }
  }

  void _runSync() {
    if (!_automaticSyncEnabled) return;

    unawaited(
      _sync.syncAll().catchError((Object error, StackTrace stackTrace) {
        debugPrint('Background sync failed: $error');

        return const SyncReport(uploaded: 0, downloaded: 0);
      }),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadAutomaticSyncSetting();
    }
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
