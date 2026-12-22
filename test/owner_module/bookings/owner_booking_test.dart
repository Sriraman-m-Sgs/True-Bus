import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_booking_details_screen.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'OwnerBookingDetailsScreen renders Android Large - 28 cards and responds to action buttons',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        wrapWithProviders(
          const MaterialApp(home: OwnerBookingDetailsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Title
      expect(find.text('Bookings'), findsOneWidget);

      // Verify Vehicle & Occupancy Card
      expect(find.text('Tempo Traveller'), findsOneWidget);
      expect(find.text('17 SEATS'), findsOneWidget);
      expect(find.text('17 Seats • AC Pushback Luxury'), findsOneWidget);
      expect(find.text('TN 38 AB 4567'), findsOneWidget);
      expect(find.text('Assigned & Verified'), findsOneWidget);
      expect(find.text('Booked Occupancy'), findsOneWidget);
      expect(find.text('14 / 17 Seats Scanned'), findsOneWidget);

      // Verify Route Blueprint Card
      expect(find.text('ROUTE BLUEPRINT'), findsOneWidget);
      expect(find.text('Hill Sector 4'), findsOneWidget);
      expect(find.text('Coimbatore'), findsOneWidget);
      expect(find.text('Gandhipuram'), findsOneWidget);
      expect(find.text('Ooty'), findsOneWidget);
      expect(find.text('Charing Cross'), findsOneWidget);
      expect(find.text('86 km'), findsOneWidget);

      // Verify Trip Information Card
      expect(find.text('Trip Information'), findsOneWidget);
      expect(find.text('22 Nov 2026'), findsOneWidget);
      expect(find.text('07:00 AM'), findsNWidgets(2));
      expect(find.text('17 Seats (2+1)'), findsOneWidget);
      expect(find.text('One Way'), findsOneWidget);

      // Verify Traveller Details Card
      expect(find.text('Traveller Details'), findsOneWidget);
      expect(find.text('Rajesh Kumar'), findsOneWidget);

      // Verify Payment Summary Card
      expect(find.text('Payment Summary'), findsOneWidget);
      expect(find.text('✓ Paid in Full'), findsOneWidget);
      expect(find.text('12,500'), findsOneWidget);
      expect(find.text('11,000'), findsOneWidget);
      expect(find.text('1,500'), findsOneWidget);
      expect(find.byIcon(Icons.currency_rupee_rounded), findsNWidgets(3));
      expect(find.text('Download Tax Invoice'), findsOneWidget);

      // Verify Bottom Action Bar
      expect(find.text('✕ Decline'), findsOneWidget);
      expect(find.text('✓ Accept'), findsOneWidget);

      // Tap Accept button - opens Accept bottom sheet
      await tester.tap(find.text('✓ Accept'));
      await tester.pumpAndSettle();
      expect(find.text('Accept Booking Request?'), findsOneWidget);
      expect(find.text('ASSIGNMENT VERIFICATION'), findsOneWidget);
      expect(find.text('17 Seats'), findsOneWidget);
      expect(find.text('S. Murugan'), findsOneWidget);
      expect(find.text('+91 98421 XXXXX'), findsOneWidget);

      final changeButtons = find.widgetWithText(TextButton, 'Change');
      expect(changeButtons, findsNWidgets(2));
      final vehicleChangeRect = tester.getRect(changeButtons.at(0));
      final driverChangeRect = tester.getRect(changeButtons.at(1));
      expect(vehicleChangeRect.top, lessThan(driverChangeRect.top));
      expect(
        (vehicleChangeRect.right - driverChangeRect.right).abs(),
        lessThanOrEqualTo(0.5),
      );
      final vehicleChangeText = tester.widget<Text>(
        find.descendant(
          of: changeButtons.at(0),
          matching: find.text('Change'),
        ),
      );
      expect(vehicleChangeText.style?.color, const Color(0xFF0E7490));
      expect(vehicleChangeText.style?.fontWeight, FontWeight.w600);

      await tester.tap(changeButtons.at(0));
      await tester.tap(changeButtons.at(1));
      await tester.pumpAndSettle();

      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Confirm & Accept'), findsOneWidget);

      // Tap Cancel button - closes sheet
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Accept Booking Request?'), findsNothing);

      // Tap Decline button - opens Decline bottom sheet
      await tester.tap(find.text('✕ Decline'));
      await tester.pumpAndSettle();
      expect(find.text('Decline Booking Request?'), findsOneWidget);
      expect(find.text('Keep Request'), findsOneWidget);
      expect(find.text('Confirm Decline'), findsOneWidget);

      // Tap Keep Request button - closes sheet
      await tester.tap(find.text('Keep Request'));
      await tester.pumpAndSettle();
      expect(find.text('Decline Booking Request?'), findsNothing);
    },
  );
}
