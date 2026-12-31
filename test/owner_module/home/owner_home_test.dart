import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/navigation/app_route_observer.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/features/common/services/firestore_service.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_booking_details_screen.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_bookings_screen.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import 'package:true_travels/owner_module/listing/presentation/listing_workspace_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/slots/presentation/owner_manage_slots_screen.dart';
import 'package:true_travels/owner_module/slots/providers/owner_slot_provider.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/owner_module/subscription/presentation/owner_subscription_screen.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import '../../helpers/test_helpers.dart';

Map<String, String> _extractFields(http.Request request) {
  final contentType = request.headers['content-type'] ??
      request.headers['Content-Type'] ??
      '';
  final match = RegExp(r'boundary=([^;\s]+)').firstMatch(contentType);
  if (match == null) return const <String, String>{};
  final boundary = '--${match.group(1)!}';
  final body = utf8.decode(request.bodyBytes, allowMalformed: true);
  final parts = body.split(boundary);
  final Map<String, String> fields = <String, String>{};
  for (final part in parts) {
    final headerEnd = part.indexOf('\r\n\r\n');
    if (headerEnd < 0) continue;
    final header = part.substring(0, headerEnd);
    var val = part.substring(headerEnd + 4);
    if (val.endsWith('\r\n')) val = val.substring(0, val.length - 2);
    final nameMatch = RegExp(r'name="([^"]+)"').firstMatch(header);
    if (nameMatch != null) fields[nameMatch.group(1)!] = val;
  }
  return fields;
}

