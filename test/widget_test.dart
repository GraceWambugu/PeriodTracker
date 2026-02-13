// This is a basic Flutter widget test.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:period_tracking/screens/login_screen.dart';

void main() {
  // A more focused test that only builds the LoginScreen widget.
  testWidgets('LoginScreen UI smoke test', (WidgetTester tester) async {
    // Build the LoginScreen widget within a MaterialApp.
    // This avoids running the whole app with its initializations.
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    // Verify that the "Welcome Back" text from the LoginScreen is present.
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Sign in to continue tracking your wellness journey.'), findsOneWidget);

    // Verify that a login button is present.
    expect(find.widgetWithText(GestureDetector, 'Login'), findsOneWidget);
  });
}
