import 'package:flutter/material.dart';

import '../../features/authentication/presentation/auth_screens.dart';
import '../../features/notes/presentation/note_editor_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/shell/presentation/home_shell.dart';

class AppRouter {
  static const welcome = '/';
  static const splash = '/splash';
  static const login = '/login';
  static const signup = '/signup';
  static const forgot = '/forgot-password';
  static const home = '/home';
  static const onboarding = '/onboarding';
  static const noteEditor = '/note-editor';
  static const profile = '/profile';
  static const settings = '/settings';

  static Route<dynamic> onGenerateRoute(RouteSettings routeSettings) {
    final Widget page = switch (routeSettings.name) {
      splash => const SplashScreen(),
      welcome => const WelcomeScreen(),
      login => const LoginScreen(),
      signup => const SignupScreen(),
      forgot => const ForgotPasswordScreen(),
      onboarding => const OnboardingScreen(),
      home => const HomeShell(),
      noteEditor => const NoteEditorScreen(),
      profile => const ProfileScreen(),
      settings => const SettingsScreen(),
      _ => const SplashScreen(),
    };

    return MaterialPageRoute(
      builder: (_) => page,
      settings: routeSettings,
    );
  }
}
