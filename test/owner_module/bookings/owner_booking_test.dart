import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/bookings/services/booking_api_service.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_booking_details_screen.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_bookings_screen.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import '../../helpers/test_helpers.dart';

Map<String, dynamic> _sampleOwnerBookingsPayload({
  String? filterStatus,
  List<Map<String, dynamic>>? overrideItems,
  Map<String, dynamic>? overrideCounts,
}) {
  final allItems = overrideItems ??
      <Map<String, dynamic>>[
        {
          'id': 42,
          'booking_code': 'TBK0042',
          'bus_id': 3,
          'bus_name': 'Kovai Express Liner',
          'bus_number': 'TN 57 CM 2031',
          'category_name': 'Tourist Bus',
          'seats': 45,
          'ac_type_name': 'AC',
          'customer_name': 'Sri Raman',
          'customer_mobile': '9876543210',
          'customer_email': 'sri@example.com',
          'alt_name': 'Karthik',
          'alt_mobile': '9842200002',
          'relation_name': 'Colleague',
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
          'total_amount': '18500',
          'advance_amount': '3700',
          'balance_amount': '14800',
          'payment_status': 'unpaid',
          'status': '1',
          'status_name': 'Pending',
        },
        {
          'id': 43,
          'booking_code': 'TBK0043',
          'bus_id': 4,
          'bus_name': 'Nilgiri Cruiser',
          'bus_number': 'TN 38 AZ 9988',
          'seats': 17,
          'customer_name': 'Anitha',
          'customer_mobile': '9842112345',
          'pickup': 'Madurai',
          'destination': 'Kodaikanal',
          'depart_date': '2027-02-10',
          'return_date': '2027-02-10',
          'pickup_time': '07:00',
          'passengers': 14,
          'approx_km': '180',
          'total_amount': '12000',
          'advance_amount': '2400',
          'balance_amount': '9600',
          'payment_status': 'unpaid',
          'status': '2',
          'status_name': 'Accepted',
        },
        {
          'id': 44,
          'booking_code': 'TBK0044',
          'bus_id': 5,
          'bus_name': 'Metro Executive',
          'bus_number': 'TN 09 BB 1100',
          'is_verified': 1,
          'seats': 32,
          'customer_name': 'Vikram',
          'customer_mobile': '9003011223',
          'pickup': 'Chennai',
          'destination': 'Pondicherry',
          'depart_date': '2027-03-01',
          'return_date': '2027-03-02',
          'passengers': 28,
          'approx_km': '310',
          'total_amount': '22000',
          'advance_amount': '4400',
          'balance_amount': '17600',
          'payment_status': 'advance_paid',
          'payment_method': 'UPI',
          'status': '3',
          'status_name': 'Confirmed',
        },
      ];

  final List<Map<String, dynamic>> filtered =
      (filterStatus == null || filterStatus == '0')
          ? allItems
          : allItems
              .where((e) => e['status'].toString() == filterStatus)
              .toList();

  return {
    'error': false,
    'error_msg': 'Owner bookings fetched',
    'count': filtered.length,
    'counts': overrideCounts ??
        {
          'all': allItems.length,
          'pending': 1,
          'accepted': 1,
          'confirmed': 1,
          'rejected': 0,
          'cancelled': 0,
          'completed': 0,
        },
    'data': filtered,
  };
}

