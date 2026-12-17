import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/sync_service.dart';
import '../../../core/security/app_lock_service.dart';
import '../../../shared/theme/app_theme_controller.dart';
import '../../profile/data/profile_service.dart';
import '../../profile/presentation/profile_menu.dart';
import '../../../core/services/automatic_sync_settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _syncing = false;
  bool _appLockEnabled = false;
  bool _biometricEnabled = false;
  bool _biometricAvailable = false;
  bool _automaticSyncEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadSecuritySettings();
    _loadAutomaticSyncSetting();
  }

  Future<void> _loadSecuritySettings() async {
    final service = AppLockService.instance;
    final available = await service.canUseBiometrics();
    if (!mounted) return;
    setState(() {
      _appLockEnabled = service.isEnabled;
      _biometricEnabled = service.biometricEnabled;
      _biometricAvailable = available;
    });
  }

  Future<String?> _promptPin({
    required String title,
    String? helper,
    bool confirm = false,
    bool current = false,
  }) async {
    final first = TextEditingController();
    final second = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (helper != null) ...[Text(helper), const SizedBox(height: 12)],
            TextField(
              controller: first,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 8,
              decoration: InputDecoration(
                labelText: current ? 'Current PIN' : 'New PIN',
                counterText: '',
              ),
            ),
            if (confirm) ...[
              const SizedBox(height: 10),
              TextField(
                controller: second,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 8,
                decoration: const InputDecoration(
                  labelText: 'Confirm PIN',
                  counterText: '',
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (first.text.length < 4 ||
                  first.text.length > 8 ||
                  !RegExp(r'^\d{4,8}$').hasMatch(first.text)) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('PIN must contain 4 to 8 digits.'),
                  ),
                );
                return;
              }
              if (confirm && first.text != second.text) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('PIN entries do not match.')),
                );
                return;
              }
              Navigator.pop(dialogContext, first.text);
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    first.dispose();
    second.dispose();
    return result;
  }

  Future<void> _enableAppLock() async {
    final pin = await _promptPin(
      title: 'Set app-lock PIN',
      helper: 'Choose a PIN with 4 to 8 digits.',
      confirm: true,
    );
    if (pin == null) return;
    try {
      await AppLockService.instance.enableWithPin(pin);
      await _loadSecuritySettings();
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _disableAppLock() async {
    final pin = await _promptPin(
      title: 'Disable app lock',
      helper: 'Enter your current app-lock PIN to disable protection.',
      current: true,
    );
    if (pin == null) return;
    try {
      await AppLockService.instance.disableWithPin(pin);
      await _loadSecuritySettings();
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _changeAppLockPin() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final result = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change app-lock PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: current,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Current PIN'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: next,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'New PIN (4–8 digits)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: confirm,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Confirm new PIN'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!RegExp(r'^\d{4,8}$').hasMatch(next.text) ||
                  next.text != confirm.text) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Enter matching PINs of 4 to 8 digits.'),
                  ),
                );
                return;
              }
              Navigator.pop(dialogContext, [current.text, next.text]);
            },
            child: const Text('Update PIN'),
          ),
        ],
      ),
    );
    current.dispose();
    next.dispose();
    confirm.dispose();
    if (result == null) return;
    try {
      await AppLockService.instance.changePin(result[0], result[1]);
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _toggleBiometrics(bool enabled) async {
    try {
      await AppLockService.instance.setBiometricEnabled(enabled);
      await _loadSecuritySettings();
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
    );
  }

  Future<void> _loadAutomaticSyncSetting() async {
    final enabled = await AutomaticSyncSettings.isEnabled();

    if (!mounted) return;

    setState(() => _automaticSyncEnabled = enabled);
  }

  Future<void> _toggleAutomaticSync(bool enabled) async {
    await AutomaticSyncSettings.setEnabled(enabled);

    if (!mounted) return;

    setState(() => _automaticSyncEnabled = enabled);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          enabled
              ? 'Automatic sync enabled.'
              : 'Automatic sync paused. You can still sync manually.',
        ),
      ),
    );
  }

  Future<void> _syncNow() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      final report = await SyncService().syncAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sync complete: ${report.uploaded} uploaded, '
            '${report.downloaded} downloaded.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _showChangePassword() async {
    final formKey = GlobalKey<FormState>();
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Change password'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _PasswordField(
                    controller: current,
                    label: 'Current password',
                    validator: (value) => value == null || value.isEmpty
                        ? 'Enter your current password'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _PasswordField(
                    controller: next,
                    label: 'New password',
                    validator: (value) => value == null || value.length < 8
                        ? 'Use at least 8 characters'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _PasswordField(
                    controller: confirm,
                    label: 'Confirm new password',
                    validator: (value) =>
                        value != next.text ? 'Passwords do not match' : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await ProfileService.changePassword(
                          current.text,
                          next.text,
                        );
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text('Password changed successfully.'),
                            ),
                          );
                        }
                      } catch (error) {
                        setDialogState(() => saving = false);
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(
                                error.toString().replaceFirst(
                                  'Exception: ',
                                  '',
                                ),
                              ),
                            ),
                          );
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Update password'),
            ),
          ],
        ),
      ),
    );

    current.dispose();
    next.dispose();
    confirm.dispose();
  }

  Future<void> _showCustomColorDialog() async {
    final controller = TextEditingController(text: '0xFFC2541F');
    final color = await showDialog<Color>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Custom accent color'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'ARGB / Hex color',
            hintText: '0xFFC2541F or #C2541F',
            helperText: 'Use 0xAARRGGBB, #RRGGBB, or #AARRGGBB',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = AppThemeController.parseColor(controller.text);
              if (parsed == null) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Enter a valid ARGB or Hex color.'),
                  ),
                );
                return;
              }
              Navigator.pop(dialogContext, parsed);
            },
            child: const Text('Apply color'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (color != null) {
      await AppThemeController.instance.setAccentColor(color);
    }
  }

  Future<void> _contactSupport() async {
    final emailUri = Uri(
      scheme: 'mailto',
      path: 'abx103924@gmail.com',
      queryParameters: {'subject': 'abX Support Request'},
    );

    try {
      final opened = await launchUrl(
        emailUri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open an email application.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open an email application.')),
        );
      }
    }
  }

  void _showHelpAndSupport() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Help & Support'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.email_outlined),
              title: const Text('Email Support'),
              subtitle: const Text('abx103924@gmail.com'),
              trailing: const Icon(Icons.open_in_new),
              onTap: _contactSupport,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.help_outline),
              title: const Text('Frequently Asked Questions'),
              subtitle: const Text('Answers to common questions'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(dialogContext);
                _showFaq();
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showFaq() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const _FaqScreen()));
  }

  void _showTermsAndConditions() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const _TermsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.instance;

    final inheritedTheme = Theme.of(context);
    return Theme(
      data: inheritedTheme.copyWith(
        textTheme: inheritedTheme.textTheme.apply(fontSizeFactor: 0.95),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Settings'),
          actions: const [
            Padding(padding: EdgeInsets.only(right: 12), child: ProfileMenu()),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _SectionCard(
              title: 'Appearance',
              subtitle: 'Choose the look and accent color of abX.',
              icon: Icons.palette_outlined,
              children: [
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.settings_suggest_outlined),
                      label: Text('System'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined),
                      label: Text('Light'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined),
                      label: Text('Dark'),
                    ),
                  ],
                  selected: {theme.mode},
                  onSelectionChanged: (selection) {
                    theme.setMode(selection.first);
                  },
                  showSelectedIcon: false,
                ),
                const SizedBox(height: 18),
                const Text(
                  'Accent color',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: AppThemeController.presets.entries.map((entry) {
                    final selected =
                        theme.accentColor.toARGB32() == entry.value.toARGB32();
                    return Tooltip(
                      message: entry.key,
                      child: InkWell(
                        onTap: () => theme.setAccentColor(entry.value),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: entry.value,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? Theme.of(context).colorScheme.onSurface
                                  : Colors.transparent,
                              width: selected ? 3 : 0,
                            ),
                          ),
                          child: selected
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 19,
                                )
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _showCustomColorDialog,
                  icon: const Icon(Icons.colorize_outlined),
                  label: const Text('Choose custom color'),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Font Size',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                SegmentedButton<AppFontSize>(
                  segments: const [
                    ButtonSegment(
                      value: AppFontSize.small,
                      label: Text('Small\n(A−)', textAlign: TextAlign.center),
                    ),
                    ButtonSegment(
                      value: AppFontSize.normal,
                      label: Text('Normal\n(A)', textAlign: TextAlign.center),
                    ),
                    ButtonSegment(
                      value: AppFontSize.large,
                      label: Text('Large\n(A+)', textAlign: TextAlign.center),
                    ),
                  ],
                  selected: {theme.fontSize},
                  onSelectionChanged: (selection) {
                    theme.setFontSize(selection.first);
                  },
                  showSelectedIcon: false,
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: 'Account security',
              subtitle: 'Manage your account credentials.',
              icon: Icons.shield_outlined,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.lock_reset),
                  title: const Text('Change password'),
                  subtitle: const Text('Update your account password'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showChangePassword,
                ),
                const Divider(height: 18),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _appLockEnabled,
                  title: const Text('App lock'),
                  subtitle: const Text('Require your PIN when abX is reopened'),
                  onChanged: (enabled) =>
                      enabled ? _enableAppLock() : _disableAppLock(),
                ),
                if (_appLockEnabled) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.pin_outlined),
                    title: const Text('Change app-lock PIN'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _changeAppLockPin,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _biometricEnabled,
                    title: const Text('Biometric unlock'),
                    subtitle: Text(
                      _biometricAvailable
                          ? 'Use fingerprint or device biometrics'
                          : 'Biometrics are not available on this device',
                    ),
                    onChanged: _biometricAvailable ? _toggleBiometrics : null,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: 'Backup and synchronization',
              subtitle: 'Keep your local data and server data up to date.',
              icon: Icons.cloud_sync_outlined,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.sync),
                  title: const Text('Automatic sync'),
                  subtitle: Text(
                    _automaticSyncEnabled
                        ? 'Sync when online, when the app opens, and while using abX.'
                        : 'Paused. Your data remains on this device until you sync.',
                  ),
                  value: _automaticSyncEnabled,
                  onChanged: _toggleAutomaticSync,
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.cloud_upload_outlined),
                  title: const Text('Sync now'),
                  subtitle: const Text(
                    'Upload pending changes and download updates',
                  ),
                  trailing: _syncing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: _syncing ? null : _syncNow,
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: 'General',
              icon: Icons.tune_outlined,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.ios_share_outlined),
                  title: const Text('Share abX'),
                  subtitle: const Text('Share the app download link'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Share.share(
                    'Discover abX — your personal space for everything important.\n\n'
                    'Download the latest Android version here:\n'
                    'https://github.com/abtesfa/abX/releases',
                  ),
                ),

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.support_agent_outlined),
                  title: const Text('Help & Support'),
                  subtitle: const Text('Get help or contact our support team'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showHelpAndSupport,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.gavel_outlined),
                  title: const Text('Terms & Conditions'),
                  subtitle: const Text('Read the terms of using abX'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showTermsAndConditions,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.children,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFFE6E6E6)
            : Theme.of(context).dividerColor,
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );
}

