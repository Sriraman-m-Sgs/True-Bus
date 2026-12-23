import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_booking_details_screen.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_bookings_screen.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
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

  testWidgets(
    'Phase 5 Journey 4: OwnerDashboard <-> OwnerBookings <-> OwnerBookingDetails synchronizes Accept decision and prevents duplicate approval',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        wrapWithProviders(const MaterialApp(home: OwnerHomeScreen())),
      );
      await tester.pumpAndSettle();

      // Switch to Bookings tab on Dashboard
      await tester.tap(find.byKey(const ValueKey('owner_metric_upcoming_trips')));
      await tester.pumpAndSettle();
      expect(find.byType(OwnerBookingsScreen), findsOneWidget);
      expect(find.text('Pending Review'), findsOneWidget);

      // Navigate into Booking Request details and approve
      await tester.tap(find.text('View details').first);
      await tester.pumpAndSettle();
      expect(find.byType(OwnerBookingDetailsScreen), findsOneWidget);

      await tester.tap(find.text('✓ Accept'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Confirm & Accept'));
      await tester.tap(find.text('Confirm & Accept'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pumpAndSettle();

      // Returned to OwnerHomeScreen with updated count & Approved badge
      expect(find.byType(OwnerHomeScreen), findsOneWidget);
      final dashProvider = Provider.of<OwnerDashboardProvider>(
        tester.element(find.byType(OwnerHomeScreen)),
        listen: false,
      );
      expect(dashProvider.bookingRequestStatus, 'approved');
      expect(dashProvider.confirmedTripsCount, 4);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Approved'), findsOneWidget);

      // Verify OwnerBookingsScreen reflects Approved and reopening Details shows decision banner (no Accept/Decline buttons)
      dashProvider.setNavIndex(1);
      await tester.pumpAndSettle();
      expect(find.text('Approved'), findsOneWidget);
      await tester.tap(find.text('View details').first);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('owner_booking_decision_banner')),
        findsOneWidget,
      );
      expect(find.text('Booking Request Approved'), findsOneWidget);
      expect(find.text('✓ Accept'), findsNothing);
      expect(find.text('✕ Decline'), findsNothing);
    },
  );
}
