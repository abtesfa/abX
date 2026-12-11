import 'package:flutter/material.dart';

import 'core/routing/app_router.dart';
import 'shared/theme/app_theme.dart';
import 'shared/theme/app_theme_controller.dart';
import 'core/security/app_lock_gate.dart';

class AbxApp extends StatelessWidget {
  const AbxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppThemeController.instance,
      builder: (context, _) {
        return MaterialApp(
          title: 'abX',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: AppThemeController.instance.mode,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: AppFontTextScaler(
                  systemScaler: mediaQuery.textScaler,
                  preferenceScale:
                      AppThemeController.instance.fontSize.scaleFactor,
                ),
              ),
              child: AppLockGate(
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
          onGenerateRoute: AppRouter.onGenerateRoute,
          initialRoute: AppRouter.splash,
        );
      },
    );
  }
}
