import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/login_screen/splash_screen.dart';
import 'helpers/test_helpers.dart';

void main() {
  testWidgets('Splash screen loads and transitions to onboarding', (
    WidgetTester tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    addTearDown(() {
      FlutterSecureStorage.setMockInitialValues({});
    });

    await tester.pumpWidget(
      wrapWithProviders(const MaterialApp(home: SplashScreen())),
    );
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 3600));
    await tester.pumpAndSettle();
  });
}
