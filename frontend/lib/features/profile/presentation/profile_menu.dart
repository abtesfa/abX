import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/routing/app_router.dart';
import '../../../shared/theme/app_colors.dart';
import '../data/profile_service.dart';

class ProfileMenu extends StatefulWidget {
  const ProfileMenu({super.key});
  @override
  State<ProfileMenu> createState() => _ProfileMenuState();
}

class _ProfileMenuState extends State<ProfileMenu> {
  Uint8List? _avatar;
  String _name = 'My Profile';
  String _email = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final profile = await ProfileService.me();
      Uint8List? bytes;
      try {
        bytes = await ProfileService.avatarBytes();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _name = profile['fullName']?.toString() ?? 'My Profile';
        _email = profile['email']?.toString() ?? '';
        _avatar = bytes;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickAvatar() async {
    final file = await ImagePicker().pickImage(
        source: ImageSource.gallery, imageQuality: 82, maxWidth: 1200);
    if (file == null) return;
    try {
      await ProfileService.uploadAvatar(file);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile photo updated')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  void _showProfile() {
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
                title: const Text('Your profile'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  GestureDetector(
                      onTap: _pickAvatar,
                      child: CircleAvatar(
                          radius: 48,
                          backgroundColor: AppColors.paleCoral,
                          backgroundImage:
                              _avatar == null ? null : MemoryImage(_avatar!),
                          child: _avatar == null
                              ? const Icon(Icons.person, size: 48)
                              : null)),
                  const SizedBox(height: 10),
                  TextButton.icon(
                      onPressed: _pickAvatar,
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Change photo')),
                  Text(_name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(_email,
                      style: const TextStyle(color: AppColors.secondary)),
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'))
                ]));
  }

  void _changePassword() {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
                title: const Text('Change password'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: current,
                      obscureText: true,
                      decoration:
                          const InputDecoration(labelText: 'Current password')),
                  TextField(
                      controller: next,
                      obscureText: true,
                      decoration:
                          const InputDecoration(labelText: 'New password')),
                  TextField(
                      controller: confirm,
                      obscureText: true,
                      decoration: const InputDecoration(
                          labelText: 'Confirm new password')),
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () async {
                        if (next.text.length < 8 || next.text != confirm.text) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                              content: Text(
                                  'New passwords must match and contain at least 8 characters')));
                          return;
                        }
                        try {
                          await ProfileService.changePassword(
                              current.text, next.text);
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Password changed successfully')));
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(e.toString())));
                          }
                        }
                      },
                      child: const Text('Update'))
                ]));
  }

  Future<void> _logout() async {
    await ProfileService.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRouter.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        tooltip: 'Profile menu',
        onSelected: (value) {
          if (value == 'profile') _showProfile();
          if (value == 'photo') _pickAvatar();
          if (value == 'password') _changePassword();
          if (value == 'logout') _logout();
        },
        itemBuilder: (_) => const [
          PopupMenuItem(
              value: 'profile',
              child: ListTile(
                  leading: Icon(Icons.account_circle_outlined),
                  title: Text('View profile'))),
          PopupMenuItem(
              value: 'photo',
              child: ListTile(
                  leading: Icon(Icons.add_a_photo_outlined),
                  title: Text('Upload profile photo'))),
          PopupMenuItem(
              value: 'password',
              child: ListTile(
                  leading: Icon(Icons.lock_reset),
                  title: Text('Change password'))),
          PopupMenuDivider(),
          PopupMenuItem(
              value: 'logout',
              child: ListTile(
                  leading: Icon(Icons.logout, color: AppColors.danger),
                  title: Text('Logout'))),
        ],
        child: Padding(
            padding: const EdgeInsets.all(4),
            child: CircleAvatar(
                radius: 19,
                backgroundColor: AppColors.paleCoral,
                backgroundImage: _avatar == null ? null : MemoryImage(_avatar!),
                child: _avatar == null
                    ? const Icon(Icons.person_outline, color: AppColors.coral)
                    : null)),
      );
}
