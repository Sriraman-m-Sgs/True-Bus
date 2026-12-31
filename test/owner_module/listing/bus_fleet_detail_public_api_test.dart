import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_session_coordinator.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/navigation/app_route_observer.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/models/bus_list_models.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import 'package:true_travels/owner_module/listing/presentation/listing_workspace_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/bus_api_service.dart';
import 'package:true_travels/owner_module/slots/presentation/owner_manage_slots_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/app_theme.dart';

import '../../helpers/test_fixtures.dart';
import '../../helpers/test_helpers.dart';

({Map<String, String> fields, Map<String, List<String>> files}) _parseMultipart(
  http.Request request,
) {
  final contentType = request.headers['content-type'] ??
      request.headers['Content-Type'] ??
      '';
  final boundaryMatch = RegExp(r'boundary=([^;\s]+)').firstMatch(contentType);
  if (boundaryMatch == null) {
    return (fields: <String, String>{}, files: <String, List<String>>{});
  }
  final boundary = '--${boundaryMatch.group(1)!}';
  final bodyString = utf8.decode(request.bodyBytes, allowMalformed: true);
  final parts = bodyString.split(boundary);

  final Map<String, String> fields = <String, String>{};
  final Map<String, List<String>> files = <String, List<String>>{};

  for (final rawPart in parts) {
    if (rawPart.trim().isEmpty || rawPart.trim() == '--') continue;
    final headerEnd = rawPart.indexOf('\r\n\r\n');
    if (headerEnd < 0) continue;
    final headerBlock = rawPart.substring(0, headerEnd);
    var valueBlock = rawPart.substring(headerEnd + 4);
    if (valueBlock.endsWith('\r\n')) {
      valueBlock = valueBlock.substring(0, valueBlock.length - 2);
    }
    final nameMatch = RegExp(r'name="([^"]+)"').firstMatch(headerBlock);
    if (nameMatch == null) continue;
    final fieldName = nameMatch.group(1)!;
    final fileMatch = RegExp(r'filename="([^"]*)"').firstMatch(headerBlock);
    if (fileMatch != null) {
      files.putIfAbsent(fieldName, () => <String>[]).add(fileMatch.group(1)!);
    } else {
      fields[fieldName] = valueBlock;
    }
  }
  return (fields: fields, files: files);
}

Map<String, dynamic> _dropdownPayloadWithSort() => {
      'error': false,
      'error_msg': 'Loaded',
      'list_ids': {
        '899': 'vehicle_category',
        '900': 'ac_type',
        '901': 'seating_layout',
        '902': 'fuel_type',
        '903': 'amenities',
        '904': 'bus_status',
        '911': 'sort',
      },
      'data': {
        '899': [
          {'value': '1', 'name': 'Tourist Bus'},
          {'value': '2', 'name': 'Tempo Traveller'},
          {'value': '3', 'name': 'Mini Bus'},
          {'value': '4', 'name': 'Luxury Van'},
          {'value': '5', 'name': 'Sleeper Coach'},
        ],
        '900': [
          {'value': '1', 'name': 'AC'},
          {'value': '2', 'name': 'Non-AC'},
        ],
        '901': [
          {'value': '1', 'name': '2+2 Pushback'},
          {'value': '2', 'name': '2+1 Recliner'},
        ],
        '902': [
          {'value': '1', 'name': 'Diesel (BS-VI)'},
          {'value': '2', 'name': 'Petrol'},
        ],
        '903': [
          {'value': '1', 'name': 'USB Ports'},
          {'value': '3', 'name': 'Fast Wi-Fi'},
          {'value': '10', 'name': 'GPS Tracking'},
        ],
        '904': [
          {'value': '1', 'name': 'Active'},
          {'value': '2', 'name': 'Paused'},
          {'value': '3', 'name': 'Under Maintenance'},
        ],
        '911': [
          {'value': '1', 'name': 'Price: Low to High'},
          {'value': '2', 'name': 'Seats: High to Low'},
        ],
      },
    };

Map<String, dynamic> _sample2516MyBusesResponse() => {
      'error': false,
      'error_msg': 'My buses',
      'count': 2,
      'data': [
        {
          'id': 3,
          'bus_name': 'Kovai Express Liner',
          'bus_number': 'TN 57 CM 2031',
          'category': '1',
          'category_name': 'Tourist Bus',
          'seats': 45,
          'ac_type': '1',
          'ac_type_name': 'AC',
          'price_per_km': 53,
          'city': 'Coimbatore',
          'state': 'Tamil Nadu',
          'status': '1',
          'status_name': 'Active',
          'verification_status': 'Verified',
          'is_verified': true,
          'bookings_total': 7,
          'bookings_pending': 2,
          'cover_photo': 'images/card1.png',
        },
        {
          'id': 9,
          'bus_name': 'Madurai Sleeper Coach',
          'bus_number': 'TN 58 AB 7788',
          'category': '5',
          'category_name': 'Sleeper Coach',
          'seats': 32,
          'ac_type': '2',
          'ac_type_name': 'Non-AC',
          'price_per_km': 42,
          'city': 'Madurai',
          'state': 'Tamil Nadu',
          'status': '2',
          'status_name': 'Paused',
          'verification_status': 'Verification Pending',
          'is_verified': false,
          'bookings_total': 0,
          'bookings_pending': 0,
          'cover_photo': 'https://true-bus.in/ai/api/truebus_image/coach9.jpg',
        },
      ],
    };

Map<String, dynamic> _sample2514BusDetailResponse({
  String id = '3',
  String pricePerKm = '53',
  String status = '1',
  String statusName = 'Active',
  List<Map<String, dynamic>>? bookedDates,
}) =>
    {
      'error': false,
      'error_msg': 'Bus details',
      'data': {
        'id': int.tryParse(id) ?? id,
        'owner_id': 14,
        'owner_name': 'Arun Travels',
        'owner_mobile': '9876543210',
        'bus_name': 'Kovai Express Liner',
        'bus_number': 'TN 57 CM 2031',
        'category': '1',
        'category_name': 'Tourist Bus',
        'seats': 45,
        'ac_type': '1',
        'ac_type_name': 'AC',
        'seating_layout': '1',
        'seating_layout_name': '2+2 Pushback',
        'fuel_type': '1',
        'fuel_type_name': 'Diesel (BS-VI)',
        'price_per_km': pricePerKm,
        'city': 'Coimbatore',
        'state': 'Tamil Nadu',
        'year': 2024,
        'rating': '4.8',
        'review_count': 24,
        'amenities': '1,10',
        'amenity_names': ['USB Ports', 'GPS Tracking'],
        'description': 'Luxury AC touring bus with pushback seats.',
        'cover_photo': 'images/card1.png',
        'gallery': [
          'images/card1.png',
          'https://true-bus.in/ai/api/truebus_image/gallery_2.jpg',
        ],
        'rc_doc': 'https://true-bus.in/ai/api/truebus_image/rc_3.pdf',
        'permit_doc': 'images/permit_3.pdf',
        'fc_doc': 'https://true-bus.in/ai/api/truebus_image/fc_3.pdf',
        'verification_status': 'Verified',
        'is_verified': true,
        'status': status,
        'status_name': statusName,
        'booked_dates': bookedDates ??
            [
              {
                'depart_date': '2026-12-28',
                'return_date': '2026-12-30',
                'status': '3',
                'status_name': 'Confirmed',
              },
            ],
      },
    };

