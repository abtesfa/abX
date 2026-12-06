import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/routing/app_router.dart';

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

  Timer? _navigationTimer;

  // abX theme colors
  static const Color accent = Color(0xFF35B5A5);
 static const Color background = Color(0xFF0B132B);

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    // Logo zoom animation
    _scaleAnimation = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.elasticOut,
      ),
    );

    // Logo fade animation
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.0,
        0.65,
        curve: Curves.easeIn,
      ),
    );

    // Text fade animation
    _textFadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.2,
        0.85,
        curve: Curves.easeIn,
      ),
    );

    _controller.forward();

    // Navigate after 3 seconds
    _navigationTimer = Timer(
      const Duration(seconds: 5),
      () {
        if (!mounted) return;

        Navigator.pushReplacementNamed(
          context,
          AppRouter.onboarding,
        );
      },
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Stack(
          children: [
            // CENTER LOGO AND BRAND
            Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Animated Vault Logo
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

                      // Animated brand name and tagline
                      FadeTransition(
                        opacity: _textFadeAnimation,
                        child: Column(
                          children: [
                            const Text(
                              'abX',
                              style: TextStyle(
                                color: accent,
                                fontSize: 34,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Your personal world of memories',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 14,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            // BOTTOM LOADING INDICATOR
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
                    color: accent.withValues(alpha: 0.9),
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
