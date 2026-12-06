import 'package:flutter/material.dart';
import '../../explorer/presentation/explorer_world_screen.dart';

/// The authenticated landing experience is Explorer World.
/// Feature screens are opened from Explorer as independent full-screen routes.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});
  @override
  Widget build(BuildContext context) => const ExplorerWorldScreen();
}
