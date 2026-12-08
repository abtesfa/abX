import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_vault/app.dart';
import 'package:my_vault/features/explorer/presentation/explorer_world_screen.dart';
import 'package:my_vault/shared/theme/app_theme.dart';

void main() {
  testWidgets('abX app loads successfully', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AbxApp());

    expect(find.byType(AbxApp), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('Explorer map can be panned to the right', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const ExplorerWorldScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    final initialX = viewer.transformationController!.value.entry(0, 3);
    final viewerRect = tester.getRect(find.byType(InteractiveViewer));
    await tester.dragFrom(
      Offset(viewerRect.left + 220, viewerRect.top + 360),
      const Offset(80, 0),
    );
    await tester.pumpAndSettle();

    expect(viewer.transformationController!.value.entry(0, 3),
        greaterThan(initialX));
  });
}
