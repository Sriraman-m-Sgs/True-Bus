import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/presentation/widgets/logout_confirmation_dialog.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_session_coordinator.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/bookings/services/booking_api_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_booking_details_screen.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_details_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/contact_details_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/fare_payment_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/payment_screen.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/presentation/my_enquiry_screen.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/app_theme.dart';

import '../../helpers/test_helpers.dart';

Map<String, String> _parseMultipartFields(http.Request request) {
  final contentType = request.headers['content-type'] ??
      request.headers['Content-Type'] ??
      '';
  final match = RegExp(r'boundary=([^;\s]+)').firstMatch(contentType);
  if (match == null) return const <String, String>{};
  final boundary = '--${match.group(1)!}';
  final bodyString = utf8.decode(request.bodyBytes, allowMalformed: true);
  final parts = bodyString.split(boundary);

  final Map<String, String> fields = <String, String>{};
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
    fields[nameMatch.group(1)!] = valueBlock;
  }
  return fields;
}

Map<String, dynamic> _dropdownPayloadWithBookingLists() => {
      'error': false,
      'error_msg': 'All TrueBus dropdowns',
      'list_ids': {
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
        'payment_method': 910,
      },
      'data': {
        'vehicle_category': [
          {'value': '1', 'name': 'Tourist Bus'},
        ],
        'ac_type': [
          {'value': '1', 'name': 'AC'},
        ],
        'trip_type': [
          {'value': '1', 'name': 'Round Trip'},
          {'value': '2', 'name': 'One Way'},
          {'value': '3', 'name': 'Local / Hourly'},
          {'value': '4', 'name': 'Outstation'},
        ],
        'trip_purpose': [
          {'value': '1', 'name': 'Family Trip'},
          {'value': '2', 'name': 'Wedding / Function'},
          {'value': '3', 'name': 'Temple / Devotional'},
          {'value': '4', 'name': 'College / School Tour'},
          {'value': '5', 'name': 'Corporate Outing'},
          {'value': '6', 'name': 'Weekend Getaway'},
        ],
        'booking_for': [
          {'value': '1', 'name': 'Myself'},
          {'value': '2', 'name': 'Family'},
          {'value': '3', 'name': 'Company / Group'},
          {'value': '4', 'name': 'Someone Else'},
        ],
        'alt_relation': [
          {'value': '1', 'name': 'Friend'},
          {'value': '2', 'name': 'Family Member'},
          {'value': '3', 'name': 'Colleague'},
          {'value': '4', 'name': 'Coordinator'},
        ],
        'booking_status': [
          {'value': '1', 'name': 'Pending'},
          {'value': '2', 'name': 'Accepted'},
          {'value': '3', 'name': 'Confirmed'},
          {'value': '4', 'name': 'Rejected'},
          {'value': '5', 'name': 'Cancelled'},
          {'value': '6', 'name': 'Completed'},
        ],
        'payment_method': [
          {'value': '1', 'name': 'UPI'},
          {'value': '2', 'name': 'Card'},
          {'value': '3', 'name': 'Net Banking'},
        ],
      },
    };

Map<String, dynamic> _sample2520DetailJson({String id = '2'}) => {
      'error': false,
      'error_msg': 'Booking details fetched',
      'data': {
        'id': int.tryParse(id) ?? id,
        'booking_code': 'TBK0002',
        'bus_id': 3,
        'bus_name': 'Kovai Express Liner',
        'bus_number': 'TN 57 CM 2031',
        'cover_photo': 'images/card1.png',
        'customer_id': 5,
        'customer_name': 'Sri Raman',
        'customer_mobile': '9876543210',
        'customer_email': 'sri@example.com',
        'owner_id': 14,
        'owner_name': 'Arun Travels',
        'owner_mobile': '9842100001',
        'trip_type': '1',
        'trip_type_name': 'Round Trip',
        'pickup': 'Coimbatore',
        'destination': 'Ooty',
        'depart_date': '2027-01-15',
        'return_date': '2027-01-17',
        'pickup_time': '06:30',
        'passengers': 36,
        'approx_km': '240',
        'purpose': '5',
        'purpose_name': 'Corporate Outing',
        'notes': 'Pickup near RS Puram',
        'total_amount': '18500',
        'advance_amount': '3700',
        'balance_amount': '14800',
        'payment_status': 'unpaid',
        'status': '1',
        'status_name': 'Pending',
      },
    };