void main() {
  setUp(() {
    DeviceInfoService.setTestDeviceId('owner_booking_test_dev');
    FlutterSecureStorage.setMockInitialValues({
      'auth_cid': '77773333',
      'auth_f_token': 'owner_token_live',
      'auth_cus_type': '1',
      'auth_cus_type_name': 'Owner',
    });
  });

  tearDown(() {
    ApiWrapper.resetClient();
    DeviceInfoService.setTestDeviceId(null);
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('API 2522 & 2523 – Service & Model Integration', () {
    test(
      'fetchOwnerBookings sends cid, type=2522, Owner token, status and parses counts + items',
      () async {
        final capturedRequests = <Map<String, String>>[];
        ApiWrapper.client = MockClient((request) async {
          final fields = parseRequestFields(request);
          capturedRequests.add(fields);
          return http.Response(
            jsonEncode(_sampleOwnerBookingsPayload(filterStatus: fields['status'])),
            200,
          );
        });

        final allResp = await BookingApiService.fetchOwnerBookings();
        expect(capturedRequests.first['cid'], '77773333');
        expect(capturedRequests.first['type'], '2522');
        expect(capturedRequests.first['token'], 'owner_token_live');
        expect(capturedRequests.first['status'], '0');
        expect(allResp.error, isFalse);
        expect(allResp.data, hasLength(3));
        expect(allResp.counts.all, 3);
        expect(allResp.counts.pending, 1);
        expect(allResp.counts.accepted, 1);
        expect(allResp.counts.confirmed, 1);

        final pendingResp = await BookingApiService.fetchOwnerBookings(status: '1');
        expect(capturedRequests[1]['status'], '1');
        expect(pendingResp.data, hasLength(1));
        expect(pendingResp.data.first.displayBookingRef, 'TBK0042');
      },
    );

    test(
      'submitOwnerBookingDecision sends exact params for accept & reject and surfaces backend overlap error',
      () async {
        final captured = <Map<String, String>>[];
        String mode = 'accept_ok';
        ApiWrapper.client = MockClient((request) async {
          final fields = parseRequestFields(request);
          captured.add(fields);
          if (mode == 'overlap') {
            return http.Response(
              jsonEncode({
                'error': true,
                'error_msg': 'Vehicle has overlapping confirmed dates for this period.',
              }),
              200,
            );
          }
          if (fields['decision'] == 'reject') {
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Booking rejected successfully',
                'data': {
                  'id': 42,
                  'status': '4',
                  'status_name': 'Rejected',
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Booking accepted successfully',
              'data': {
                'id': 42,
                'status': '2',
                'status_name': 'Accepted',
              },
            }),
            200,
          );
        });

        final acceptResp = await BookingApiService.submitOwnerBookingDecision(
          bookingId: '42',
          decision: 'accept',
        );
        expect(captured[0]['cid'], '77773333');
        expect(captured[0]['type'], '2523');
        expect(captured[0]['token'], 'owner_token_live');
        expect(captured[0]['id'], '42');
        expect(captured[0]['decision'], 'accept');
        expect(acceptResp.error, isFalse);
        expect(acceptResp.status, '2');

        final rejectResp = await BookingApiService.submitOwnerBookingDecision(
          bookingId: '42',
          decision: 'reject',
        );
        expect(captured[1]['decision'], 'reject');
        expect(rejectResp.error, isFalse);
        expect(rejectResp.status, '4');

        mode = 'overlap';
        final overlapResp = await BookingApiService.submitOwnerBookingDecision(
          bookingId: '42',
          decision: 'accept',
        );
        expect(overlapResp.error, isTrue);
        expect(
          overlapResp.errorMsg,
          'Vehicle has overlapping confirmed dates for this period.',
        );
      },
    );
  });

  group('OwnerBookingsScreen – Website Redesign & API 2522 Flows', () {
    testWidgets(
      'displays loading indicator, API 2522 filter tabs with counts, real booking cards, empty, error+retry, and pull-to-refresh',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        String mode = 'populated';
        final requestedStatuses = <String>[];
        final gate = Completer<void>();

        ApiWrapper.client = MockClient((request) async {
          final fields = parseRequestFields(request);
          if (fields['type'] == '2522') {
            requestedStatuses.add(fields['status'] ?? '');
            if (mode == 'delayed') {
              await gate.future;
            }
            if (mode == 'error') {
              return http.Response(
                jsonEncode({
                  'error': true,
                  'error_msg': 'Failed to load owner requests',
                }),
                200,
              );
            }
            if (mode == 'empty') {
              return http.Response(
                jsonEncode(_sampleOwnerBookingsPayload(overrideItems: const [])),
                200,
              );
            }
            return http.Response(
              jsonEncode(
                _sampleOwnerBookingsPayload(filterStatus: fields['status']),
              ),
              200,
            );
          }
          return http.Response(jsonEncode({'error': false}), 200);
        });

        mode = 'delayed';
        await tester.pumpWidget(
          wrapWithProviders(const MaterialApp(home: OwnerBookingsScreen())),
        );
        await tester.pump();
        expect(find.byKey(const ValueKey('owner_bookings_loading')), findsOneWidget);

        mode = 'populated';
        gate.complete();
        await tester.pumpAndSettle();

        expect(find.text('Booking Requests'), findsOneWidget);
        expect(find.byKey(const ValueKey('owner_booking_filter_0')), findsOneWidget);
        expect(find.byKey(const ValueKey('owner_booking_filter_1')), findsOneWidget);
        expect(find.byKey(const ValueKey('owner_booking_filter_2')), findsOneWidget);
        expect(find.byKey(const ValueKey('owner_booking_filter_3')), findsOneWidget);
        expect(find.byKey(const ValueKey('owner_booking_filter_4')), findsOneWidget);
        expect(find.byKey(const ValueKey('owner_booking_filter_5')), findsOneWidget);
        expect(find.byKey(const ValueKey('owner_booking_filter_6')), findsOneWidget);

        expect(find.text('TBK0042'), findsOneWidget);
        expect(find.text('Kovai Express Liner'), findsOneWidget);
        expect(find.text('TN 57 CM 2031'), findsOneWidget);
        expect(find.textContaining('Sri Raman'), findsOneWidget);
        expect(find.text('₹18500'), findsOneWidget);
        expect(find.text('₹3700'), findsOneWidget);

        // No hardcoded old mock cards
        expect(find.text('Rajesh Kumar'), findsNothing);
        expect(find.text('Pending Review'), findsNothing);

        // Tap Pending tab -> sends API 2522 with status=1 and filters
        await tester.tap(find.byKey(const ValueKey('owner_booking_filter_1')));
        await tester.pumpAndSettle();
        expect(requestedStatuses.last, '1');
        expect(find.text('TBK0042'), findsOneWidget);
        expect(find.text('TBK0043'), findsNothing);

        // Tap Rejected tab -> empty state
        final rejectedTab =
            find.byKey(const ValueKey('owner_booking_filter_4'));
        await tester.ensureVisible(rejectedTab);
        await tester.tap(rejectedTab);
        await tester.pumpAndSettle();
        expect(requestedStatuses.last, '4');
        expect(find.byKey(const ValueKey('owner_bookings_empty')), findsOneWidget);

        // Trigger Error -> displays Retry -> Retry recovers
        mode = 'error';
        final allTab = find.byKey(const ValueKey('owner_booking_filter_0'));
        await tester.ensureVisible(allTab);
        await tester.tap(allTab);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('owner_bookings_error')), findsOneWidget);
        expect(find.text('Failed to load owner requests'), findsOneWidget);

        mode = 'populated';
        await tester.tap(find.byKey(const ValueKey('owner_bookings_retry_button')));
        await tester.pumpAndSettle();
        expect(find.text('TBK0042'), findsOneWidget);

        // Pull-to-refresh re-queries API 2522
        final beforeCount = requestedStatuses.length;
        await tester.drag(find.text('TBK0042'), const Offset(0, 300));
        await tester.pumpAndSettle();
        expect(requestedStatuses.length, greaterThan(beforeCount));
      },
    );
  });

  group('OwnerBookingDetailsScreen – Sections A-E & API 2523 Decisions', () {
    testWidgets(
      'Pending booking navigates from list, renders Sections A-E without invented content, handles date conflict error without optimistic update, then accepts and refreshes API 2522',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        bool conflictOnAccept = true;
        bool acceptedOnBackend = false;
        int listFetchCount = 0;
        final List<Map<String, String>> decisionCalls = [];

        ApiWrapper.client = MockClient((request) async {
          final fields = parseRequestFields(request);
          final type = fields['type'];
          if (type == '2522') {
            listFetchCount++;
            final currentStatus = acceptedOnBackend ? '2' : '1';
            final currentStatusName = acceptedOnBackend ? 'Accepted' : 'Pending';
            final payload = _sampleOwnerBookingsPayload(
              overrideItems: [
                {
                  ...(_sampleOwnerBookingsPayload()['data'] as List).first
                      as Map<String, dynamic>,
                  'status': currentStatus,
                  'status_name': currentStatusName,
                },
              ],
              overrideCounts: {
                'all': 1,
                'pending': acceptedOnBackend ? 0 : 1,
                'accepted': acceptedOnBackend ? 1 : 0,
                'confirmed': 0,
                'rejected': 0,
                'cancelled': 0,
                'completed': 0,
              },
            );
            return http.Response(jsonEncode(payload), 200);
          }
          if (type == '2520') {
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Booking details fetched',
                'data': {
                  ...(_sampleOwnerBookingsPayload()['data'] as List).first
                      as Map<String, dynamic>,
                  'status': acceptedOnBackend ? '2' : '1',
                  'status_name': acceptedOnBackend ? 'Accepted' : 'Pending',
                },
              }),
              200,
            );
          }
          if (type == '2523') {
            decisionCalls.add(fields);
            if (conflictOnAccept) {
              return http.Response(
                jsonEncode({
                  'error': true,
                  'error_msg': 'Vehicle already booked for overlapping dates',
                }),
                200,
              );
            }
            acceptedOnBackend = true;
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Booking request accepted',
                'data': {
                  'id': 42,
                  'status': '2',
                  'status_name': 'Accepted',
                },
              }),
              200,
            );
          }
          return http.Response(jsonEncode({'error': false}), 200);
        });

        await tester.pumpWidget(
          wrapWithProviders(const MaterialApp(home: OwnerBookingsScreen())),
        );
        await tester.pumpAndSettle();
        final initialListFetches = listFetchCount;

        // Open Pending card
        await tester.tap(find.byKey(const ValueKey('owner_booking_card_42')));
        await tester.pumpAndSettle();
        expect(find.byType(OwnerBookingDetailsScreen), findsOneWidget);

        // Verify Sections A–E with backend fields and zero fake content
        expect(
          find.byKey(const ValueKey('owner_section_vehicle_summary')),
          findsOneWidget,
        );
        expect(find.text('Kovai Express Liner'), findsOneWidget);
        expect(find.text('TN 57 CM 2031'), findsOneWidget);
        expect(find.text('45 Seats'), findsAtLeastNWidgets(1));
        expect(find.text('Verified Vehicle'), findsNothing);
        expect(find.text('Assigned & Verified'), findsNothing);

        expect(
          find.byKey(const ValueKey('owner_section_route_blueprint')),
          findsOneWidget,
        );
        expect(find.text('Coimbatore'), findsOneWidget);
        expect(find.text('Ooty'), findsOneWidget);
        expect(find.text('240 km'), findsOneWidget);
        expect(find.textContaining('Hairpin Bends'), findsNothing);

        expect(
          find.byKey(const ValueKey('owner_section_trip_information')),
          findsOneWidget,
        );
        expect(find.text('Round Trip'), findsOneWidget);
        expect(find.text('36 Passengers'), findsOneWidget);
        expect(find.text('Corporate Outing'), findsOneWidget);

        expect(
          find.byKey(const ValueKey('owner_section_traveller_details')),
          findsOneWidget,
        );
        expect(find.text('Sri Raman'), findsOneWidget);
        expect(find.text('9876543210'), findsOneWidget);
        expect(find.text('sri@example.com'), findsOneWidget);
        expect(find.textContaining('Karthik'), findsOneWidget);

        expect(
          find.byKey(const ValueKey('owner_section_payment_summary')),
          findsOneWidget,
        );
        expect(find.text('₹18500'), findsOneWidget);
        expect(find.text('₹3700'), findsOneWidget);
        expect(find.text('₹14800'), findsOneWidget);
        expect(find.textContaining('Escrow'), findsNothing);

        // Sticky bottom Accept & Decline visible for Pending (1)
        final acceptBtn =
            find.byKey(const ValueKey('owner_booking_accept_button'));
        final declineBtn =
            find.byKey(const ValueKey('owner_booking_decline_button'));
        expect(acceptBtn, findsOneWidget);
        expect(declineBtn, findsOneWidget);

        // 1. Trigger date-overlap error on Accept -> stays Pending cleanly
        await tester.tap(acceptBtn);
        await tester.pumpAndSettle();
        expect(decisionCalls.last['decision'], 'accept');
        expect(decisionCalls.last['id'], '42');
        expect(decisionCalls.last['token'], 'owner_token_live');
        expect(
          find.byKey(const ValueKey('owner_booking_decision_error')),
          findsOneWidget,
        );
        expect(
          find.text('Vehicle already booked for overlapping dates'),
          findsAtLeastNWidgets(1),
        );
        expect(acceptBtn, findsOneWidget); // Not optimistically updated

        // 2. Retry Accept cleanly -> hides sticky buttons and refreshes API 2522
        conflictOnAccept = false;
        await tester.tap(acceptBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('owner_booking_accept_button')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('owner_booking_decline_button')),
          findsNothing,
        );
        expect(listFetchCount, greaterThan(initialListFetches));
      },
    );

    testWidgets(
      'Decline requires confirmation dialog, prevents duplicate submit in flight, calls API 2523 decision=reject, and hides actions on non-Pending statuses',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final completer = Completer<void>();
        final List<String> rejectCalls = [];

        ApiWrapper.client = MockClient((request) async {
          final fields = parseRequestFields(request);
          if (fields['type'] == '2523') {
            rejectCalls.add(fields['decision'] ?? '');
            await completer.future;
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Booking declined by owner',
                'data': {'id': 42, 'status': '4', 'status_name': 'Rejected'},
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode(_sampleOwnerBookingsPayload()),
            200,
          );
        });

        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              themeMode: ThemeMode.dark,
              darkTheme: ThemeData.dark(),
              builder: (ctx, child) => MediaQuery(
                data: MediaQuery.of(ctx).copyWith(
                  textScaler: const TextScaler.linear(1.4),
                ),
                child: child!,
              ),
              home: OwnerBookingDetailsScreen(
                bookingId: '42',
                initialBooking: OwnerBookingItem(
                  id: '42',
                  bookingCode: 'TBK0042',
                  busId: '3',
                  busName: 'Kovai Express',
                  busNumber: 'TN 57 CM 2031',
                  busPhotoUrl: '',
                  vehicleSeats: 45,
                  isBusVerified: true,
                  customerName: 'Sri Raman',
                  customerMobile: '9876543210',
                  pickup: 'Coimbatore',
                  destination: 'Ooty',
                  departDate: '2027-01-15',
                  returnDate: '2027-01-17',
                  passengers: 30,
                  approxKm: '120',
                  totalAmount: '15000',
                  advanceAmount: '3000',
                  balanceAmount: '12000',
                  paymentStatus: 'unpaid',
                  paymentMethod: 'UPI',
                  status: '1',
                  statusName: 'Pending',
                  rawJson: const {'id': 42, 'status': '1', 'is_verified': 1},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Verified Vehicle'), findsOneWidget);
        expect(find.text('UPI'), findsOneWidget);

        // Decline -> dialog requires reason, validates Other input, prevents duplicate submit, calls API 2523 decision=reject, and hides actions on non-Pending statuses
        await tester.tap(find.byKey(const ValueKey('owner_booking_decline_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('owner_decline_confirm_dialog')),
          findsOneWidget,
        );
        expect(find.text('Vehicle unavailable'), findsOneWidget);
        expect(find.text('Driver unavailable'), findsOneWidget);
        expect(find.text('Schedule conflict'), findsOneWidget);
        expect(
          find.text('Unable to serve the requested route'),
          findsOneWidget,
        );
        expect(find.text('Other'), findsOneWidget);

        // Confirm without selecting a reason -> validation error, zero API calls
        await tester.tap(
          find.byKey(const ValueKey('owner_decline_confirm_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Please select a reason.'), findsOneWidget);
        expect(rejectCalls, isEmpty);

        // Selecting Other without text -> validation error, zero API calls
        await tester.ensureVisible(find.text('Other'));
        await tester.tap(find.text('Other'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('owner_decline_confirm_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Please enter a reason.'), findsOneWidget);
        expect(rejectCalls, isEmpty);

        await tester.tap(find.byKey(const ValueKey('owner_decline_cancel_button')));
        await tester.pumpAndSettle();
        expect(rejectCalls, isEmpty);

        // Decline -> select predefined reason -> Confirm Decline -> in-flight disabled -> completes
        await tester.tap(find.byKey(const ValueKey('owner_booking_decline_button')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Driver unavailable'));
        await tester.tap(find.text('Driver unavailable'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('owner_decline_confirm_button')),
        );
        await tester.pump();
        expect(rejectCalls, ['reject']);

        final provider = Provider.of<OwnerDashboardProvider>(
          tester.element(find.byType(OwnerBookingDetailsScreen)),
          listen: false,
        );
        expect(provider.isSubmittingBookingDecision, isTrue);

        completer.complete();
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('owner_booking_decline_button')), findsNothing);
        expect(find.text('Booking declined by owner'), findsOneWidget);

        // Non-Pending statuses hide bottom bar completely
        for (final code in ['2', '3', '4', '5', '6']) {
          await tester.pumpWidget(
            wrapWithProviders(
              MaterialApp(
                home: OwnerBookingDetailsScreen(
                  bookingId: '99',
                  initialBooking: OwnerBookingItem(
                    id: '99',
                    bookingCode: 'TBK0099',
                    busId: '3',
                    busName: 'Kovai Express',
                    busNumber: 'TN 57 CM 2031',
                    busPhotoUrl: '',
                    customerName: 'Sri Raman',
                    customerMobile: '9876543210',
                    pickup: 'Coimbatore',
                    destination: 'Ooty',
                    departDate: '2027-01-15',
                    returnDate: '2027-01-15',
                    totalAmount: '15000',
                    advanceAmount: '3000',
                    balanceAmount: '12000',
                    paymentStatus: 'paid',
                    status: code,
                    statusName: '',
                    rawJson: {'id': 99, 'status': code},
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('owner_booking_sticky_actions')),
            findsNothing,
          );
        }
      },
    );

    testWidgets(
      'displays Cancellation Information card on OwnerBookingDetailsScreen only when backend cancellation metadata exists',
      (WidgetTester tester) async {
        // 1. Metadata absent on Rejected booking -> no Cancellation Information card
        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              home: OwnerBookingDetailsScreen(
                bookingId: '120',
                initialBooking: OwnerBookingItem(
                  id: '120',
                  bookingCode: 'TBK0120',
                  busId: '3',
                  busName: 'Kovai Express',
                  busNumber: 'TN 57 CM 2031',
                  busPhotoUrl: '',
                  customerName: 'Sri Raman',
                  customerMobile: '9876543210',
                  pickup: 'Coimbatore',
                  destination: 'Ooty',
                  departDate: '2027-01-15',
                  returnDate: '2027-01-15',
                  totalAmount: '15000',
                  advanceAmount: '3000',
                  balanceAmount: '12000',
                  paymentStatus: 'unpaid',
                  status: '4',
                  statusName: 'Rejected',
                  rawJson: const {'id': 120, 'status': '4'},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('owner_section_cancellation_info')),
          findsNothing,
        );

        // 2. Backend metadata present (customer cancelled) -> renders Owner card accurately
        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              home: OwnerBookingDetailsScreen(
                bookingId: '121',
                initialBooking: OwnerBookingItem(
                  id: '121',
                  bookingCode: 'TBK0121',
                  busId: '3',
                  busName: 'Kovai Express',
                  busNumber: 'TN 57 CM 2031',
                  busPhotoUrl: '',
                  customerName: 'Sri Raman',
                  customerMobile: '9876543210',
                  pickup: 'Coimbatore',
                  destination: 'Ooty',
                  departDate: '2027-01-15',
                  returnDate: '2027-01-15',
                  totalAmount: '15000',
                  advanceAmount: '3000',
                  balanceAmount: '12000',
                  paymentStatus: 'unpaid',
                  status: '5',
                  statusName: 'Cancelled',
                  cancellation: const BookingCancellation(
                    cancelledBy: 'Customer',
                    cancellationReason: 'Change in travel plans',
                    cancelledAt: '2026-12-31 11:00 AM',
                  ),
                  rawJson: const {
                    'id': 121,
                    'status': '5',
                    'cancelled_by': 'Customer',
                    'cancellation_reason': 'Change in travel plans',
                    'cancelled_at': '2026-12-31 11:00 AM',
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('owner_section_cancellation_info')),
          findsOneWidget,
        );
        expect(find.text('Cancellation Information'), findsOneWidget);
        expect(find.text('Customer'), findsOneWidget);
        expect(find.text('Change in travel plans'), findsOneWidget);
        expect(find.text('2026-12-31 11:00 AM'), findsOneWidget);
      },
    );

    test(
      'OwnerDashboardProvider.submitOwnerBookingDecision rejects blank decline reason without calling API 2523',
      () async {
        int apiCalls = 0;
        ApiWrapper.client = MockClient((_) async {
          apiCalls++;
          return http.Response('{"error": false}', 200);
        });

        final provider = OwnerDashboardProvider();
        addTearDown(provider.dispose);

        final outcome = await provider.submitOwnerBookingDecision(
          bookingId: '42',
          decision: 'reject',
          reason: '   ',
        );
        expect(outcome.success, isFalse);
        expect(outcome.message, 'Please select or enter a decline reason.');
        expect(apiCalls, 0);
      },
    );
  });
}
