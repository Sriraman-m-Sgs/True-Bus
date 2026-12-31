import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_details_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/contact_details_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/payment_screen.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/presentation/my_enquiry_screen.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/utils/screen_util.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'BookingScreen renders header, progress bar, trip details and save CTA',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('booking_screen_dev_1');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const BookingScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Title & Sections
      expect(find.text('Booking'), findsOneWidget);
      expect(find.text('Plan your group trip'), findsOneWidget);
      expect(find.text('Trip details'), findsOneWidget);

      // Verify Trip Types
      expect(find.text('Round trip'), findsOneWidget);
      expect(find.text('One way'), findsOneWidget);
      expect(find.text('Local trip'), findsOneWidget);

      // Initial mode is 'Round trip' -> includes 'Return date'
      expect(find.textContaining('Return date'), findsOneWidget);

      // Switch to 'One way' -> no 'Return date', has 'Pickup time'
      await tester.tap(find.text('One way'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Return date'), findsNothing);
      expect(find.textContaining('Pickup time'), findsOneWidget);

      // Switch to 'Local trip' -> has 'Start time' and 'End time'
      await tester.tap(find.text('Local trip'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Start time'), findsOneWidget);
      expect(find.textContaining('End time'), findsOneWidget);
      expect(find.textContaining('Return date'), findsNothing);

      // Switch back to 'Round trip'
      await tester.tap(find.text('Round trip'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Return date'), findsOneWidget);

      // Verify Map action and CTA
      expect(find.text('View Map'), findsOneWidget);
      expect(find.text('Save and Next'), findsOneWidget);

      // Tap 'Save and Next' with empty mandatory fields -> blocked, mandatory fields red, optional fields normal
      await tester.tap(find.text('Save and Next'));
      await tester.pumpAndSettle();

      expect(find.text('Contact details'), findsNothing);
      final pickupContainer = tester.widget<Container>(
        find.byKey(const ValueKey('booking_pickup_container')),
      );
      expect(
        ((pickupContainer.decoration! as BoxDecoration).border! as Border)
            .top
            .color,
        FormValidationHelper.errorBorderColor,
      );
      final purposeContainer = tester.widget<Container>(
        find.byKey(const ValueKey('booking_trip_purpose_container')),
      );
      expect(
        ((purposeContainer.decoration! as BoxDecoration).border! as Border)
            .top
            .color,
        const Color(0xFFE2E8F0),
      );

      // Type pickup & destination -> red border remains until Save and Next is clicked again
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter pickup location'),
        'Coimbatore',
      );
      await tester.pumpAndSettle();
      final pickupWhileTyping = tester.widget<Container>(
        find.byKey(const ValueKey('booking_pickup_container')),
      );
      expect(
        ((pickupWhileTyping.decoration! as BoxDecoration).border! as Border)
            .top
            .color,
        FormValidationHelper.errorBorderColor,
      );

      // Fill remaining mandatory trip details and re-click Save and Next
      await tester.enterText(
        find.widgetWithText(TextField, 'Where are you travelling to?'),
        'Ooty',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. 40'),
        '25',
      );
      final bookingProvider = Provider.of<BookingProvider>(
        tester.element(find.byType(BookingScreen)),
        listen: false,
      );
      bookingProvider.setDepartureDate(
        DateTime.now().add(const Duration(days: 2)),
      );
      bookingProvider.setReturnDate(
        DateTime.now().add(const Duration(days: 4)),
      );
      bookingProvider.setPickupTime(const TimeOfDay(hour: 8, minute: 0));
      ScaffoldMessenger.of(
        tester.element(find.byType(BookingScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save and Next'));
      await tester.pumpAndSettle();

      expect(find.text('Contact details'), findsOneWidget);
      expect(
        find.text('The vehicle owner will contact you about this trip.'),
        findsOneWidget,
      );
      expect(find.text('Confirm Booking'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);

      // Tap Confirm Booking empty -> blocks and highlights only mandatory contact fields
      await tester.tap(find.text('Confirm Booking'));
      await tester.pumpAndSettle();
      expect(find.text('Fare & payment'), findsNothing);
      final nameFieldBefore = tester.widget<TextField>(
        find.byKey(const ValueKey('contact_name_input')),
      );
      expect(
        nameFieldBefore.decoration?.enabledBorder?.borderSide.color,
        FormValidationHelper.errorBorderColor,
      );
      final emailFieldBefore = tester.widget<TextField>(
        find.byKey(const ValueKey('contact_email_input')),
      );
      expect(
        emailFieldBefore.decoration?.enabledBorder?.borderSide.color,
        const Color(0xFFE2E8F0),
      );

      // Typing name keeps red border until Confirm Booking is clicked again
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter your name'),
        'Sanjay Kumar',
      );
      await tester.pumpAndSettle();
      final nameFieldWhileTyping = tester.widget<TextField>(
        find.byKey(const ValueKey('contact_name_input')),
      );
      expect(
        nameFieldWhileTyping.decoration?.enabledBorder?.borderSide.color,
        FormValidationHelper.errorBorderColor,
      );

      await tester.enterText(
        find.widgetWithText(TextField, '10-digit mobile number'),
        '9876543210',
      );
      await tester.tap(find.text('Confirm Booking'));
      await tester.pumpAndSettle();

      // Verify Fare & payment screen elements
      expect(find.text('Fare & payment'), findsOneWidget);
      expect(find.text('TRIP FARE (ESTIMATED)'), findsOneWidget);
      expect(find.text('Quote pending confirmation'), findsOneWidget);
      expect(find.text('Confirm Booking'), findsWidgets);

      // Uncheck Terms & Conditions -> tapping Confirm Booking blocks navigation and highlights checkbox red
      await tester.ensureVisible(find.byKey(const ValueKey('fare_terms_checkbox')));
      await tester.tap(find.byKey(const ValueKey('fare_terms_checkbox')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Booking'));
      await tester.pumpAndSettle();
      expect(find.text('Payment'), findsNothing);
      final termsCheckboxInvalid = tester.widget<Checkbox>(
        find.byKey(const ValueKey('fare_terms_checkbox')),
      );
      expect(
        termsCheckboxInvalid.side?.color,
        FormValidationHelper.errorBorderColor,
      );

      // Re-check Terms & Conditions -> red border persists until Confirm Booking is clicked again
      await tester.tap(find.byKey(const ValueKey('fare_terms_checkbox')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Checkbox>(
              find.byKey(const ValueKey('fare_terms_checkbox')),
            )
            .side
            ?.color,
        FormValidationHelper.errorBorderColor,
      );
      ScaffoldMessenger.of(
        tester.element(find.byKey(const ValueKey('fare_terms_checkbox'))),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      // Tap final Confirm Booking and verify navigation to Payment Screen
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Booking'));
      await tester.pumpAndSettle();

      expect(find.text('Payment'), findsOneWidget);
      expect(find.text('Amount Payable'), findsOneWidget);

      // Tap a payment method and verify confirmation modal appears
      await tester.tap(find.text('Pay by any UPI App'));
      await tester.pumpAndSettle();

      expect(find.text('Booking Confirmed!'), findsOneWidget);
      expect(find.text('Back to Home'), findsOneWidget);
    },
  );

  testWidgets(
    'BookingScreen Local trip validates Start/End time range with persistent red border until re-submit',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('booking_screen_dev_1');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      final provider = BookingProvider();
      addTearDown(provider.dispose);

      // Provider-level checks for missing/invalid/valid Local trip times
      provider.setTripType('Local trip');
      provider.setDepartureDate(DateTime.now().add(const Duration(days: 2)));

      // Missing Start Time
      provider.setEndTime(const TimeOfDay(hour: 14, minute: 0));
      expect(
        provider.validateAndSaveTripDetails(
          pickupLocation: 'Coimbatore',
          destinationLocation: 'Ooty',
          passengerCount: '12',
          specialRequirements: '',
        ),
        isFalse,
      );
      expect(provider.tripInvalidFields, {'pickup_time'});

      // Missing End Time (fresh provider so endTime is null)
      final missingEndProvider = BookingProvider();
      addTearDown(missingEndProvider.dispose);
      missingEndProvider.setTripType('Local trip');
      missingEndProvider.setDepartureDate(
        DateTime.now().add(const Duration(days: 2)),
      );
      missingEndProvider.setPickupTime(const TimeOfDay(hour: 9, minute: 0));
      expect(
        missingEndProvider.validateAndSaveTripDetails(
          pickupLocation: 'Coimbatore',
          destinationLocation: 'Ooty',
          passengerCount: '12',
          specialRequirements: '',
        ),
        isFalse,
      );
      expect(missingEndProvider.tripInvalidFields, {'end_time'});

      // Widget-level flow on BookingScreen in Local trip mode
      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<BookingProvider>.value(
            value: provider,
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  ScreenUtil.init(context);
                  return const BookingScreen();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Enter pickup location'),
        'Coimbatore',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Where are you travelling to?'),
        'Ooty',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. 40'),
        '20',
      );

      // Equal End Time == Start Time -> rejected & highlights booking_end_time_container
      provider.setPickupTime(const TimeOfDay(hour: 9, minute: 0));
      provider.setEndTime(const TimeOfDay(hour: 9, minute: 0));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save and Next'));
      await tester.tap(find.text('Save and Next'));
      await tester.pumpAndSettle();

      expect(find.text('Contact details'), findsNothing);
      expect(provider.tripInvalidFields, {'end_time'});
      final equalEndBox = tester.widget<Container>(
        find.byKey(const ValueKey('booking_end_time_container')),
      );
      expect(
        ((equalEndBox.decoration! as BoxDecoration).border! as Border).top.color,
        FormValidationHelper.errorBorderColor,
      );

      // Earlier End Time < Start Time -> rejected & keeps red border
      provider.setEndTime(const TimeOfDay(hour: 8, minute: 30));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(BookingScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save and Next'));
      await tester.pumpAndSettle();
      expect(find.text('Contact details'), findsNothing);
      expect(provider.tripInvalidFields, {'end_time'});

      // Correct End Time > Start Time -> red border persists until Save and Next is tapped
      provider.setEndTime(const TimeOfDay(hour: 14, minute: 30));
      await tester.pumpAndSettle();
      final endBoxBeforeResubmit = tester.widget<Container>(
        find.byKey(const ValueKey('booking_end_time_container')),
      );
      expect(
        ((endBoxBeforeResubmit.decoration! as BoxDecoration).border! as Border)
            .top
            .color,
        FormValidationHelper.errorBorderColor,
      );

      ScaffoldMessenger.of(
        tester.element(find.byType(BookingScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save and Next'));
      await tester.pumpAndSettle();

      expect(provider.tripInvalidFields, isEmpty);
      expect(find.text('Contact details'), findsOneWidget);
    },
  );

  testWidgets(
    'ContactDetailsScreen and FormValidationHelper enforce strict Indian mobile prefix (6-9) and 10-digit length',
    (WidgetTester tester) async {
      // Direct validator boundary assertions
      expect(FormValidationHelper.isValidIndianMobile('9876543210'), isTrue);
      expect(FormValidationHelper.isValidIndianMobile('6789012345'), isTrue);
      expect(FormValidationHelper.isValidIndianMobile('0000000000'), isFalse);
      expect(FormValidationHelper.isValidIndianMobile('1234567890'), isFalse);
      expect(FormValidationHelper.isValidIndianMobile('5678901234'), isFalse);
      expect(FormValidationHelper.isValidIndianMobile('987654321'), isFalse);
      expect(FormValidationHelper.isValidIndianMobile('98765432101'), isFalse);
      expect(FormValidationHelper.isValidIndianMobile(''), isFalse);

      // Provider-level checks including 11-digit rejection & optional email preservation
      final bookingProvider = BookingProvider();
      addTearDown(bookingProvider.dispose);
      expect(
        bookingProvider.validateAndSaveContact(
          name: 'Sanjay',
          phone: '98765432101',
        ),
        isFalse,
      );
      expect(bookingProvider.contactInvalidFields, {'contact_phone'});
      expect(
        bookingProvider.validateAndSaveContact(
          name: 'Sanjay',
          phone: '5678901234',
        ),
        isFalse,
      );
      expect(
        bookingProvider.validateAndSaveContact(
          name: 'Sanjay',
          phone: '6789012345',
          email: '',
        ),
        isTrue,
      );

      // Widget-level flow on ContactDetailsScreen
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final uiProvider = BookingProvider();
      addTearDown(uiProvider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<BookingProvider>.value(
            value: uiProvider,
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  ScreenUtil.init(context);
                  return const ContactDetailsScreen();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('contact_name_input')),
        'Sanjay Kumar',
      );

      for (final invalidPhone in ['0000000000', '1234567890', '5678901234', '987654321', '']) {
        await tester.enterText(
          find.byKey(const ValueKey('contact_phone_input')),
          invalidPhone,
        );
        await tester.tap(find.text('Confirm Booking'));
        await tester.pumpAndSettle();
        expect(find.text('Fare & payment'), findsNothing);
        expect(uiProvider.contactInvalidFields, {'contact_phone'});
        final phoneField = tester.widget<TextField>(
          find.byKey(const ValueKey('contact_phone_input')),
        );
        expect(
          phoneField.decoration?.enabledBorder?.borderSide.color,
          FormValidationHelper.errorBorderColor,
        );
      }

      // Entering valid Indian mobile preserves red border until Confirm Booking is clicked again
      await tester.enterText(
        find.byKey(const ValueKey('contact_phone_input')),
        '6789012345',
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('contact_phone_input')),
            )
            .decoration
            ?.enabledBorder
            ?.borderSide
            .color,
        FormValidationHelper.errorBorderColor,
      );

      await tester.tap(find.text('Confirm Booking'));
      await tester.pumpAndSettle();
      expect(uiProvider.contactInvalidFields, isEmpty);
      expect(find.text('Fare & payment'), findsOneWidget);
    },
  );

  testWidgets(
    'Phase 4 Journey 4: VehicleDetails -> Book Now -> Contact -> Payment records BookingTripItem in EnquiryProvider with duplicate-tap guard and opens linked VehicleDetails',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('booking_screen_dev_2');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      final bookingVehicle = CustomerVehicleModel(
        vehicleId: 'phase4_book_01',
        vehicleName: 'Scania Tour Express',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        regNumber: 'TN 38 P4 2026',
        seatingCapacity: 42,
        mfgYear: 2025,
        luggageSpace: 'Yes',
        fuelType: 'Diesel',
        seatingConfiguration: 'Seater',
        seatingLayout: '2+2',
        hasAc: true,
        acFacilityType: 'Dual Chiller',
        amenities: const ['AC', 'Reclining', 'GPS Tracker'],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
        serviceAreas: const ['Coimbatore', 'Ooty'],
        tripTypes: const ['Round Trip'],
        rating: '4.9',
      );

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: bookingVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Book Now'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingScreen), findsOneWidget);

      final ctx = tester.element(find.byType(BookingScreen));
      final bookingProvider = Provider.of<BookingProvider>(ctx, listen: false);
      final enquiryProvider = Provider.of<EnquiryProvider>(ctx, listen: false);
      expect(bookingProvider.vehicleId, 'phase4_book_01');
      expect(bookingProvider.vehicle?.acFacilityType, 'Dual Chiller');

      final initialTripCount = enquiryProvider.countAll;

      // Complete trip configuration (including Customer Trip Purpose separate from vehicle Trip Types)
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter pickup location'),
        'Coimbatore',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Where are you travelling to?'),
        'Kodaikanal',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. 40'),
        '36',
      );
      bookingProvider.setDepartureDate(
        DateTime.now().add(const Duration(days: 2)),
      );
      bookingProvider.setReturnDate(
        DateTime.now().add(const Duration(days: 4)),
      );
      bookingProvider.setPickupTime(const TimeOfDay(hour: 7, minute: 30));
      bookingProvider.setTripPurpose('Corporate Team');
      await tester.pumpAndSettle();

      // Vehicle-level Trip Types remain untouched by Customer Trip Purpose selection
      expect(bookingVehicle.tripTypes, const ['Round Trip']);

      await tester.ensureVisible(find.text('Save and Next'));
      await tester.tap(find.text('Save and Next'));
      await tester.pumpAndSettle();
      expect(find.byType(ContactDetailsScreen), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('contact_name_input')),
        'Arun Kumar',
      );
      await tester.enterText(
        find.byKey(const ValueKey('contact_phone_input')),
        '9876543210',
      );
      await tester.tap(find.text('Confirm Booking'));
      await tester.pumpAndSettle();

      expect(find.text('Fare & payment'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Booking'));
      await tester.pumpAndSettle();
      expect(find.byType(PaymentScreen), findsOneWidget);

      // Tap payment option -> duplicate tap is guarded, local booking recorded once
      await tester.tap(find.text('Pay by any UPI App'));
      await tester.tap(find.text('Pay by any UPI App'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text('Booking Confirmed!'), findsOneWidget);
      expect(
        find.textContaining('pending backend integration'),
        findsOneWidget,
      );
      expect(enquiryProvider.countAll, initialTripCount + 1);
      final addedTrip = enquiryProvider.trips.first;
      expect(addedTrip.vehicleId, 'phase4_book_01');
      expect(addedTrip.title, 'Scania Tour Express');
      expect(addedTrip.route, 'Coimbatore → Kodaikanal');
      expect(addedTrip.vehicle?.acFacilityType, 'Dual Chiller');

      // Open MyEnquiry -> Back to Home (My Booking tab) -> tap newly recorded card -> opens BookingDetails -> tap vehicle card -> opens full VehicleDetails
      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();
      expect(find.byType(MyEnquiryScreen), findsOneWidget);
      expect(find.text('Scania Tour Express'), findsOneWidget);
      expect(find.text('Coimbatore → Kodaikanal'), findsOneWidget);

      await tester.tap(find.text('Scania Tour Express'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      expect(find.text('Booking Details'), findsOneWidget);
      expect(find.text('Scania Tour Express'), findsOneWidget);
      expect(find.text('Corporate Team'), findsOneWidget);
      expect(find.text('TTB426873'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey('booking_details_vehicle_card')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Dual Chiller'), findsOneWidget);
      expect(find.text('TN 38 P4 2026'), findsWidgets);
    },
  );
}
