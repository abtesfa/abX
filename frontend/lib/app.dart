import 'package:flutter/material.dart';
import 'core/routing/app_router.dart';
import 'shared/theme/app_theme.dart';

class AbxApp extends StatelessWidget {
  const AbxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'abX',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      onGenerateRoute: AppRouter.onGenerateRoute,
      initialRoute: AppRouter.splash,
    );
  }
}
