import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/bookings/services/booking_api_service.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_bookings_screen.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/slots/presentation/owner_manage_slots_screen.dart';
import 'package:true_travels/owner_module/slots/providers/owner_slot_provider.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_screen.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';

import '../../helpers/test_helpers.dart';

Map<String, dynamic> _full2508Payload({
  bool includePaymentMethod = true,
  bool includeSort = true,
}) {
  return <String, dynamic>{
    'error': false,
    'error_msg': 'Dropdown master list',
    'list_ids': <String, dynamic>{
      'vehicle_category': 899,
      'ac_type': 900,
      'seating_layout': 901,
      'fuel_type': 902,
      'amenities': 903,
      'bus_status': 904,
      'trip_type': 905,
      'trip_purpose': 906,
      'booking_for': 907,
      'alt_relation': 908,
      'booking_status': 909,
      if (includePaymentMethod) 'payment_method': 910,
      if (includeSort) 'sort': 911,
    },
    'data': <String, dynamic>{
      'vehicle_category': [
        {'value': '1', 'name': 'Tourist Bus'},
        {'value': '2', 'name': 'Tempo Traveller'},
        {'value': '5', 'name': 'Sleeper Coach'},
      ],
      'ac_type': [
        {'value': '1', 'name': 'AC'},
        {'value': '2', 'name': 'Non-AC'},
      ],
      'seating_layout': [
        {'value': '1', 'name': '2+2 Pushback'},
      ],
      'fuel_type': [
        {'value': '1', 'name': 'Diesel (BS-VI)'},
        {'value': '4', 'name': 'Electric'},
      ],
      'amenities': [
        {'value': '10', 'name': 'Wi-Fi'},
        {'value': '11', 'name': 'GPS Tracking'},
        {'value': '12', 'name': 'Charging'},
      ],
      'bus_status': [
        {'value': '1', 'name': 'Active'},
        {'value': '2', 'name': 'Paused'},
      ],
      'trip_type': [
        {'value': '1', 'name': 'Round Trip'},
        {'value': '2', 'name': 'One Way'},
        {'value': '3', 'name': 'Local / Hourly'},
        {'value': '4', 'name': 'Outstation'},
      ],
      'trip_purpose': [
        {'value': '1', 'name': 'Family Trip'},
      ],
      'booking_for': [
        {'value': '1', 'name': 'Myself'},
      ],
      'alt_relation': [
        {'value': '1', 'name': 'Friend'},
      ],
      'booking_status': [
        {'value': '1', 'name': 'Pending'},
        {'value': '2', 'name': 'Accepted'},
        {'value': '3', 'name': 'Confirmed'},
        {'value': '6', 'name': 'Completed'},
      ],
      if (includePaymentMethod)
        'payment_method': [
          {'value': '1', 'name': 'UPI'},
          {'value': '2', 'name': 'Card'},
          {'value': '3', 'name': 'Net Banking'},
        ],
      if (includeSort)
        'sort': [
          {'value': '1', 'name': 'Price: Low to High'},
          {'value': '2', 'name': 'Rating: High to Low'},
        ],
    },
  };
}

