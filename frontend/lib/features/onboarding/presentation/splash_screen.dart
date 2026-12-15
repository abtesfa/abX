
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/bootstrap/app_bootstrap.dart';
import '../../../core/routing/app_router.dart';
import '../../profile/data/profile_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _textFadeAnimation;

  bool _starting = true;
  String? _startupError;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _scaleAnimation = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.elasticOut,
      ),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.0,
        0.65,
        curve: Curves.easeIn,
      ),
    );

    _textFadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.2,
        0.85,
        curve: Curves.easeIn,
      ),
    );

    _controller.forward();

    // Allow Flutter to paint the splash screen before starting
    // database and platform-plugin initialization.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_startApplication());
      }
    });
  }

  Future<void> _startApplication({
    bool retry = false,
  }) async {
    if (!mounted) return;

    setState(() {
      _starting = true;
      _startupError = null;
    });

    try {
      final initialization = retry
          ? AppBootstrap.retry()
          : AppBootstrap.initialize();

      // Preserve the original branded splash duration.
      await Future.wait<void>([
        initialization,
        if (!retry)
          Future<void>.delayed(
            const Duration(seconds: 3),
          ),
      ]);

      if (!mounted) return;

      final hasSession = await _restoreSessionSafely();

      if (!mounted) return;

      Navigator.pushReplacementNamed(
        context,
        hasSession
            ? AppRouter.home
            : AppRouter.onboarding,
      );
    } catch (error, stackTrace) {
      debugPrint(
        'ABX startup could not complete: $error',
      );

      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _starting = false;

        _startupError =
            'ABX could not finish opening its local data. '
            'Your saved files have not been deleted. '
            'Please try again.';
      });
    }
  }

  Future<bool> _restoreSessionSafely() async {
    try {
      return await ProfileService.restoreSession();
    } catch (error, stackTrace) {
      // Do not clear credentials when session restoration
      // encounters a temporary network or service error.
      debugPrint(
        'ABX session restoration was deferred: $error',
      );

      debugPrintStack(stackTrace: stackTrace);

      try {
        final savedToken = await ProfileService.token();

        return savedToken != null &&
            savedToken.isNotEmpty;
      } catch (fallbackError, fallbackStackTrace) {
        debugPrint(
          'ABX saved-session check failed: $fallbackError',
        );

        debugPrintStack(
          stackTrace: fallbackStackTrace,
        );

        return false;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor:
          Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: ScaleTransition(
                          scale: _scaleAnimation,
                          child: Image.asset(
                            'assets/branding/abx_logo.png',
                            width: 245,
                            height: 130,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      FadeTransition(
                        opacity: _textFadeAnimation,
                        child: Column(
                          children: [
                            Text(
                              'abX',
                              style: TextStyle(
                                color: colors.primary,
                                fontSize: 34,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              'Your personal world of memories',
                              style: TextStyle(
                                color: colors.onSurface.withValues(
                                  alpha: 0.8,
                                ),
                                fontSize: 14,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (_startupError != null) ...[
                        const SizedBox(height: 24),

                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 320,
                          ),
                          child: Text(
                            _startupError!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colors.error,
                              fontSize: 13,
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        FilledButton.icon(
                          onPressed: _starting
                              ? null
                              : () => _startApplication(
                                    retry: true,
                                  ),
                          icon: const Icon(
                            Icons.refresh_rounded,
                          ),
                          label: const Text('Retry'),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),

            if (_starting)
              Positioned(
                bottom: 45,
                left: 0,
                right: 0,
                child: Center(
                  child: SizedBox(
                    width: 25,
                    height: 25,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: colors.primary.withValues(
                        alpha: 0.9,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
