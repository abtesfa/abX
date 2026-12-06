
import 'package:flutter/material.dart';

import '../../features/shell/presentation/home_shell.dart';
import '../../features/authentication/presentation/auth_screens.dart';
import '../../features/notes/presentation/note_editor_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';

class AppRouter {
  static const welcome = '/';
  static const splash = '/splash';

  static const login = '/login';
  static const signup = '/signup';
  static const forgot = '/forgot-password';

  static const home = '/home';
  static const onboarding = '/onboarding';
  static const noteEditor = '/note-editor';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    Widget page;

    switch (settings.name) {
      case splash:
        page = const SplashScreen();
        break;

      case welcome:
        page = const WelcomeScreen();
        break;

      case login:
        page = const LoginScreen();
        break;

      case signup:
        page = const SignupScreen();
        break;

      case forgot:
        page = const ForgotPasswordScreen();
        break;
case onboarding:
  page = const OnboardingScreen();
  break;
      case home:
        page = const HomeShell();
        break;

      case noteEditor:
        page = const NoteEditorScreen();
        break;

      default:
        page = const SplashScreen();
    }

    return MaterialPageRoute(
      builder: (_) => page,
      settings: settings,
    );
  }
}
