import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_details_screen.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';

Widget _wrapBookingDetails(
  Widget child, {
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<BookingProvider>(
        create: (_) => BookingProvider(),
      ),
      ChangeNotifierProvider<EnquiryProvider>(
        create: (_) => EnquiryProvider(),
      ),
    ],
    child: MaterialApp(
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: themeMode,
      builder: (context, inner) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: inner!,
        );
      },
      home: child,
    ),
  );
}

Map<String, String> _extractMultipartFields(http.Request request) {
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
    final headerEnd = rawPart.indexOf('\r\n\r\n');
    if (headerEnd < 0) continue;
    final header = rawPart.substring(0, headerEnd);
    var value = rawPart.substring(headerEnd + 4);
    if (value.endsWith('\r\n')) value = value.substring(0, value.length - 2);
    final nameMatch = RegExp(r'name="([^"]+)"').firstMatch(header);
    if (nameMatch != null) fields[nameMatch.group(1)!] = value;
  }
  return fields;
}

void main() {
  testWidgets(
    'Pending booking connects Cancel Booking to API 2524 with confirmation, loading, failure preservation, and Cancelled state hiding actions',
    (WidgetTester tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'customer_tok_cancel_101',
        'auth_cus_type': '2',
        'auth_cus_type_name': 'Customer',
      });
      DeviceInfoService.setTestDeviceId('dev_cancel_ui');
      OwnerListingDropdownConfig.resetToDefaults();

      bool failCancel = true;
      Completer<void>? cancelGate;
      int calls2524 = 0;
      Map<String, String>? captured2524;

      ApiWrapper.client = MockClient((request) async {
        final fields = _extractMultipartFields(request);
        final type = fields['type'];
        if (type == '2524') {
          calls2524++;
          captured2524 = fields;
          final gate = cancelGate;
          if (gate != null && !gate.isCompleted) {
            await gate.future;
          }
          if (failCancel) {
            return http.Response(
              jsonEncode({
                'error': true,
                'error_msg': 'Booking cannot be cancelled right now.',
              }),
              200,
            );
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
        if (type == '2520') {
          return http.Response(
            jsonEncode({
              'error': false,
              'data': {
                'id': 101,
                'booking_code': 'TBK0101',
                'bus_name': 'Luxury Tempo Traveller',
                'bus_number': 'TN 38 AZ 1234',
                'pickup': 'Coimbatore',
                'destination': 'Munnar',
                'depart_date': '2027-01-12',
                'return_date': '2027-01-14',
                'passengers': 14,
                'total_amount': '14000',
                'advance_amount': '2800',
                'balance_amount': '11200',
                'payment_status': 'unpaid',
                'status': '5',
                'status_name': 'Cancelled',
              },
            }),
            200,
          );
        }
        if (type == '2521') {
          return http.Response(
            jsonEncode({'error': false, 'count': 0, 'data': []}),
            200,
          );
        }
        return http.Response('{"error": false, "data": {}}', 200);
      });

      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        OwnerListingDropdownConfig.resetToDefaults();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        _wrapBookingDetails(
          const BookingDetailsScreen(
            bookingId: '101',
            bookingCode: 'TBK0101',
            title: 'Luxury Tempo Traveller',
            busNumber: 'TN 38 AZ 1234',
            route: 'Coimbatore → Munnar',
            travelDate: '12 Jan 2027 → 14 Jan 2027',
            tripType: 'Round Trip',
            pickupTime: '07:30 AM',
            seatsBooked: '14 Passengers',
            tripPurpose: 'Family Trip',
            bookingStatus: 'Pending',
            totalPaid: '₹14,000',
            advanceAmount: '₹2,800',
            balanceAmount: '₹11,200',
            paymentStatus: 'Unpaid',
            paymentMode: null,
            transactionId: null,
            vehicleFare: null,
            taxesAndCharges: null,
            customerName: 'Sri Raman',
            customerMobile: '9876543210',
            ownerName: 'Kovai Travels',
            ownerMobile: '9842100001',
            showDefaultBillingFallback: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TBK0101'), findsOneWidget);
      expect(find.text('Luxury Tempo Traveller'), findsOneWidget);
      expect(find.text('TN 38 AZ 1234'), findsOneWidget);
      expect(find.text('Coimbatore → Munnar'), findsNWidgets(2));
      expect(find.text('Booking Progress'), findsOneWidget);
      expect(find.text('1. Requested'), findsOneWidget);
      expect(find.text('2. Accepted'), findsOneWidget);
      expect(find.text('3. 20% Paid'), findsOneWidget);
      expect(find.byKey(const ValueKey('booking_progress_terminal_banner')), findsNothing);
      expect(find.text('Customer & Operator Details'), findsOneWidget);
      expect(find.text('Sri Raman'), findsOneWidget);
      expect(find.text('Kovai Travels'), findsOneWidget);

      // Pending status allows cancel, but NOT 20% advance payment
      expect(
        find.byKey(const ValueKey('booking_detail_pay_advance_button')),
        findsNothing,
      );
      final cancelBtn =
          find.byKey(const ValueKey('booking_detail_cancel_button'));
      await tester.ensureVisible(cancelBtn);
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();

      // Step 1: Reason dialog requires selecting a reason before proceeding
      expect(
        find.byKey(const ValueKey('cancel_booking_reason_dialog')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('cancel_reason_continue_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Please select a reason.'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('cancel_booking_confirm_dialog')),
        findsNothing,
      );
      expect(calls2524, 0);

      await tester.tap(find.byKey(const ValueKey('cancel_reason_dismiss_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('cancel_booking_reason_dialog')),
        findsNothing,
      );
      expect(calls2524, 0);

      // Step 2: Select reason -> Continue -> Keep Booking on final confirmation does not cancel
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Change in travel plans'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('cancel_reason_continue_button')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('cancel_booking_confirm_dialog')),
        findsOneWidget,
      );
      expect(find.text('Reason: Change in travel plans'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('keep_booking_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('cancel_booking_confirm_dialog')),
        findsNothing,
      );
      expect(calls2524, 0);

      // 1. Confirm cancellation while backend fails -> preserves Pending & shows error
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Other'));
      await tester.pumpAndSettle();
      // Empty Other input blocks progression
      await tester.tap(
        find.byKey(const ValueKey('cancel_reason_continue_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Please enter a reason.'), findsOneWidget);
      expect(calls2524, 0);

      await tester.enterText(
        find.byKey(const ValueKey('booking_reason_other_input')),
        'Emergency schedule change',
      );
      await tester.tap(
        find.byKey(const ValueKey('cancel_reason_continue_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Reason: Emergency schedule change'),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('confirm_cancel_booking_button')),
      );
      await tester.pumpAndSettle();

      expect(calls2524, 1);
      expect(captured2524?['id'], '101');
      expect(captured2524?['token'], 'customer_tok_cancel_101');
      expect(
        find.byKey(const ValueKey('booking_action_error_banner')),
        findsOneWidget,
      );
      expect(
        find.text('Booking cannot be cancelled right now.'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Pending'), findsAtLeastNWidgets(1));
      expect(cancelBtn, findsOneWidget);

      // 2. Confirm cancellation with gated response -> loading indicator shown, then Cancelled & actions hidden
      failCancel = false;
      final activeCancelGate = Completer<void>();
      cancelGate = activeCancelGate;
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Booking created by mistake'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('cancel_reason_continue_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('confirm_cancel_booking_button')),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey('booking_cancel_loading')),
        findsOneWidget,
      );
      expect(find.text('Cancelling...'), findsOneWidget);

      activeCancelGate.complete();
      await tester.pumpAndSettle();

      expect(calls2524, 2);
      expect(find.text('Booking cancelled'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('booking_progress_terminal_banner')),
        findsOneWidget,
      );
      expect(find.text('Booking Cancelled'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('booking_detail_cancel_button')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Accepted unpaid booking disables test-mode payment gateway, never calls API 2525, preserves Accepted & Unpaid, and shows payment unavailable notice',
    (WidgetTester tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'customer_tok_pay_102',
        'auth_cus_type': '2',
        'auth_cus_type_name': 'Customer',
      });
      DeviceInfoService.setTestDeviceId('dev_pay_ui');
      OwnerListingDropdownConfig.resetToDefaults();

      int calls2525 = 0;

      ApiWrapper.client = MockClient((request) async {
        final fields = _extractMultipartFields(request);
        if (fields['type'] == '2525') {
          calls2525++;
        }
        return http.Response('{"error": false, "data": {}}', 200);
      });

      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        OwnerListingDropdownConfig.resetToDefaults();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        _wrapBookingDetails(
          const BookingDetailsScreen(
            bookingId: '102',
            bookingCode: 'TBK0102',
            title: 'Mini Bus',
            busNumber: 'TN 57 CM 2031',
            route: 'Coimbatore → Ooty',
            travelDate: '20 Jan 2027',
            bookingStatus: 'Accepted',
            totalPaid: '₹13,250',
            advanceAmount: '₹2,650',
            balanceAmount: '₹10,600',
            paymentStatus: 'Unpaid',
            paymentMode: null,
            transactionId: null,
            vehicleFare: null,
            taxesAndCharges: null,
            showDefaultBillingFallback: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final payBtn =
          find.byKey(const ValueKey('booking_detail_pay_advance_button'));
      final cancelBtn =
          find.byKey(const ValueKey('booking_detail_cancel_button'));
      expect(payBtn, findsOneWidget);
      expect(cancelBtn, findsOneWidget);
      expect(find.text('Pay 20% Advance (₹2,650)'), findsOneWidget);

      await tester.ensureVisible(payBtn);
      await tester.tap(payBtn);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('advance_payment_sheet')),
        findsOneWidget,
      );
      expect(find.text('₹2,650'), findsAtLeastNWidgets(1));
      expect(find.text('₹13,250'), findsAtLeastNWidgets(1));
      expect(find.text('₹10,600'), findsAtLeastNWidgets(1));
      expect(
        find.byKey(const ValueKey('payment_unavailable_notice')),
        findsOneWidget,
      );
      expect(
        find.text(
          'Online payment is currently unavailable. Please try again later.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('payment_method_upi')), findsNothing);
      expect(find.byKey(const ValueKey('payment_method_card')), findsNothing);
      expect(
        find.byKey(const ValueKey('payment_method_net_banking')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('confirm_advance_payment_preview_button')),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const ValueKey('close_advance_payment_sheet_button')),
      );
      await tester.pumpAndSettle();

      expect(calls2525, 0);
      expect(find.text('Accepted'), findsAtLeastNWidgets(1));
      expect(find.text('Unpaid'), findsOneWidget);
      expect(payBtn, findsOneWidget);
    },
  );

  testWidgets(
    'Confirmed and Accepted+Advance Paid show Cancel Booking via API 2524 without Pay button; Cancelled, Rejected, and Completed hide all actions',
    (WidgetTester tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'customer_tok_confirmed_108',
        'auth_cus_type': '2',
        'auth_cus_type_name': 'Customer',
      });
      DeviceInfoService.setTestDeviceId('dev_confirmed_cancel');

      bool failConfirmedCancel = true;
      int calls2524 = 0;
      Map<String, String>? captured2524;

      ApiWrapper.client = MockClient((request) async {
        final fields = _extractMultipartFields(request);
        if (fields['type'] == '2524') {
          calls2524++;
          captured2524 = fields;
          if (failConfirmedCancel) {
            return http.Response(
              jsonEncode({
                'error': true,
                'error_msg': 'Confirmed bookings require operator review to cancel.',
              }),
              200,
            );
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
        if (fields['type'] == '2520') {
          return http.Response(
            jsonEncode({
              'error': false,
              'data': {
                'id': 108,
                'booking_code': 'TBK0108',
                'total_amount': '13250',
                'advance_amount': '2650',
                'balance_amount': '10600',
                'payment_status': 'advance_paid',
                'status': '5',
                'status_name': 'Cancelled',
              },
            }),
            200,
          );
        }
        if (fields['type'] == '2521') {
          return http.Response(
            jsonEncode({'error': false, 'count': 0, 'data': []}),
            200,
          );
        }
        return http.Response('{"error": false, "data": {}}', 200);
      });

      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      // 1. Confirmed booking -> hides Pay 20% Advance, shows Cancel Booking, handles backend failure and success
      await tester.pumpWidget(
        _wrapBookingDetails(
          const BookingDetailsScreen(
            bookingId: '108',
            bookingCode: 'TBK0108',
            bookingStatus: 'Confirmed',
            paymentStatus: 'Advance Paid',
            advanceAmount: '₹2,650',
            totalPaid: '₹13,250',
            showDefaultBillingFallback: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('booking_detail_pay_advance_button')),
        findsNothing,
      );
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

      expect(calls2524, 1);
      expect(captured2524?['id'], '108');
      expect(captured2524?['token'], 'customer_tok_confirmed_108');
      expect(
        find.text('Confirmed bookings require operator review to cancel.'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Confirmed'), findsAtLeastNWidgets(1));
      expect(confirmedCancelBtn, findsOneWidget);

      failConfirmedCancel = false;
      await tester.tap(confirmedCancelBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Travel no longer required'));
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
      expect(find.text('Booking Cancelled'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('booking_detail_cancel_button')),
        findsNothing,
      );

      // 2. Accepted + Advance Paid -> resolves to Confirmed stage -> no Pay button, Cancel visible
      await tester.pumpWidget(
        _wrapBookingDetails(
          const BookingDetailsScreen(
            key: ValueKey('booking_details_103'),
            bookingId: '103',
            bookingCode: 'TBK0103',
            bookingStatus: 'Accepted',
            paymentStatus: 'Advance Paid',
            advanceAmount: '₹2,650',
            totalPaid: '₹13,250',
            showDefaultBillingFallback: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('booking_detail_pay_advance_button')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('booking_detail_cancel_button')),
        findsOneWidget,
      );
      expect(find.text('Advance Paid'), findsOneWidget);

      // 3. Cancelled -> terminal banner shown, no action buttons
      await tester.pumpWidget(
        _wrapBookingDetails(
          const BookingDetailsScreen(
            bookingId: '104',
            bookingCode: 'TBK0104',
            bookingStatus: 'Cancelled',
            paymentStatus: 'Unpaid',
            showDefaultBillingFallback: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('booking_progress_terminal_banner')),
        findsOneWidget,
      );
      expect(find.text('Booking Cancelled'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('booking_detail_pay_advance_button')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('booking_detail_cancel_button')),
        findsNothing,
      );

      // 4. Rejected -> terminal banner shown, no action buttons
      await tester.pumpWidget(
        _wrapBookingDetails(
          const BookingDetailsScreen(
            bookingId: '105',
            bookingCode: 'TBK0105',
            bookingStatus: 'Rejected',
            paymentStatus: 'Unpaid',
            showDefaultBillingFallback: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Booking Rejected'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('booking_detail_pay_advance_button')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('booking_detail_cancel_button')),
        findsNothing,
      );

      // 5. Completed -> no action buttons
      await tester.pumpWidget(
        _wrapBookingDetails(
          const BookingDetailsScreen(
            bookingId: '106',
            bookingCode: 'TBK0106',
            bookingStatus: 'Completed',
            paymentStatus: 'Paid',
            showDefaultBillingFallback: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('booking_detail_pay_advance_button')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('booking_detail_cancel_button')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'BookingDetailsScreen renders cleanly with zero overflow across 320x640, 800x360 at 1.4x text scale, and dark mode',
    (WidgetTester tester) async {
      for (final viewport in <Size>[
        const Size(320, 640),
        const Size(800, 360),
      ]) {
        await tester.binding.setSurfaceSize(viewport);
        await tester.pumpWidget(
          _wrapBookingDetails(
            const BookingDetailsScreen(
              bookingId: '107',
              bookingCode: 'TBK0107',
              title: 'Scania Metrolink Executive',
              busNumber: 'TN 09 CD 9999',
              route: 'Coimbatore International Airport → Kodaikanal Hill Station',
              travelDate: '15 Feb 2027 → 18 Feb 2027',
              tripType: 'Round Trip',
              pickupTime: '06:00 AM',
              seatsBooked: '45 Passengers',
              tripPurpose: 'Corporate Outing',
              bookingStatus: 'Accepted',
              totalPaid: '₹42,000',
              advanceAmount: '₹8,400',
              balanceAmount: '₹33,600',
              paymentStatus: 'Unpaid',
              customerName: 'Hemachandran Kathirvel',
              customerMobile: '9876543210',
              customerEmail: 'hemachandran@example.com',
              ownerName: 'True Bus Elite Fleet Services',
              ownerMobile: '9842100001',
              showDefaultBillingFallback: false,
            ),
            themeMode: viewport.width == 320 ? ThemeMode.dark : ThemeMode.light,
            textScale: 1.4,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets(
    'Cancellation Information card renders actual backend metadata when present and omits missing fields or absent metadata',
    (WidgetTester tester) async {
      // 1. Metadata absent -> card hidden, terminal banner preserved, no fabricated actor/reason
      await tester.pumpWidget(
        _wrapBookingDetails(
          const BookingDetailsScreen(
            bookingId: '109',
            bookingCode: 'TBK0109',
            bookingStatus: 'Cancelled',
            showDefaultBillingFallback: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('booking_progress_terminal_banner')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('customer_section_cancellation_info')),
        findsNothing,
      );

      // 2. Full backend cancellation metadata -> renders status, actor, reason, and timestamp
      await tester.pumpWidget(
        _wrapBookingDetails(
          const BookingDetailsScreen(
            bookingId: '110',
            bookingCode: 'TBK0110',
            bookingStatus: 'Rejected',
            cancellation: BookingCancellation(
              cancelledBy: 'Owner',
              cancellationReason: 'Vehicle unavailable',
              cancelledAt: '31 Dec 2026, 02:15 PM',
            ),
            showDefaultBillingFallback: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('customer_section_cancellation_info')),
        findsOneWidget,
      );
      expect(find.text('Cancellation Information'), findsOneWidget);
      expect(find.text('Owner'), findsOneWidget);
      expect(find.text('Vehicle unavailable'), findsOneWidget);
      expect(find.text('31 Dec 2026, 02:15 PM'), findsOneWidget);

      // 3. Partial metadata -> shows available reason without inventing cancelledBy or timestamp
      await tester.pumpWidget(
        _wrapBookingDetails(
          const BookingDetailsScreen(
            bookingId: '111',
            bookingCode: 'TBK0111',
            bookingStatus: 'Cancelled',
            cancellation: BookingCancellation(
              cancellationReason: 'Change in travel plans',
            ),
            showDefaultBillingFallback: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('customer_section_cancellation_info')),
        findsOneWidget,
      );
      expect(find.text('Change in travel plans'), findsOneWidget);
      expect(find.text('Cancelled By'), findsNothing);
      expect(find.text('Cancelled Date & Time'), findsNothing);
    },
  );
}

