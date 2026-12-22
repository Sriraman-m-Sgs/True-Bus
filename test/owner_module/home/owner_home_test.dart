import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/presentation/listing_workspace_screen.dart';
import 'package:true_travels/owner_module/slots/presentation/owner_manage_slots_screen.dart';
import 'package:true_travels/owner_module/slots/providers/owner_slot_provider.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/owner_module/subscription/presentation/owner_subscription_screen.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'OwnerHomeScreen renders metrics, booking request, upcoming trip, and manage slots',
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
        wrapWithProviders(const MaterialApp(home: OwnerHomeScreen())),
      );
      await tester.pumpAndSettle();

      // Verify Metrics Grid
      expect(find.text("Today's Earnings"), findsOneWidget);
      expect(find.text('₹24,000'), findsOneWidget);
      expect(find.text('FROM YESTERDAY'), findsOneWidget);
      expect(find.text('This Month'), findsOneWidget);
      expect(find.text('₹96,000'), findsOneWidget);
      expect(find.text('Active Vehicles'), findsOneWidget);
      expect(find.text('Upcoming Trips'), findsOneWidget);

      // Verify Booking Request Card
      expect(find.text('Booking Request'), findsOneWidget);
      expect(find.text('Pending (14:32m)'), findsOneWidget);

      // Verify Upcoming Trip Card
      expect(find.text('Upcoming Trip'), findsOneWidget);
      expect(find.text('CONFIRMED'), findsOneWidget);
      expect(find.text('View Details'), findsNWidgets(2));

      // Verify Manage Slots & Listing Plan
      expect(find.text('Manage slots'), findsOneWidget);
      expect(find.text('You Listing Plan'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);

      // Verify Floating Action Button and navigation to ListVehicleScreen
      final fabFinder = find.byKey(const ValueKey('owner_home_fab'));
      expect(fabFinder, findsOneWidget);

      await tester.tap(fabFinder);
      await tester.pumpAndSettle();

      expect(find.text('List Vehicles'), findsOneWidget);
      expect(find.text('Next: Services & Photos'), findsOneWidget);

      // Fill mandatory Step 1 fields before advancing to Step 2
      await tester.tap(find.byKey(const ValueKey('vehicle_type_dropdown_toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Traveler'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Eicher Skyline',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'tn38ab4567',
      );
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '21',
      );
      await tester.enterText(
        find.byKey(const ValueKey('mfg_year_input')),
        '2024',
      );
      await tester.enterText(
        find.byKey(const ValueKey('luggage_space_input')),
        'Yes',
      );
      await tester.pumpAndSettle();

      // Select new mandatory Step 1 fields via dropdowns
      await tester.ensureVisible(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.tap(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diesel').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.tap(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Seater').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_layout_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('seating_layout_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2+2').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('ac_facility_type_dropdown')), findsNothing);

      // Tap next to go to Step 2
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();

      expect(find.text('Next: Documents'), findsOneWidget);

      // Tap next to go to Step 3
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();

      expect(find.text('Submit for Review'), findsOneWidget);
      final submitButton = tester.widget<ElevatedButton>(
        find.byKey(const ValueKey('listing_submit_button')),
      );
      expect(submitButton.onPressed, isNull);
    },
  );

  testWidgets(
    'OwnerSubscriptionScreen renders Figma Android Large - 34 plans correctly',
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
        wrapWithProviders(const MaterialApp(home: OwnerSubscriptionScreen())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Subscription'), findsOneWidget);
      expect(find.text('Your Current Plan'), findsOneWidget);
      expect(find.text('Choose a Listing Plan'), findsOneWidget);
      expect(find.text('Upgrade anytime'), findsOneWidget);
      expect(find.text('Starter Plan'), findsOneWidget);
      expect(find.text('Growing Fleet'), findsNWidgets(2));
      expect(find.text('Operator Plus'), findsOneWidget);
      expect(find.text('Choose Plan'), findsOneWidget);
      expect(find.text('Current Plan'), findsOneWidget);
      expect(find.text('Upgrade Plan'), findsOneWidget);

      // Scroll to and tap upgrade plan
      await tester.scrollUntilVisible(find.text('Upgrade Plan'), 100);
      await tester.tap(find.text('Upgrade Plan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Successfully switched to Operator Plus!'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ListingWorkspaceScreen and OwnerManageSlotsScreen validate on button click while keeping optional notes non-blocking',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(960, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1. ListingWorkspaceScreen: Respond dialog validates empty quote on click only
      await tester.pumpWidget(
        wrapWithProviders(
          const MaterialApp(
            home: ListingWorkspaceScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Respond').first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('workspace_enquiry_response_input')),
        '',
      );
      await tester.tap(find.text('Send Response'));
      await tester.pumpAndSettle();
      expect(
        find.text('Please enter your quote or availability note.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey('workspace_enquiry_response_input')),
        'Available at Rs 20/km',
      );
      await tester.pumpAndSettle();
      // Validation error stays visible while typing until Send Response clicked again
      expect(
        find.text('Please enter your quote or availability note.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Send Response'));
      await tester.pumpAndSettle();
      expect(find.text('Respond to Traveller'), findsNothing);

      // 2. OwnerManageSlotsScreen: Save Slots rejects endTime <= startTime and allows empty optional Note
      final slotProvider = OwnerSlotProvider();
      addTearDown(slotProvider.dispose);
      slotProvider.setSelectedTab(1);
      slotProvider.setStartTime(const TimeOfDay(hour: 18, minute: 0));
      slotProvider.setEndTime(const TimeOfDay(hour: 10, minute: 0));

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerSlotProvider>.value(
            value: slotProvider,
            child: const MaterialApp(
              home: OwnerManageSlotsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save Slots'));
      await tester.tap(find.text('Save Slots'));
      await tester.pumpAndSettle();

      final endTimeContainer = tester.widget<Container>(
        find.byKey(const ValueKey('slots_end_time_container')),
      );
      expect(
        ((endTimeContainer.decoration! as BoxDecoration).border! as Border)
            .top
            .color,
        FormValidationHelper.errorBorderColor,
      );
      expect(slotProvider.selectedTab, 1);

      // Fix end time -> red border clears when Save Slots is clicked again, with optional note empty
      slotProvider.setEndTime(const TimeOfDay(hour: 21, minute: 0));
      ScaffoldMessenger.of(
        tester.element(find.byType(OwnerManageSlotsScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Slots'));
      await tester.tap(find.text('Save Slots'));
      await tester.pumpAndSettle();
      expect(slotProvider.selectedTab, 0);
    },
  );
}