void main() {
  setUp(() {
    OwnerListingDropdownConfig.resetToDefaults();
    FlutterSecureStorage.setMockInitialValues(<String, String>{
      'auth_cid': '77773333',
      'auth_f_token': mockTestToken,
    });
    DeviceInfoService.setTestDeviceId('test_2508_device');
  });

  tearDown(() {
    OwnerListingDropdownConfig.resetToDefaults();
    ApiWrapper.client = http.Client();
    DeviceInfoService.setTestDeviceId(null);
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
  });

  test(
    'Step 1 & 2: OwnerVehicleListingProvider loads 910 Payment Method and BookingApiService fetches missing 910/909 without redundant calls',
    () async {
      int calls2508 = 0;
      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        if (fields['type'] == '2508') {
          calls2508++;
          return http.Response(jsonEncode(_full2508Payload()), 200);
        }
        return http.Response('{}', 200);
      });

      final listingProvider = OwnerVehicleListingProvider();
      addTearDown(listingProvider.dispose);

      // Step 1: OwnerVehicleListingProvider must retain paymentMethods (910)
      final loaded = await listingProvider.loadDropdownMasterList();
      expect(loaded, isTrue);
      expect(calls2508, 1);
      expect(OwnerListingDropdownConfig.hasPaymentMethodOptions, isTrue);
      expect(
        OwnerListingDropdownConfig.paymentMethodEntries.map((e) => e.label),
        ['UPI', 'Card', 'Net Banking'],
      );
      expect(OwnerListingDropdownConfig.resolvePaymentMethodId('Card'), '2');

      // Because 905, 909, and 910 are all loaded, ensureBookingDropdownOptionsLoaded skips extra API calls.
      final ensured =
          await BookingApiService.ensureBookingDropdownOptionsLoaded();
      expect(ensured, isTrue);
      expect(calls2508, 1);

      // Step 2: Simulate pre-existing 905 options without 910 Payment Method -> must fetch 2508!
      OwnerListingDropdownConfig.resetToDefaults();
      OwnerListingDropdownConfig.configure(
        tripTypes: const [
          OwnerListingDropdownOption(label: 'Round Trip', id: '1'),
        ],
        markAsRemoteLoaded: true,
      );
      expect(OwnerListingDropdownConfig.hasBookingDropdownOptions, isTrue);
      expect(OwnerListingDropdownConfig.hasPaymentMethodOptions, isFalse);

      final ensuredWithMissing910 =
          await BookingApiService.ensureBookingDropdownOptionsLoaded();
      expect(ensuredWithMissing910, isTrue);
      expect(calls2508, 2);
      expect(OwnerListingDropdownConfig.hasPaymentMethodOptions, isTrue);
      expect(
        OwnerListingDropdownConfig.resolvePaymentMethodId('Net Banking'),
        '3',
      );
    },
  );

  testWidgets(
    'Step 3: BookingScreen displays dynamic API 2508 Trip Types including Outstation, handles retry, and submits exact backend ID',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool fail2508 = true;
      Map<String, String>? captured2519;

      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        if (fields['type'] == '2508') {
          if (fail2508) {
            return http.Response('Error', 500);
          }
          return http.Response(jsonEncode(_full2508Payload()), 200);
        }
        if (fields['type'] == '2519') {
          captured2519 = fields;
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Booking created',
              'data': {'id': 91, 'booking_code': 'TBK0091', 'status': '1'},
            }),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      final bookingProvider = BookingProvider();
      addTearDown(bookingProvider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<BookingProvider>.value(
            value: bookingProvider,
            child: const MaterialApp(
              home: BookingScreen(
                vehicleId: '3',
                vehicleTitle: 'Test Coach',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Error + Retry UI shown when 2508 fails
      expect(
        find.byKey(const ValueKey('booking_trip_type_error_banner')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('booking_trip_type_retry_button')),
        findsOneWidget,
      );

      // Tap Retry -> loads 2508 list 905 including Outstation
      fail2508 = false;
      await tester.tap(
        find.byKey(const ValueKey('booking_trip_type_retry_button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Round Trip'), findsOneWidget);
      expect(find.text('One Way'), findsOneWidget);
      expect(find.text('Local / Hourly'), findsOneWidget);
      expect(find.text('Outstation'), findsOneWidget);

      // Select Outstation and verify submission resolves ID '4'
      await tester.tap(find.text('Outstation'));
      await tester.pumpAndSettle();
      expect(bookingProvider.tripType, 'Outstation');

      bookingProvider.setDepartureDate(DateTime(2027, 2, 10));
      bookingProvider.setReturnDate(DateTime(2027, 2, 12));
      bookingProvider.setPickupTime(const TimeOfDay(hour: 9, minute: 0));
      bookingProvider.setApproxKm('320');
      bookingProvider.saveTripDetails(
        pickupLocation: 'Coimbatore',
        destinationLocation: 'Madurai',
        passengerCount: '30',
        specialRequirements: '',
      );
      bookingProvider.validateAndSaveContact(
        name: 'Sri Raman',
        phone: '9876543210',
      );

      final outcome = await bookingProvider.submitBooking();
      expect(outcome.success, isTrue);
      expect(captured2519?['trip_type'], '4');
    },
  );

  testWidgets(
    'Steps 4, 5, 6, 7: Home Filter sheet uses API 2508 lists 899, 900 (separate from 903), 902, and passes real category & ac_type IDs to API 2515',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'slots_2508_tok',
      });
      DeviceInfoService.setTestDeviceId('slots_2508_dev');
      addTearDown(() {
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final List<Map<String, String>> captured2515Calls = [];
      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        final type = fields['type'];
        if (type == '2508') {
          return http.Response(jsonEncode(_full2508Payload()), 200);
        }
        if (type == '2515') {
          captured2515Calls.add(fields);
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus list',
              'count': 2,
              'data': [
                {
                  'id': 1,
                  'bus_name': 'Sleeper Diesel Coach',
                  'category': '5',
                  'category_name': 'Sleeper Coach',
                  'seats': 36,
                  'ac_type': '2',
                  'ac_type_name': 'Non-AC',
                  'fuel_type': '1',
                  'fuel_type_name': 'Diesel (BS-VI)',
                  'amenities': ['Wi-Fi', 'GPS Tracking'],
                  'price_per_km': 42,
                  'city': 'Coimbatore',
                  'status': '1',
                  'is_verified': true,
                },
                {
                  'id': 2,
                  'bus_name': 'Electric AC Traveller',
                  'category': '2',
                  'category_name': 'Tempo Traveller',
                  'seats': 17,
                  'ac_type': '1',
                  'ac_type_name': 'AC',
                  'fuel_type': '4',
                  'fuel_type_name': 'Electric',
                  'amenities': ['Charging'],
                  'price_per_km': 35,
                  'city': 'Madurai',
                  'status': '1',
                  'is_verified': true,
                },
              ],
            }),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      final homeProvider = TravellerHomeProvider();
      addTearDown(homeProvider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<TravellerHomeProvider>.value(
            value: homeProvider,
            child: const MaterialApp(home: HomeScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final filterIconFinder = find.byWidgetPredicate((widget) {
        return widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'Assets/traveller_module/home_assets/filter_icon_1.png';
      });
      await tester.tap(filterIconFinder);
      await tester.pumpAndSettle();

      final sheet = find.byType(BottomSheet);

      // Step 4 (899): Backend category options + UI-only All
      expect(find.descendant(of: sheet, matching: find.text('Sleeper Coach')), findsOneWidget);
      // Step 7 (900): Dedicated AC Type section separate from Amenities
      expect(find.byKey(const ValueKey('home_filter_ac_type_section')), findsOneWidget);
      expect(find.descendant(of: sheet, matching: find.text('Non-AC')), findsOneWidget);
      // Step 5 (903): Backend amenities (GPS Tracking, Wi-Fi), no Air Conditioned hardcoded
      expect(find.descendant(of: sheet, matching: find.text('GPS Tracking')), findsOneWidget);
      expect(find.descendant(of: sheet, matching: find.text('Air Conditioned')), findsNothing);
      // Step 6 (902): Backend fuel label Diesel (BS-VI)
      expect(find.descendant(of: sheet, matching: find.text('Diesel (BS-VI)')), findsOneWidget);

      // Select Sleeper Coach (899 id '5'), Non-AC (900 id '2'), multi-select Wi-Fi + GPS Tracking (903), and Diesel (BS-VI) (902)
      for (final label in [
        'Sleeper Coach',
        'Non-AC',
        'Wi-Fi',
        'GPS Tracking',
        'Diesel (BS-VI)',
      ]) {
        final chip = find.descendant(of: sheet, matching: find.text(label)).first;
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pumpAndSettle();
      }

      expect(homeProvider.selectedVehicleType, 'Sleeper Coach');
      expect(homeProvider.selectedAcType, 'Non-AC');
      expect(homeProvider.selectedAmenities, containsAll(['Wi-Fi', 'GPS Tracking']));
      expect(homeProvider.selectedFuelType, 'Diesel (BS-VI)');

      // Local public model filtering matches Sleeper Diesel Coach only
      expect(homeProvider.filteredPublicHomeModels.length, 1);
      expect(
        homeProvider.filteredPublicHomeModels.first.vehicleName,
        'Sleeper Diesel Coach',
      );

      // Verify API 2515 receives separate category ('5') & ac_type ('2') IDs without inventing amenity -> ac_type
      await homeProvider.refreshPublicBuses();
      expect(captured2515Calls.last['category'], '5');
      expect(captured2515Calls.last['ac_type'], '2');

      // Selecting amenity only must NOT inject ac_type into API 2515
      homeProvider.applyFilters(
        vehicleType: 'All',
        acType: 'Any',
        capacity: 'Any',
        amenities: const {'Wi-Fi'},
        fuelType: 'Any',
      );
      await homeProvider.refreshPublicBuses();
      expect(captured2515Calls.last.containsKey('ac_type'), isFalse);
    },
  );

  testWidgets(
    'Step 8: OwnerBookingsScreen uses dynamic API 2508 list 909 Booking Status tabs + UI-only All',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'slots_2508_tok',
      });
      DeviceInfoService.setTestDeviceId('slots_2508_dev');
      addTearDown(() {
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final List<String?> capturedStatusFilters = [];
      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        if (fields['type'] == '2508') {
          return http.Response(jsonEncode(_full2508Payload()), 200);
        }
        if (fields['type'] == '2522') {
          capturedStatusFilters.add(fields['status']);
          return http.Response(
            jsonEncode({
              'error': false,
              'count': 0,
              'data': [],
            }),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      await tester.pumpWidget(
        wrapWithProviders(
          const MaterialApp(home: OwnerBookingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Dynamic 909 subset in payload (Pending 1, Accepted 2, Confirmed 3, Completed 6) + UI-only All (0)
      expect(find.byKey(const ValueKey('owner_booking_filter_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_booking_filter_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_booking_filter_2')), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_booking_filter_3')), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_booking_filter_6')), findsOneWidget);
      // Rejected (4) was omitted from mocked 909 payload so should not appear
      expect(find.byKey(const ValueKey('owner_booking_filter_4')), findsNothing);

      final completedFilter = find.byKey(
        const ValueKey('owner_booking_filter_6'),
      );
      await tester.ensureVisible(completedFilter);
      await tester.pumpAndSettle();
      await tester.tap(completedFilter);
      await tester.pumpAndSettle();
      expect(capturedStatusFilters.last, '6');

      final dashboard = Provider.of<OwnerDashboardProvider>(
        tester.element(find.byType(OwnerBookingsScreen)),
        listen: false,
      );
      expect(dashboard.selectedBookingStatusFilter, '6');
    },
  );

  testWidgets(
    'Step 9: OwnerManageSlotsScreen uses API 2508 lists 899 and 905 while preserving OwnerSlotProvider vehicles',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'slots_2508_tok',
      });
      DeviceInfoService.setTestDeviceId('slots_2508_dev');
      addTearDown(() {
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        if (fields['type'] == '2508') {
          return http.Response(jsonEncode(_full2508Payload()), 200);
        }
        if (fields['type'] == '2516') {
          return http.Response(
            jsonEncode({
              'error': false,
              'data': [
                {
                  'id': '101',
                  'bus_name': 'City Express',
                  'bus_number': 'TN 38 AB 4567',
                  'category': '1',
                  'category_name': 'Tourist Bus',
                  'seats': 45,
                  'city': 'Coimbatore',
                  'status': '1',
                  'status_name': 'Active',
                },
                {
                  'id': '102',
                  'bus_name': 'Hill Van',
                  'bus_number': 'TN 37 CD 7788',
                  'category': '2',
                  'category_name': 'Tempo Traveller',
                  'seats': 17,
                  'city': 'Coimbatore',
                  'status': '1',
                  'status_name': 'Active',
                },
              ],
            }),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      final slotProvider = OwnerSlotProvider();
      addTearDown(slotProvider.dispose);
      slotProvider.setSelectedTab(1);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerSlotProvider>.value(
            value: slotProvider,
            child: const MaterialApp(home: OwnerManageSlotsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Vehicle Switcher modal shows API 2508 list 899 categories instead of hardcoded Luxury Coach 1
      await tester.tap(find.text('Switch'));
      await tester.pumpAndSettle();
      expect(find.text('Tourist Bus 1'), findsOneWidget);
      expect(find.text('Luxury Coach 1'), findsNothing);
      final horizontalCategoryScrollable = find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is ListView && w.scrollDirection == Axis.horizontal,
        ),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Sleeper Coach 0'),
        150,
        scrollable: horizontalCategoryScrollable,
      );
      await tester.pumpAndSettle();
      expect(find.text('Sleeper Coach 0'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Trip Type picker shows API 2508 list 905 (Outstation, Local / Hourly), NOT 906 Trip Purpose
      await tester.ensureVisible(
        find.text('All Trip Types (Outstation & Local)'),
      );
      await tester.tap(find.text('All Trip Types (Outstation & Local)'));
      await tester.pumpAndSettle();
      expect(find.text('Round Trip'), findsOneWidget);
      expect(find.text('Local / Hourly'), findsOneWidget);
      expect(find.text('Outstation'), findsOneWidget);
      expect(find.text('Family Trip'), findsNothing);

      await tester.tap(find.text('Outstation'));
      await tester.pumpAndSettle();
      expect(slotProvider.selectedTripType, 'Outstation');
    },
  );

  testWidgets(
    'Step 10: VehicleCatalogScreen Sort 911 handles loading, retry on 2508 error, empty state, and passes selected sort ID to API 2515',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'slots_2508_tok',
      });
      DeviceInfoService.setTestDeviceId('slots_2508_dev');
      addTearDown(() {
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool fail2508 = true;
      bool emptySort = false;
      final List<String?> capturedSortIds = [];

      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        if (fields['type'] == '2508') {
          if (fail2508) {
            return http.Response('Error', 500);
          }
          return http.Response(
            jsonEncode(_full2508Payload(includeSort: !emptySort)),
            200,
          );
        }
        if (fields['type'] == '2515') {
          capturedSortIds.add(fields['sort']);
          return http.Response(
            jsonEncode({'error': false, 'count': 0, 'data': []}),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      await tester.pumpWidget(
        wrapWithProviders(const MaterialApp(home: VehicleCatalogScreen())),
      );
      await tester.pumpAndSettle();

      // 1. Error -> Retry Sort pill rendered
      expect(
        find.byKey(const ValueKey('catalog_sort_retry_button')),
        findsOneWidget,
      );

      // 2. Empty sort options -> Empty Sort menu rendered when 2508 lacks 911
      fail2508 = false;
      emptySort = true;
      await tester.tap(find.byKey(const ValueKey('catalog_sort_retry_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('catalog_sort_empty_button')),
        findsOneWidget,
      );

      // 3. Reload with 911 options -> Sort button opens 911 options and sends sort ID '2' to API 2515
      emptySort = false;
      await tester.tap(find.byKey(const ValueKey('catalog_sort_empty_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reload sort options'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('catalog_sort_button')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('catalog_sort_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rating: High to Low'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('catalog_apply_filters_button')));
      await tester.pumpAndSettle();
      expect(capturedSortIds.last, '2');
    },
  );
}
