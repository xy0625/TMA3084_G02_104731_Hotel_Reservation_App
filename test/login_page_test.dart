import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/auth/login_page.dart';

void main() {
  testWidgets('password visibility button updates tooltip and label', (
    tester,
  ) async {
    final semanticsHandle = tester.ensureSemantics();

    await tester.pumpWidget(
      const MaterialApp(home: LoginPage()),
    );

    var visibilityButton = tester.widget<IconButton>(find.byType(IconButton));
    expect(visibilityButton.tooltip, 'Show password');
    expect(find.bySemanticsLabel('Show password'), findsOneWidget);

    await tester.tap(find.byType(IconButton));
    await tester.pump();

    visibilityButton = tester.widget<IconButton>(find.byType(IconButton));
    expect(visibilityButton.tooltip, 'Hide password');
    expect(find.bySemanticsLabel('Hide password'), findsOneWidget);

    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    semanticsHandle.dispose();
  });
}