class _FaqScreen extends StatelessWidget {
  const _FaqScreen();

  static const _faqs = <({String question, String answer})>[
    (
      question: 'What is abX?',
      answer:
          'abX helps you organize personal content such as notes, tasks, documents, photos, videos, and links.',
    ),
    (
      question: 'How do I create a note or task?',
      answer:
          'Open the Notes or Tasks section and use its add button to create a new item.',
    ),
    (
      question: 'How can I change the app appearance?',
      answer:
          'Open Settings, go to Appearance, and choose System, Light, or Dark. You can also select an accent color.',
    ),
    (
      question: 'How do I protect abX with an app lock?',
      answer:
          'Open Settings, go to Account security, and enable App lock. Follow the instructions to create your PIN.',
    ),
    (
      question: 'How do I synchronize my data?',
      answer:
          'If synchronization is available for your account, open Settings and select Sync now in Backup and synchronization.',
    ),
    (
      question: 'How do I get more help?',
      answer:
          'Email the abX support team at abx103924@gmail.com and describe the question or problem you are experiencing.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FAQ'), centerTitle: true),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        itemCount: _faqs.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final faq = _faqs[index];
          return _SettingsExpansionCard(
            title: faq.question,
            content: faq.answer,
            initiallyExpanded: true,
          );
        },
      ),
    );
  }
}

