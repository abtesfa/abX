import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/profile_service.dart';

class ProfileMenu extends StatefulWidget {
  const ProfileMenu({super.key});

  @override
  State<ProfileMenu> createState() => _ProfileMenuState();
}

class _ProfileMenuState extends State<ProfileMenu> {
  Uint8List? _avatar;

  @override
  void initState() {
    super.initState();
    _loadAvatar();
  }

  Future<void> _loadAvatar() async {
    try {
      final bytes = await ProfileService.avatarBytes();
      if (!mounted) return;
      setState(() => _avatar = bytes);
    } catch (_) {
      // The default avatar is shown when no profile image is available.
    }
  }

  void _openProfile() {
    Navigator.of(context).pushNamed('/profile').then((_) => _loadAvatar());
  }

  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'My profile',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _openProfile,
          child: CircleAvatar(
            radius: 19,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            backgroundImage: _avatar == null ? null : MemoryImage(_avatar!),
            child: _avatar == null
                ? Icon(
                    Icons.person_outline,
                    color: Theme.of(context).colorScheme.primary,
                  )
                : null,
          ),
        ),
      );
}
