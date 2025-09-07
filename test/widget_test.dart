// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eventify/main.dart';
import 'package:firebase_core/firebase_core.dart';

void main() {
  testWidgets('Check initial route and widgets', (WidgetTester tester) async {
    // Ensure Firebase is initialized
    await Firebase.initializeApp();
  // Define initialRoute based on your logic
  String initialRoute = '/login'; // Change this based on your condition or mock

    // Build the app and trigger a frame
    await tester.pumpWidget(MyApp(initialRoute: initialRoute));


    // Check for the presence of widgets based on initialRoute
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Login'), findsNothing); // Adjust this according to your login screen text or widget
  });
}
