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
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
                          Text(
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
                        Text(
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

// FORGOT PASSWORD PAGE — sends a one-time code through the configured Gmail account.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _codeSent = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (_email.text.trim().isEmpty || !_email.text.contains('@')) {
      _message('Enter a valid email address.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ProfileService.requestPasswordReset(_email.text);
      if (!mounted) return;
      setState(() => _codeSent = true);
      _message(
          'If the account exists, a reset code has been sent to your email.');
    } catch (error) {
      if (mounted) {
        _message(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_code.text.trim().isEmpty ||
        _password.text.length < 8 ||
        _password.text != _confirm.text) {
      _message(
          'Enter the email code and matching passwords of at least 8 characters.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ProfileService.resetPassword(
        email: _email.text,
        code: _code.text,
        newPassword: _password.text,
      );
      if (!mounted) return;
      _message('Password reset successfully. Sign in with your new password.');
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRouter.login,
        (_) => false,
      );
    } catch (error) {
      if (mounted) {
        _message(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(26),
              children: [
                const SizedBox(height: 12),
                Center(
                  child: Image.asset(
                    'assets/branding/abx_logo.png',
                    width: 190,
                    height: 105,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 26),
                Text(
                  'Reset your password',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  _codeSent
                      ? 'Enter the code sent to your email and choose a new password.'
                      : 'We will send a one-time reset code to your registered email address.',
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _email,
                  enabled: !_codeSent,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                if (_codeSent) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '8-digit reset code',
                      prefixIcon: Icon(Icons.pin_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New password',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _confirm,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirm new password',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: _busy
                        ? null
                        : _codeSent
                            ? _resetPassword
                            : _sendCode,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _codeSent ? 'Reset password' : 'Send reset code'),
                  ),
                ),
                if (_codeSent) ...[
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                              _codeSent = false;
                              _code.clear();
                              _password.clear();
                              _confirm.clear();
                            }),
                    child: const Text('Use a different email address'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