void main() {
  setUp(() {
    OwnerListingDropdownConfig.resetToDefaults();
    DeviceInfoService.setTestDeviceId('booking_test_device');
    FlutterSecureStorage.setMockInitialValues({
      'auth_cid': '77773333',
      'auth_f_token': 'customer_token_abc',
      'auth_user_id': '5',
      'auth_cus_type': '2',
      'auth_cus_type_name': 'Customer',
    });
  });

  tearDown(() {
    ApiWrapper.resetClient();
    OwnerListingDropdownConfig.resetToDefaults();
    DeviceInfoService.setTestDeviceId(null);
    FlutterSecureStorage.setMockInitialValues({});
    AuthSessionCoordinator.registerSessionExpiredHandler(null);
  });

  group('API 2519 – Booking Insert / Create', () {
    test(
      'sends exact required & optional multipart params with numeric IDs (905–908), parses TBK0002 & server amounts, handles Owner rejection, backend error, and duplicate taps',
      () async {
        Map<String, String>? capturedFields;
        int calls2519 = 0;
        Completer<void>? inFlightGate;

        ApiWrapper.client = MockClient((request) async {
          expect(request.url, ApiConfig.baseUri);
          final fields = _parseMultipartFields(request);
          final type = fields['type'];
          if (type == '2508') {
            return http.Response(
              jsonEncode(_dropdownPayloadWithBookingLists()),
              200,
            );
          }
          if (type == '2519') {
            calls2519++;
            capturedFields = fields;
            final gate = inFlightGate;
            if (gate != null) await gate.future;
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Booking created successfully',
                'data': {
                  'id': 2,
                  'booking_code': 'TBK0002',
                  'bus_id': 3,
                  'status': '1',
                  'status_name': 'Pending',
                  'payment_status': 'unpaid',
                  'total_amount': '18500',
                  'advance_amount': '3700',
                  'balance_amount': '14800',
                },
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final provider = BookingProvider();
        addTearDown(provider.dispose);
        provider.setVehicleDetails(vehicleId: '3', title: 'Kovai Express Liner');
        provider.setTripType('Round trip');
        provider.setDepartureDate(DateTime(2027, 1, 15));
        provider.setReturnDate(DateTime(2027, 1, 17));
        provider.setPickupTime(const TimeOfDay(hour: 6, minute: 30));
        provider.setTripPurpose('Corporate Team');
        provider.setApproxKm('240');
        provider.saveTripDetails(
          pickupLocation: 'Coimbatore',
          destinationLocation: 'Ooty',
          passengerCount: '36',
          specialRequirements: 'Pickup near RS Puram',
        );
        provider.validateAndSaveContact(
          name: 'Sri Raman',
          phone: '9876543210',
          email: 'sri@example.com',
        );
        provider.setOptionalContactMetadata(
          bookingFor: 'Company / Group',
          whatsappUpdates: true,
          address: '12 DB Road',
          city: 'Coimbatore',
          pincode: '641002',
          altName: 'Karthik',
          altMobile: '9842200002',
          altRelation: 'Colleague',
          company: 'True Travels Corp',
          gstin: '33AAAAA0000A1Z5',
        );

        // Concurrent duplicate submission prevention
        inFlightGate = Completer<void>();
        final futureA = provider.submitBooking();
        final futureB = provider.submitBooking();
        inFlightGate.complete();
        inFlightGate = null;

        final outcomeA = await futureA;
        final outcomeB = await futureB;

        expect(outcomeB.success, isFalse);
        expect(outcomeB.message, contains('already in progress'));
        expect(calls2519, 1);

        expect(outcomeA.success, isTrue);
        expect(outcomeA.response?.bookingId, '2');
        expect(outcomeA.response?.bookingCode, 'TBK0002');
        expect(outcomeA.response?.status, '1');
        expect(outcomeA.response?.resolvedStatusLabel, 'Pending');
        expect(outcomeA.response?.paymentStatus, 'unpaid');
        expect(outcomeA.response?.totalAmount, '18500');
        expect(outcomeA.response?.advanceAmount, '3700');
        expect(outcomeA.response?.balanceAmount, '14800');

        // Verify exact API 2519 fields and numeric list IDs (905–908)
        expect(capturedFields?['cid'], '77773333');
        expect(capturedFields?['type'], '2519');
        expect(capturedFields?['token'], 'customer_token_abc');
        expect(capturedFields?['bus_id'], '3');
        expect(capturedFields?['trip_type'], '1');
        expect(capturedFields?['pickup'], 'Coimbatore');
        expect(capturedFields?['destination'], 'Ooty');
        expect(capturedFields?['depart_date'], '2027-01-15');
        expect(capturedFields?['return_date'], '2027-01-17');
        expect(capturedFields?['passengers'], '36');
        expect(capturedFields?['approx_km'], '240');
        expect(capturedFields?['customer_name'], 'Sri Raman');
        expect(capturedFields?['customer_mobile'], '9876543210');
        expect(capturedFields?['pickup_time'], '06:30');
        expect(capturedFields?['purpose'], '5');
        expect(capturedFields?['notes'], 'Pickup near RS Puram');
        expect(capturedFields?['customer_email'], 'sri@example.com');
        expect(capturedFields?['booking_for'], '3');
        expect(capturedFields?['whatsapp_updates'], '1');
        expect(capturedFields?['address'], '12 DB Road');
        expect(capturedFields?['city'], 'Coimbatore');
        expect(capturedFields?['pincode'], '641002');
        expect(capturedFields?['alt_name'], 'Karthik');
        expect(capturedFields?['alt_mobile'], '9842200002');
        expect(capturedFields?['relation'], '3');
        expect(capturedFields?['company'], 'True Travels Corp');
        expect(capturedFields?['gstin'], '33AAAAA0000A1Z5');
        expect(capturedFields?['device_id'], 'booking_test_device');
        expect(capturedFields?['lt'], BookingApiService.defaultLt);
        expect(capturedFields?['ln'], BookingApiService.defaultLn);

        // Owner token rejection by backend
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'owner_token_xyz',
        });
        ApiWrapper.client = MockClient((request) async {
          final f = _parseMultipartFields(request);
          expect(f['token'], 'owner_token_xyz');
          return http.Response(
            jsonEncode({
              'error': true,
              'error_msg': 'Customer account required',
            }),
            200,
          );
        });
        final ownerRejected = await provider.submitBooking();
        expect(ownerRejected.success, isFalse);
        expect(ownerRejected.message, 'Customer account required');

        // Network error handling
        ApiWrapper.client = MockClient(
          (_) async => throw http.ClientException('Offline'),
        );
        final netErr = await provider.submitBooking();
        expect(netErr.success, isFalse);
        expect(netErr.message, contains('Network error'));

        // Missing approx_km blocks before HTTP
        int callsWhenInvalid = 0;
        ApiWrapper.client = MockClient((_) async {
          callsWhenInvalid++;
          return http.Response('{}', 200);
        });
        provider.setApproxKm('');
        final missingKm = await provider.submitBooking();
        expect(missingKm.success, isFalse);
        expect(callsWhenInvalid, 0);
      },
    );

    testWidgets(
      'Authenticated Customer flow Booking -> Contact -> FarePayment submits API 2519 without PaymentScreen and opens BookingDetailsScreen via API 2520',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final List<String> apiTypes = <String>[];
        ApiWrapper.client = MockClient((request) async {
          final f = _parseMultipartFields(request);
          final t = f['type'] ?? '';
          apiTypes.add(t);
          if (t == '2508') {
            return http.Response(
              jsonEncode(_dropdownPayloadWithBookingLists()),
              200,
            );
          }
          if (t == '2519') {
            expect(f['bus_id'], '3');
            expect(f['approx_km'], '240');
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Booking created',
                'data': {
                  'id': 2,
                  'booking_code': 'TBK0002',
                  'bus_id': 3,
                  'status': '1',
                  'status_name': 'Pending',
                  'payment_status': 'unpaid',
                  'total_amount': '18500',
                  'advance_amount': '3700',
                  'balance_amount': '14800',
                },
              }),
              200,
            );
          }
          if (t == '2521') {
            return http.Response(
              jsonEncode({'error': false, 'count': 1, 'data': []}),
              200,
            );
          }
          if (t == '2520') {
            expect(f['id'], '2');
            return http.Response(jsonEncode(_sample2520DetailJson()), 200);
          }
          return http.Response('{}', 200);
        });

        final vehicle = CustomerVehicleModel(
          vehicleId: '3',
          vehicleName: 'Kovai Express Liner',
          vehicleType: 'Luxury Bus',
          category: 'Bus',
          regNumber: 'TN 57 CM 2031',
          seatingCapacity: 45,
          mfgYear: 2024,
          luggageSpace: 'Yes',
          fuelType: 'Diesel',
          seatingConfiguration: 'Seater',
          seatingLayout: '2+2 Pushback',
          hasAc: true,
          amenities: const ['AC'],
          exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
          serviceAreas: const ['Coimbatore'],
          tripTypes: const ['Round Trip'],
        );

        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: BookingScreen(
                vehicleId: '3',
                vehicle: vehicle,
                vehicleTitle: 'Kovai Express Liner',
                vehicleSpecs: '45 Seater · 2+2 Pushback',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final ctx = tester.element(find.byType(BookingScreen));
        final bookingProvider = Provider.of<BookingProvider>(ctx, listen: false);

        await tester.enterText(
          find.widgetWithText(TextField, 'Enter pickup location'),
          'Coimbatore',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Where are you travelling to?'),
          'Ooty',
        );
        await tester.enterText(find.widgetWithText(TextField, 'e.g. 40'), '36');
        await tester.enterText(
          find.byKey(const ValueKey('booking_approx_km_input')),
          '240',
        );
        bookingProvider.setDepartureDate(DateTime(2027, 1, 15));
        bookingProvider.setReturnDate(DateTime(2027, 1, 17));
        bookingProvider.setPickupTime(const TimeOfDay(hour: 6, minute: 30));
        bookingProvider.setTripPurpose('Corporate Team');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Save and Next'));
        await tester.tap(find.text('Save and Next'));
        await tester.pumpAndSettle();
        expect(find.byType(ContactDetailsScreen), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('contact_name_input')),
          'Sri Raman',
        );
        await tester.enterText(
          find.byKey(const ValueKey('contact_phone_input')),
          '9876543210',
        );
        await tester.tap(find.text('Confirm Booking'));
        await tester.pumpAndSettle();
        expect(find.byType(FarePaymentScreen), findsOneWidget);

        await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Booking'));
        await tester.pumpAndSettle();

        expect(find.byType(PaymentScreen), findsNothing);
        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(find.text('TBK0002'), findsOneWidget);
        expect(find.text('TN 57 CM 2031'), findsOneWidget);
        expect(find.text('₹18500'), findsOneWidget);
        expect(find.text('₹3700'), findsOneWidget);
        expect(find.text('₹14800'), findsOneWidget);
        expect(apiTypes, containsAllInOrder(const ['2508', '2519', '2521', '2520']));
      },
    );
  });

  group('API 2520 – Booking Detail View', () {
    test(
      'supports Customer and Owner tokens, parses all fields, handles invalid booking ID and Booking not found',
      () async {
        String? capturedToken;
        String? capturedId;

        ApiWrapper.client = MockClient((request) async {
          final f = _parseMultipartFields(request);
          expect(f['cid'], '77773333');
          expect(f['type'], '2520');
          capturedToken = f['token'];
          capturedId = f['id'];
          if (f['id'] == '9999') {
            return http.Response(
              jsonEncode({'error': true, 'error_msg': 'Booking not found'}),
              200,
            );
          }
          return http.Response(jsonEncode(_sample2520DetailJson(id: f['id']!)), 200);
        });

        // 1. Customer token
        final custResp = await BookingApiService.fetchBookingDetails(
          bookingId: '2',
        );
        expect(capturedToken, 'customer_token_abc');
        expect(capturedId, '2');
        expect(custResp.isSuccess, isTrue);
        expect(custResp.detail?.bookingCode, 'TBK0002');
        expect(custResp.detail?.busName, 'Kovai Express Liner');
        expect(custResp.detail?.busNumber, 'TN 57 CM 2031');
        expect(custResp.detail?.customerName, 'Sri Raman');
        expect(custResp.detail?.ownerName, 'Arun Travels');
        expect(custResp.detail?.totalAmount, '18500');
        expect(custResp.detail?.advanceAmount, '3700');
        expect(custResp.detail?.balanceAmount, '14800');
        expect(custResp.detail?.resolvedBookingStatus, 'Pending');
        expect(custResp.detail?.resolvedPaymentStatus, 'Unpaid');

        // 2. Owner token
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'owner_token_live',
        });
        final ownerResp = await BookingApiService.fetchBookingDetails(
          bookingId: '2',
        );
        expect(capturedToken, 'owner_token_live');
        expect(ownerResp.isSuccess, isTrue);

        // 3. Backend "Booking not found"
        final notFound = await BookingApiService.fetchBookingDetails(
          bookingId: '9999',
        );
        expect(notFound.isSuccess, isFalse);
        expect(notFound.errorMsg, 'Booking not found');

        // 4. Local/empty booking IDs rejected before HTTP
        await expectLater(
          () => BookingApiService.fetchBookingDetails(bookingId: '0'),
          throwsA(isA<BookingApiException>()),
        );
      },
    );

    testWidgets(
      'OwnerBookingDetailsScreen loads API 2520 with Owner token and shows Booking not found cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'owner_token_live',
        });
        bool returnNotFound = false;
        ApiWrapper.client = MockClient((request) async {
          final f = _parseMultipartFields(request);
          expect(f['type'], '2520');
          expect(f['token'], 'owner_token_live');
          if (returnNotFound) {
            return http.Response(
              jsonEncode({'error': true, 'error_msg': 'Booking not found'}),
              200,
            );
          }
          return http.Response(jsonEncode(_sample2520DetailJson()), 200);
        });

        await tester.pumpWidget(
          wrapWithProviders(
            const MaterialApp(
              home: OwnerBookingDetailsScreen(
                bookingId: '2',
                useRemoteApiDetail: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('owner_booking_detail_live_card')),
          findsOneWidget,
        );
        expect(find.textContaining('TBK0002'), findsOneWidget);
        expect(find.textContaining('Sri Raman'), findsOneWidget);

        returnNotFound = true;
        await tester.pumpWidget(
          wrapWithProviders(
            const MaterialApp(
              home: OwnerBookingDetailsScreen(
                key: ValueKey('not_found_case'),
                bookingId: '9999',
                useRemoteApiDetail: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('owner_booking_detail_error')),
          findsOneWidget,
        );
        expect(find.text('Booking not found'), findsOneWidget);
      },
    );
  });

  group('API 2521 – Customer My Bookings List', () {
    testWidgets(
      'loads Customer bookings (no demo data), supports pull-to-refresh, empty list (Owner token), error+retry, and opens API 2520 Detail by ID',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        String mode = 'populated';
        int calls2521 = 0;
        String? capturedDetailId;

        ApiWrapper.client = MockClient((request) async {
          final f = _parseMultipartFields(request);
          final type = f['type'];
          if (type == '2521') {
            calls2521++;
            if (mode == 'error') {
              return http.Response(
                jsonEncode({
                  'error': true,
                  'error_msg': 'Unable to fetch customer bookings',
                }),
                200,
              );
            }
            if (mode == 'empty') {
              return http.Response(
                jsonEncode({
                  'error': false,
                  'error_msg': 'No bookings',
                  'count': 0,
                  'data': [],
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'My bookings',
                'count': 1,
                'data': [
                  {
                    'id': 2,
                    'booking_code': 'TBK0002',
                    'bus_id': 3,
                    'bus_name': 'Kovai Express Liner',
                    'bus_number': 'TN 57 CM 2031',
                    'cover_photo': 'images/card1.png',
                    'pickup': 'Coimbatore',
                    'destination': 'Ooty',
                    'depart_date': '2027-01-15',
                    'return_date': '2027-01-17',
                    'passengers': 36,
                    'status': '1',
                    'status_name': 'Pending',
                    'payment_status': 'unpaid',
                    'total_amount': '18500',
                  },
                ],
              }),
              200,
            );
          }
          if (type == '2520') {
            capturedDetailId = f['id'];
            return http.Response(jsonEncode(_sample2520DetailJson(id: f['id']!)), 200);
          }
          return http.Response('{}', 200);
        });

        await tester.pumpWidget(
          wrapWithProviders(
            const MaterialApp(home: MyEnquiryScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Demo records must NEVER appear after live load
        expect(find.text('TTB426873'), findsNothing);
        expect(find.text('Kovai Express Liner'), findsOneWidget);
        expect(find.textContaining('TBK0002'), findsOneWidget);
        expect(find.textContaining('TN 57 CM 2031'), findsOneWidget);
        expect(find.text('Coimbatore → Ooty'), findsOneWidget);
        expect(find.text('Pending'), findsOneWidget);
        expect(find.text('(1)'), findsOneWidget);
        expect(find.text('1. Requested'), findsOneWidget);
        expect(find.text('2. Accepted'), findsOneWidget);
        expect(find.text('3. 20% Paid'), findsOneWidget);
        expect(find.text('Est. Total'), findsOneWidget);
        expect(find.text('₹18500'), findsOneWidget);
        expect(find.text('Payment: Unpaid'), findsOneWidget);
        // No fabricated advance/balance when API 2521 omits them, and no fake Cancel CTA
        expect(find.text('Cancel'), findsNothing);
        expect(calls2521, 1);

        // Tap Browse Vehicles navigates to VehicleCatalogScreen when opened standalone
        await tester.tap(
          find.byKey(const ValueKey('my_bookings_browse_vehicles_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VehicleCatalogScreen), findsOneWidget);
        Navigator.of(tester.element(find.byType(VehicleCatalogScreen))).pop();
        await tester.pumpAndSettle();

        // Tap card -> opens BookingDetailsScreen and calls API 2520 with id='2'
        await tester.tap(find.text('View Details'));
        await tester.pumpAndSettle();
        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(capturedDetailId, '2');
        expect(find.text('Arun Travels'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();

        // Error state -> Retry recovers to empty state (Owner token returns empty list)
        mode = 'error';
        await tester.drag(find.text('Kovai Express Liner'), const Offset(0, 300));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('my_bookings_error_state')), findsOneWidget);
        expect(find.text('Unable to fetch customer bookings'), findsOneWidget);

        mode = 'empty';
        await tester.tap(find.byKey(const ValueKey('my_bookings_retry_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('my_bookings_empty_state')), findsOneWidget);
        expect(find.text('No bookings yet'), findsOneWidget);
      },
    );
  });

  group('Regression Fixes – Session Reset, 905–908 Fallback Guard & Role Separation', () {
    test(
      'clearSessionState isolates Customer A vs Customer B booking data and clears BookingProvider draft/detail caches',
      () async {
        String activeCustomer = 'A';
        int calls2521 = 0;

        ApiWrapper.client = MockClient((request) async {
          final f = _parseMultipartFields(request);
          if (f['type'] == '2508') {
            return http.Response(
              jsonEncode(_dropdownPayloadWithBookingLists()),
              200,
            );
          }
          if (f['type'] == '2521') {
            calls2521++;
            if (activeCustomer == 'A') {
              expect(f['token'], 'customer_a_token');
              return http.Response(
                jsonEncode({
                  'error': false,
                  'count': 1,
                  'data': [
                    {
                      'id': 11,
                      'booking_code': 'TBK_CUST_A',
                      'bus_id': 3,
                      'bus_name': 'Account A Coach',
                      'pickup': 'Coimbatore',
                      'destination': 'Ooty',
                      'depart_date': '2027-02-01',
                      'return_date': '2027-02-02',
                      'passengers': 20,
                      'status': '1',
                      'status_name': 'Pending',
                      'payment_status': 'unpaid',
                      'total_amount': '12000',
                    },
                  ],
                }),
                200,
              );
            }
            expect(f['token'], 'customer_b_token');
            return http.Response(
              jsonEncode({
                'error': false,
                'count': 1,
                'data': [
                  {
                    'id': 99,
                    'booking_code': 'TBK_CUST_B',
                    'bus_id': 7,
                    'bus_name': 'Account B Sleeper',
                    'pickup': 'Chennai',
                    'destination': 'Madurai',
                    'depart_date': '2027-03-10',
                    'return_date': '2027-03-12',
                    'passengers': 30,
                    'status': '3',
                    'status_name': 'Confirmed',
                    'payment_status': 'paid',
                    'total_amount': '26000',
                  },
                ],
              }),
              200,
            );
          }
          if (f['type'] == '2519') {
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Booking created',
                'data': {'id': 11, 'booking_code': 'TBK_CUST_A', 'bus_id': 3},
              }),
              200,
            );
          }
          if (f['type'] == '2520') {
            return http.Response(jsonEncode(_sample2520DetailJson(id: '11')), 200);
          }
          return http.Response('{}', 200);
        });

        final enquiryProvider = EnquiryProvider();
        final bookingProvider = BookingProvider();
        addTearDown(bookingProvider.dispose);

        // Customer A session
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'customer_a_token',
          'auth_cus_type': '2',
          'auth_cus_type_name': 'Customer',
        });
        expect(await enquiryProvider.fetchMyBookings(), isTrue);
        expect(enquiryProvider.hasLoadedRemoteBookings, isTrue);
        expect(enquiryProvider.trips.map((e) => e.bookingCode), ['TBK_CUST_A']);

        bookingProvider.setVehicleDetails(vehicleId: '3', title: 'Account A Coach');
        bookingProvider.setDepartureDate(DateTime(2027, 2, 1));
        bookingProvider.setReturnDate(DateTime(2027, 2, 2));
        bookingProvider.setApproxKm('180');
        bookingProvider.saveTripDetails(
          pickupLocation: 'Coimbatore',
          destinationLocation: 'Ooty',
          passengerCount: '20',
          specialRequirements: 'Customer A note',
        );
        bookingProvider.validateAndSaveContact(
          name: 'Customer A',
          phone: '9876543210',
        );
        final created = await bookingProvider.submitBooking();
        expect(created.success, isTrue);
        await bookingProvider.loadBookingDetail(bookingId: '11');
        expect(bookingProvider.lastCreatedBooking?.bookingCode, 'TBK_CUST_A');
        expect(bookingProvider.loadedBookingDetail, isNotNull);

        // Logout / session reset before Customer B logs in
        enquiryProvider.clearSessionState();
        bookingProvider.clearSessionState();

        expect(enquiryProvider.hasLoadedRemoteBookings, isFalse);
        expect(enquiryProvider.trips.any((t) => t.bookingCode == 'TBK_CUST_A'), isFalse);
        expect(bookingProvider.vehicleId, isNull);
        expect(bookingProvider.pickupLocation, isEmpty);
        expect(bookingProvider.approxKm, isEmpty);
        expect(bookingProvider.contactName, isEmpty);
        expect(bookingProvider.lastCreatedBooking, isNull);
        expect(bookingProvider.loadedBookingDetail, isNull);

        // Customer B logs in and fetches 2521 without forceRefresh
        activeCustomer = 'B';
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'customer_b_token',
          'auth_cus_type': '2',
          'auth_cus_type_name': 'Customer',
        });
        expect(await enquiryProvider.fetchMyBookings(), isTrue);
        expect(calls2521, 2);
        expect(enquiryProvider.trips.map((e) => e.bookingCode), ['TBK_CUST_B']);
      },
    );

    testWidgets(
      'LogoutConfirmationDialog resets EnquiryProvider and BookingProvider state on confirmed logout',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        ApiWrapper.client = MockClient((request) async {
          final f = _parseMultipartFields(request);
          if (f['type'] == '2521') {
            return http.Response(
              jsonEncode({
                'error': false,
                'count': 1,
                'data': [
                  {
                    'id': 5,
                    'booking_code': 'TBK_LOGOUT',
                    'bus_id': 3,
                    'bus_name': 'Logout Test Coach',
                    'pickup': 'Coimbatore',
                    'destination': 'Kodaikanal',
                    'depart_date': '2027-04-01',
                    'return_date': '2027-04-02',
                    'passengers': 18,
                    'status': '1',
                    'status_name': 'Pending',
                    'payment_status': 'unpaid',
                    'total_amount': '15000',
                  },
                ],
              }),
              200,
            );
          }
          if (f['type'] == '2502') {
            return http.Response(
              jsonEncode({'error': false, 'error_msg': 'Logged out successfully'}),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final enquiryProvider = EnquiryProvider();
        final bookingProvider = BookingProvider();
        await enquiryProvider.fetchMyBookings();
        expect(enquiryProvider.hasLoadedRemoteBookings, isTrue);

        bookingProvider.setVehicleDetails(vehicleId: '3', title: 'Logout Coach');
        bookingProvider.setApproxKm('210');
        bookingProvider.validateAndSaveContact(
          name: 'Previous User',
          phone: '9876543210',
        );

        await tester.pumpWidget(
          wrapWithProviders(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<EnquiryProvider>.value(
                  value: enquiryProvider,
                ),
                ChangeNotifierProvider<BookingProvider>.value(
                  value: bookingProvider,
                ),
              ],
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: Scaffold(
                  body: Builder(
                    builder: (ctx) => ElevatedButton(
                      onPressed: () => showLogoutConfirmationDialog(ctx),
                      child: const Text('Open Logout'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Logout'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('confirm_logout_button')));
        await tester.pumpAndSettle();

        expect(enquiryProvider.hasLoadedRemoteBookings, isFalse);
        expect(enquiryProvider.trips.any((t) => t.bookingCode == 'TBK_LOGOUT'), isFalse);
        expect(bookingProvider.vehicleId, isNull);
        expect(bookingProvider.approxKm, isEmpty);
        expect(bookingProvider.contactName, isEmpty);
      },
    );

    test(
      'Booking dropdown lists 905–908 do not send hardcoded fallback IDs when API 2508 fails',
      () async {
        OwnerListingDropdownConfig.resetToDefaults();
        expect(OwnerListingDropdownConfig.resolveTripTypeId('Round trip'), isNull);
        expect(
          OwnerListingDropdownConfig.resolveTripPurposeId('Corporate Team'),
          isNull,
        );
        expect(
          OwnerListingDropdownConfig.resolveBookingForId('Company / Group'),
          isNull,
        );
        expect(OwnerListingDropdownConfig.resolveAltRelationId('Colleague'), isNull);

        int calls2519 = 0;
        ApiWrapper.client = MockClient((request) async {
          final f = _parseMultipartFields(request);
          if (f['type'] == '2508') {
            return http.Response('Server Error', 500);
          }
          if (f['type'] == '2519') {
            calls2519++;
          }
          return http.Response('{}', 200);
        });

        final provider = BookingProvider();
        addTearDown(provider.dispose);
        provider.setVehicleDetails(vehicleId: '3', title: 'Test Bus');
        provider.setDepartureDate(DateTime(2027, 5, 1));
        provider.setReturnDate(DateTime(2027, 5, 2));
        provider.setApproxKm('120');
        provider.saveTripDetails(
          pickupLocation: 'Coimbatore',
          destinationLocation: 'Ooty',
          passengerCount: '25',
          specialRequirements: '',
        );
        provider.validateAndSaveContact(name: 'Sri Raman', phone: '9876543210');

        final outcome = await provider.submitBooking();
        expect(outcome.success, isFalse);
        expect(outcome.message, contains('trip type ID'));
        expect(calls2519, 0);
      },
    );

    test(
      'Owner token rejected by Customer-only APIs 2519/2521 does not trigger logout, while genuine token expiry does',
      () async {
        int sessionExpiredCalls = 0;
        AuthSessionCoordinator.registerSessionExpiredHandler((_) async {
          sessionExpiredCalls++;
        });

        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'owner_valid_token',
          'auth_cus_type': '1',
          'auth_cus_type_name': 'Owner',
        });

        // 1. Owner calling API 2519 with backend "Unauthorized: Customer account required"
        ApiWrapper.client = MockClient((request) async {
          final f = _parseMultipartFields(request);
          if (f['type'] == '2508') {
            return http.Response(
              jsonEncode(_dropdownPayloadWithBookingLists()),
              200,
            );
          }
          if (f['type'] == '2519') {
            return http.Response(
              jsonEncode({
                'error': true,
                'error_msg': 'Unauthorized: Customer account required',
              }),
              200,
            );
          }
          if (f['type'] == '2521') {
            return http.Response(
              jsonEncode({
                'error': true,
                'error_msg': 'Unauthorized',
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final bookingProvider = BookingProvider();
        addTearDown(bookingProvider.dispose);
        bookingProvider.setVehicleDetails(vehicleId: '3', title: 'Test Bus');
        bookingProvider.setDepartureDate(DateTime(2027, 5, 1));
        bookingProvider.setReturnDate(DateTime(2027, 5, 2));
        bookingProvider.setApproxKm('120');
        bookingProvider.saveTripDetails(
          pickupLocation: 'Coimbatore',
          destinationLocation: 'Ooty',
          passengerCount: '25',
          specialRequirements: '',
        );
        bookingProvider.validateAndSaveContact(name: 'Owner User', phone: '9876543210');

        final roleRejected2519 = await bookingProvider.submitBooking();
        expect(roleRejected2519.success, isFalse);
        expect(roleRejected2519.unauthorized, isFalse);
        expect(roleRejected2519.message, 'Unauthorized: Customer account required');
        expect(sessionExpiredCalls, 0);

        // 2. Owner calling API 2521 with generic "Unauthorized" or HTTP 403 preserves Owner session
        final listResp = await BookingApiService.fetchCustomerBookings();
        expect(listResp.isSuccess, isFalse);
        expect(listResp.errorMsg, 'Unauthorized');
        expect(sessionExpiredCalls, 0);

        ApiWrapper.client = MockClient((_) async => http.Response('Forbidden', 403));
        await expectLater(
          () => BookingApiService.fetchCustomerBookings(),
          throwsA(
            isA<BookingApiException>().having(
              (e) => e.message,
              'message',
              contains('Customer accounts only'),
            ),
          ),
        );
        expect(sessionExpiredCalls, 0);

        // 3. Genuine token expiry ("Session logged out. Please login again.") DOES trigger logout
        ApiWrapper.client = MockClient((_) async {
          return http.Response(
            jsonEncode({
              'error': true,
              'error_msg': 'Session logged out. Please login again.',
            }),
            200,
          );
        });
        await expectLater(
          () => BookingApiService.fetchCustomerBookings(),
          throwsA(isA<UnauthorizedApiException>()),
        );
        expect(sessionExpiredCalls, 1);
      },
    );
  });

  group('3-Step Website Booking UI & Navigation Preservation', () {
    testWidgets(
      'displays 3-step progress pills across Steps 1–3, preserves fields when navigating Back, shows Step 3 Review summaries, and submits API 2519',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        Map<String, String>? captured2519;
        ApiWrapper.client = MockClient((request) async {
          final f = _parseMultipartFields(request);
          if (f['type'] == '2508') {
            return http.Response(
              jsonEncode(_dropdownPayloadWithBookingLists()),
              200,
            );
          }
          if (f['type'] == '2519') {
            captured2519 = f;
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Booking created',
                'data': {
                  'id': 42,
                  'booking_code': 'TBK0042',
                  'bus_id': 3,
                  'status': '1',
                  'status_name': 'Pending',
                  'payment_status': 'unpaid',
                  'total_amount': '13250',
                  'advance_amount': '2650',
                  'balance_amount': '10600',
                },
              }),
              200,
            );
          }
          if (f['type'] == '2521') {
            return http.Response(
              jsonEncode({'error': false, 'count': 0, 'data': []}),
              200,
            );
          }
          if (f['type'] == '2520') {
            return http.Response(jsonEncode(_sample2520DetailJson(id: '42')), 200);
          }
          return http.Response('{}', 200);
        });

        final vehicle = CustomerVehicleModel(
          vehicleId: '3',
          vehicleName: 'Mini Bus',
          vehicleType: 'Tourist Bus',
          category: 'Bus',
          regNumber: 'TN 57 CM 2031',
          seatingCapacity: 45,
          mfgYear: 2024,
          luggageSpace: 'Yes',
          fuelType: 'Diesel',
          seatingConfiguration: 'Seater',
          seatingLayout: '2+2 Pushback',
          hasAc: true,
          amenities: const ['AC'],
          priceText: '₹53 / km',
          exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
          serviceAreas: const ['Coimbatore'],
          tripTypes: const ['Round Trip'],
        );

        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: BookingScreen(
                vehicleId: '3',
                vehicle: vehicle,
                vehicleTitle: 'Mini Bus',
                vehicleSpecs: 'Tourist Bus · 45 Seats · AC',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Step 1 pills & rate visible
        expect(find.byKey(const ValueKey('booking_step_pill_1')), findsOneWidget);
        expect(find.byKey(const ValueKey('booking_step_pill_2')), findsOneWidget);
        expect(find.byKey(const ValueKey('booking_step_pill_3')), findsOneWidget);
        expect(find.text('1. Trip Details'), findsOneWidget);
        expect(find.text('2. Contact Details'), findsOneWidget);
        expect(find.text('3. Review & Confirm'), findsOneWidget);
        expect(find.text('₹53 / km'), findsWidgets);

        final bookingProvider = Provider.of<BookingProvider>(
          tester.element(find.byType(BookingScreen)),
          listen: false,
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Enter pickup location'),
          'Coimbatore',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Where are you travelling to?'),
          'Tirunelveli',
        );
        await tester.enterText(find.widgetWithText(TextField, 'e.g. 40'), '35');
        await tester.enterText(
          find.byKey(const ValueKey('booking_approx_km_input')),
          '250',
        );
        final futureDepart = DateTime.now().add(const Duration(days: 2));
        final futureReturn = futureDepart.add(const Duration(days: 2));
        bookingProvider.setDepartureDate(futureDepart);
        bookingProvider.setReturnDate(futureReturn);
        bookingProvider.setPickupTime(const TimeOfDay(hour: 10, minute: 0));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Save and Next'));
        await tester.tap(find.text('Save and Next'));
        await tester.pumpAndSettle();
        expect(find.byType(ContactDetailsScreen), findsOneWidget);

        // Step 2: Fill mandatory + optional website fields
        await tester.tap(find.byKey(const ValueKey('contact_booking_for_container')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Myself').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('contact_name_input')),
          'Sri Raman',
        );
        await tester.enterText(
          find.byKey(const ValueKey('contact_phone_input')),
          '8608205304',
        );
        await tester.enterText(
          find.byKey(const ValueKey('contact_address_input')),
          '22 B, Sri Krishna Nagar',
        );
        await tester.enterText(
          find.byKey(const ValueKey('contact_city_input')),
          'Coimbatore',
        );
        await tester.enterText(
          find.byKey(const ValueKey('contact_pincode_input')),
          '641103',
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('contact_whatsapp_checkbox')),
        );
        await tester.tap(find.byKey(const ValueKey('contact_whatsapp_checkbox')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Confirm Booking'));
        await tester.pumpAndSettle();
        expect(find.byType(FarePaymentScreen), findsOneWidget);

        // Step 3: Verify Trip Summary & Contact Summary cards + policy caption
        expect(find.byKey(const ValueKey('review_trip_summary_card')), findsOneWidget);
        expect(find.byKey(const ValueKey('review_contact_summary_card')), findsOneWidget);
        expect(find.text('Trip Summary'), findsOneWidget);
        expect(find.text('Contact Summary'), findsOneWidget);
        expect(find.text('Coimbatore → Tirunelveli'), findsOneWidget);
        expect(find.text('Sri Raman'), findsOneWidget);
        expect(find.text('+91 8608205304'), findsOneWidget);
        expect(
          find.textContaining('20% advance'),
          findsWidgets,
        );

        // Navigate Back from Step 3 -> Step 2 -> Step 1 and verify entered data persists
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(ContactDetailsScreen), findsOneWidget);
        expect(find.text('Sri Raman'), findsOneWidget);
        expect(find.text('8608205304'), findsOneWidget);
        expect(find.text('22 B, Sri Krishna Nagar'), findsOneWidget);

        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(BookingScreen), findsOneWidget);
        expect(find.text('Coimbatore'), findsOneWidget);
        expect(find.text('Tirunelveli'), findsOneWidget);
        expect(find.text('250'), findsOneWidget);

        // Proceed forward again and submit API 2519
        await tester.ensureVisible(find.text('Save and Next'));
        await tester.tap(find.text('Save and Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm Booking'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Booking'));
        await tester.pumpAndSettle();

        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(captured2519?['type'], '2519');
        expect(captured2519?['bus_id'], '3');
        expect(captured2519?['booking_for'], '1');
        expect(captured2519?['address'], '22 B, Sri Krishna Nagar');
        expect(captured2519?['city'], 'Coimbatore');
        expect(captured2519?['pincode'], '641103');
        expect(captured2519?['whatsapp_updates'], '1');
      },
    );
  });

  group('API 2524 & 2525 – Customer Cancel & 20% Advance Payment Integration', () {
    test(
      'API 2524 sends cid, type=2524, Customer token, actual ID, blocks Owner token, and prevents duplicate requests',
      () async {
        DeviceInfoService.setTestDeviceId('dev_cancel_2524');
        final capturedRequests = <Map<String, String>>[];
        final gate = Completer<void>();

        ApiWrapper.client = MockClient((request) async {
          final fields = _parseMultipartFields(request);
          capturedRequests.add(fields);
          await gate.future;
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Booking cancelled',
              'status': '5',
              'status_name': 'Cancelled',
            }),
            200,
          );
        });

        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          FlutterSecureStorage.setMockInitialValues({});
        });

        // Owner session must NEVER be sent to API 2524
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'owner_token_forbidden',
          'auth_cus_type': '1',
          'auth_cus_type_name': 'Owner',
        });
        await expectLater(
          () => BookingApiService.cancelCustomerBooking(bookingId: '501'),
          throwsA(isA<BookingApiException>()),
        );
        expect(capturedRequests, isEmpty);

        // Customer session succeeds & provider prevents duplicate in-flight calls
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'customer_token_valid',
          'auth_cus_type': '2',
          'auth_cus_type_name': 'Customer',
        });
        final provider = BookingProvider();
        addTearDown(provider.dispose);

        final firstFuture = provider.cancelCustomerBooking(bookingId: '501');
        expect(provider.isCancellingBooking, isTrue);

        final duplicateOutcome =
            await provider.cancelCustomerBooking(bookingId: '501');
        expect(duplicateOutcome.success, isFalse);

        gate.complete();
        final firstOutcome = await firstFuture;
        expect(firstOutcome.success, isTrue);
        expect(capturedRequests, hasLength(1));
        expect(firstOutcome.message, 'Booking cancelled');
        expect(firstOutcome.cancelResponse?.status, '5');
        expect(firstOutcome.cancelResponse?.resolvedStatusLabel, 'Cancelled');
        expect(capturedRequests.single['cid'], '77773333');
        expect(capturedRequests.single['type'], '2524');
        expect(capturedRequests.single['token'], 'customer_token_valid');
        expect(capturedRequests.single['id'], '501');
        expect(provider.isCancellingBooking, isFalse);
      },
    );

    test(
      'API 2525 maps payment methods UPI/Card/Net Banking to 1/2/3 via API 2508 list 910, blocks Owner token, handles Pending rejection, and prevents duplicate payments',
      () async {
        DeviceInfoService.setTestDeviceId('dev_pay_2525');
        OwnerListingDropdownConfig.resetToDefaults();
        final capturedRequests = <Map<String, String>>[];
        Completer<void>? paymentGate;
        bool rejectPending = false;

        ApiWrapper.client = MockClient((request) async {
          final fields = _parseMultipartFields(request);
          capturedRequests.add(fields);
          if (fields['type'] == '2508') {
            return http.Response(
              jsonEncode(_dropdownPayloadWithBookingLists()),
              200,
            );
          }
          final gate = paymentGate;
          if (gate != null && !gate.isCompleted) {
            await gate.future;
          }
          if (rejectPending) {
            return http.Response(
              jsonEncode({
                'error': true,
                'error_msg':
                    'Advance payment is allowed only after owner accepts the request.',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': '20% advance paid',
              'status': '3',
              'status_name': 'Confirmed',
              'payment_status': 'advance_paid',
              'payment_method': fields['payment_method'],
              'advance_amount': '3180',
              'balance_amount': '12720',
            }),
            200,
          );
        });

        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          OwnerListingDropdownConfig.resetToDefaults();
          FlutterSecureStorage.setMockInitialValues({});
        });

        // Owner session must NEVER be sent to API 2525
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'owner_token_forbidden',
          'auth_cus_type': '1',
          'auth_cus_type_name': 'Owner',
        });
        await expectLater(
          () => BookingApiService.markAdvancePaid(
            bookingId: '601',
            paymentMethod: 'UPI',
          ),
          throwsA(isA<BookingApiException>()),
        );
        expect(capturedRequests, isEmpty);

        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'customer_token_pay',
          'auth_cus_type': '2',
          'auth_cus_type_name': 'Customer',
        });
        final provider = BookingProvider();
        addTearDown(provider.dispose);

        // Verify numeric IDs 1, 2, 3 via API 2508 list 910
        final upiOutcome = await provider.payAdvanceBooking(
          bookingId: '601',
          paymentMethod: 'UPI',
        );
        final cardOutcome = await provider.payAdvanceBooking(
          bookingId: '602',
          paymentMethod: 'Card',
        );
        final nbOutcome = await provider.payAdvanceBooking(
          bookingId: '603',
          paymentMethod: 'Net Banking',
        );
        expect(upiOutcome.success, isTrue);
        expect(cardOutcome.success, isTrue);
        expect(nbOutcome.success, isTrue);

        final payCalls = capturedRequests
            .where((r) => r['type'] == '2525')
            .toList(growable: false);
        expect(payCalls, hasLength(3));
        expect(payCalls[0]['payment_method'], '1');
        expect(payCalls[0]['id'], '601');
        expect(payCalls[0]['token'], 'customer_token_pay');
        expect(payCalls[1]['payment_method'], '2');
        expect(payCalls[2]['payment_method'], '3');

        // Pending booking rejection surfaces exact backend message
        rejectPending = true;
        final pendingReject = await provider.payAdvanceBooking(
          bookingId: '604',
          paymentMethod: 'UPI',
        );
        expect(pendingReject.success, isFalse);
        expect(
          pendingReject.message,
          'Advance payment is allowed only after owner accepts the request.',
        );
        rejectPending = false;

        // Duplicate payment prevention
        paymentGate = Completer<void>();
        final inFlight = provider.payAdvanceBooking(
          bookingId: '605',
          paymentMethod: 'Card',
        );
        expect(provider.isPayingAdvance, isTrue);
        final dupPay = await provider.payAdvanceBooking(
          bookingId: '605',
          paymentMethod: 'Card',
        );
        expect(dupPay.success, isFalse);
        paymentGate.complete();
        expect((await inFlight).success, isTrue);
        expect(
          capturedRequests.where((r) => r['id'] == '605'),
          hasLength(1),
        );
      },
    );

    testWidgets(
      'MyEnquiryScreen -> BookingDetailsScreen shows unavailable payment notice without calling API 2525 and cancels Pending & Confirmed bookings via API 2524 refreshing APIs 2520 and 2521',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'customer_tok_flow',
          'auth_cus_type': '2',
          'auth_cus_type_name': 'Customer',
        });
        DeviceInfoService.setTestDeviceId('dev_customer_e2e');
        OwnerListingDropdownConfig.resetToDefaults();

        bool cancelledConfirmedOnServer = false;
        bool cancelledPendingOnServer = false;
        int calls2520 = 0;
        int calls2521 = 0;
        int calls2524 = 0;
        int calls2525 = 0;

        ApiWrapper.client = MockClient((request) async {
          final fields = _parseMultipartFields(request);
          final type = fields['type'];
          if (type == '2508') {
            return http.Response(
              jsonEncode(_dropdownPayloadWithBookingLists()),
              200,
            );
          }
          if (type == '2521') {
            calls2521++;
            return http.Response(
              jsonEncode({
                'error': false,
                'count': 3,
                'data': [
                  {
                    'id': 701,
                    'booking_code': 'TBK0701',
                    'bus_id': 3,
                    'bus_name': 'Kovai Express Liner',
                    'bus_number': 'TN 57 CM 2031',
                    'pickup': 'Coimbatore',
                    'destination': 'Ooty',
                    'depart_date': '2027-02-10',
                    'return_date': '2027-02-12',
                    'passengers': 30,
                    'approx_km': '180',
                    'total_amount': '15900',
                    'advance_amount': '3180',
                    'balance_amount': '15900',
                    'payment_status': 'unpaid',
                    'status': '2',
                    'status_name': 'Accepted',
                  },
                  {
                    'id': 702,
                    'booking_code': 'TBK0702',
                    'bus_id': 4,
                    'bus_name': 'Madurai Sleeper Coach',
                    'bus_number': 'TN 58 XY 7788',
                    'pickup': 'Madurai',
                    'destination': 'Kodaikanal',
                    'depart_date': '2027-03-01',
                    'return_date': '2027-03-02',
                    'passengers': 22,
                    'approx_km': '120',
                    'total_amount': '12000',
                    'advance_amount': '2400',
                    'balance_amount': '12000',
                    'payment_status': 'unpaid',
                    'status': cancelledPendingOnServer ? '5' : '1',
                    'status_name':
                        cancelledPendingOnServer ? 'Cancelled' : 'Pending',
                  },
                  {
                    'id': 703,
                    'booking_code': 'TBK0703',
                    'bus_id': 5,
                    'bus_name': 'Nilgiri Volvo',
                    'bus_number': 'TN 43 AB 5500',
                    'pickup': 'Chennai',
                    'destination': 'Yercaud',
                    'depart_date': '2027-04-01',
                    'return_date': '2027-04-03',
                    'passengers': 40,
                    'approx_km': '350',
                    'total_amount': '22000',
                    'advance_amount': '4400',
                    'balance_amount': '17600',
                    'payment_status': 'advance_paid',
                    'status': cancelledConfirmedOnServer ? '5' : '3',
                    'status_name':
                        cancelledConfirmedOnServer ? 'Cancelled' : 'Confirmed',
                  },
                ],
              }),
              200,
            );
          }
          if (type == '2520') {
            calls2520++;
            if (fields['id'] == '702') {
              return http.Response(
                jsonEncode({
                  'error': false,
                  'data': {
                    'id': 702,
                    'booking_code': 'TBK0702',
                    'bus_id': 4,
                    'bus_name': 'Madurai Sleeper Coach',
                    'bus_number': 'TN 58 XY 7788',
                    'pickup': 'Madurai',
                    'destination': 'Kodaikanal',
                    'depart_date': '2027-03-01',
                    'return_date': '2027-03-02',
                    'passengers': 22,
                    'approx_km': '120',
                    'total_amount': '12000',
                    'advance_amount': '2400',
                    'balance_amount': '12000',
                    'payment_status': 'unpaid',
                    'status': cancelledPendingOnServer ? '5' : '1',
                    'status_name':
                        cancelledPendingOnServer ? 'Cancelled' : 'Pending',
                  },
                }),
                200,
              );
            }
            if (fields['id'] == '703') {
              return http.Response(
                jsonEncode({
                  'error': false,
                  'data': {
                    'id': 703,
                    'booking_code': 'TBK0703',
                    'bus_id': 5,
                    'bus_name': 'Nilgiri Volvo',
                    'bus_number': 'TN 43 AB 5500',
                    'pickup': 'Chennai',
                    'destination': 'Yercaud',
                    'depart_date': '2027-04-01',
                    'return_date': '2027-04-03',
                    'passengers': 40,
                    'approx_km': '350',
                    'total_amount': '22000',
                    'advance_amount': '4400',
                    'balance_amount': '17600',
                    'payment_status': 'advance_paid',
                    'status': cancelledConfirmedOnServer ? '5' : '3',
                    'status_name':
                        cancelledConfirmedOnServer ? 'Cancelled' : 'Confirmed',
                  },
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'data': {
                  'id': 701,
                  'booking_code': 'TBK0701',
                  'bus_id': 3,
                  'bus_name': 'Kovai Express Liner',
                  'bus_number': 'TN 57 CM 2031',
                  'pickup': 'Coimbatore',
                  'destination': 'Ooty',
                  'depart_date': '2027-02-10',
                  'return_date': '2027-02-12',
                  'passengers': 30,
                  'approx_km': '180',
                  'total_amount': '15900',
                  'advance_amount': '3180',
                  'balance_amount': '15900',
                  'payment_status': 'unpaid',
                  'status': '2',
                  'status_name': 'Accepted',
                },
              }),
              200,
            );
          }
          if (type == '2524') {
            calls2524++;
            if (fields['id'] == '703') {
              cancelledConfirmedOnServer = true;
            } else {
              cancelledPendingOnServer = true;
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Booking cancelled',
                'status': '5',
                'status_name': 'Cancelled',
              }),
              200,
            );
          }
          if (type == '2525') {
            calls2525++;
          }
          return http.Response('{}', 200);
        });

        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          OwnerListingDropdownConfig.resetToDefaults();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          FlutterSecureStorage.setMockInitialValues({});
        });

        await tester.pumpWidget(
          wrapWithProviders(const MaterialApp(home: MyEnquiryScreen())),
        );
        await tester.pumpAndSettle();

        expect(calls2521, 1);
        expect(find.textContaining('TBK0701'), findsOneWidget);

        // 1. Accepted booking 701 -> opening Pay 20% Advance shows unavailable message and NEVER calls API 2525
        await tester.ensureVisible(find.text('View Details').first);
        await tester.tap(find.text('View Details').first);
        await tester.pumpAndSettle();

        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(calls2520, 1);

        final payBtn =
            find.byKey(const ValueKey('booking_detail_pay_advance_button'));
        await tester.ensureVisible(payBtn);
        await tester.tap(payBtn);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Online payment is currently unavailable. Please try again later.',
          ),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const ValueKey('close_advance_payment_sheet_button')),
        );
        await tester.pumpAndSettle();

        expect(calls2525, 0);
        expect(find.text('Accepted'), findsAtLeastNWidgets(1));
        expect(find.text('Unpaid'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();
        expect(find.byType(MyEnquiryScreen), findsOneWidget);

        // 2. Cancel Pending booking 702 via API 2524 -> refreshes 2520 & 2521
        await tester.ensureVisible(find.text('View Details').at(1));
        await tester.tap(find.text('View Details').at(1));
        await tester.pumpAndSettle();

        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(calls2520, 2);

        final pendingCancelBtn =
            find.byKey(const ValueKey('booking_detail_cancel_button'));
        await tester.ensureVisible(pendingCancelBtn);
        await tester.tap(pendingCancelBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Change in travel plans'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('cancel_reason_continue_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('confirm_cancel_booking_button')),
        );
        await tester.pumpAndSettle();

        expect(calls2524, 1);
        expect(calls2520, 3);
        expect(calls2521, 2);
        expect(find.text('Cancelled'), findsAtLeastNWidgets(1));
        expect(pendingCancelBtn, findsNothing);

        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();
        expect(find.byType(MyEnquiryScreen), findsOneWidget);

        // 3. Cancel Confirmed booking 703 via API 2524 -> refreshes 2520 & 2521
        await tester.ensureVisible(find.text('View Details').at(2));
        await tester.tap(find.text('View Details').at(2));
        await tester.pumpAndSettle();

        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(calls2520, 4);

        final confirmedCancelBtn =
            find.byKey(const ValueKey('booking_detail_cancel_button'));
        expect(confirmedCancelBtn, findsOneWidget);
        await tester.ensureVisible(confirmedCancelBtn);
        await tester.tap(confirmedCancelBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Found another vehicle'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('cancel_reason_continue_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('confirm_cancel_booking_button')),
        );
        await tester.pumpAndSettle();

        expect(calls2524, 2);
        expect(calls2520, 5);
        expect(calls2521, 3);
        expect(find.text('Cancelled'), findsAtLeastNWidgets(1));
        expect(confirmedCancelBtn, findsNothing);
      },
    );
  });

  group('Post-Booking Back Navigation to My Bookings & App Signature Verification', () {
    testWidgets(
      'App-bar back after new booking on HomeScreen switches to Tab 1 MyEnquiryScreen, refreshes API 2521, never returns to completed form, and preserves normal back from My Bookings',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(480, 1000);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'cust_nav_tok_01',
          'auth_cus_type': '2',
          'auth_cus_type_name': 'Customer',
        });
        DeviceInfoService.setTestDeviceId('dev_post_booking_appbar');
        OwnerListingDropdownConfig.resetToDefaults();

        bool bookingCreatedOnServer = false;
        int calls2521 = 0;
        Map<String, String>? captured2519;

        ApiWrapper.client = MockClient((request) async {
          final fields = _parseMultipartFields(request);
          final type = fields['type'];
          if (type == '2508') {
            return http.Response(
              jsonEncode(_dropdownPayloadWithBookingLists()),
              200,
            );
          }
          if (type == '2515') {
            return http.Response(
              jsonEncode({
                'error': false,
                'count': 1,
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
                    'status': '1',
                  },
                ],
              }),
              200,
            );
          }
          if (type == '2519') {
            captured2519 = fields;
            bookingCreatedOnServer = true;
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Booking created',
                'data': {
                  'id': 911,
                  'booking_code': 'TBK_BACK_01',
                  'bus_id': 3,
                  'total_amount': '13250',
                  'advance_amount': '2650',
                  'balance_amount': '10600',
                  'payment_status': 'unpaid',
                  'status': '1',
                  'status_name': 'Pending',
                },
              }),
              200,
            );
          }
          if (type == '2520') {
            return http.Response(
              jsonEncode({
                'error': false,
                'data': {
                  'id': 911,
                  'booking_code': 'TBK_BACK_01',
                  'bus_id': 3,
                  'bus_name': 'Kovai Express Liner',
                  'bus_number': 'TN 57 CM 2031',
                  'pickup': 'Coimbatore',
                  'destination': 'Tirunelveli',
                  'depart_date': '2027-04-10',
                  'return_date': '2027-04-12',
                  'passengers': 25,
                  'approx_km': '250',
                  'total_amount': '13250',
                  'advance_amount': '2650',
                  'balance_amount': '10600',
                  'payment_status': 'unpaid',
                  'status': '1',
                  'status_name': 'Pending',
                },
              }),
              200,
            );
          }
          if (type == '2521') {
            calls2521++;
            return http.Response(
              jsonEncode({
                'error': false,
                'count': bookingCreatedOnServer ? 1 : 0,
                'data': bookingCreatedOnServer
                    ? [
                        {
                          'id': 911,
                          'booking_code': 'TBK_BACK_01',
                          'bus_id': 3,
                          'bus_name': 'Kovai Express Liner',
                          'bus_number': 'TN 57 CM 2031',
                          'pickup': 'Coimbatore',
                          'destination': 'Tirunelveli',
                          'depart_date': '2027-04-10',
                          'return_date': '2027-04-12',
                          'passengers': 25,
                          'approx_km': '250',
                          'total_amount': '13250',
                          'advance_amount': '2650',
                          'balance_amount': '10600',
                          'payment_status': 'unpaid',
                          'status': '1',
                          'status_name': 'Pending',
                        },
                      ]
                    : const [],
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          OwnerListingDropdownConfig.resetToDefaults();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          FlutterSecureStorage.setMockInitialValues({});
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

        final homeContext = tester.element(find.byType(HomeScreen));
        final homeProv = Provider.of<TravellerHomeProvider>(
          homeContext,
          listen: false,
        );
        final bookingProv = Provider.of<BookingProvider>(
          homeContext,
          listen: false,
        );

        // Push booking flow from HomeScreen context
        Navigator.of(tester.element(find.byType(HomeScreen))).push(
          MaterialPageRoute<void>(
            builder: (_) => const BookingScreen(
              vehicleId: '3',
              vehicleTitle: 'Kovai Express Liner',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final depart = DateTime.now().add(const Duration(days: 5));
        await tester.enterText(
          find.widgetWithText(TextField, 'Enter pickup location'),
          'Coimbatore',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Where are you travelling to?'),
          'Tirunelveli',
        );
        await tester.enterText(find.widgetWithText(TextField, 'e.g. 40'), '25');
        await tester.enterText(
          find.byKey(const ValueKey('booking_approx_km_input')),
          '250',
        );
        bookingProv.setDepartureDate(depart);
        bookingProv.setReturnDate(depart.add(const Duration(days: 2)));
        bookingProv.setPickupTime(const TimeOfDay(hour: 9, minute: 0));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Save and Next'));
        await tester.tap(find.text('Save and Next'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('contact_name_input')),
          'Sri Raman',
        );
        await tester.enterText(
          find.byKey(const ValueKey('contact_phone_input')),
          '8608205304',
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('contact_whatsapp_checkbox')),
        );
        await tester.tap(
          find.byKey(const ValueKey('contact_whatsapp_checkbox')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm Booking'));
        await tester.pumpAndSettle();

        expect(find.byType(FarePaymentScreen), findsOneWidget);
        await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Booking'));
        await tester.pumpAndSettle();

        // Newly created BookingDetailsScreen opened with returnToMyBookingsOnBack=true
        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        final detailsWidget = tester.widget<BookingDetailsScreen>(
          find.byType(BookingDetailsScreen),
        );
        expect(detailsWidget.returnToMyBookingsOnBack, isTrue);
        expect(find.text('TBK_BACK_01'), findsOneWidget);

        // API 2519 must not send app_signature or fabricated notification tokens
        expect(captured2519?['type'], '2519');
        expect(captured2519?['whatsapp_updates'], '1');
        expect(captured2519?.containsKey('app_signature'), isFalse);
        expect(captured2519?.containsKey('fcm_token'), isFalse);

        // Press App-bar Back button -> returns to HomeScreen Tab 1 (MyEnquiryScreen)
        final calls2521BeforeBack = calls2521;
        await tester.tap(find.byKey(const ValueKey('booking_details_back_button')));
        await tester.pumpAndSettle();

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(homeProv.currentNavIndex, 1);
        expect(find.byType(MyEnquiryScreen), findsOneWidget);
        expect(find.byType(BookingDetailsScreen), findsNothing);
        expect(find.byType(FarePaymentScreen), findsNothing);
        expect(find.byType(ContactDetailsScreen), findsNothing);
        expect(find.byType(BookingScreen), findsNothing);
        expect(calls2521, greaterThan(calls2521BeforeBack));
        expect(find.textContaining('TBK_BACK_01'), findsOneWidget);

        // Re-opening BookingDetailsScreen from My Bookings keeps returnToMyBookingsOnBack=false & normal back
        await tester.ensureVisible(find.text('View Details').first);
        await tester.tap(find.text('View Details').first);
        await tester.pumpAndSettle();
        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(
          tester
              .widget<BookingDetailsScreen>(find.byType(BookingDetailsScreen))
              .returnToMyBookingsOnBack,
          isFalse,
        );
        await tester.tap(find.byKey(const ValueKey('booking_details_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(homeProv.currentNavIndex, 1);
        expect(find.byType(MyEnquiryScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Android system back (handlePopRoute) from post-booking BookingDetailsScreen navigates directly to MyEnquiryScreen, refreshes API 2521, avoids duplicate MyEnquiryScreen, and preserves Login API 2500 app_signature',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(480, 1000);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'cust_nav_tok_02',
          'auth_cus_type': '2',
          'auth_cus_type_name': 'Customer',
        });
        DeviceInfoService.setTestDeviceId('dev_post_booking_sysback');
        OwnerListingDropdownConfig.resetToDefaults();

        int calls2521 = 0;
        Map<String, String>? captured2500;

        ApiWrapper.client = MockClient((request) async {
          final fields = _parseMultipartFields(request);
          final type = fields['type'];
          if (type == '2500') {
            captured2500 = fields;
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Allow to next page',
                'user_id': 9001,
                'cid': '77773333',
                'otp': '123456',
                'mobile': '8608205304',
                'f_token': 'login_tok_sig',
                'app_signature': ApiConfig.appSignature,
              }),
              200,
            );
          }
          if (type == '2508') {
            return http.Response(
              jsonEncode(_dropdownPayloadWithBookingLists()),
              200,
            );
          }
          if (type == '2519') {
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Booking created',
                'data': {
                  'id': 912,
                  'booking_code': 'TBK_SYS_02',
                  'bus_id': 3,
                  'total_amount': '13250',
                  'advance_amount': '2650',
                  'balance_amount': '10600',
                  'payment_status': 'unpaid',
                  'status': '1',
                  'status_name': 'Pending',
                },
              }),
              200,
            );
          }
          if (type == '2520') {
            return http.Response(
              jsonEncode({
                'error': false,
                'data': {
                  'id': 912,
                  'booking_code': 'TBK_SYS_02',
                  'bus_id': 3,
                  'bus_name': 'Kovai Express Liner',
                  'bus_number': 'TN 57 CM 2031',
                  'pickup': 'Coimbatore',
                  'destination': 'Ooty',
                  'depart_date': '2027-04-10',
                  'return_date': '2027-04-12',
                  'passengers': 25,
                  'approx_km': '250',
                  'total_amount': '13250',
                  'advance_amount': '2650',
                  'balance_amount': '10600',
                  'payment_status': 'unpaid',
                  'status': '1',
                  'status_name': 'Pending',
                },
              }),
              200,
            );
          }
          if (type == '2521') {
            calls2521++;
            return http.Response(
              jsonEncode({
                'error': false,
                'count': 1,
                'data': [
                  {
                    'id': 912,
                    'booking_code': 'TBK_SYS_02',
                    'bus_id': 3,
                    'bus_name': 'Kovai Express Liner',
                    'bus_number': 'TN 57 CM 2031',
                    'pickup': 'Coimbatore',
                    'destination': 'Ooty',
                    'depart_date': '2027-04-10',
                    'return_date': '2027-04-12',
                    'passengers': 25,
                    'approx_km': '250',
                    'total_amount': '13250',
                    'advance_amount': '2650',
                    'balance_amount': '10600',
                    'payment_status': 'unpaid',
                    'status': '1',
                    'status_name': 'Pending',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          OwnerListingDropdownConfig.resetToDefaults();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          FlutterSecureStorage.setMockInitialValues({});
        });

        // Verify Login API 2500 continues sending ApiConfig.appSignature intact
        await AuthApiService.loginWithMobile(mobile: '8608205304');
        expect(captured2500?['type'], '2500');
        expect(captured2500?['app_signature'], ApiConfig.appSignature);

        // Standalone BookingScreen flow (no HomeScreen host underneath)
        final bookingProv = BookingProvider();
        final enquiryProv = EnquiryProvider();
        addTearDown(bookingProv.dispose);
        addTearDown(enquiryProv.dispose);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<BookingProvider>.value(value: bookingProv),
              ChangeNotifierProvider<EnquiryProvider>.value(value: enquiryProv),
              ChangeNotifierProvider<TravellerHomeProvider>(
                create: (_) => TravellerHomeProvider(),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const BookingScreen(
                vehicleId: '3',
                vehicleTitle: 'Kovai Express Liner',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final depart = DateTime.now().add(const Duration(days: 6));
        await tester.enterText(
          find.widgetWithText(TextField, 'Enter pickup location'),
          'Coimbatore',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Where are you travelling to?'),
          'Ooty',
        );
        await tester.enterText(find.widgetWithText(TextField, 'e.g. 40'), '25');
        await tester.enterText(
          find.byKey(const ValueKey('booking_approx_km_input')),
          '250',
        );
        bookingProv.setDepartureDate(depart);
        bookingProv.setReturnDate(depart.add(const Duration(days: 2)));
        bookingProv.setPickupTime(const TimeOfDay(hour: 8, minute: 30));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Save and Next'));
        await tester.tap(find.text('Save and Next'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('contact_name_input')),
          'Sri Raman',
        );
        await tester.enterText(
          find.byKey(const ValueKey('contact_phone_input')),
          '8608205304',
        );
        await tester.tap(find.text('Confirm Booking'));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Booking'));
        await tester.pumpAndSettle();
        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(find.text('TBK_SYS_02'), findsOneWidget);

        // Trigger Android system back -> lands cleanly on single MyEnquiryScreen, refreshes API 2521
        final calls2521BeforeBack = calls2521;
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.byType(MyEnquiryScreen), findsOneWidget);
        expect(find.byType(BookingDetailsScreen), findsNothing);
        expect(find.byType(FarePaymentScreen), findsNothing);
        expect(find.byType(ContactDetailsScreen), findsNothing);
        expect(find.byType(BookingScreen), findsNothing);
        expect(calls2521, greaterThan(calls2521BeforeBack));
        expect(find.textContaining('TBK_SYS_02'), findsOneWidget);
      },
    );
  });

  group('Booking Cancellation Schema, Filter Categories & Provider Validation', () {
    test(
      'CustomerBookingItem.resolvedCategory separates Upcoming (1,2,3), Completed (6), and Cancelled (4,5)',
      () {
        CustomerBookingItem makeItem(String status, String statusName) {
          return CustomerBookingItem.fromJson({
            'id': 1,
            'booking_code': 'TBK01',
            'bus_id': 2,
            'bus_name': 'Kovai Liner',
            'status': status,
            'status_name': statusName,
          });
        }

        expect(makeItem('1', 'Pending').resolvedCategory, 'Upcoming');
        expect(makeItem('2', 'Accepted').resolvedCategory, 'Upcoming');
        expect(makeItem('3', 'Confirmed').resolvedCategory, 'Upcoming');
        expect(makeItem('6', 'Completed').resolvedCategory, 'Completed');
        expect(makeItem('5', 'Cancelled').resolvedCategory, 'Cancelled');
        expect(makeItem('4', 'Rejected').resolvedCategory, 'Cancelled');
        expect(makeItem('', 'Declined').resolvedCategory, 'Cancelled');
      },
    );

    test(
      'BookingCancellation.maybeFromMap parses backend fields without fabricating absent values and resolves reason rules',
      () {
        expect(
          BookingCancellation.maybeFromMap({
            'id': 10,
            'status': '5',
            'status_name': 'Cancelled',
          }),
          isNull,
        );

        final parsed = BookingCancellation.maybeFromMap({
          'id': 11,
          'status': '4',
          'cancelled_by': '1',
          'cancellation_reason': 'Schedule conflict',
          'cancelled_at': '2026-12-31 15:20:00',
        });
        expect(parsed, isNotNull);
        expect(parsed!.cancelledBy, 'Owner');
        expect(parsed.cancellationReason, 'Schedule conflict');
        expect(parsed.cancelledAt, '2026-12-31 15:20:00');

        expect(
          BookingCancellationReasons.resolveReason(
            selectedReason: 'Other',
            customReason: '   ',
          ),
          isNull,
        );
        expect(
          BookingCancellationReasons.resolveReason(
            selectedReason: 'Other',
            customReason: '  Family emergency  ',
          ),
          'Family emergency',
        );
      },
    );

    test(
      'BookingProvider.cancelCustomerBooking rejects whitespace-only reason without calling API 2524',
      () async {
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'cust_tok',
          'auth_cus_type': '2',
          'auth_cus_type_name': 'Customer',
        });
        addTearDown(() => FlutterSecureStorage.setMockInitialValues({}));

        int apiCalls = 0;
        ApiWrapper.client = MockClient((_) async {
          apiCalls++;
          return http.Response('{"error": false}', 200);
        });
        addTearDown(ApiWrapper.resetClient);

        final provider = BookingProvider();
        addTearDown(provider.dispose);

        final outcome = await provider.cancelCustomerBooking(
          bookingId: '501',
          reason: '   ',
        );
        expect(outcome.success, isFalse);
        expect(outcome.message, 'Please provide a cancellation reason.');
        expect(apiCalls, 0);
      },
    );
  });
}

