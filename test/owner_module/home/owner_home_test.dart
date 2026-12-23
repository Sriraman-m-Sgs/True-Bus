import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/services/firestore_service.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_bookings_screen.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import 'package:true_travels/owner_module/listing/presentation/listing_workspace_screen.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/slots/presentation/owner_manage_slots_screen.dart';
import 'package:true_travels/owner_module/slots/providers/owner_slot_provider.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/owner_module/subscription/presentation/owner_subscription_screen.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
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

  testWidgets(
    'Phase 5 Journeys 1-3 & 5-7: Dashboard -> Fleet Management -> Preview, Edit Vehicle, Availability/Slot updates -> Bookings, List Now, and Subscription plan sync',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      FirestoreService.resetMockState();
      addTearDown(() {
        FirestoreService.resetMockState();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        wrapWithProviders(const MaterialApp(home: OwnerHomeScreen())),
      );
      await tester.pumpAndSettle();

      // Journey 7a: Dashboard List Now CTA opens ListVehicleScreen and returns cleanly
      await tester.ensureVisible(
        find.byKey(const ValueKey('owner_home_list_now_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('owner_home_list_now_button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ListVehicleScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('listing_appbar_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(OwnerHomeScreen), findsOneWidget);

      // Journey 6: Dashboard -> Subscription -> Switch to Starter Plan updates banner, cards & Dashboard
      await tester.ensureVisible(find.text('You Listing Plan'));
      await tester.tap(find.text('You Listing Plan'));
      await tester.pumpAndSettle();
      expect(find.byType(OwnerSubscriptionScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('subscription_backend_pending_note')),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(find.text('Choose Plan'), 150);
      await tester.tap(find.text('Choose Plan'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey('subscription_current_plan_banner_title'),
              ),
            )
            .data,
        'Starter Plan',
      );
      final subCtx = tester.element(find.byType(OwnerSubscriptionScreen));
      expect(
        Provider.of<OwnerSubscriptionProvider>(subCtx, listen: false)
            .currentPlan,
        'Starter Plan',
      );

      // Return to Dashboard -> reflects Starter Plan
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(
        find.text('Starter Plan · Valid till: 31 Dec 2026'),
        findsOneWidget,
      );

      // Journey 1: Dashboard -> Fleet Management (Active Vehicles tile) -> Preview -> Back
      await tester.ensureVisible(
        find.byKey(const ValueKey('owner_metric_active_vehicles')),
      );
      await tester.tap(
        find.byKey(const ValueKey('owner_metric_active_vehicles')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ListingWorkspaceScreen), findsOneWidget);
      expect(find.text('Force Urbania 12 Seater Luxury'), findsOneWidget);

      await tester.ensureVisible(find.text('Force Urbania 12 Seater Luxury'));
      await tester.tap(find.text('Force Urbania 12 Seater Luxury'));
      await tester.pumpAndSettle();
      expect(find.byType(OwnerListingPreviewScreen), findsOneWidget);
      expect(find.text('Verified Documents'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('owner_preview_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(ListingWorkspaceScreen), findsOneWidget);

      // Journey 2: Edit Vehicle -> Save -> Updated Listing in Fleet Management
      await tester.ensureVisible(
        find.byKey(const ValueKey('workspace_edit_button_veh_owner_01')),
      );
      await tester.tap(
        find.byKey(const ValueKey('workspace_edit_button_veh_owner_01')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Edit Vehicle (Step 1 of 4)'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('wizard_make_model_input')),
        'Force Urbania Updated 2026',
      );
      await tester.tap(find.text('Next Step'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next Step'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next Step'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      expect(find.text('Force Urbania Updated 2026'), findsOneWidget);

      // Journey 3: Toggle availability status -> Paused badge appears, then jump to Manage Slots & back to Bookings
      await tester.ensureVisible(
        find.byKey(const ValueKey('workspace_toggle_status_veh_owner_01')),
      );
      await tester.tap(
        find.byKey(const ValueKey('workspace_toggle_status_veh_owner_01')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('workspace_slots_button_veh_owner_01')),
      );
      await tester.tap(
        find.byKey(const ValueKey('workspace_slots_button_veh_owner_01')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(OwnerManageSlotsScreen), findsOneWidget);

      // Apply Time Slots for TN 43 E 9921 -> appears as 3rd Active vehicle in Vehicle-wise Slots
      final slotCtx = tester.element(find.byType(OwnerManageSlotsScreen));
      final slotProvider = Provider.of<OwnerSlotProvider>(
        slotCtx,
        listen: false,
      );
      slotProvider.setSelectedVehicleIndex(2); // TN 43 E 9921
      slotProvider.setSelectedTab(1);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Slots'));
      await tester.tap(find.text('Save Slots'));
      await tester.pumpAndSettle();
      expect(find.text('3 Active'), findsOneWidget);
      expect(find.text('TN 43 E 9921'), findsOneWidget);

      // Journey 5: Slot Management -> Bookings screen via AppBar action -> Back
      await tester.tap(
        find.byKey(const ValueKey('slots_view_bookings_button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(OwnerBookingsScreen), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(OwnerManageSlotsScreen), findsOneWidget);

      // Return through Manage Slots -> Fleet Workspace -> Owner Dashboard
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('workspace_back_button')),
      );
      await tester.tap(find.byKey(const ValueKey('workspace_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(OwnerHomeScreen), findsOneWidget);
    },
  );
}
