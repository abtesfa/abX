import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_vault/app.dart';
import 'package:my_vault/features/explorer/presentation/explorer_world_screen.dart';
import 'package:my_vault/features/settings/presentation/settings_screen.dart';
import 'package:my_vault/shared/theme/app_theme.dart';
import 'package:my_vault/shared/theme/app_theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  test('font size preference scales text and persists', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = AppThemeController.instance;
    await controller.load();

    for (final size in AppFontSize.values) {
      await controller.setFontSize(size);
      expect(controller.fontSize, size);
      expect(
        AppFontTextScaler(
          systemScaler: TextScaler.noScaling,
          preferenceScale: size.scaleFactor,
        ).scale(16),
        16 * size.scaleFactor,
      );
      expect(
        AppFontTextScaler(
          systemScaler: TextScaler.noScaling,
          preferenceScale: size.scaleFactor,
        ).scale(22),
        22,
      );

      await controller.load();
      expect(controller.fontSize, size);
    }

    await controller.setFontSize(AppFontSize.normal);
  });

  testWidgets('font size controls fit on a small screen without scaling title',
      (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const scaler = AppFontTextScaler(
      systemScaler: TextScaler.noScaling,
      preferenceScale: 1.1,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const SettingsScreen(),
        builder: (context, child) {
          final mediaQuery = MediaQuery.of(context);
          return MediaQuery(
            data: mediaQuery.copyWith(textScaler: scaler),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Small\n(A−)'), findsOneWidget);
    expect(find.text('Normal\n(A)'), findsOneWidget);
    expect(find.text('Large\n(A+)'), findsOneWidget);

    final titleStyle = DefaultTextStyle.of(
      tester.element(find.text('Settings')),
    ).style;
    expect(
      scaler.scale(titleStyle.fontSize!),
      titleStyle.fontSize,
    );
    expect(tester.takeException(), isNull);
  });
}
