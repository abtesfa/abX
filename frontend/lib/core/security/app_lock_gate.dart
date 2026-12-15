
import 'package:flutter/material.dart';

import '../../features/profile/data/profile_service.dart';
import '../database/local_database.dart';
import '../routing/app_router.dart';
import 'app_lock_service.dart';

class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate>
    with WidgetsBindingObserver {
  // Default timeout: one minute.
  // We can connect this to the user's Settings preference later.
  static const Duration _lockTimeout = Duration(minutes: 1);

  bool _locked = false;
  bool _ready = false;

  DateTime? _backgroundTime;
  bool _refreshInProgress = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    AppLockService.instance.addListener(
      _onLockSettingsChanged,
    );

    ProfileService.sessionVersion.addListener(
      _onSessionChanged,
    );

    _refreshLock(initial: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    AppLockService.instance.removeListener(
      _onLockSettingsChanged,
    );

    ProfileService.sessionVersion.removeListener(
      _onSessionChanged,
    );

    super.dispose();
  }

  void _onLockSettingsChanged() {
    _refreshLock(forceLock: true);
  }

  void _onSessionChanged() {
    _refreshLock(forceLock: true);
  }

  Future<void> _refreshLock({
    bool initial = false,
    bool forceLock = false,
  }) async {
    if (_refreshInProgress) return;

    _refreshInProgress = true;

    try {
      final token = await ProfileService.token();

      final enabled = AppLockService.instance.isEnabled;

      if (!mounted) return;

      final shouldLock =
          enabled && token != null && token.isNotEmpty;

      setState(() {
        if (!shouldLock) {
          _locked = false;
        } else if (initial || forceLock || !_ready) {
          _locked = true;
        }

        _ready = true;
      });
    } catch (error) {
      debugPrint('AppLockGate refresh error: $error');

      if (mounted) {
        setState(() {
          _ready = true;
        });
      }
    } finally {
      _refreshInProgress = false;
    }
  }

  @override
  void didChangeAppLifecycleState(
    AppLifecycleState state,
  ) {
    if (state == AppLifecycleState.paused) {
      _backgroundTime = DateTime.now();
      return;
    }

    if (state == AppLifecycleState.resumed) {
      final backgroundTime = _backgroundTime;

      if (backgroundTime == null) return;

      _backgroundTime = null;

      final elapsed = DateTime.now().difference(
        backgroundTime,
      );

      final shouldForceLock = elapsed >= _lockTimeout;

      _refreshLock(
        forceLock: shouldForceLock,
      );
    }
  }

  void _unlock() {
    if (!mounted) return;

    setState(() {
      _locked = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_locked && _ready)
          Positioned.fill(
            child: _AppLockScreen(
              onUnlocked: _unlock,
            ),
          ),
      ],
    );
  }
}

class _AppLockScreen extends StatefulWidget {
  const _AppLockScreen({
    required this.onUnlocked,
  });

  final VoidCallback onUnlocked;

  @override
  State<_AppLockScreen> createState() =>
      _AppLockScreenState();
}

class _AppLockScreenState extends State<_AppLockScreen> {
  final TextEditingController _pin =
      TextEditingController();

  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryBiometric();
    });
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    if (!AppLockService.instance.biometricEnabled ||
        _busy) {
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final success =
        await AppLockService.instance.authenticateBiometric();

    if (!mounted) return;

    setState(() {
      _busy = false;
    });

    if (success) {
      widget.onUnlocked();
    }
  }

  Future<void> _unlockWithPin() async {
    if (_pin.text.isEmpty || _busy) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    final valid =
        await AppLockService.instance.verifyPin(_pin.text);

    if (!mounted) return;

    setState(() {
      _busy = false;
    });

    if (valid) {
      widget.onUnlocked();
    } else {
      setState(() {
        _pin.clear();
        _error = 'Incorrect PIN. Try again.';
      });
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out of abX?'),
        content: const Text(
          'Signing out from the lock screen clears local '
          'app data on this device to protect your account. '
          'Any unsynchronized changes will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Sign out and clear data'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _busy = true;
    });

    try {
      await LocalDatabase.instance.clearAllUserData();
      await ProfileService.logout();

      if (!mounted) return;

      widget.onUnlocked();

      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRouter.login,
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _busy = false;
        _error = 'Unable to sign out. Please try again.';
      });

      debugPrint('Lock screen sign-out error: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 360,
            ),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 58,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'abX is locked',
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Authenticate to continue.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: _pin,
                    autofocus: true,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    onSubmitted: (_) => _unlockWithPin(),
                    decoration: InputDecoration(
                      labelText: 'App PIN',
                      errorText: _error,
                      counterText: '',
                      prefixIcon: const Icon(
                        Icons.password_outlined,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed:
                          _busy ? null : _unlockWithPin,
                      child: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Unlock'),
                    ),
                  ),
                  if (AppLockService
                      .instance.biometricEnabled) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed:
                          _busy ? null : _tryBiometric,
                      icon: const Icon(Icons.fingerprint),
                      label: const Text('Use biometrics'),
                    ),
                  ],
                  const SizedBox(height: 18),
                  TextButton(
                    onPressed: _busy ? null : _signOut,
                    child: const Text('Sign out instead'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
