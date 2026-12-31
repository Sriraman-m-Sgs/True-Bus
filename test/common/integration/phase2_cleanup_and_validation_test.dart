import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/services/otp_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/profile/presentation/owner_profile_screen.dart';
import 'package:true_travels/owner_module/slots/presentation/owner_manage_slots_screen.dart';
import 'package:true_travels/owner_module/slots/providers/owner_slot_provider.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_details_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/fare_payment_screen.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/destinations/data/demo_destination_data.dart';
import 'package:true_travels/traveller_module/features/profile/domain/user_profile_service.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import '../../helpers/test_helpers.dart';

Map<String, String> _parseMultipart(http.Request request) {
  final contentType =
      request.headers['content-type'] ?? request.headers['Content-Type'] ?? '';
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
  group('Part 5.1 – Owner Manage Slots API 2516 Integration', () {
    testWidgets(
      'Loads live API 2516 Owner vehicles, preselects initialVehicleId, isolates local slot markers per backend vehicle ID, and handles empty/error/retry',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'owner_slots_live_tok',
        });
        DeviceInfoService.setTestDeviceId('owner_slots_dev');
        OwnerListingDropdownConfig.resetToDefaults();
        OwnerSlotProvider.setTestClock(() => DateTime(2026, 12, 31, 10, 0));

        bool fail2516 = true;
        ApiWrapper.client = MockClient((request) async {
          final fields = _parseMultipart(request);
          if (fields['type'] == '2508') {
            return http.Response(
              jsonEncode({
                'error': false,
                'list_ids': {'899': 'vehicle_category', '905': 'trip_type'},
                'data': {
                  '899': [
                    {'value': '1', 'name': 'Tourist Bus'},
                    {'value': '2', 'name': 'Tempo Traveller'},
                  ],
                  '905': [
                    {'value': '1', 'name': 'Outstation'},
                    {'value': '2', 'name': 'Local / Hourly'},
                  ],
                },
              }),
              200,
            );
          }
          if (fields['type'] == '2516') {
            if (fail2516) {
              return http.Response(
                jsonEncode({
                  'error': true,
                  'error_msg': 'Unable to load owner vehicles',
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'data': [
                  {
                    'id': '701',
                    'bus_name': 'KPN Sleeper',
                    'bus_number': 'TN 99 AA 1111',
                    'category': '1',
                    'category_name': 'Tourist Bus',
                    'seats': 36,
                    'city': 'Salem',
                    'status': '1',
                    'status_name': 'Active',
                  },
                  {
                    'id': '702',
                    'bus_name': 'ABT Urbania',
                    'bus_number': 'TN 99 BB 2222',
                    'category': '2',
                    'category_name': 'Tempo Traveller',
                    'seats': 14,
                    'city': 'Coimbatore',
                    'status': '2',
                    'status_name': 'Paused',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{"error": false, "data": {}}', 200);
        });

        addTearDown(() {
          OwnerSlotProvider.setTestClock(null);
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          OwnerListingDropdownConfig.resetToDefaults();
          FlutterSecureStorage.setMockInitialValues({});
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final slotProvider = OwnerSlotProvider();
        addTearDown(slotProvider.dispose);

        await tester.pumpWidget(
          wrapWithProviders(
            ChangeNotifierProvider<OwnerSlotProvider>.value(
              value: slotProvider,
              child: const MaterialApp(
                home: OwnerManageSlotsScreen(initialVehicleId: '702'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Shows API error & zero hardcoded legacy vehicles
        expect(find.text('Unable to load owner vehicles'), findsOneWidget);
        expect(find.text('TN 38 AB 4567'), findsNothing);
        expect(find.text('TN 37 CD 7788'), findsNothing);

        // Retry with valid API 2516 payload
        fail2516 = false;
        await tester.ensureVisible(
          find.byKey(const ValueKey('slots_fleet_retry_button')),
        );
        await tester.tap(find.byKey(const ValueKey('slots_fleet_retry_button')));
        await tester.pumpAndSettle();

        expect(find.textContaining('TN 99 AA 1111'), findsOneWidget);
        expect(find.textContaining('TN 99 BB 2222'), findsOneWidget);
        expect(find.text('2 Listed'), findsOneWidget);
        expect(slotProvider.selectedVehicleId, '702');

        // Apply local slots on 702 and verify isolation against 701
        slotProvider.setFromDate(DateTime(2027, 1, 5));
        slotProvider.setToDate(DateTime(2027, 1, 6));
        slotProvider.applyTimeSlotsToDateSlots();
        expect(slotProvider.vehicleStatus['702'], 'Slots Added');
        expect(slotProvider.vehicleStatus['701'], isNull);

        slotProvider.clearSessionState();
        expect(slotProvider.vehicles, isEmpty);
      },
    );
  });

  group('Part 5.2 – Application-Wide Date & Time Validation', () {
    test('BookingProvider enforces future dates/times and historical freedom', () {
      BookingProvider.setTestClock(() => DateTime(2026, 12, 31, 14, 0));
      addTearDown(() => BookingProvider.setTestClock(null));

      final provider = BookingProvider();
      addTearDown(provider.dispose);

      // Past departure date is rejected
      provider.setDepartureDate(DateTime(2026, 12, 30));
      provider.setReturnDate(DateTime(2027, 1, 2));
      provider.setPickupTime(const TimeOfDay(hour: 15, minute: 0));
      expect(
        provider.validateAndSaveTripDetails(
          pickupLocation: 'Coimbatore',
          destinationLocation: 'Ooty',
          passengerCount: '20',
          specialRequirements: '',
        ),
        isFalse,
      );
      expect(provider.tripInvalidFields, contains('departure_date'));

      // Today + past time (10:00 AM < 14:00) is rejected
      provider.setDepartureDate(DateTime(2026, 12, 31));
      provider.setPickupTime(const TimeOfDay(hour: 10, minute: 0));
      expect(
        provider.validateAndSaveTripDetails(
          pickupLocation: 'Coimbatore',
          destinationLocation: 'Ooty',
          passengerCount: '20',
          specialRequirements: '',
        ),
        isFalse,
      );
      expect(provider.tripInvalidFields, contains('pickup_time'));

      // Today + future time (16:00) + same-day return accepted for Round Trip
      provider.setReturnDate(DateTime(2026, 12, 31));
      provider.setPickupTime(const TimeOfDay(hour: 16, minute: 0));
      expect(
        provider.validateAndSaveTripDetails(
          pickupLocation: 'Coimbatore',
          destinationLocation: 'Ooty',
          passengerCount: '20',
          specialRequirements: '',
        ),
        isTrue,
      );
    });

    test('OwnerSlotProvider enforces future dates/times while allowing historical month browsing', () {
      OwnerSlotProvider.setTestClock(() => DateTime(2026, 12, 31, 14, 0));
      addTearDown(() => OwnerSlotProvider.setTestClock(null));

      final slotProvider = OwnerSlotProvider();
      addTearDown(slotProvider.dispose);

      // Historical calendar navigation allowed (can move to prior month)
      slotProvider.setMonthYear(2025, 6);
      expect(slotProvider.currentMonth, DateTime(2025, 6));

      // Past From Date / past Start Time today rejected
      slotProvider.setFromDate(DateTime(2026, 12, 30));
      expect(
        slotProvider.validateTimeSlots().invalidFields,
        contains('from_date'),
      );

      slotProvider.setFromDate(DateTime(2026, 12, 31));
      slotProvider.setToDate(DateTime(2027, 1, 1));
      slotProvider.setStartTime(const TimeOfDay(hour: 11, minute: 0));
      slotProvider.setEndTime(const TimeOfDay(hour: 18, minute: 0));
      expect(
        slotProvider.validateTimeSlots().invalidFields,
        contains('start_time'),
      );

      slotProvider.setStartTime(const TimeOfDay(hour: 15, minute: 30));
      expect(
        slotProvider.validateTimeSlots(requireSelectedVehicle: false).success,
        isTrue,
      );
    });
  });

  group('Part 5.3 – Hardcoded Cleanup & Preserved Popular Destinations', () {
    test('OTP logging, legacy bypasses, subscription and profile defaults are clean', () async {
      expect(ApiConfig.enableOtpDebugLogging, isFalse);
      expect(await OtpAuthService.verifyOtp('9876543210', '123456'), isFalse);

      UserProfileService.reset();
      final profileProvider = ProfileProvider();
      addTearDown(profileProvider.dispose);
      expect(profileProvider.phone, 'Not provided');
      expect(profileProvider.phone, isNot(contains('8012312321')));

      final subProvider = OwnerSubscriptionProvider();
      addTearDown(subProvider.dispose);
      expect(subProvider.isSubscriptionConfigured, isFalse);
      expect(
        subProvider.currentPlan,
        OwnerSubscriptionProvider.unavailablePlanLabel,
      );

      expect(
        DemoDestinationData.popularDestinations.map((d) => d.name).toList(),
        containsAll(['Kodaikanal', 'Ooty']),
      );
    });

    testWidgets(
      'BookingDetailsScreen, OwnerProfileScreen, VehicleDetailsScreen, and BookingScreen omit fabricated fallbacks',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        UserProfileService.reset();
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          wrapWithProviders(const MaterialApp(home: BookingDetailsScreen())),
        );
        await tester.pumpAndSettle();
        expect(find.text('TTB426873'), findsNothing);
        expect(find.text('₹ 28,000'), findsNothing);
        expect(find.text('₹ 30,800'), findsNothing);

        await tester.pumpWidget(
          wrapWithProviders(const MaterialApp(home: Scaffold(body: OwnerProfileScreen()))),
        );
        await tester.pumpAndSettle();
        expect(find.text('Welcome, Sanjay !'), findsNothing);
        expect(find.text('Sanjay Kumar'), findsNothing);
        expect(find.text('Growing Fleet'), findsNothing);
        expect(find.text('Valid till: 31 Dec 2026'), findsNothing);

        await tester.pumpWidget(
          wrapWithProviders(const MaterialApp(home: VehicleDetailsScreen())),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Rate Not Specified'), findsOneWidget);
        expect(find.text('(1.2k reviews)'), findsNothing);
        expect(find.text('Per Day ₹10,500'), findsNothing);

        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(theme: AppTheme.lightTheme, home: const BookingScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.textContaining('49 passengers'), findsNothing);

        await tester.pumpWidget(
          wrapWithProviders(const MaterialApp(home: FarePaymentScreen())),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('₹28,750'), findsNothing);
        expect(find.text('₹28,000'), findsNothing);
        expect(find.text('₹750'), findsNothing);
      },
    );
  });
}

