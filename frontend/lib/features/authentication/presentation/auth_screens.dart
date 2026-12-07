import 'package:flutter/material.dart';

import '../../../core/routing/app_router.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/theme/app_colors.dart';
import '../../profile/data/profile_service.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Image.asset('assets/branding/abx_logo.png',
                  width: 220, height: 125, fit: BoxFit.contain),
              const SizedBox(height: 22),
              Text(
                'abX',
                style: Theme.of(context)
                    .textTheme
                    .headlineLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your personal space for everything important.',
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              PrimaryButton(
                label: 'Get started',
                icon: Icons.arrow_forward,
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRouter.login,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRouter.signup,
                ),
                child: const Text('Create an account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// LOGIN PAGE — verifies credentials against the Spring Boot API.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter your email and password')));
      return;
    }
    setState(() => _busy = true);
    try {
      await ProfileService.login(_email.text, _password.text);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, AppRouter.home, (_) => false);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', ''))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: ListView(
                        padding: const EdgeInsets.all(26),
                        shrinkWrap: true,
                        children: [
                          const SizedBox(height: 35),
                          Center(
                              child: Image.asset('assets/branding/abx_logo.png',
                                  width: 190,
                                  height: 105,
                                  fit: BoxFit.contain)),
                          const SizedBox(height: 24),
                          Text('Welcome back',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink)),
                          const SizedBox(height: 8),
                          const Text(
                              'Sign in to explore your personal information hub.',
                              style: TextStyle(color: AppColors.secondary)),
                          const SizedBox(height: 30),
                          TextField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                  labelText: 'Email address',
                                  prefixIcon: Icon(Icons.email_outlined))),
                          const SizedBox(height: 16),
                          TextField(
                              controller: _password,
                              obscureText: _hidePassword,
                              onSubmitted: (_) => _busy ? null : _login(),
                              decoration: InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                      onPressed: () => setState(
                                          () => _hidePassword = !_hidePassword),
                                      icon: Icon(_hidePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined)))),
                          Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                  onPressed: () => Navigator.pushNamed(
                                      context, AppRouter.forgot),
                                  child: const Text('Forgot password?'))),
                          const SizedBox(height: 12),
                          SizedBox(
                              height: 52,
                              child: FilledButton.icon(
                                  onPressed: _busy ? null : _login,
                                  icon: _busy
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white))
                                      : const Icon(Icons.login),
                                  label:
                                      Text(_busy ? 'Signing in...' : 'Login'))),
                          const SizedBox(height: 22),
                          Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  "Don't have an account? ",
                                ),
                                TextButton(
                                    onPressed: () =>
                                        Navigator.pushReplacementNamed(
                                            context, AppRouter.signup),
                                    child: const Text('Sign up'))
                              ]),
                        ])))),
      );
}

// SIGNUP PAGE — creates an account through Spring Boot.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _hide = true;
  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty ||
        _email.text.trim().isEmpty ||
        _password.text.length < 8 ||
        _password.text != _confirm.text) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Enter your name and email, and use matching passwords of at least 8 characters')));
      return;
    }
    setState(() => _busy = true);
    try {
      await ProfileService.signup(_name.text, _email.text, _password.text);
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
            context, AppRouter.home, (_) => false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', ''))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(26),
                      children: [
                        const SizedBox(height: 24),
                        Center(
                            child: Image.asset('assets/branding/abx_logo.png',
                                width: 190, height: 100, fit: BoxFit.contain)),
                        const SizedBox(height: 20),
                        Text('Create your abX account',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.ink)),
                        const SizedBox(height: 8),
                        const Text(
                            'Create a secure space for your personal information.',
                            style: TextStyle(color: AppColors.secondary)),
                        const SizedBox(height: 28),
                        TextField(
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                                labelText: 'Full name',
                                prefixIcon: Icon(Icons.person_outline))),
                        const SizedBox(height: 14),
                        TextField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                                labelText: 'Email address',
                                prefixIcon: Icon(Icons.email_outlined))),
                        const SizedBox(height: 14),
                        TextField(
                            controller: _password,
                            obscureText: _hide,
                            decoration: InputDecoration(
                                labelText: 'Password (minimum 8 characters)',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                    onPressed: () =>
                                        setState(() => _hide = !_hide),
                                    icon: Icon(_hide
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined)))),
                        const SizedBox(height: 14),
                        TextField(
                            controller: _confirm,
                            obscureText: _hide,
                            decoration: const InputDecoration(
                                labelText: 'Confirm password',
                                prefixIcon: Icon(Icons.lock_outline))),
                        const SizedBox(height: 24),
                        SizedBox(
                            height: 52,
                            child: FilledButton(
                                onPressed: _busy ? null : _submit,
                                child: Text(_busy
                                    ? 'Creating account...'
                                    : 'Create account'))),
                        const SizedBox(height: 14),
                        TextButton(
                            onPressed: () => Navigator.pushReplacementNamed(
                                context, AppRouter.login),
                            child:
                                const Text('Already have an account? Login')),
                      ])))));
}

// FORGOT PASSWORD PAGE
class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Reset Password',
      subtitle: 'Enter your email to receive password reset instructions.',
      button: 'Send Reset Link',
      fields: const ['Email address'],
      onSubmit: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Connect to the backend to send a reset email.',
            ),
          ),
        );
      },
    );
  }
}

// REUSABLE AUTHENTICATION LAYOUT
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.button,
    required this.fields,
    required this.onSubmit,
    this.footer,
  });

  final String title;
  final String subtitle;
  final String button;
  final List<String> fields;
  final VoidCallback onSubmit;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 15),
            Center(
              child: Image.asset(
                'assets/branding/abx_logo.png',
                width: 190,
                height: 105,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 28),
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.secondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 30),
            for (final field in fields) ...[
              Text(
                field,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                obscureText: field.toLowerCase().contains('password'),
                decoration: InputDecoration(
                  hintText: 'Enter $field',
                  prefixIcon: Icon(_fieldIcon(field)),
                ),
              ),
              const SizedBox(height: 18),
            ],
            const SizedBox(height: 8),
            PrimaryButton(
              label: button,
              onPressed: onSubmit,
            ),
            if (footer != null) ...[
              const SizedBox(height: 20),
              Center(child: footer!),
            ],
          ],
        ),
      ),
    );
  }

  IconData _fieldIcon(String field) {
    final value = field.toLowerCase();

    if (value.contains('email')) return Icons.email_outlined;
    if (value.contains('password')) return Icons.lock_outline;
    if (value.contains('name')) return Icons.person_outline;

    return Icons.edit_outlined;
  }
}
