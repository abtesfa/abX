
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_vault/app.dart';

void main() {
  testWidgets('abX app loads successfully', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AbxApp());

    expect(find.byType(AbxApp), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
