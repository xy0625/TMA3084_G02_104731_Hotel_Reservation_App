import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/auth/login_page.dart';
import 'package:hotel_reservation_app/auth/startup_page.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('guest can open login and see required field errors', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const StartupPage(),
        routes: {'/login': (_) => const LoginPage()},
      ),
    );

    expect(find.text('Find comfort and reserve your room'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsNWidgets(2));

    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
  });
}
