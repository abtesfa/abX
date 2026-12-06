import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/theme/app_colors.dart';
import '../../utility/presentation/utility_screens.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _profilePhotoKey = 'profile_photo_path';
  String? _photoPath;
  bool _isPickingPhoto = false;

  @override
  void initState() {
    super.initState();
    _loadProfilePhoto();
  }

  Future<void> _loadProfilePhoto() async {
    final preferences = await SharedPreferences.getInstance();
    final savedPath = preferences.getString(_profilePhotoKey);
    if (!mounted) return;
    setState(() => _photoPath = savedPath);
  }

  Future<void> _pickProfilePhoto() async {
    if (_isPickingPhoto) return;
    setState(() => _isPickingPhoto = true);
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1200,
      );
      if (selected == null) return;

      final supportDirectory = await getApplicationSupportDirectory();
      final extension = path.extension(selected.path);
      final savedFile = await File(selected.path).copy(
        path.join(supportDirectory.path, 'profile_photo$extension'),
      );
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_profilePhotoKey, savedFile.path);
      if (mounted) setState(() => _photoPath = savedFile.path);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update your profile photo.')),
      );
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will return to the welcome screen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (shouldLogout == true && mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
    }
  }

  Future<void> _showChangePassword() async {
    final formKey = GlobalKey<FormState>();
    final currentPassword = TextEditingController();
    final newPassword = TextEditingController();
    final confirmPassword = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change password'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PasswordField(
                  controller: currentPassword,
                  label: 'Current password',
                  validator: (value) => value == null || value.isEmpty
                      ? 'Enter your current password'
                      : null,
                ),
                const SizedBox(height: 12),
                _PasswordField(
                  controller: newPassword,
                  label: 'New password',
                  validator: (value) => value == null || value.length < 8
                      ? 'Use at least 8 characters'
                      : null,
                ),
                const SizedBox(height: 12),
                _PasswordField(
                  controller: confirmPassword,
                  label: 'Confirm new password',
                  validator: (value) => value != newPassword.text
                      ? 'Passwords do not match'
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(this.context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Password changes require a connected account service.',
                  ),
                ),
              );
            },
            child: const Text('Update password'),
          ),
        ],
      ),
    );
    currentPassword.dispose();
    newPassword.dispose();
    confirmPassword.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              leading: Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.paleCoral,
                    foregroundImage: _photoPath != null
                        ? FileImage(File(_photoPath!))
                        : null,
                    child: const Icon(Icons.person, color: AppColors.coral),
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColors.coral,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        size: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              title: const Text('My account'),
              subtitle: const Text('Profile and account preferences'),
              trailing: _isPickingPhoto
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.photo_camera_outlined),
              onTap: _pickProfilePhoto,
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.lock_reset, color: AppColors.coral),
              title: const Text('Change password'),
              subtitle: const Text('Update your account password'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _showChangePassword,
            ),
            const Divider(),
            for (final item in [
              (Icons.security, 'Security and privacy'),
              (Icons.storage, 'Storage management'),
              (Icons.cloud_sync, 'Backup and synchronization'),
              (Icons.palette, 'Appearance'),
              (Icons.notifications, 'Notifications'),
              (Icons.help_outline, 'Help and support'),
              (Icons.info_outline, 'About abX'),
            ])
              ListTile(
                leading: Icon(item.$1, color: AppColors.coral),
                title: Text(item.$2),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {},
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.danger),
              title: const Text(
                'Log out',
                style: TextStyle(color: AppColors.danger),
              ),
              onTap: _confirmLogout,
            ),
            ListTile(
              leading: const Icon(Icons.download, color: AppColors.coral),
              title: const Text('Import & Export'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const UtilityScreen(kind: UtilityKind.export),
                ),
              ),
            ),
          ],
        ),
      );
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
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        obscureText: _obscureText,
        validator: widget.validator,
        decoration: InputDecoration(
          labelText: widget.label,
          suffixIcon: IconButton(
            tooltip: _obscureText ? 'Show password' : 'Hide password',
            onPressed: () => setState(() => _obscureText = !_obscureText),
            icon: Icon(
              _obscureText ? Icons.visibility_outlined : Icons.visibility_off,
            ),
          ),
        ),
      );
}
