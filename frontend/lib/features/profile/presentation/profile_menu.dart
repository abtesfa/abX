import 'package:flutter/material.dart';

import '../data/profile_service.dart';

class ProfileMenu extends StatefulWidget {
  const ProfileMenu({super.key});

  @override
  State<ProfileMenu> createState() => _ProfileMenuState();
}

class _ProfileMenuState extends State<ProfileMenu> {
  @override
  void initState() {
    super.initState();
    _loadAvatar();
  }

  Future<void> _loadAvatar() async {
    try {
      await ProfileService.avatarBytes();
    } catch (_) {
      // Keep the default profile icon if loading fails.
    }
  }

  void _openProfile() {
    Navigator.of(context).pushNamed('/profile').then((_) => _loadAvatar());
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'My profile',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: _openProfile,
        child: ValueListenableBuilder(
          valueListenable: ProfileService.avatar,
          builder: (context, avatar, child) {
            return CircleAvatar(
              radius: 19,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              backgroundImage: avatar == null ? null : MemoryImage(avatar),
              child: avatar == null
                  ? Icon(
                      Icons.person_outline,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
            );
          },
        ),
      ),
    );
  }
}