void main() {
  testWidgets(
    'OwnerHomeScreen renders API-backed metrics without invented earnings/mock bookings, supports Manage slots & ListVehicleScreen FAB',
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

      // Verify Real Metrics Grid (no invented earnings or fabricated daily counts)
      expect(find.text('New Enquiries'), findsOneWidget);
      expect(find.text('Confirmed Trips'), findsNWidgets(2));
      expect(find.text('Active Vehicles'), findsOneWidget);
      expect(find.text('Total Bookings'), findsOneWidget);
      expect(find.text("Today's Earnings"), findsNothing);
      expect(find.text('₹24,000'), findsNothing);
      expect(find.text('This Month'), findsNothing);
      expect(find.text('₹96,000'), findsNothing);
      expect(find.text('Pending (14:32m)'), findsNothing);

      // Verify Incoming Enquiries & Confirmed Trips sections
      expect(find.text('Incoming Enquiries'), findsOneWidget);
      expect(find.text('Manage slots'), findsOneWidget);
      expect(find.text('Subscription Unavailable'), findsOneWidget);
      expect(find.text('NOT CONFIGURED'), findsOneWidget);

      // Verify Floating Action Button and navigation to ListVehicleScreen
      final fabFinder = find.byKey(const ValueKey('owner_home_fab'));
      expect(fabFinder, findsOneWidget);

      await tester.tap(fabFinder);
      await tester.pumpAndSettle();

      expect(find.text('List Vehicles'), findsOneWidget);
      expect(find.text('Next: Amenities & Photos'), findsOneWidget);

      // Fill mandatory Step 1 fields before advancing to Step 2
      await tester.ensureVisible(
        find.byKey(const ValueKey('vehicle_name_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Eicher Skyline',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'tn38ab4567',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('vehicle_category_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('vehicle_category_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tempo Traveller').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_capacity_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '21',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('ac_type_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('ac_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Non-AC').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('price_per_km_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('price_per_km_input')),
        '24',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('base_city_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('base_city_input')),
        'Coimbatore',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('mfg_year_input')));
      await tester.enterText(
        find.byKey(const ValueKey('mfg_year_input')),
        '2024',
      );
      await tester.pumpAndSettle();

      // Tap next to go to Step 2
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step1_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step1_next_button')));
      await tester.pumpAndSettle();

      expect(find.text('Next: Documents & Review'), findsOneWidget);

      // Tap next to go to Step 3
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_next_button')));
      await tester.pumpAndSettle();

      expect(find.text('Publish Bus Listing'), findsOneWidget);
      final submitButton = tester.widget<ElevatedButton>(
        find.byKey(const ValueKey('listing_submit_button')),
      );
      expect(submitButton.onPressed, isNull);
    },
  );

  testWidgets(
    'OwnerSubscriptionScreen renders honest unavailable subscription state',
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
      expect(find.text('Subscription Unavailable'), findsOneWidget);
      expect(find.text('Subscription Plans Unavailable'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('subscription_backend_pending_note')),
        findsOneWidget,
      );
      expect(find.text('Starter Plan'), findsNothing);
      expect(find.text('Growing Fleet'), findsNothing);
      expect(find.text('Operator Plus'), findsNothing);
    },
  );

  testWidgets(
    'OwnerManageSlotsScreen validates on button click while keeping optional notes non-blocking',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(960, 1200);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'slots_test_tok',
      });
      DeviceInfoService.setTestDeviceId('slots_test_dev');
      ApiWrapper.client = MockClient((request) async {
        final fields = _extractFields(request);
        if (fields['type'] == '2516') {
          return http.Response(
            jsonEncode({
              'error': false,
              'data': [
                {
                  'id': '501',
                  'bus_name': 'Slot Test Coach',
                  'bus_number': 'TN 38 SL 0501',
                  'category': '1',
                  'category_name': 'Tourist Bus',
                  'seats': 45,
                  'city': 'Coimbatore',
                  'status': '1',
                  'status_name': 'Active',
                },
              ],
            }),
            200,
          );
        }
        return http.Response('{"error": false, "data": {}}', 200);
      });
      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // OwnerManageSlotsScreen: Save Slots rejects endTime <= startTime and allows empty optional Note
      final slotProvider = OwnerSlotProvider();
      addTearDown(slotProvider.dispose);
      slotProvider.setSelectedTab(1);
      final futureFrom = OwnerSlotProvider.todayDateOnly.add(
        const Duration(days: 2),
      );
      slotProvider.setFromDate(futureFrom);
      slotProvider.setToDate(futureFrom.add(const Duration(days: 1)));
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
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'owner_home_live_token',
      });
      DeviceInfoService.setTestDeviceId('owner_home_dev');
      FirestoreService.resetMockState();
      OwnerListingDropdownConfig.resetToDefaults();

      String busName = 'Force Urbania 12 Seater Luxury';
      String statusCode = '1';
      String statusLabel = 'Active';

      ApiWrapper.client = MockClient((request) async {
        final fields = _extractFields(request);
        final type = fields['type'];
        if (type == '2508') {
          return http.Response(
            jsonEncode({
              'error': false,
              'list_ids': {
                '899': 'vehicle_category',
                '900': 'ac_type',
                '901': 'seating_layout',
                '902': 'fuel_type',
                '903': 'amenities',
                '904': 'bus_status',
              },
              'data': {
                '899': [
                  {'value': '4', 'name': 'Luxury Van'},
                  {'value': '2', 'name': 'Tempo Traveller'},
                ],
                '900': [
                  {'value': '1', 'name': 'AC'},
                  {'value': '2', 'name': 'Non-AC'},
                ],
                '901': [
                  {'value': '1', 'name': '2+1 Recliner'},
                ],
                '902': [
                  {'value': '1', 'name': 'Diesel (BS-VI)'},
                ],
                '903': [
                  {'value': '1', 'name': 'USB Ports'},
                ],
                '904': [
                  {'value': '1', 'name': 'Active'},
                  {'value': '2', 'name': 'Paused'},
                  {'value': '3', 'name': 'Under Maintenance'},
                ],
              },
            }),
            200,
          );
        }
        if (type == '2516') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'My buses',
              'count': 1,
              'data': [
                {
                  'id': 41,
                  'bus_name': busName,
                  'bus_number': 'TN 43 E 9921',
                  'category': '4',
                  'category_name': 'Luxury Van',
                  'seats': 12,
                  'ac_type': '1',
                  'ac_type_name': 'AC',
                  'price_per_km': 32,
                  'city': 'Coimbatore',
                  'state': 'Tamil Nadu',
                  'status': statusCode,
                  'status_name': statusLabel,
                  'verification_status': 'Verified',
                  'is_verified': true,
                  'bookings_total': 4,
                  'bookings_pending': 1,
                },
              ],
            }),
            200,
          );
        }
        if (type == '2514') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus details',
              'data': {
                'id': 41,
                'bus_name': busName,
                'bus_number': 'TN 43 E 9921',
                'category': '4',
                'category_name': 'Luxury Van',
                'seats': 12,
                'ac_type': '1',
                'ac_type_name': 'AC',
                'seating_layout': '1',
                'seating_layout_name': '2+1 Recliner',
                'fuel_type': '1',
                'fuel_type_name': 'Diesel (BS-VI)',
                'price_per_km': 32,
                'city': 'Coimbatore',
                'state': 'Tamil Nadu',
                'year': 2024,
                'amenities': '1',
                'amenity_names': ['USB Ports'],
                'status': statusCode,
                'status_name': statusLabel,
                'verification_status': 'Verified',
                'is_verified': true,
                'booked_dates': const [],
              },
            }),
            200,
          );
        }
        if (type == '2513') {
          if ((fields['bus_name'] ?? '').isNotEmpty) {
            busName = fields['bus_name']!;
          }
          if (fields['status'] == '2') {
            statusCode = '2';
            statusLabel = 'Paused';
          } else if (fields['status'] == '1') {
            statusCode = '1';
            statusLabel = 'Active';
          }
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Updated',
              'data': {'id': 41},
            }),
            200,
          );
        }
        if (type == '2517') {
          if (statusCode == '1') {
            statusCode = '2';
            statusLabel = 'Paused';
          } else {
            statusCode = '1';
            statusLabel = 'Active';
          }
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Status updated to $statusLabel',
              'status': statusCode,
              'status_name': statusLabel,
            }),
            200,
          );
        }
        return http.Response('{"error": false, "data": {}}', 200);
      });

      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        OwnerListingDropdownConfig.resetToDefaults();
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

      // Journey 6: Dashboard -> Subscription -> displays honest unavailable plan state
      await tester.ensureVisible(find.text('Subscription Unavailable'));
      await tester.tap(find.text('Subscription Unavailable'));
      await tester.pumpAndSettle();
      expect(find.byType(OwnerSubscriptionScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('subscription_backend_pending_note')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey('subscription_current_plan_banner_title'),
              ),
            )
            .data,
        OwnerSubscriptionProvider.unavailablePlanLabel,
      );

      // Return to Dashboard
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(
        find.text(OwnerSubscriptionProvider.unavailableSummary),
        findsOneWidget,
      );

      // Journey 1: Dashboard -> Fleet Management (Active Vehicles tile) -> Bus Detail -> Back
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
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Verified'), findsWidgets);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.byType(ListingWorkspaceScreen), findsOneWidget);

      // Journey 2: Overflow Menu -> Edit Vehicle -> Step 1-3 -> API 2513 -> Updated Listing in Fleet Management
      await tester.ensureVisible(
        find.byKey(const ValueKey('workspace_more_button_41')),
      );
      await tester.tap(
        find.byKey(const ValueKey('workspace_more_button_41')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('workspace_menu_edit_41')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ListVehicleScreen), findsOneWidget);
      final editProv = Provider.of<OwnerVehicleListingProvider>(
        tester.element(find.byType(ListVehicleScreen)),
        listen: false,
      );
      expect(editProv.isEditMode, isTrue);
      await tester.ensureVisible(find.byKey(const ValueKey('vehicle_name_input')));
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Force Urbania Updated 2026',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step1_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step1_next_button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_next_button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_confirm_checkbox')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_confirm_checkbox')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_submit_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2000));
      await tester.pumpAndSettle();
      expect(find.byType(ListingWorkspaceScreen), findsOneWidget);
      expect(find.text('Force Urbania Updated 2026'), findsOneWidget);

      // Journey 3: Toggle availability status (API 2517) -> Paused badge appears, then jump to Manage Slots & back to Bookings
      await tester.ensureVisible(
        find.byKey(const ValueKey('workspace_toggle_status_41')),
      );
      await tester.tap(
        find.byKey(const ValueKey('workspace_toggle_status_41')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('workspace_slots_button_41')),
      );
      await tester.tap(
        find.byKey(const ValueKey('workspace_slots_button_41')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(OwnerManageSlotsScreen), findsOneWidget);

      // Apply Time Slots for API 2516 vehicle #41 -> reflects in Vehicle-wise Slots
      final slotCtx = tester.element(find.byType(OwnerManageSlotsScreen));
      final slotProvider = Provider.of<OwnerSlotProvider>(
        slotCtx,
        listen: false,
      );
      slotProvider.setSelectedVehicleId('41');
      final futureSlotStart = OwnerSlotProvider.todayDateOnly.add(
        const Duration(days: 2),
      );
      slotProvider.setFromDate(futureSlotStart);
      slotProvider.setToDate(futureSlotStart.add(const Duration(days: 1)));
      slotProvider.setSelectedTab(1);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Slots'));
      await tester.tap(find.text('Save Slots'));
      await tester.pumpAndSettle();
      expect(find.text('1 Listed'), findsOneWidget);
      expect(find.textContaining('Force Urbania Updated 2026'), findsWidgets);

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

  group('Owner Module Automatic Fleet & Count Refresh', () {
    test(
      'OwnerVehicleListingProvider coalesces concurrent refreshMyBuses calls, distinguishes isMyBusesRefreshing, preserves valid list on transient errors, and replaces stale buses on empty/success',
      () async {
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'owner_provider_refresh_token',
        });
        DeviceInfoService.setTestDeviceId('owner_prov_refresh_dev');

        int calls2516 = 0;
        Completer<http.Response>? heldResponse;
        bool shouldFail = false;
        List<Map<String, dynamic>> serverBuses = [
          {
            'id': 51,
            'bus_name': 'Kovai Active Liner',
            'bus_number': 'TN 38 KA 5100',
            'category': '1',
            'category_name': 'Tourist Bus',
            'seats': 45,
            'ac_type': '1',
            'ac_type_name': 'AC',
            'price_per_km': 52,
            'city': 'Coimbatore',
            'status': '1',
            'status_name': 'Active',
            'verification_status': 'Verified',
            'is_verified': true,
            'bookings_total': 2,
            'bookings_pending': 1,
          },
        ];

        ApiWrapper.client = MockClient((request) async {
          final fields = _extractFields(request);
          if (fields['type'] == '2516') {
            calls2516++;
            final pending = heldResponse;
            if (pending != null) {
              return pending.future;
            }
            if (shouldFail) {
              return http.Response('Server Error', 500);
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'My buses',
                'count': serverBuses.length,
                'data': serverBuses,
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          FlutterSecureStorage.setMockInitialValues({});
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);

        // 1. Initial fetch: isMyBusesLoading = true, isMyBusesRefreshing = false
        final firstCompleter = Completer<http.Response>();
        heldResponse = firstCompleter;
        final initialFuture = provider.fetchMyBuses();
        expect(provider.isMyBusesLoading, isTrue);
        expect(provider.isMyBusesRefreshing, isFalse);
        firstCompleter.complete(
          http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'My buses',
              'count': 1,
              'data': serverBuses,
            }),
            200,
          ),
        );
        heldResponse = null;
        expect(await initialFuture, isTrue);
        expect(calls2516, 1);
        expect(provider.myBuses.single.bookingsPending, 1);

        // 2. Concurrent forced refreshMyBuses calls coalesce cleanly and flag isMyBusesRefreshing
        serverBuses = [
          {
            ...serverBuses.first,
            'bookings_total': 4,
            'bookings_pending': 3,
          },
        ];
        final refreshCompleter = Completer<http.Response>();
        heldResponse = refreshCompleter;
        final refreshA = provider.refreshMyBuses();
        final refreshB = provider.refreshMyBuses();
        expect(provider.isMyBusesRefreshing, isTrue);
        refreshCompleter.complete(
          http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'My buses',
              'count': 1,
              'data': serverBuses,
            }),
            200,
          ),
        );
        heldResponse = null;
        expect(await refreshA, isTrue);
        expect(await refreshB, isTrue);
        expect(calls2516, 2); // Coalesced to 1 HTTP request
        expect(provider.myBuses.single.bookingsPending, 3);
        expect(provider.isMyBusesRefreshing, isFalse);

        // 3. Transient server failure preserves valid previously loaded buses
        shouldFail = true;
        expect(await provider.refreshMyBuses(), isFalse);
        expect(provider.myBuses.length, 1);
        expect(provider.myBuses.single.busName, 'Kovai Active Liner');
        expect(provider.myBusesError, isNotNull);

        // 4. Successful empty response replaces stale list cleanly
        shouldFail = false;
        serverBuses = [];
        expect(await provider.refreshMyBuses(), isTrue);
        expect(provider.myBuses, isEmpty);
        expect(provider.myBusesCount, 0);
        expect(provider.myBusesError, isNull);
      },
    );

    testWidgets(
      'OwnerHomeScreen & ListingWorkspaceScreen auto-refresh API 2516 on lifecycle resume, route return, API 2513 status toggle, and pull-to-refresh while preserving data on failures',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'owner_lifecycle_live_token',
        });
        DeviceInfoService.setTestDeviceId('owner_lifecycle_dev');
        FirestoreService.resetMockState();
        OwnerListingDropdownConfig.resetToDefaults();
        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          OwnerListingDropdownConfig.resetToDefaults();
          FirestoreService.resetMockState();
          FlutterSecureStorage.setMockInitialValues({});
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        int calls2516 = 0;
        bool failNext2516 = false;
        String busStatusCode = '1';
        String busStatusName = 'Active';
        int bookingsTotal = 3;
        int bookingsPending = 1;
        bool includeSecondBus = false;

        ApiWrapper.client = MockClient((request) async {
          final fields = _extractFields(request);
          final type = fields['type'];
          if (type == '2508') {
            return http.Response(
              jsonEncode({
                'error': false,
                'list_ids': {'904': 'bus_status'},
                'data': {
                  '904': [
                    {'value': '1', 'name': 'Active'},
                    {'value': '2', 'name': 'Paused'},
                  ],
                },
              }),
              200,
            );
          }
          if (type == '2513') {
            if (fields['status'] == '2') {
              busStatusCode = '2';
              busStatusName = 'Paused';
            } else if (fields['status'] == '1') {
              busStatusCode = '1';
              busStatusName = 'Active';
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Updated',
                'data': {'id': 71},
              }),
              200,
            );
          }
          if (type == '2517') {
            if (busStatusCode == '1') {
              busStatusCode = '2';
              busStatusName = 'Paused';
            } else {
              busStatusCode = '1';
              busStatusName = 'Active';
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Status updated to $busStatusName',
                'status': busStatusCode,
                'status_name': busStatusName,
              }),
              200,
            );
          }
          if (type == '2516') {
            calls2516++;
            if (failNext2516) {
              return http.Response('Service Unavailable', 503);
            }
            final data = <Map<String, dynamic>>[
              {
                'id': 71,
                'bus_name': 'Nilgiri Express 45',
                'bus_number': 'TN 43 NL 0071',
                'category': '1',
                'category_name': 'Tourist Bus',
                'seats': 45,
                'ac_type': '1',
                'ac_type_name': 'AC',
                'price_per_km': 55,
                'city': 'Ooty',
                'status': busStatusCode,
                'status_name': busStatusName,
                'verification_status': 'Verified',
                'is_verified': true,
                'bookings_total': bookingsTotal,
                'bookings_pending': bookingsPending,
              },
              if (includeSecondBus)
                {
                  'id': 72,
                  'bus_name': 'Pollachi Coach 36',
                  'bus_number': 'TN 41 PC 0072',
                  'category': '1',
                  'category_name': 'Tourist Bus',
                  'seats': 36,
                  'ac_type': '1',
                  'ac_type_name': 'AC',
                  'price_per_km': 45,
                  'city': 'Pollachi',
                  'status': '1',
                  'status_name': 'Active',
                  'verification_status': 'Verified',
                  'is_verified': true,
                  'bookings_total': 2,
                  'bookings_pending': 2,
                },
            ];
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'My buses',
                'count': data.length,
                'data': data,
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              navigatorObservers: [appRouteObserver],
              home: const OwnerHomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. OwnerHomeScreen initial API 2516 load -> 1/1 ACTIVE
        expect(calls2516, 1);
        expect(find.text('1/1 ACTIVE'), findsOneWidget);

        // 2. Spurious inactive -> resumed must NOT call API 2516
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
        expect(calls2516, 1);

        // 3. Genuine background -> foreground resume updates OwnerHomeScreen metrics
        includeSecondBus = true;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();

        expect(calls2516, 2);
        expect(find.text('2/2 ACTIVE'), findsOneWidget);

        // Duplicate resumed does not fire extra call
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
        expect(calls2516, 2);

        // 4. Open ListingWorkspaceScreen -> verify backend bookings counts & pull-to-refresh
        await tester.ensureVisible(
          find.byKey(const ValueKey('owner_metric_active_vehicles')),
        );
        await tester.tap(
          find.byKey(const ValueKey('owner_metric_active_vehicles')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ListingWorkspaceScreen), findsOneWidget);
        expect(calls2516, 3);
        expect(find.text('Nilgiri Express 45'), findsOneWidget);
        expect(find.text('Pollachi Coach 36'), findsOneWidget);
        expect(find.text('Bookings: 3 · Pending: 1'), findsOneWidget);

        // Pull-to-refresh reflects updated backend booking counts on bus card
        bookingsTotal = 5;
        bookingsPending = 3;
        await tester.drag(
          find.text('My Registered Fleet'),
          const Offset(0, 320),
        );
        await tester.pumpAndSettle();
        expect(calls2516, 4);
        expect(find.text('Bookings: 5 · Pending: 3'), findsOneWidget);

        // Pull-to-refresh error preserves existing valid fleet + shows SnackBar
        failNext2516 = true;
        await tester.drag(
          find.text('My Registered Fleet'),
          const Offset(0, 320),
        );
        await tester.pumpAndSettle();
        expect(find.text('Nilgiri Express 45'), findsOneWidget);
        expect(find.byType(SnackBar), findsOneWidget);
        failNext2516 = false;

        // 5. Pause bus 71 via API 2513 -> ListingWorkspaceScreen refreshes, then pop back to OwnerHomeScreen -> metric syncs via didPopNext
        await tester.ensureVisible(
          find.byKey(const ValueKey('workspace_toggle_status_71')),
        );
        await tester.tap(
          find.byKey(const ValueKey('workspace_toggle_status_71')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Paused'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const ValueKey('workspace_back_button')),
        );
        await tester.tap(
          find.byKey(const ValueKey('workspace_back_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(OwnerHomeScreen), findsOneWidget);
        expect(find.text('1/2 ACTIVE'), findsOneWidget);
      },
    );
  });

  group('Owner Dashboard Live Booking Requests (API 2522 & Review Now)', () {
    testWidgets(
      'displays loading, error+retry, empty state, real Pending enquiries from API 2522, opens OwnerBookingDetailsScreen with actual ID on Review Now, and refreshes counts after Accept on return',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'owner_dash_booking_token',
          'auth_cus_type': '1',
          'auth_cus_type_name': 'Owner',
        });
        DeviceInfoService.setTestDeviceId('owner_dash_dev');
        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          FlutterSecureStorage.setMockInitialValues({});
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        String mode = 'delayed';
        bool acceptedOnServer = false;
        int calls2522 = 0;
        String? capturedDetailId;
        final gate = Completer<void>();

        ApiWrapper.client = MockClient((request) async {
          final fields = _extractFields(request);
          final type = fields['type'];
          if (type == '2516') {
            return http.Response(
              jsonEncode({
                'error': false,
                'count': 1,
                'data': [
                  {
                    'id': 3,
                    'bus_name': 'Kovai Express Liner',
                    'bus_number': 'TN 57 CM 2031',
                    'status': '1',
                    'status_name': 'Active',
                  },
                ],
              }),
              200,
            );
          }
          if (type == '2522') {
            calls2522++;
            if (mode == 'delayed') {
              await gate.future;
            }
            if (mode == 'error') {
              return http.Response(
                jsonEncode({
                  'error': true,
                  'error_msg': 'Failed to load enquiries from backend',
                }),
                200,
              );
            }
            if (mode == 'empty') {
              return http.Response(
                jsonEncode({
                  'error': false,
                  'count': 0,
                  'counts': {
                    'all': 0,
                    'pending': 0,
                    'accepted': 0,
                    'confirmed': 0,
                    'rejected': 0,
                    'cancelled': 0,
                    'completed': 0,
                  },
                  'data': [],
                }),
                200,
              );
            }
            final booking = {
              'id': 42,
              'booking_code': 'TBK0042',
              'bus_id': 3,
              'bus_name': 'Kovai Express Liner',
              'bus_number': 'TN 57 CM 2031',
              'seats': 45,
              'customer_name': 'Sri Raman',
              'customer_mobile': '9876543210',
              'pickup': 'Coimbatore',
              'destination': 'Tirunelveli',
              'depart_date': '2027-01-15',
              'return_date': '2027-01-17',
              'pickup_time': '06:30',
              'passengers': 36,
              'approx_km': '240',
              'total_amount': '18500',
              'advance_amount': '3700',
              'balance_amount': '14800',
              'payment_status': 'unpaid',
              'status': acceptedOnServer ? '2' : '1',
              'status_name': acceptedOnServer ? 'Accepted' : 'Pending',
            };
            return http.Response(
              jsonEncode({
                'error': false,
                'count': 1,
                'counts': {
                  'all': 1,
                  'pending': acceptedOnServer ? 0 : 1,
                  'accepted': acceptedOnServer ? 1 : 0,
                  'confirmed': 0,
                  'rejected': 0,
                  'cancelled': 0,
                  'completed': 0,
                },
                'data': [booking],
              }),
              200,
            );
          }
          if (type == '2520') {
            capturedDetailId = fields['id'];
            return http.Response(
              jsonEncode({
                'error': false,
                'data': {
                  'id': 42,
                  'booking_code': 'TBK0042',
                  'bus_id': 3,
                  'bus_name': 'Kovai Express Liner',
                  'bus_number': 'TN 57 CM 2031',
                  'seats': 45,
                  'customer_name': 'Sri Raman',
                  'customer_mobile': '9876543210',
                  'pickup': 'Coimbatore',
                  'destination': 'Tirunelveli',
                  'depart_date': '2027-01-15',
                  'return_date': '2027-01-17',
                  'pickup_time': '06:30',
                  'passengers': 36,
                  'approx_km': '240',
                  'total_amount': '18500',
                  'advance_amount': '3700',
                  'balance_amount': '14800',
                  'payment_status': 'unpaid',
                  'status': acceptedOnServer ? '2' : '1',
                  'status_name': acceptedOnServer ? 'Accepted' : 'Pending',
                },
              }),
              200,
            );
          }
          if (type == '2523') {
            acceptedOnServer = true;
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Booking accepted successfully',
                'data': {'id': 42, 'status': '2', 'status_name': 'Accepted'},
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              navigatorObservers: [appRouteObserver],
              home: const OwnerHomeScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(
          find.byKey(const ValueKey('owner_home_enquiries_loading')),
          findsOneWidget,
        );

        // 1. Error + Retry
        mode = 'error';
        gate.complete();
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('owner_home_enquiries_error')),
          findsOneWidget,
        );
        expect(
          find.text('Failed to load enquiries from backend'),
          findsOneWidget,
        );

        // 2. Empty state when 0 Pending bookings exist
        mode = 'empty';
        await tester.ensureVisible(
          find.byKey(const ValueKey('owner_home_enquiries_retry_button')),
        );
        await tester.tap(
          find.byKey(const ValueKey('owner_home_enquiries_retry_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('owner_home_enquiries_empty')),
          findsOneWidget,
        );
        expect(find.text('No pending enquiries'), findsOneWidget);

        // 3. Real Pending enquiry from API 2522 (scroll to top then pull-to-refresh)
        mode = 'populated';
        await tester.dragFrom(const Offset(200, 240), const Offset(0, 600));
        await tester.pumpAndSettle();
        await tester.dragFrom(const Offset(200, 240), const Offset(0, 350));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('owner_home_enquiry_card_42')),
          findsOneWidget,
        );
        expect(find.text('TBK0042'), findsOneWidget);
        expect(find.text('Sri Raman'), findsOneWidget);
        expect(find.text('Coimbatore → Tirunelveli'), findsOneWidget);
        expect(
          find.text('Kovai Express Liner · TN 57 CM 2031'),
          findsOneWidget,
        );
        expect(find.text('2027-01-15 → 2027-01-17 · 06:30'), findsOneWidget);
        expect(find.text('36 Passengers'), findsOneWidget);
        expect(find.text('1 Pending'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('owner_metric_new_enquiries')),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );

        // 4. Tap Review Now -> opens OwnerBookingDetailsScreen with ID 42
        final reviewBtn =
            find.byKey(const ValueKey('owner_home_review_now_42'));
        await tester.ensureVisible(reviewBtn);
        await tester.tap(reviewBtn);
        await tester.pumpAndSettle();
        expect(find.byType(OwnerBookingDetailsScreen), findsOneWidget);
        expect(capturedDetailId, '42');
        expect(find.text('TBK0042'), findsOneWidget);
        expect(find.text('Tirunelveli'), findsOneWidget);

        // Accept booking on details screen, then pop back -> Dashboard refreshes API 2522 & shows 0 Pending
        final beforeAcceptCalls = calls2522;
        await tester.tap(
          find.byKey(const ValueKey('owner_booking_accept_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        expect(find.byType(OwnerHomeScreen), findsOneWidget);
        expect(calls2522, greaterThan(beforeAcceptCalls));
        expect(find.text('0 Pending'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('owner_home_enquiries_empty')),
          findsOneWidget,
        );

        // Verify session reset clears dashboard bookings state cleanly
        final dashProv = Provider.of<OwnerDashboardProvider>(
          tester.element(find.byType(OwnerHomeScreen)),
          listen: false,
        );
        dashProv.resetSessionState();
        expect(dashProv.dashboardPendingBookings, isEmpty);
        expect(dashProv.ownerBookingCounts.all, 0);
        expect(dashProv.ownerBookingCounts.pending, 0);
      },
    );
  });

  group('ListingWorkspaceScreen (Owner Dashboard) Live API 2522 & 2516 Integration', () {
    testWidgets(
      'removes all mock enquiries and unverified Approved bias, omits unprovided booking counts, handles empty/error/Respond navigation with real IDs, isolates Owner accounts across logout/switch, and avoids overflow on small screens',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({
          'auth_f_token': 'owner_a_token',
        });
        FirestoreService.resetMockState();
        DeviceInfoService.setTestDeviceId('dev-workspace-live');

        String scenario = 'error';
        String? capturedDetailId;
        int calls2522 = 0;

        ApiWrapper.client = MockClient((request) async {
          final fields = _extractFields(request);
          final type = fields['type'];
          final token = fields['token'];

          if (type == '2516') {
            if (scenario == 'error') {
              return http.Response(
                jsonEncode({'error': true, 'error_msg': 'Fleet load failed'}),
                200,
              );
            }
            if (scenario == 'empty') {
              return http.Response(
                jsonEncode({
                  'error': false,
                  'error_msg': 'No buses',
                  'count': 0,
                  'data': const [],
                }),
                200,
              );
            }
            if (scenario == 'omitted_fields') {
              return http.Response(
                jsonEncode({
                  'error': false,
                  'error_msg': 'My buses',
                  'count': 1,
                  'data': [
                    {
                      'id': 301,
                      'bus_name': 'Real Omitted Coach',
                      'bus_number': 'TN 38 ZZ 3001',
                      'seats': 45,
                      'city': 'Coimbatore',
                      'status': '1',
                      'status_name': 'Active',
                    },
                  ],
                }),
                200,
              );
            }
            if (token == 'owner_b_token') {
              return http.Response(
                jsonEncode({
                  'error': false,
                  'error_msg': 'My buses',
                  'count': 1,
                  'data': [
                    {
                      'id': 902,
                      'bus_name': 'Owner B Express',
                      'bus_number': 'TN 66 BB 9002',
                      'seats': 36,
                      'city': 'Madurai',
                      'status': '1',
                      'status_name': 'Active',
                      'is_verified': true,
                      'verification_status': 'Verified Documents',
                    },
                  ],
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'My buses',
                'count': 1,
                'data': [
                  {
                    'id': 101,
                    'bus_name': 'Kovai Owner Liner',
                    'bus_number': 'TN 38 AA 1001',
                    'seats': 45,
                    'city': 'Coimbatore',
                    'status': '1',
                    'status_name': 'Active',
                    'is_verified': false,
                    'verification_status': 'Verification Pending',
                  },
                ],
              }),
              200,
            );
          }

          if (type == '2522') {
            calls2522++;
            if (scenario == 'error') {
              return http.Response(
                jsonEncode({
                  'error': true,
                  'error_msg': 'Enquiries service unavailable',
                }),
                200,
              );
            }
            if (scenario == 'empty' || scenario == 'accepted_after_decision') {
              return http.Response(
                jsonEncode({
                  'error': false,
                  'error_msg': 'Bookings',
                  'count': 0,
                  'counts': {'all': 0, 'pending': 0},
                  'data': const [],
                }),
                200,
              );
            }
            if (token == 'owner_b_token') {
              return http.Response(
                jsonEncode({
                  'error': false,
                  'error_msg': 'Bookings',
                  'count': 1,
                  'counts': {'all': 1, 'pending': 1},
                  'data': [
                    {
                      'id': 509,
                      'booking_code': 'TBK0509',
                      'bus_id': 902,
                      'bus_name': 'Owner B Express',
                      'bus_number': 'TN 66 BB 9002',
                      'customer_name': 'Karthik B',
                      'customer_mobile': '9842200509',
                      'pickup': 'Madurai',
                      'destination': 'Rameswaram',
                      'depart_date': '2027-02-02',
                      'return_date': '2027-02-03',
                      'passengers': 24,
                      'trip_type': '1',
                      'trip_type_name': 'Round Trip',
                      'total_amount': '11200',
                      'advance_amount': '2240',
                      'balance_amount': '8960',
                      'status': '1',
                      'status_name': 'Pending',
                    },
                  ],
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bookings',
                'count': 1,
                'counts': {'all': 1, 'pending': 1},
                'data': [
                  {
                    'id': 88,
                    'booking_code': 'TBK0088',
                    'bus_id': 101,
                    'bus_name': 'Kovai Owner Liner',
                    'bus_number': 'TN 38 AA 1001',
                    'customer_name': 'Meenakshi Sundaram',
                    'customer_mobile': '9842200088',
                    'pickup': 'Coimbatore',
                    'destination': 'Kodaikanal',
                    'depart_date': '2027-01-20',
                    'return_date': '2027-01-22',
                    'passengers': 32,
                    'trip_type': '1',
                    'trip_type_name': 'Round Trip',
                    'total_amount': '14500',
                    'advance_amount': '2900',
                    'balance_amount': '11600',
                    'status': '1',
                    'status_name': 'Pending',
                  },
                ],
              }),
              200,
            );
          }

          if (type == '2520') {
            capturedDetailId = fields['id'];
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Booking detail',
                'data': {
                  'id': 88,
                  'booking_code': 'TBK0088',
                  'bus_id': 101,
                  'bus_name': 'Kovai Owner Liner',
                  'bus_number': 'TN 38 AA 1001',
                  'customer_name': 'Meenakshi Sundaram',
                  'customer_mobile': '9842200088',
                  'pickup': 'Coimbatore',
                  'destination': 'Kodaikanal',
                  'depart_date': '2027-01-20',
                  'return_date': '2027-01-22',
                  'passengers': 32,
                  'approx_km': '310',
                  'trip_type_name': 'Round Trip',
                  'total_amount': '14500',
                  'advance_amount': '2900',
                  'balance_amount': '11600',
                  'status': '1',
                  'status_name': 'Pending',
                },
              }),
              200,
            );
          }

          if (type == '2523') {
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Accepted',
                'data': {'id': 88, 'status': '2', 'status_name': 'Accepted'},
              }),
              200,
            );
          }

          return http.Response('{}', 200);
        });

        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          FlutterSecureStorage.setMockInitialValues({});
          FirestoreService.resetMockState();
        });

        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              navigatorObservers: [appRouteObserver],
              home: const ListingWorkspaceScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Error states must NEVER fall back to Ramesh Kumar / Anitha / mock vehicles
        expect(find.byKey(const ValueKey('owner_workspace_enquiries_error_card')), findsOneWidget);
        expect(find.byKey(const ValueKey('owner_buses_error_card')), findsOneWidget);
        expect(find.textContaining('Ramesh Kumar'), findsNothing);
        expect(find.textContaining('Anitha'), findsNothing);
        expect(find.textContaining('Munnar Hill Tour'), findsNothing);
        expect(find.textContaining('Nov 2026'), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('workspace_metric_total_listed')),
            matching: find.text('—'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('workspace_metric_new_enquiries')),
            matching: find.text('—'),
          ),
          findsOneWidget,
        );

        // 2. Empty states show real zero counts and ZERO mock enquiries/buses
        scenario = 'empty';
        await tester.ensureVisible(
          find.byKey(const ValueKey('owner_workspace_enquiries_retry_button')),
        );
        await tester.tap(
          find.byKey(const ValueKey('owner_workspace_enquiries_retry_button')),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('owner_buses_retry_button')),
        );
        await tester.tap(find.byKey(const ValueKey('owner_buses_retry_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('owner_workspace_enquiries_empty_state')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('owner_buses_empty_state')), findsOneWidget);
        expect(find.textContaining('Ramesh Kumar'), findsNothing);
        expect(find.textContaining('Anitha'), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('workspace_metric_new_enquiries')),
            matching: find.text('0'),
          ),
          findsOneWidget,
        );

        // 3. Omitted booking counts / verification fields must NOT be fabricated as 0 or Approved
        scenario = 'omitted_fields';
        await tester.dragFrom(const Offset(200, 300), const Offset(0, 350));
        await tester.pumpAndSettle();
        expect(find.text('Real Omitted Coach'), findsOneWidget);
        expect(find.textContaining('Bookings:'), findsNothing);
        expect(find.text('Verification Pending'), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('workspace_metric_approved')),
            matching: find.text('—'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('workspace_metric_under_review')),
            matching: find.text('—'),
          ),
          findsOneWidget,
        );

        // 4. Populated Owner A state: unverified Active bus counts as Under Review (NOT Approved), API 2522 Pending shown
        scenario = 'populated';
        await tester.dragFrom(const Offset(200, 300), const Offset(0, 350));
        await tester.pumpAndSettle();

        expect(find.text('Kovai Owner Liner'), findsOneWidget);
        expect(find.text('Verification Pending'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('workspace_metric_total_listed')),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('workspace_metric_approved')),
            matching: find.text('0'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('workspace_metric_under_review')),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('workspace_metric_new_enquiries')),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        expect(find.text('Meenakshi Sundaram'), findsOneWidget);
        expect(find.text('Route: Coimbatore → Kodaikanal'), findsOneWidget);
        expect(find.text('32 Pass.'), findsOneWidget);

        // 5. Respond opens OwnerBookingDetailsScreen with real backend booking ID 88 and refreshes on return
        final callsBeforeRespond = calls2522;
        await tester.tap(find.byKey(const ValueKey('workspace_respond_booking_88')));
        await tester.pumpAndSettle();
        expect(find.byType(OwnerBookingDetailsScreen), findsOneWidget);
        expect(capturedDetailId, '88');
        expect(find.text('TBK0088'), findsOneWidget);

        scenario = 'accepted_after_decision';
        await tester.tap(
          find.byKey(const ValueKey('owner_booking_accept_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        expect(find.byType(ListingWorkspaceScreen), findsOneWidget);
        expect(calls2522, greaterThan(callsBeforeRespond));
        expect(
          find.byKey(const ValueKey('owner_workspace_enquiries_empty_state')),
          findsOneWidget,
        );

        // 6. Logout / session reset clears Owner A fleet & booking state, and switching to Owner B loads Owner B data cleanly
        scenario = 'populated';
        final listingProv = Provider.of<OwnerVehicleListingProvider>(
          tester.element(find.byType(ListingWorkspaceScreen)),
          listen: false,
        );
        final dashProv = Provider.of<OwnerDashboardProvider>(
          tester.element(find.byType(ListingWorkspaceScreen)),
          listen: false,
        );
        listingProv.clearAuthenticatedOwnerState();
        dashProv.resetSessionState();
        expect(listingProv.myBuses, isEmpty);
        expect(dashProv.dashboardPendingBookings, isEmpty);

        FlutterSecureStorage.setMockInitialValues({
          'auth_f_token': 'owner_b_token',
        });
        await listingProv.refreshMyBuses();
        await dashProv.loadOwnerBookings(statusFilter: '0', forceRefresh: true);
        await tester.pumpAndSettle();

        expect(find.text('Owner B Express'), findsOneWidget);
        expect(find.text('Karthik B'), findsOneWidget);
        expect(find.text('Kovai Owner Liner'), findsNothing);
        expect(find.text('Meenakshi Sundaram'), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('workspace_metric_approved')),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('workspace_metric_under_review')),
            matching: find.text('0'),
          ),
          findsOneWidget,
        );

        // 7. Small screen responsive check (320x640 at 1.4x text scale) renders populated enquiries & fleet without overflow
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          wrapWithProviders(
            MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.4),
              ),
              child: const MaterialApp(
                home: ListingWorkspaceScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Owner B Express'), findsOneWidget);
        expect(find.text('Karthik B'), findsOneWidget);
      },
    );
  });
}