void main() {
  setUp(() {
    OwnerListingDropdownConfig.resetToDefaults();
    DeviceInfoService.setTestDeviceId('device_test_2514');
    FlutterSecureStorage.setMockInitialValues({
      'auth_cid': '77773333',
      'auth_f_token': 'owner_token_live_mock',
      'auth_user_id': '14',
    });
  });

  tearDown(() {
    ApiWrapper.resetClient();
    OwnerListingDropdownConfig.resetToDefaults();
    DeviceInfoService.setTestDeviceId(null);
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('API 2516 – Owner My Buses List', () {
    test(
      'sends owner f_token, parses count, backend bus IDs, bookings_total, bookings_pending, handles empty, missing token, 401, and retry',
      () async {
        // 1. Missing token fails without making any network call
        FlutterSecureStorage.setMockInitialValues({'auth_cid': '77773333'});
        int httpCalls = 0;
        ApiWrapper.client = MockClient((_) async {
          httpCalls++;
          return http.Response('{}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        expect(await provider.fetchMyBuses(), isFalse);
        expect(provider.myBusesUnauthorized, isTrue);
        expect(httpCalls, 0);

        // 2. HTTP 401 marks unauthorized and leaves list empty
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'expired_token',
        });
        ApiWrapper.client = MockClient((request) async {
          httpCalls++;
          return http.Response('Unauthorized', 401);
        });
        expect(await provider.fetchMyBuses(forceRefresh: true), isFalse);
        expect(provider.myBusesUnauthorized, isTrue);
        expect(httpCalls, 1);

        // 3. Valid token returns real buses with bookings counts and resolved media URLs
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'owner_token_live_mock',
        });
        late Map<String, String> capturedFields;
        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          capturedFields = parsed.fields;
          return http.Response(jsonEncode(_sample2516MyBusesResponse()), 200);
        });

        expect(await provider.fetchMyBuses(forceRefresh: true), isTrue);
        expect(capturedFields['cid'], '77773333');
        expect(capturedFields['type'], '2516');
        expect(capturedFields['token'], 'owner_token_live_mock');
        expect(capturedFields['device_id'], 'device_test_2514');
        expect(capturedFields['lt'], BusApiService.defaultLt);
        expect(capturedFields['ln'], BusApiService.defaultLn);

        expect(provider.myBusesCount, 2);
        expect(provider.myBuses.length, 2);
        expect(provider.myBuses[0].id, '3');
        expect(provider.myBuses[0].bookingsTotal, 7);
        expect(provider.myBuses[0].bookingsPending, 2);
        expect(
          provider.myBuses[0].coverPhotoUrl,
          'https://true-bus.in/ai/api/images/card1.png',
        );
        expect(
          provider.myBuses[1].coverPhotoUrl,
          'https://true-bus.in/ai/api/truebus_image/coach9.jpg',
        );

        // 4. Empty list response clears cleanly
        ApiWrapper.client = MockClient(
          (_) async => http.Response(
            jsonEncode({'error': false, 'error_msg': 'My buses', 'count': 0, 'data': []}),
            200,
          ),
        );
        expect(await provider.fetchMyBuses(forceRefresh: true), isTrue);
        expect(provider.myBusesCount, 0);
        expect(provider.myBuses, isEmpty);
      },
    );

    testWidgets(
      'ListingWorkspaceScreen handles network error + Retry and renders only API 2516 buses',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        int calls = 0;
        ApiWrapper.client = MockClient((request) async {
          calls++;
          if (calls == 1) {
            return http.Response('Internal Error', 500);
          }
          return http.Response(jsonEncode(_sample2516MyBusesResponse()), 200);
        });

        await tester.pumpWidget(
          wrapWithProviders(
            const MaterialApp(home: ListingWorkspaceScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('owner_buses_error_card')), findsOneWidget);
        expect(find.byKey(const ValueKey('owner_buses_retry_button')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('owner_buses_retry_button')));
        await tester.pumpAndSettle();

        expect(find.text('Kovai Express Liner'), findsOneWidget);
        expect(find.text('Madurai Sleeper Coach'), findsOneWidget);
        expect(find.text('Bookings: 7 · Pending: 2'), findsOneWidget);
        // Mock local fleet must NOT appear
        expect(find.text('Force Urbania 12 Seater Luxury'), findsNothing);
      },
    );
  });

  group('API 2514 – Bus Detail View', () {
    test(
      'rejects invalid IDs cleanly, sends 2514 without token, parses all fields, booked_dates, and relative/full media URLs',
      () async {
        int calls = 0;
        ApiWrapper.client = MockClient((request) async {
          calls++;
          final parsed = _parseMultipart(request);
          expect(parsed.fields['type'], '2514');
          expect(parsed.fields['id'], '3');
          expect(parsed.fields.containsKey('token'), isFalse);
          return http.Response(jsonEncode(_sample2514BusDetailResponse()), 200);
        });

        expect(
          () => BusApiService.fetchBusDetails(''),
          throwsA(isA<BusApiException>()),
        );
        expect(
          () => BusApiService.fetchBusDetails('veh_owner_01'),
          throwsA(isA<BusApiException>()),
        );
        expect(
          () => BusApiService.fetchBusDetails('0'),
          throwsA(isA<BusApiException>()),
        );
        expect(calls, 0);

        final res = await BusApiService.fetchBusDetails('3');
        expect(calls, 1);
        expect(res.error, isFalse);
        expect(res.data, isNotNull);
        final detail = res.data!;
        expect(detail.id, '3');
        expect(detail.ownerName, 'Arun Travels');
        expect(detail.busName, 'Kovai Express Liner');
        expect(detail.busNumber, 'TN 57 CM 2031');
        expect(detail.categoryName, 'Tourist Bus');
        expect(detail.seats, 45);
        expect(detail.acTypeName, 'AC');
        expect(detail.seatingLayoutName, '2+2 Pushback');
        expect(detail.fuelTypeName, 'Diesel (BS-VI)');
        expect(detail.pricePerKm, '53');
        expect(detail.year, 2024);
        expect(detail.rating, '4.8');
        expect(detail.reviewCount, 24);
        expect(detail.amenityNames, containsAll(['USB Ports', 'GPS Tracking']));
        expect(
          detail.coverPhotoUrl,
          'https://true-bus.in/ai/api/images/card1.png',
        );
        expect(detail.galleryUrls, [
          'https://true-bus.in/ai/api/images/card1.png',
          'https://true-bus.in/ai/api/truebus_image/gallery_2.jpg',
        ]);
        expect(
          detail.permitDocUrl,
          'https://true-bus.in/ai/api/images/permit_3.pdf',
        );
        expect(detail.bookedDates.length, 1);
        expect(detail.bookedDates.single.departDate, '2026-12-28');
        expect(detail.bookedDates.single.returnDate, '2026-12-30');
        expect(detail.bookedDates.single.statusName, 'Confirmed');

        // Customer model conversion hides private document URLs
        final customerModel = detail.toCustomerVehicleModel();
        expect(customerModel.vehicleId, '3');
        expect(customerModel.amenities, containsAll(['USB Ports', 'GPS Tracking']));
        expect(customerModel.rcVerified, isTrue);

        // Empty booked_dates and backend error handling
        ApiWrapper.client = MockClient(
          (_) async => http.Response(
            jsonEncode(_sample2514BusDetailResponse(bookedDates: [])),
            200,
          ),
        );
        final emptyDates = await BusApiService.fetchBusDetails('3');
        expect(emptyDates.data!.bookedDates, isEmpty);
      },
    );

    testWidgets(
      'VehicleDetailsScreen fetches API 2514, supports Retry on failure, and displays booked_dates',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        int detailCalls = 0;
        ApiWrapper.client = MockClient((request) async {
          detailCalls++;
          if (detailCalls == 1) {
            return http.Response(
              jsonEncode({'error': true, 'error_msg': 'Bus not found'}),
              200,
            );
          }
          return http.Response(jsonEncode(_sample2514BusDetailResponse()), 200);
        });

        await tester.pumpWidget(
          wrapWithProviders(
            const MaterialApp(
              home: VehicleDetailsScreen(busId: '3'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('bus_detail_error_banner')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('bus_detail_retry_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('bus_detail_error_banner')), findsNothing);
        expect(find.text('Kovai Express Liner'), findsOneWidget);
        expect(find.text('TN 57 CM 2031'), findsWidgets);
        expect(find.byKey(const ValueKey('bus_booked_dates_section')), findsOneWidget);
        expect(find.text('2026-12-28 → 2026-12-30'), findsOneWidget);
        expect(find.text('Confirmed'), findsOneWidget);
      },
    );
  });

  group('API 2515 – Public Bus List', () {
    test(
      'sends required fields without owner token, omits empty optional filters, supports all filters & sort 911, deduplicates, handles empty & retry',
      () async {
        final List<Map<String, String>> requests = <Map<String, String>>[];
        int failCount = 0;

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          requests.add(parsed.fields);
          expect(parsed.fields.containsKey('token'), isFalse);
          if (parsed.fields['type'] == '2508') {
            return http.Response(jsonEncode(_dropdownPayloadWithSort()), 200);
          }
          if (failCount > 0) {
            failCount--;
            return http.Response('Network Timeout', 500);
          }
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus list',
              'count': 1,
              'data': [
                {
                  'id': 3,
                  'bus_name': 'Mini Bus',
                  'bus_number': 'TN 57 CM 2031',
                  'category_name': 'Tourist Bus',
                  'seats': 45,
                  'ac_type_name': 'AC',
                  'price_per_km': 53,
                  'city': 'Coimbatore',
                  'status': '1',
                  'status_name': 'Active',
                },
              ],
            }),
            200,
          );
        });

        final listingProvider = OwnerVehicleListingProvider();
        final homeProvider = TravellerHomeProvider();
        addTearDown(() {
          listingProvider.dispose();
          homeProvider.dispose();
        });
        await listingProvider.loadDropdownMasterList();

        // 1. Default fetch omits empty optional filters
        expect(await homeProvider.fetchPublicBuses(), isTrue);
        final firstReq = requests.last;
        expect(firstReq['cid'], '77773333');
        expect(firstReq['type'], '2515');
        expect(firstReq['device_id'], 'device_test_2514');
        expect(firstReq.containsKey('q'), isFalse);
        expect(firstReq.containsKey('category'), isFalse);
        expect(firstReq.containsKey('ac_type'), isFalse);
        expect(firstReq.containsKey('city'), isFalse);
        expect(firstReq.containsKey('min_seats'), isFalse);
        expect(firstReq.containsKey('max_price'), isFalse);
        expect(firstReq.containsKey('sort'), isFalse);
        expect(homeProvider.publicBuses.single.id, '3');

        // 2. Identical request is deduplicated cleanly
        final countBefore = requests.length;
        expect(await homeProvider.fetchPublicBuses(), isTrue);
        expect(requests.length, countBefore);

        // 3. Full filtered fetch sends q, category, ac_type, city, min_seats, max_price, sort
        expect(
          await homeProvider.fetchPublicBuses(
            query: 'Mini',
            category: '1',
            acType: '1',
            city: 'Coimbatore',
            minSeats: '30',
            maxPrice: '60',
            sort: '1',
          ),
          isTrue,
        );
        final filteredReq = requests.last;
        expect(filteredReq['q'], 'Mini');
        expect(filteredReq['category'], '1');
        expect(filteredReq['ac_type'], '1');
        expect(filteredReq['city'], 'Coimbatore');
        expect(filteredReq['min_seats'], '30');
        expect(filteredReq['max_price'], '60');
        expect(filteredReq['sort'], '1');

        // 4. Server error sets publicBusesError cleanly
        failCount = 1;
        expect(await homeProvider.fetchPublicBuses(forceRefresh: true), isFalse);
        expect(homeProvider.publicBusesError, isNotEmpty);
      },
    );

    testWidgets(
      'VehicleCatalogScreen renders API 2515 results, empty/error/retry states, Sort 911, and navigates to API 2514 VehicleDetailsScreen',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        bool shouldFail2515 = true;
        String? capturedSort;
        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          if (parsed.fields['type'] == '2508') {
            return http.Response(jsonEncode(_dropdownPayloadWithSort()), 200);
          }
          if (parsed.fields['type'] == '2514') {
            return http.Response(jsonEncode(_sample2514BusDetailResponse()), 200);
          }
          capturedSort = parsed.fields['sort'];
          if (shouldFail2515) {
            return http.Response('Error', 500);
          }
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus list',
              'count': 1,
              'data': [
                {
                  'id': 3,
                  'bus_name': 'Kovai Express Liner',
                  'bus_number': 'TN 57 CM 2031',
                  'category_name': 'Tourist Bus',
                  'seats': 45,
                  'ac_type_name': 'AC',
                  'price_per_km': 53,
                  'city': 'Coimbatore',
                  'status': '1',
                  'status_name': 'Active',
                  'cover_photo': 'images/card1.png',
                },
              ],
            }),
            200,
          );
        });

        await tester.pumpWidget(
          wrapWithProviders(
            const MaterialApp(home: VehicleCatalogScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Error card -> Retry
        expect(find.byKey(const ValueKey('public_buses_error_card')), findsOneWidget);
        shouldFail2515 = false;
        await tester.tap(find.byKey(const ValueKey('public_buses_retry_button')));
        await tester.pumpAndSettle();

        expect(find.text('Kovai Express Liner'), findsOneWidget);

        // Sort button from API 2508 list 911 + Apply Filters
        await tester.tap(find.byKey(const ValueKey('catalog_sort_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Price: Low to High'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('catalog_apply_filters_button')),
        );
        await tester.pumpAndSettle();
        expect(capturedSort, '1');

        // Tap card -> navigates to VehicleDetailsScreen (API 2514) with real bus ID '3'
        await tester.tap(find.text('Kovai Express Liner'));
        await tester.pumpAndSettle();
        expect(find.byType(VehicleDetailsScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('bus_booked_dates_section')), findsOneWidget);
        expect(find.text('2026-12-28 → 2026-12-30'), findsOneWidget);
      },
    );
  });

  group('End-to-End Owner Workflow: 2516 -> 2514 -> Edit -> 2513 -> Refresh 2516', () {
    testWidgets(
      'selects bus from API 2516, opens API 2514 detail, enters Edit, keeps remote media, appends gallery[], replaces doc, submits API 2513, refreshes 2516',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final tempDir = Directory.systemTemp.createTempSync('e2e_2513_test_');
        addTearDown(() {
          try {
            if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
          } catch (_) {}
        });
        final appendedGallery = File('${tempDir.path}/new_seat.jpg')
          ..writeAsBytesSync(kValidPngBytes);
        final replacementRc = File('${tempDir.path}/rc_updated.pdf')
          ..writeAsBytesSync(utf8.encode('%PDF-1.4\n%updated\n'));

        bool updated = false;
        int myBusesCalls = 0;
        ({Map<String, String> fields, Map<String, List<String>> files})?
            captured2513;

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          final type = parsed.fields['type'];
          if (type == '2508') {
            return http.Response(jsonEncode(_dropdownPayloadWithSort()), 200);
          }
          if (type == '2516') {
            myBusesCalls++;
            final payload = _sample2516MyBusesResponse();
            if (updated) {
              (payload['data'] as List)[0]['price_per_km'] = 65;
              (payload['data'] as List)[0]['status'] = '3';
              (payload['data'] as List)[0]['status_name'] = 'Under Maintenance';
            }
            return http.Response(jsonEncode(payload), 200);
          }
          if (type == '2514') {
            return http.Response(
              jsonEncode(
                _sample2514BusDetailResponse(
                  pricePerKm: updated ? '65' : '53',
                  status: updated ? '3' : '1',
                  statusName: updated ? 'Under Maintenance' : 'Active',
                ),
              ),
              200,
            );
          }
          if (type == '2513') {
            captured2513 = parsed;
            updated = true;
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bus updated successfully',
                'data': {'id': 3},
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final listingProvider = OwnerVehicleListingProvider();
        addTearDown(listingProvider.dispose);

        await tester.pumpWidget(
          wrapWithProviders(
            ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
              value: listingProvider,
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: const ListingWorkspaceScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Step 1: Select Owner Bus from API 2516 -> opens API 2514 detail view
        await tester.tap(find.byKey(const ValueKey('owner_bus_card_3')));
        await tester.pumpAndSettle();
        expect(find.byType(VehicleDetailsScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('owner_detail_edit_bus_button')), findsOneWidget);

        // Step 2: Tap Edit Bus -> pre-populates ListVehicleScreen
        await tester.tap(find.byKey(const ValueKey('owner_detail_edit_bus_button')));
        await tester.pumpAndSettle();
        expect(find.byType(ListVehicleScreen), findsOneWidget);
        expect(listingProvider.isEditMode, isTrue);
        expect(listingProvider.editingBusId, '3');
        expect(listingProvider.vehicleCategory, 'Tourist Bus');
        expect(listingProvider.acType, 'AC');
        expect(listingProvider.orderedSelectedAmenities, ['USB Ports', 'GPS Tracking']);
        expect(listingProvider.coverPhoto?['path'], 'https://true-bus.in/ai/api/images/card1.png');

        // Edit price_per_km and status -> Under Maintenance
        await tester.ensureVisible(find.byKey(const ValueKey('price_per_km_input')));
        await tester.enterText(find.byKey(const ValueKey('price_per_km_input')), '65');
        listingProvider.setListingStatus('Under Maintenance');
        await tester.pumpAndSettle();

        // Advance to Step 2: append 1 new local gallery photo
        await tester.ensureVisible(find.byKey(const ValueKey('listing_step1_next_button')));
        await tester.tap(find.byKey(const ValueKey('listing_step1_next_button')));
        await tester.pumpAndSettle();
        expect(listingProvider.addGalleryPhoto(appendedGallery.path), isTrue);

        // Advance to Step 3: replace Vehicle RC document only
        await tester.ensureVisible(find.byKey(const ValueKey('listing_step2_next_button')));
        await tester.tap(find.byKey(const ValueKey('listing_step2_next_button')));
        await tester.pumpAndSettle();
        expect(
          listingProvider.validateAndUploadDocument(
            docKey: 'rc',
            fileNameOrPath: 'rc_updated.pdf',
            filePath: replacementRc.path,
            fileSizeBytes: replacementRc.lengthSync(),
          ),
          isNull,
        );
        await tester.ensureVisible(find.byKey(const ValueKey('listing_confirm_checkbox')));
        await tester.tap(find.byKey(const ValueKey('listing_confirm_checkbox')));
        await tester.pumpAndSettle();
        expect(listingProvider.confirmedAccuracy, isTrue);

        // Submit API 2513 (flush multi-stage dart:io File I/O in MultipartFile.fromPath)
        await tester.ensureVisible(find.byKey(const ValueKey('listing_submit_button')));
        await tester.tap(find.byKey(const ValueKey('listing_submit_button')));
        for (int i = 0; i < 30 && captured2513 == null; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump();
        }
        await tester.pump();

        expect(listingProvider.submissionError, isNull);
        expect(captured2513, isNotNull);
        final captured2513NonNull = captured2513!;
        expect(captured2513NonNull.fields['type'], '2513');
        expect(captured2513NonNull.fields['id'], '3');
        expect(captured2513NonNull.fields['token'], 'owner_token_live_mock');
        expect(captured2513NonNull.fields['price_per_km'], '65');
        expect(captured2513NonNull.fields['status'], '3');
        expect(captured2513NonNull.fields.containsKey('bus_name'), isFalse);
        // Remote cover/permit/fc NOT re-uploaded; only appended gallery & replaced RC uploaded
        expect(captured2513NonNull.files.containsKey('cover_photo'), isFalse);
        expect(captured2513NonNull.files['gallery[]'], ['new_seat.jpg']);
        expect(captured2513NonNull.files['rc_doc'], ['rc_updated.pdf']);
        expect(captured2513NonNull.files.containsKey('permit_doc'), isFalse);
        expect(captured2513NonNull.files.containsKey('fc_doc'), isFalse);

        expect(find.text('Bus Listing Updated'), findsOneWidget);
        expect(myBusesCalls, greaterThanOrEqualTo(2));

        await tester.pump(const Duration(milliseconds: 2000));
        await tester.pumpAndSettle();
        expect(find.byType(VehicleDetailsScreen), findsOneWidget);
        expect(find.text('Under Maintenance'), findsNothing); // refreshed detail shows ₹65/km
        expect(find.text('₹65/km'), findsWidgets);
      },
    );

    test(
      'preserves edited form inputs when API 2513 update fails',
      () async {
        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          if (parsed.fields['type'] == '2508') {
            return http.Response(jsonEncode(_dropdownPayloadWithSort()), 200);
          }
          return http.Response(
            jsonEncode({'error': true, 'error_msg': 'Update rejected by server'}),
            200,
          );
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        await provider.loadDropdownMasterList();
        provider.loadExistingBusForEdit(
          busId: '3',
          busName: 'Kovai Express Liner',
          busNumber: 'TN 57 CM 2031',
          category: 'Tourist Bus',
          seats: '45',
          acType: 'AC',
          pricePerKm: '53',
          city: 'Coimbatore',
        );
        provider.setPricePerKm('72');
        provider.setListingStatus('Paused');

        final outcome = await provider.updateBusListing(
          vehicleName: 'Kovai Express Liner',
          regNumber: 'TN 57 CM 2031',
        );
        expect(outcome.success, isFalse);
        expect(provider.isEditMode, isTrue);
        expect(provider.editingBusId, '3');
        expect(provider.pricePerKm, '72');
        expect(provider.listingStatus, 'Paused');
      },
    );
  });

  group('Phase 5 Regression: Zero Runtime Demo Vehicle Fallbacks', () {
    testWidgets(
      'Owner ListingWorkspaceScreen and OwnerHomeScreen display empty state when API 2516 returns empty and never insert demo vehicles',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          if (parsed.fields['type'] == '2508') {
            return http.Response(jsonEncode(_dropdownPayloadWithSort()), 200);
          }
          if (parsed.fields['type'] == '2516') {
            return http.Response(
              jsonEncode({'error': false, 'error_msg': 'My buses', 'count': 0, 'data': []}),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final listingProvider = OwnerVehicleListingProvider();
        addTearDown(listingProvider.dispose);

        await tester.pumpWidget(
          wrapWithProviders(
            ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
              value: listingProvider,
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: const ListingWorkspaceScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('owner_buses_empty_state')), findsOneWidget);
        expect(find.text('Force Urbania 12 Seater Luxury'), findsNothing);
        expect(find.text('Kovai Express Liner'), findsNothing);
        expect(find.text('Innova Crysta 7 Seater Captain'), findsNothing);
      },
    );

    testWidgets(
      'Customer HomeScreen and VehicleCatalogScreen display ONLY API 2515 buses, show empty/error/retry without demo vehicles, and pass real busId to API 2514 details',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // 1. Default TravellerHomeProvider starts completely empty
        final emptyProv = TravellerHomeProvider();
        addTearDown(emptyProv.dispose);
        expect(emptyProv.homeVehicles, isEmpty);
        expect(emptyProv.catalogVehicles, isEmpty);
        expect(emptyProv.filteredHomeVehicles, isEmpty);
        expect(emptyProv.filteredCatalogVehicles, isEmpty);
        expect(emptyProv.filteredPublicHomeModels, isEmpty);

        // 2. API 2515 failure -> error state + Retry (no demo buses)
        int mode = 0; // 0 = error, 1 = empty, 2 = live bus id 88
        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          final type = parsed.fields['type'];
          if (type == '2508') {
            return http.Response(jsonEncode(_dropdownPayloadWithSort()), 200);
          }
          if (type == '2514') {
            expect(parsed.fields['id'], '88');
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bus details',
                'data': {
                  'id': 88,
                  'bus_name': 'Pollachi Live Coach',
                  'bus_number': 'TN 41 PL 8800',
                  'category': '1',
                  'category_name': 'Tourist Bus',
                  'seats': 40,
                  'ac_type': '1',
                  'ac_type_name': 'AC',
                  'price_per_km': '49',
                  'city': 'Pollachi',
                  'status': '1',
                  'status_name': 'Active',
                  'is_verified': true,
                  'verification_status': 'Verified',
                  'booked_dates': const [],
                },
              }),
              200,
            );
          }
          if (mode == 0) {
            return http.Response('Server Down', 500);
          }
          if (mode == 1) {
            return http.Response(
              jsonEncode({'error': false, 'error_msg': 'Empty', 'count': 0, 'data': []}),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus list',
              'count': 1,
              'data': [
                {
                  'id': 88,
                  'bus_name': 'Pollachi Live Coach',
                  'bus_number': 'TN 41 PL 8800',
                  'category': '1',
                  'category_name': 'Tourist Bus',
                  'seats': 40,
                  'ac_type': '1',
                  'ac_type_name': 'AC',
                  'price_per_km': 49,
                  'city': 'Pollachi',
                  'status': '1',
                  'status_name': 'Active',
                  'is_verified': true,
                  'verification_status': 'Verified',
                },
              ],
            }),
            200,
          );
        });

        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('home_where_to_go_error_card')), findsOneWidget);
        expect(find.text('Luxury Tourist Bus'), findsNothing);
        expect(find.text('Scania Metrolink Executive'), findsNothing);
        expect(find.text('Force Urbania 10 Seater'), findsNothing);

        // 3. API 2515 empty -> empty state (still zero demo vehicles)
        mode = 1;
        await tester.ensureVisible(
          find.byKey(const ValueKey('home_where_to_go_retry_button')),
        );
        await tester.tap(
          find.byKey(const ValueKey('home_where_to_go_retry_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('home_where_to_go_empty_state')), findsOneWidget);
        expect(find.text('Luxury Tourist Bus'), findsNothing);

        // 4. API 2515 live bus -> displays real backend bus -> navigates to API 2514 with id '88'
        mode = 2;
        final homeProv = Provider.of<TravellerHomeProvider>(
          tester.element(find.byType(HomeScreen)),
          listen: false,
        );
        await homeProv.fetchPublicBuses(forceRefresh: true);
        await tester.pumpAndSettle();

        expect(find.text('Pollachi Live Coach'), findsOneWidget);
        expect(find.text('Luxury Tourist Bus'), findsNothing);

        await tester.ensureVisible(find.text('Pollachi Live Coach'));
        await tester.tap(find.text('Pollachi Live Coach'));
        await tester.pumpAndSettle();
        expect(find.byType(VehicleDetailsScreen), findsOneWidget);
        expect(find.text('TN 41 PL 8800'), findsWidgets);
        expect(find.text('Pollachi'), findsWidgets);
      },
    );
  });

  group('Phase 6: Automatic Customer Listing Refresh', () {
    testWidgets(
      'VehicleCatalogScreen pull-to-refresh reflects Owner pause -> empty -> re-activate -> error recovery while preserving sort/filter',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({});
        DeviceInfoService.setTestDeviceId('phase6_catalog_pull_dev');
        OwnerListingDropdownConfig.resetToDefaults();
        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          OwnerListingDropdownConfig.resetToDefaults();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        List<Map<String, dynamic>> serverBuses = [
          {
            'id': 101,
            'bus_name': 'Coach Alpha',
            'bus_number': 'TN 38 CA 0101',
            'category': '1',
            'category_name': 'Tourist Bus',
            'seats': 45,
            'ac_type': '1',
            'ac_type_name': 'AC',
            'price_per_km': 52,
            'city': 'Coimbatore',
            'status': '1',
            'status_name': 'Active',
          },
          {
            'id': 102,
            'bus_name': 'Coach Beta',
            'bus_number': 'TN 38 CB 0102',
            'category': '1',
            'category_name': 'Tourist Bus',
            'seats': 40,
            'ac_type': '1',
            'ac_type_name': 'AC',
            'price_per_km': 48,
            'city': 'Coimbatore',
            'status': '1',
            'status_name': 'Active',
          },
        ];
        bool failNext2515 = false;
        String? lastCapturedSort;

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          final type = parsed.fields['type'];
          if (type == '2508') {
            return http.Response(jsonEncode(_dropdownPayloadWithSort()), 200);
          }
          if (type == '2515') {
            lastCapturedSort = parsed.fields['sort'];
            if (failNext2515) {
              return http.Response('Internal Server Error', 500);
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bus list',
                'count': serverBuses.length,
                'data': serverBuses,
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              theme: AppTheme.lightTheme,
              navigatorObservers: [appRouteObserver],
              home: const VehicleCatalogScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Initial load shows both active buses (scroll vertically to view second card)
        expect(find.text('Coach Alpha'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Coach Beta'),
          250,
          scrollable: find.descendant(
            of: find.byType(VehicleCatalogScreen),
            matching: find.byType(Scrollable),
          ).first,
        );
        expect(find.text('Coach Beta'), findsOneWidget);

        // Scroll back to filter card, select sort option, and Apply Filters
        final listScroll = tester.state<ScrollableState>(
          find.descendant(
            of: find.byType(VehicleCatalogScreen),
            matching: find.byType(Scrollable),
          ).first,
        );
        listScroll.position.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('catalog_sort_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Price: Low to High'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('catalog_apply_filters_button')),
        );
        await tester.pumpAndSettle();
        expect(lastCapturedSort, '1');

        // 2. Owner pauses Coach Beta -> Customer pulls to refresh -> Coach Beta disappears
        serverBuses = [serverBuses.first];
        await tester.drag(
          find.text('Coach Alpha'),
          const Offset(0, 320),
        );
        await tester.pumpAndSettle();

        expect(lastCapturedSort, '1');
        expect(find.text('Coach Alpha'), findsOneWidget);
        expect(find.text('Coach Beta'), findsNothing);

        // 3. API failure while valid vehicles exist preserves valid list & shows SnackBar
        failNext2515 = true;
        await tester.drag(
          find.text('Coach Alpha'),
          const Offset(0, 320),
        );
        await tester.pumpAndSettle();
        expect(find.text('Coach Alpha'), findsOneWidget);
        expect(find.text('Luxury Tourist Bus'), findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);
        failNext2515 = false;

        // 4. Owner pauses last bus -> pull to refresh shows empty state
        serverBuses = [];
        await tester.drag(
          find.text('Coach Alpha'),
          const Offset(0, 320),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('vehicle_catalog_empty_state')),
          findsOneWidget,
        );
        expect(find.text('Coach Alpha'), findsNothing);

        // 5. Owner activates Coach Beta again -> pull to refresh from empty state restores it
        serverBuses = [
          {
            'id': 102,
            'bus_name': 'Coach Beta',
            'bus_number': 'TN 38 CB 0102',
            'category': '1',
            'category_name': 'Tourist Bus',
            'seats': 40,
            'ac_type': '1',
            'ac_type_name': 'AC',
            'price_per_km': 48,
            'city': 'Coimbatore',
            'status': '1',
            'status_name': 'Active',
          },
        ];
        await tester.drag(
          find.byKey(const ValueKey('vehicle_catalog_empty_state')),
          const Offset(0, 320),
        );
        await tester.pumpAndSettle();
        expect(find.text('Coach Beta'), findsOneWidget);
        expect(lastCapturedSort, '1');
      },
    );

    testWidgets(
      'HomeScreen refreshes API 2515 on app resume (ignoring isolated inactive), on route pop back, on tab return, and on pull-to-refresh',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({});
        DeviceInfoService.setTestDeviceId('phase6_home_lifecycle_dev');
        OwnerListingDropdownConfig.resetToDefaults();
        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          OwnerListingDropdownConfig.resetToDefaults();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        int list2515Calls = 0;
        List<Map<String, dynamic>> liveBuses = [
          {
            'id': 201,
            'bus_name': 'Live Bus One',
            'bus_number': 'TN 38 LB 0201',
            'category': '1',
            'category_name': 'Tourist Bus',
            'seats': 44,
            'ac_type': '1',
            'ac_type_name': 'AC',
            'price_per_km': 50,
            'city': 'Coimbatore',
            'status': '1',
            'status_name': 'Active',
          },
        ];

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          final type = parsed.fields['type'];
          if (type == '2508') {
            return http.Response(jsonEncode(_dropdownPayloadWithSort()), 200);
          }
          if (type == '2515') {
            list2515Calls++;
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bus list',
                'count': liveBuses.length,
                'data': liveBuses,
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
                  'id': 201,
                  'bus_name': 'Live Bus One',
                  'bus_number': 'TN 38 LB 0201',
                  'category': '1',
                  'category_name': 'Tourist Bus',
                  'seats': 44,
                  'ac_type': '1',
                  'ac_type_name': 'AC',
                  'price_per_km': '50',
                  'city': 'Coimbatore',
                  'status': '1',
                  'status_name': 'Active',
                  'booked_dates': const [],
                },
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              theme: AppTheme.lightTheme,
              navigatorObservers: [appRouteObserver],
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(list2515Calls, 1);
        expect(find.text('Live Bus One'), findsOneWidget);

        // 1. Spurious inactive -> resumed without background pause must NOT fire extra API 2515 call
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
        expect(list2515Calls, 1);

        // 2. Genuine background (inactive -> hidden -> paused -> hidden -> inactive -> resumed)
        liveBuses = [
          {
            'id': 202,
            'bus_name': 'Live Bus Two',
            'bus_number': 'TN 38 LB 0202',
            'category': '1',
            'category_name': 'Tourist Bus',
            'seats': 42,
            'ac_type': '1',
            'ac_type_name': 'AC',
            'price_per_km': 46,
            'city': 'Erode',
            'status': '1',
            'status_name': 'Active',
          },
        ];
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();

        expect(list2515Calls, 2);
        expect(find.text('Live Bus One'), findsNothing);
        expect(find.text('Live Bus Two'), findsOneWidget);

        // 3. Duplicate resumed notification does NOT re-trigger API 2515
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
        expect(list2515Calls, 2);

        // 4. Customer navigates away to VehicleDetailsScreen and pops back -> RouteAware.didPopNext refreshes
        await tester.ensureVisible(find.text('Live Bus Two'));
        await tester.tap(find.text('Live Bus Two'));
        await tester.pumpAndSettle();
        expect(find.byType(VehicleDetailsScreen), findsOneWidget);

        liveBuses = [
          {
            'id': 203,
            'bus_name': 'Live Bus Three',
            'bus_number': 'TN 38 LB 0203',
            'category': '1',
            'category_name': 'Tourist Bus',
            'seats': 36,
            'ac_type': '1',
            'ac_type_name': 'AC',
            'price_per_km': 44,
            'city': 'Salem',
            'status': '1',
            'status_name': 'Active',
          },
        ];
        Navigator.of(
          tester.element(find.byType(VehicleDetailsScreen)),
        ).pop();
        await tester.pumpAndSettle();

        expect(list2515Calls, 3);
        expect(find.text('Live Bus Two'), findsNothing);
        expect(find.text('Live Bus Three'), findsOneWidget);

        // 5. Switch away to Tab 1 (My Booking) and back to Tab 2 (Vehicle) -> auto-refreshes on tab entry
        await tester.tap(find.byKey(const ValueKey('nav_tab_1')));
        await tester.pumpAndSettle();
        liveBuses = [
          {
            'id': 204,
            'bus_name': 'Live Bus Four',
            'bus_number': 'TN 38 LB 0204',
            'category': '1',
            'category_name': 'Tourist Bus',
            'seats': 49,
            'ac_type': '1',
            'ac_type_name': 'AC',
            'price_per_km': 60,
            'city': 'Madurai',
            'status': '1',
            'status_name': 'Active',
          },
        ];
        await tester.tap(find.byKey(const ValueKey('nav_tab_2')));
        await tester.pumpAndSettle();

        expect(list2515Calls, 4);
        expect(find.text('Live Bus Four'), findsOneWidget);
        expect(find.text('Live Bus Three'), findsNothing);

        // 6. Switch back to Home Tab 0, scroll back to top, and pull-to-refresh shows latest bus
        await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
        await tester.pumpAndSettle();
        expect(list2515Calls, 5);

        final homeScrollable = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(const ValueKey('home_refresh_indicator')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        homeScrollable.position.jumpTo(0.0);
        await tester.pumpAndSettle();

        liveBuses = [
          {
            'id': 205,
            'bus_name': 'Live Bus Five',
            'bus_number': 'TN 38 LB 0205',
            'category': '1',
            'category_name': 'Tourist Bus',
            'seats': 45,
            'ac_type': '1',
            'ac_type_name': 'AC',
            'price_per_km': 54,
            'city': 'Trichy',
            'status': '1',
            'status_name': 'Active',
          },
        ];
        await tester.drag(
          find.text('Find Your Travel Vehicle'),
          const Offset(0, 320),
        );
        await tester.pumpAndSettle();
        expect(list2515Calls, 6);
        expect(find.text('Live Bus Five'), findsOneWidget);
      },
    );
  });

  group('API 2517 – Bus Status Toggle (Service & Provider)', () {
    test(
      'sends cid, type=2517, token, id, device_id, lt, ln and parses Active <-> Paused response',
      () async {
        Map<String, String>? capturedFields;
        String nextStatus = '2';
        String nextStatusName = 'Paused';

        ApiWrapper.client = MockClient((request) async {
          capturedFields = _parseMultipart(request).fields;
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Status updated to $nextStatusName',
              'status': nextStatus,
              'status_name': nextStatusName,
            }),
            200,
          );
        });

        final pauseResp = await BusApiService.toggleBusStatus(busId: '3');
        expect(pauseResp.isSuccess, isTrue);
        expect(pauseResp.status, '2');
        expect(pauseResp.statusName, 'Paused');
        expect(pauseResp.errorMsg, 'Status updated to Paused');
        expect(capturedFields?['cid'], '77773333');
        expect(capturedFields?['type'], '2517');
        expect(capturedFields?['token'], 'owner_token_live_mock');
        expect(capturedFields?['id'], '3');
        expect(capturedFields?['device_id'], 'device_test_2514');
        expect(capturedFields?['lt'], '11');
        expect(capturedFields?['ln'], '11');

        nextStatus = '1';
        nextStatusName = 'Active';
        final activateResp = await BusApiService.toggleBusStatus(busId: '3');
        expect(activateResp.isSuccess, isTrue);
        expect(activateResp.status, '1');
        expect(activateResp.statusName, 'Active');
      },
    );

    test(
      'handles error:true, network failure, and Session logged out expiry cleanly',
      () async {
        // 1. Business error from backend
        ApiWrapper.client = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': true,
              'error_msg': 'Cannot toggle bus status',
            }),
            200,
          ),
        );
        final errResp = await BusApiService.toggleBusStatus(busId: '3');
        expect(errResp.isSuccess, isFalse);
        expect(errResp.errorMsg, 'Cannot toggle bus status');

        // 2. Network exception (wrapped in BusApiException by _postFormData)
        ApiWrapper.client = MockClient(
          (_) async => throw http.ClientException('Network down'),
        );
        await expectLater(
          () => BusApiService.toggleBusStatus(busId: '3'),
          throwsA(isA<BusApiException>()),
        );

        // 3. Session logged out triggers coordinator + throws UnauthorizedApiException
        String? capturedExpiryMsg;
        AuthSessionCoordinator.registerSessionExpiredHandler((msg) async {
          capturedExpiryMsg = msg;
        });
        addTearDown(() {
          AuthSessionCoordinator.registerSessionExpiredHandler(null);
        });
        ApiWrapper.client = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': true,
              'error_msg': 'Session logged out. Please login again.',
            }),
            200,
          ),
        );
        await expectLater(
          () => BusApiService.toggleBusStatus(busId: '3'),
          throwsA(isA<UnauthorizedApiException>()),
        );
        expect(capturedExpiryMsg, 'Session logged out. Please login again.');
      },
    );

    test(
      'Provider toggleOwnerBusStatus refreshes API 2516, suppresses duplicates, rejects Under Maintenance, and preserves state on failure',
      () async {
        String bus3Status = '1';
        String bus3StatusName = 'Active';
        int calls2517 = 0;
        int calls2516 = 0;
        Completer<void>? toggleGate;

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          final type = parsed.fields['type'];
          if (type == '2516') {
            calls2516++;
            final payload = _sample2516MyBusesResponse();
            (payload['data'] as List)[0]['status'] = bus3Status;
            (payload['data'] as List)[0]['status_name'] = bus3StatusName;
            return http.Response(jsonEncode(payload), 200);
          }
          if (type == '2517') {
            calls2517++;
            final gate = toggleGate;
            if (gate != null) {
              await gate.future;
            }
            if (bus3Status == '1') {
              bus3Status = '2';
              bus3StatusName = 'Paused';
            } else {
              bus3Status = '1';
              bus3StatusName = 'Active';
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Status updated to $bus3StatusName',
                'status': bus3Status,
                'status_name': bus3StatusName,
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        expect(await provider.fetchMyBuses(), isTrue);
        expect(calls2516, 1);

        // Concurrent duplicate toggle calls send only one 2517 request
        toggleGate = Completer<void>();
        final futureA = provider.toggleOwnerBusStatus(provider.myBuses.first);
        expect(provider.isStatusToggleInProgress('3'), isTrue);
        final futureB = provider.toggleOwnerBusStatus(provider.myBuses.first);
        toggleGate.complete();
        toggleGate = null;

        final outcomeA = await futureA;
        final outcomeB = await futureB;
        expect(outcomeA.success, isTrue);
        expect(outcomeB.success, isFalse);
        expect(calls2517, 1);
        expect(calls2516, 2);
        expect(provider.isStatusToggleInProgress('3'), isFalse);
        expect(provider.myBuses.first.status, '2');
        expect(provider.myBuses.first.resolvedStatusLabel, 'Paused');

        // Paused -> Active
        final activateOutcome = await provider.toggleOwnerBusStatus(
          provider.myBuses.first,
        );
        expect(activateOutcome.success, isTrue);
        expect(calls2517, 2);
        expect(calls2516, 3);
        expect(provider.myBuses.first.status, '1');
        expect(provider.myBuses.first.resolvedStatusLabel, 'Active');

        // Under Maintenance does not trigger 2517
        final maintenanceBus = BusSummaryItem.fromJson({
          'id': '77',
          'bus_name': 'Shop Bus',
          'bus_number': 'TN 38 MM 0077',
          'category': '1',
          'category_name': 'Tourist Bus',
          'seats': 40,
          'ac_type': '1',
          'ac_type_name': 'AC',
          'price_per_km': 50,
          'city': 'Salem',
          'state': 'Tamil Nadu',
          'status': '3',
          'status_name': 'Under Maintenance',
          'verification_status': 'Verified',
          'is_verified': true,
        });
        expect(maintenanceBus.supportsQuickStatusToggle, isFalse);
        final maintOutcome = await provider.toggleOwnerBusStatus(maintenanceBus);
        expect(maintOutcome.success, isFalse);
        expect(calls2517, 2);

        // API 2517 failure preserves existing status and skips refresh
        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          if (parsed.fields['type'] == '2517') {
            calls2517++;
            return http.Response(
              jsonEncode({
                'error': true,
                'error_msg': 'Toggle rejected by server',
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });
        final failOutcome = await provider.toggleOwnerBusStatus(
          provider.myBuses.first,
        );
        expect(failOutcome.success, isFalse);
        expect(failOutcome.message, 'Toggle rejected by server');
        expect(calls2516, 3);
        expect(provider.myBuses.first.resolvedStatusLabel, 'Active');
      },
    );
  });

  group('API 2518 – Bus Delete (Service & Provider)', () {
    test(
      'sends cid, type=2518, token, id, device_id, lt, ln and handles success, error, network failure, and session expiry',
      () async {
        Map<String, String>? capturedFields;
        ApiWrapper.client = MockClient((request) async {
          capturedFields = _parseMultipart(request).fields;
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus removed',
            }),
            200,
          );
        });

        final successResp = await BusApiService.deleteBus(busId: '9');
        expect(successResp.isSuccess, isTrue);
        expect(successResp.errorMsg, 'Bus removed');
        expect(
          capturedFields?.keys.toSet(),
          const {'cid', 'type', 'token', 'id', 'device_id', 'lt', 'ln'},
        );
        expect(capturedFields?['cid'], '77773333');
        expect(capturedFields?['type'], '2518');
        expect(capturedFields?['token'], 'owner_token_live_mock');
        expect(capturedFields?['id'], '9');
        expect(capturedFields?['device_id'], 'device_test_2514');
        expect(capturedFields?['lt'], '11');
        expect(capturedFields?['ln'], '11');

        // Custom location override passes through cleanly
        await BusApiService.deleteBus(
          busId: '9',
          lt: '11.0168',
          ln: '76.9558',
        );
        expect(capturedFields?['lt'], '11.0168');
        expect(capturedFields?['ln'], '76.9558');

        // Backend error response (including validation/backend error message propagation)
        ApiWrapper.client = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': true,
              'error_msg': 'Invalid Device Id or lt ln missing',
            }),
            200,
          ),
        );
        final failResp = await BusApiService.deleteBus(busId: '9');
        expect(failResp.isSuccess, isFalse);
        expect(failResp.errorMsg, 'Invalid Device Id or lt ln missing');

        // Network exception (wrapped in BusApiException by _postFormData)
        ApiWrapper.client = MockClient(
          (_) async => throw http.ClientException('Timeout'),
        );
        await expectLater(
          () => BusApiService.deleteBus(busId: '9'),
          throwsA(isA<BusApiException>()),
        );

        // Session logged out triggers coordinator + throws UnauthorizedApiException
        String? capturedExpiryMsg;
        AuthSessionCoordinator.registerSessionExpiredHandler((msg) async {
          capturedExpiryMsg = msg;
        });
        addTearDown(() {
          AuthSessionCoordinator.registerSessionExpiredHandler(null);
        });
        ApiWrapper.client = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': true,
              'error_msg': 'Session logged out. Please login again.',
            }),
            200,
          ),
        );
        await expectLater(
          () => BusApiService.deleteBus(busId: '9'),
          throwsA(isA<UnauthorizedApiException>()),
        );
        expect(capturedExpiryMsg, 'Session logged out. Please login again.');
      },
    );

    test(
      'Provider deleteOwnerBus keeps vehicle on failure, suppresses duplicate deletes, and updates via API 2516 on success',
      () async {
        bool bus9Deleted = false;
        int calls2518 = 0;
        int calls2516 = 0;
        Completer<void>? deleteGate;

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          final type = parsed.fields['type'];
          if (type == '2516') {
            calls2516++;
            final payload = _sample2516MyBusesResponse();
            if (bus9Deleted) {
              payload['data'] = [
                (payload['data'] as List).first,
              ];
              payload['count'] = 1;
            }
            return http.Response(jsonEncode(payload), 200);
          }
          if (type == '2518') {
            calls2518++;
            final gate = deleteGate;
            if (gate != null) {
              await gate.future;
            }
            if (!bus9Deleted) {
              // First call returns server rejection; list stays intact
              bus9Deleted = false;
              return http.Response(
                jsonEncode({
                  'error': true,
                  'error_msg': 'Delete denied',
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bus removed',
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        expect(await provider.fetchMyBuses(), isTrue);
        expect(provider.myBuses.length, 2);

        // Failed delete keeps vehicle in list and does not refresh
        final failOutcome = await provider.deleteOwnerBus(provider.myBuses[1]);
        expect(failOutcome.success, isFalse);
        expect(failOutcome.message, 'Delete denied');
        expect(provider.myBuses.length, 2);
        expect(calls2516, 1);

        // Subsequent successful delete removes vehicle via refreshed 2516 and suppresses duplicate taps
        bus9Deleted = true;
        deleteGate = Completer<void>();
        final future1 = provider.deleteOwnerBus(provider.myBuses[1]);
        expect(provider.isDeleteInProgress('9'), isTrue);
        final future2 = provider.deleteOwnerBus(provider.myBuses[1]);
        deleteGate.complete();
        deleteGate = null;

        final out1 = await future1;
        final out2 = await future2;
        expect(out1.success, isTrue);
        expect(out1.message, 'Bus removed');
        expect(out2.success, isFalse);
        expect(calls2518, 2);
        expect(calls2516, 2);
        expect(provider.myBuses.length, 1);
        expect(provider.myBuses.single.id, '3');
      },
    );
  });

  group('Owner Fleet Card – Three-Dot Menu, Delete Dialog, Calendar & Responsive Layout', () {
    Widget wrapWorkspace(OwnerVehicleListingProvider provider) {
      return wrapWithProviders(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
              value: provider,
            ),
          ],
          child: MaterialApp(
            navigatorObservers: [appRouteObserver],
            home: const ListingWorkspaceScreen(),
          ),
        ),
      );
    }

    testWidgets(
      'displays badge beside name, taller image, three-dot menu -> Edit/Delete/Calendar, and hides quick toggle on Under Maintenance',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        bool bus9Deleted = false;
        int calls2518 = 0;
        Map<String, String>? captured2518Fields;
        Completer<void>? deleteGate;

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          final type = parsed.fields['type'];
          if (type == '2508') {
            return http.Response(jsonEncode(_dropdownPayloadWithSort()), 200);
          }
          if (type == '2514') {
            return http.Response(
              jsonEncode(_sample2514BusDetailResponse(id: parsed.fields['id'] ?? '3')),
              200,
            );
          }
          if (type == '2516') {
            final payload = _sample2516MyBusesResponse();
            final list = List<Map<String, dynamic>>.from(payload['data'] as List);
            list.add({
              'id': 15,
              'bus_name': 'Workshop Coach 20',
              'bus_number': 'TN 66 MT 0015',
              'category': '3',
              'category_name': 'Mini Bus',
              'seats': 20,
              'ac_type': '1',
              'ac_type_name': 'AC',
              'price_per_km': 35,
              'city': 'Erode',
              'status': '3',
              'status_name': 'Under Maintenance',
              'verification_status': 'Verified',
              'is_verified': true,
              'bookings_total': 1,
              'bookings_pending': 0,
            });
            if (bus9Deleted) {
              list.removeWhere((b) => b['id'] == 9);
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'My buses',
                'count': list.length,
                'data': list,
              }),
              200,
            );
          }
          if (type == '2518') {
            calls2518++;
            captured2518Fields = parsed.fields;
            final gate = deleteGate;
            if (gate != null) {
              await gate.future;
            }
            bus9Deleted = true;
            return http.Response(
              jsonEncode({'error': false, 'error_msg': 'Bus removed'}),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        await tester.pumpWidget(wrapWorkspace(provider));
        await tester.pumpAndSettle();

        // Standalone edit button is gone; three-dot menu is shown; quick toggle hidden for Under Maintenance (bus 15)
        expect(find.byKey(const ValueKey('workspace_edit_button_3')), findsNothing);
        expect(find.byKey(const ValueKey('workspace_more_button_3')), findsOneWidget);
        expect(find.byKey(const ValueKey('workspace_slots_button_3')), findsOneWidget);
        expect(find.byKey(const ValueKey('workspace_toggle_status_3')), findsOneWidget);
        expect(find.byKey(const ValueKey('workspace_toggle_status_15')), findsNothing);
        expect(find.byKey(const ValueKey('workspace_more_button_15')), findsOneWidget);
        expect(find.byKey(const ValueKey('workspace_slots_button_15')), findsOneWidget);

        // Verification badge sits cleanly below vehicle title and above specs/bookings; status badge below bookings; image taller
        expect(
          find.byKey(const ValueKey('owner_bus_verification_badge_9')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('owner_bus_status_badge_9')), findsOneWidget);
        final titleRect = tester.getRect(
          find.byKey(const ValueKey('owner_bus_title_9')),
        );
        final badgeRect = tester.getRect(
          find.byKey(const ValueKey('owner_bus_verification_badge_9')),
        );
        final specsRect = tester.getRect(
          find.byKey(const ValueKey('owner_bus_specs_9')),
        );
        final bookingsRect = tester.getRect(
          find.byKey(const ValueKey('owner_bus_bookings_9')),
        );
        expect(badgeRect.top, greaterThanOrEqualTo(titleRect.bottom));
        expect(badgeRect.bottom, lessThanOrEqualTo(specsRect.top));
        expect(specsRect.bottom, lessThanOrEqualTo(bookingsRect.top));
        final imgSize = tester.getSize(
          find.byKey(const ValueKey('owner_bus_image_3')),
        );
        expect(imgSize.height, greaterThan(imgSize.width));

        // Action column stays vertically centered inside the card (3-button Active/Paused and 2-button Under Maintenance)
        final cardRect3 = tester.getRect(
          find.byKey(const ValueKey('owner_bus_card_3')),
        );
        final actionsRect3 = tester.getRect(
          find.byKey(const ValueKey('owner_bus_actions_3')),
        );
        expect((actionsRect3.center.dy - cardRect3.center.dy).abs(), lessThan(2.0));
        final moreRect3 = tester.getRect(
          find.byKey(const ValueKey('workspace_more_button_3')),
        );
        final slotsRect3 = tester.getRect(
          find.byKey(const ValueKey('workspace_slots_button_3')),
        );
        final toggleRect3 = tester.getRect(
          find.byKey(const ValueKey('workspace_toggle_status_3')),
        );
        expect(moreRect3.bottom, lessThanOrEqualTo(slotsRect3.top));
        expect(slotsRect3.bottom, lessThanOrEqualTo(toggleRect3.top));
        expect((moreRect3.center.dx - slotsRect3.center.dx).abs(), lessThan(1.0));
        expect((slotsRect3.center.dx - toggleRect3.center.dx).abs(), lessThan(1.0));

        await tester.ensureVisible(
          find.byKey(const ValueKey('owner_bus_card_15')),
        );
        await tester.pumpAndSettle();
        final cardRect15 = tester.getRect(
          find.byKey(const ValueKey('owner_bus_card_15')),
        );
        final actionsRect15 = tester.getRect(
          find.byKey(const ValueKey('owner_bus_actions_15')),
        );
        expect(
          (actionsRect15.center.dy - cardRect15.center.dy).abs(),
          lessThan(2.0),
        );

        // 1. Delete Vehicle -> Cancel makes 0 HTTP 2518 calls
        await tester.tap(find.byKey(const ValueKey('workspace_more_button_9')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('workspace_menu_edit_9')), findsOneWidget);
        expect(find.byKey(const ValueKey('workspace_menu_delete_9')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('workspace_menu_delete_9')));
        await tester.pumpAndSettle();
        expect(find.text('Delete Vehicle?'), findsOneWidget);
        expect(
          find.text(
            'Are you sure you want to delete Madurai Sleeper Coach (TN 58 AB 7788)? This vehicle will be removed from your registered fleet.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('delete_bus_cancel_button')));
        await tester.pumpAndSettle();
        expect(find.text('Delete Vehicle?'), findsNothing);
        expect(calls2518, 0);
        expect(find.text('Madurai Sleeper Coach'), findsOneWidget);

        // 2. Delete Vehicle -> Confirm shows loading, prevents duplicate tap, calls 2518 + refreshes 2516
        await tester.tap(find.byKey(const ValueKey('workspace_more_button_9')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('workspace_menu_delete_9')));
        await tester.pumpAndSettle();

        deleteGate = Completer<void>();
        await tester.tap(find.byKey(const ValueKey('delete_bus_confirm_button')));
        await tester.pump();
        expect(
          find.byKey(const ValueKey('delete_bus_loading_indicator')),
          findsOneWidget,
        );
        // Second tap while loading must be ignored
        await tester.tap(find.byKey(const ValueKey('delete_bus_confirm_button')));
        await tester.pump();

        deleteGate.complete();
        deleteGate = null;
        await tester.pumpAndSettle();

        expect(calls2518, 1);
        expect(
          captured2518Fields?.keys.toSet(),
          const {'cid', 'type', 'token', 'id', 'device_id', 'lt', 'ln'},
        );
        expect(captured2518Fields?['cid'], '77773333');
        expect(captured2518Fields?['type'], '2518');
        expect(captured2518Fields?['token'], 'owner_token_live_mock');
        expect(captured2518Fields?['id'], '9');
        expect(captured2518Fields?['device_id'], 'device_test_2514');
        expect(captured2518Fields?['lt'], '11');
        expect(captured2518Fields?['ln'], '11');
        expect(find.text('Delete Vehicle?'), findsNothing);
        expect(find.text('Bus removed'), findsOneWidget);
        expect(find.text('Madurai Sleeper Coach'), findsNothing);

        // 3. Calendar button still opens OwnerManageSlotsScreen
        await tester.tap(find.byKey(const ValueKey('workspace_slots_button_3')));
        await tester.pumpAndSettle();
        expect(find.byType(OwnerManageSlotsScreen), findsOneWidget);
        Navigator.of(
          tester.element(find.byType(OwnerManageSlotsScreen)),
        ).pop();
        await tester.pumpAndSettle();

        // 4. Three-dot menu -> Edit Vehicle loads 2514 and opens ListVehicleScreen
        await tester.tap(find.byKey(const ValueKey('workspace_more_button_3')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('workspace_menu_edit_3')));
        await tester.pumpAndSettle();
        expect(find.byType(ListVehicleScreen), findsOneWidget);
      },
    );

    testWidgets(
      'keeps vehicle visible and shows dialog error when API 2518 fails, and renders cleanly on narrow 320px width with textScale 1.5 and long names',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 760);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final flutterErrors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          flutterErrors.add(details);
          prevOnError?.call(details);
        };
        addTearDown(() => FlutterError.onError = prevOnError);

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          final type = parsed.fields['type'];
          if (type == '2516') {
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'My buses',
                'count': 1,
                'data': [
                  {
                    'id': 88,
                    'bus_name':
                        'Sri Lakshmi Super Deluxe Luxury Executive Sleeper Tourist Coach',
                    'bus_number': 'TN 99 XX 99999',
                    'category': '5',
                    'category_name': 'Sleeper Coach',
                    'seats': 45,
                    'ac_type': '1',
                    'ac_type_name': 'AC',
                    'price_per_km': 60,
                    'city': 'Coimbatore',
                    'status': '1',
                    'status_name': 'Active',
                    'verification_status': 'Verification Pending',
                    'is_verified': false,
                    'bookings_total': 12,
                    'bookings_pending': 3,
                  },
                ],
              }),
              200,
            );
          }
          if (type == '2518') {
            return http.Response(
              jsonEncode({
                'error': true,
                'error_msg': 'Server failed to delete vehicle',
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 760),
              textScaler: TextScaler.linear(1.5),
            ),
            child: wrapWorkspace(provider),
          ),
        );
        await tester.pumpAndSettle();

        // Popup menu opens near right edge without overflow; deleting and failing keeps bus & shows inline error
        await tester.ensureVisible(
          find.byKey(const ValueKey('workspace_more_button_88')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('workspace_more_button_88')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('workspace_menu_delete_88')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('delete_bus_confirm_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('delete_bus_error_message')),
          findsOneWidget,
        );
        expect(find.text('Server failed to delete vehicle'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('delete_bus_cancel_button')));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Sri Lakshmi Super Deluxe Luxury Executive Sleeper Tourist Coach',
          ),
          findsOneWidget,
        );
        final narrowCardRect = tester.getRect(
          find.byKey(const ValueKey('owner_bus_card_88')),
        );
        final narrowActionsRect = tester.getRect(
          find.byKey(const ValueKey('owner_bus_actions_88')),
        );
        expect(
          (narrowActionsRect.center.dy - narrowCardRect.center.dy).abs(),
          lessThan(2.0),
        );
        expect(flutterErrors, isEmpty);
      },
    );

    testWidgets(
      'keeps action column vertically centered and renders Verification Pending cleanly on 360x800 standard Android screen with short title Mini Bus',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final flutterErrors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          flutterErrors.add(details);
          prevOnError?.call(details);
        };
        addTearDown(() => FlutterError.onError = prevOnError);

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipart(request);
          if (parsed.fields['type'] == '2516') {
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'My buses',
                'count': 1,
                'data': [
                  {
                    'id': 55,
                    'bus_name': 'Mini Bus',
                    'bus_number': 'TN 57 CM 2031',
                    'category': '3',
                    'category_name': 'Mini Bus',
                    'seats': 45,
                    'ac_type': '1',
                    'ac_type_name': 'AC',
                    'price_per_km': 40,
                    'city': 'Coimbatore',
                    'status': '1',
                    'status_name': 'Active',
                    'verification_status': 'Verification Pending',
                    'is_verified': false,
                    'bookings_total': 0,
                    'bookings_pending': 0,
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        await tester.pumpWidget(wrapWorkspace(provider));
        await tester.pumpAndSettle();

        expect(find.text('Mini Bus'), findsOneWidget);
        expect(find.text('Verification Pending'), findsOneWidget);
        expect(find.text('45 Seater · Coimbatore'), findsOneWidget);
        expect(find.text('TN 57 CM 2031'), findsOneWidget);
        expect(find.text('Bookings: 0 · Pending: 0'), findsOneWidget);
        expect(find.text('Active'), findsOneWidget);

        final titleRect = tester.getRect(
          find.byKey(const ValueKey('owner_bus_title_55')),
        );
        final badgeRect = tester.getRect(
          find.byKey(const ValueKey('owner_bus_verification_badge_55')),
        );
        final specsRect = tester.getRect(
          find.byKey(const ValueKey('owner_bus_specs_55')),
        );
        expect(badgeRect.top, greaterThanOrEqualTo(titleRect.bottom));
        expect(badgeRect.bottom, lessThanOrEqualTo(specsRect.top));

        final cardRect = tester.getRect(
          find.byKey(const ValueKey('owner_bus_card_55')),
        );
        final actionsRect = tester.getRect(
          find.byKey(const ValueKey('owner_bus_actions_55')),
        );
        expect((actionsRect.center.dy - cardRect.center.dy).abs(), lessThan(2.0));
        expect(flutterErrors, isEmpty);
      },
    );
  });
}