class _TermsScreen extends StatelessWidget {
  const _TermsScreen();

  static const _sections = <({String title, String content})>[
    (
      title: 'Welcome to abX',
      content: 'By accessing or using abX, you agree to these terms.',
    ),
    (
      title: '1. Using abX',
      content:
          'Use the app responsibly and only for lawful purposes. Do not misuse the app or attempt to access accounts, data, or systems without permission.',
    ),
    (
      title: '2. Your content',
      content:
          'You are responsible for the notes, tasks, files, links, and other content you add to abX. Make sure you have the right to store and use that content.',
    ),
    (
      title: '3. Account security',
      content:
          'You are responsible for keeping your account credentials and device secure. Contact support if you believe your account has been accessed without permission.',
    ),
    (
      title: '4. Your data',
      content:
          'App features may store or synchronize data depending on the features you use. Keep separate copies of important information. Do not assume an item is backed up until the app confirms the relevant backup or synchronization has completed.',
    ),
    (
      title: '5. Availability and changes',
      content:
          'Some features may be updated, changed, temporarily unavailable, or discontinued for technical, security, or maintenance reasons.',
    ),
    (
      title: '6. Acceptable use',
      content:
          'Do not use abX to distribute unlawful, harmful, or unauthorized content, interfere with the app, or disrupt other users.',
    ),
    (
      title: '7. Updates to these terms',
      content:
          'These terms may be updated as abX changes. The latest version displayed in the app applies when you use the app after an update.',
    ),
    (
      title: '8. Contact',
      content: 'For questions or support, contact: abx103924@gmail.com',
    ),
    (
      title: 'Important notice',
      content:
          'These terms are a basic in-app usage notice and do not replace a full privacy policy or legal review.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? const Color(0xFFE6E6E6)
        : Theme.of(context).colorScheme.outlineVariant;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms & Conditions'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 1),
          ),
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < _sections.length; index++) ...[
                Text(
                  _sections[index].title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _sections[index].content,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
                if (index < _sections.length - 1) const SizedBox(height: 18),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsExpansionCard extends StatelessWidget {
  const _SettingsExpansionCard({
    required this.title,
    required this.content,
    required this.initiallyExpanded,
  });

  final String title;
  final String content;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? const Color(0xFFE6E6E6)
        : Theme.of(context).colorScheme.outlineVariant;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        childrenPadding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
        collapsedIconColor: Theme.of(context).colorScheme.primary,
        iconColor: Theme.of(context).colorScheme.primary,
        title: Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              content,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String?) validator;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    obscureText: _obscure,
    validator: widget.validator,
    decoration: InputDecoration(
      labelText: widget.label,
      suffixIcon: IconButton(
        tooltip: _obscure ? 'Show password' : 'Hide password',
        onPressed: () => setState(() => _obscure = !_obscure),
        icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off),
      ),
    ),
  );
}
