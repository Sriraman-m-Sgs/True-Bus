import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_booking_details_screen.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/profile/presentation/owner_profile_screen.dart';
import 'package:true_travels/owner_module/subscription/presentation/owner_subscription_screen.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/contact_details_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/fare_payment_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/payment_screen.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/presentation/my_enquiry_screen.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/presentation/wishlist_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'Phase 7 End-to-End: Owner Listing -> Preview -> CustomerVehicleModel -> Details -> Wishlist -> Booking/Trip Purpose -> MyEnquiry -> OwnerBookingDetails (with private document isolation)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('phase7_e2e_dev');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      // 1. Owner configures Steps 1-3 including private docs and website amenities
      final listingProvider = OwnerVehicleListingProvider();
      addTearDown(listingProvider.dispose);
      listingProvider.setVehicleCategory('Tourist Bus');
      listingProvider.setSeatingCapacity('45');
      listingProvider.setAcType('AC');
      listingProvider.setSeatingLayout('2+2 Pushback');
      listingProvider.setFuelType('Diesel (BS-VI)');
      listingProvider.setPricePerKm('28');
      listingProvider.setBaseCity('Coimbatore');
      listingProvider.setState('Tamil Nadu');
      listingProvider.setMfgYear('2025');
      listingProvider.setSelectedAmenities(['Pushback Seats', 'GPS Tracking', 'USB Ports']);
      listingProvider.validateAndUploadDocument(
        docKey: 'rc',
        fileNameOrPath: 'secret_rc_owner_doc.pdf',
        filePath: '/private/docs/secret_rc_owner_doc.pdf',
        fileSizeBytes: 24576,
      );
      listingProvider.validateAndUploadDocument(
        docKey: 'permit',
        fileNameOrPath: 'secret_permit_doc.pdf',
        filePath: '/private/docs/secret_permit_doc.pdf',
        fileSizeBytes: 24576,
      );
      listingProvider.validateAndUploadDocument(
        docKey: 'fitness',
        fileNameOrPath: 'secret_fitness_doc.pdf',
        filePath: '/private/docs/secret_fitness_doc.pdf',
        fileSizeBytes: 24576,
      );

      final preview = OwnerListingPreviewData.fromListingState(
        listingProvider,
        vehicleName: 'Benz Touring Liner',
        regNumber: 'TN 38 P7 7777',
      );
      final customerModel = CustomerVehicleModel.fromOwnerPreview(preview);

      expect(customerModel.isDocumentsVerified, isFalse);
      expect(customerModel.suitableFor, isEmpty);
      expect(customerModel.effectiveHasAc, isTrue);
      expect(customerModel.amenities, const ['USB Ports', 'Pushback Seats', 'GPS Tracking']);

      // 2. Render Customer VehicleDetailsScreen -> verify privacy & no vehicle Suitable For
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: customerModel),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Benz Touring Liner'), findsOneWidget);
      expect(find.text('Verification Pending'), findsOneWidget);
      expect(find.text('Coimbatore'), findsOneWidget);
      expect(find.text('Family Trips'), findsNothing);
      expect(find.text('Corporate Tours'), findsNothing);
      expect(find.textContaining('secret_rc_owner_doc.pdf'), findsNothing);
      expect(find.textContaining('secret_permit_doc.pdf'), findsNothing);
      expect(find.textContaining('secret_fitness_doc.pdf'), findsNothing);

      // 3. Toggle Wishlist and verify item preserves CustomerVehicleModel
      await tester.tap(
        find.descendant(
          of: find.byType(VehicleDetailsScreen),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName ==
                    'Assets/traveller_module/home_assets/hear_icon_2.png',
          ),
        ),
      );
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(VehicleDetailsScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      // Open Book Now -> BookingScreen
      await tester.tap(find.text('Book Now'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingScreen), findsOneWidget);

      final bookingCtx = tester.element(find.byType(BookingScreen));
      final bookingProvider = Provider.of<BookingProvider>(
        bookingCtx,
        listen: false,
      );
      final enquiryProvider = Provider.of<EnquiryProvider>(
        bookingCtx,
        listen: false,
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Enter pickup location'),
        'Coimbatore',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Where are you travelling to?'),
        'Munnar',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. 40'),
        '32',
      );
      bookingProvider.setDepartureDate(
        DateTime.now().add(const Duration(days: 2)),
      );
      bookingProvider.setReturnDate(
        DateTime.now().add(const Duration(days: 4)),
      );
      bookingProvider.setPickupTime(const TimeOfDay(hour: 6, minute: 45));
      bookingProvider.setTripPurpose('Wedding & Event');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save and Next'));
      await tester.tap(find.text('Save and Next'));
      await tester.pumpAndSettle();
      expect(find.byType(ContactDetailsScreen), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('contact_name_input')),
        'Karthik Raja',
      );
      await tester.enterText(
        find.byKey(const ValueKey('contact_phone_input')),
        '9876543210',
      );
      await tester.tap(find.text('Confirm Booking'));
      await tester.pumpAndSettle();

      // FarePaymentScreen shows dynamic quote pending copy and truthful demo caption
      expect(find.byType(FarePaymentScreen), findsOneWidget);
      expect(
        find.text('Demo request preview · Payment & server confirmation pending'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Booking'));
      await tester.pumpAndSettle();

      // PaymentScreen shows aligned quote pending & truthful demo copy
      expect(find.byType(PaymentScreen), findsOneWidget);
      expect(find.text('Quote pending owner confirmation'), findsOneWidget);
      expect(find.text('Demo Payment Preview'), findsOneWidget);

      await tester.tap(find.text('Pay by any UPI App'));
      await tester.pumpAndSettle();
      expect(find.text('Booking Confirmed!'), findsOneWidget);
      expect(enquiryProvider.trips.first.tripPurpose, 'Wedding & Event');

      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();

      // MyEnquiryScreen displays Customer Trip Purpose
      expect(find.byType(MyEnquiryScreen), findsOneWidget);
      expect(find.text('Purpose: Wedding & Event'), findsOneWidget);

      // 4. Verify WishlistScreen retains same CustomerVehicleModel
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  'Assets/traveller_module/home_assets/heart_icon_1.png',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WishlistScreen), findsOneWidget);
      expect(find.text('Benz Touring Liner'), findsOneWidget);

      // 5. Verify OwnerBookingDetailsScreen reads Customer Trip Purpose separately from Vehicle Trip Types
      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<BookingProvider>.value(
            value: bookingProvider,
            child: const MaterialApp(home: OwnerBookingDetailsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Trip Purpose'), findsOneWidget);
      expect(find.text('Wedding & Event'), findsOneWidget);
    },
  );

  testWidgets(
    'Phase 7 Subscription & Profile consistency: aligned dates, synced plan, and no stale Pro Plan FAQ copy',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('phase7_e2e_dev');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        wrapWithProviders(
          const MaterialApp(home: Scaffold(body: OwnerProfileScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(OwnerSubscriptionProvider.unavailablePlanLabel), findsOneWidget);
      expect(find.text(OwnerSubscriptionProvider.unavailableSummary), findsOneWidget);
      expect(find.text('Growing Fleet'), findsNothing);
      expect(find.text('Valid till: 31 Dec 2026'), findsNothing);
      expect(find.text('Pro Plan'), findsNothing);
      expect(find.text('Valid till Nov 22, 2026'), findsNothing);

      await tester.ensureVisible(find.text('Help & Support'));
      await tester.tap(find.text('Help & Support'));
      await tester.pumpAndSettle();
      expect(find.text('What do the Listing Plans include?'), findsOneWidget);
      expect(find.text('What does the Pro Plan include?'), findsNothing);
      Navigator.of(
        tester.element(find.text('What do the Listing Plans include?')),
      ).pop();
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.text(OwnerSubscriptionProvider.unavailablePlanLabel),
      );
      await tester.tap(
        find.text(OwnerSubscriptionProvider.unavailablePlanLabel),
      );
      await tester.pumpAndSettle();
      expect(find.byType(OwnerSubscriptionScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('subscription_backend_pending_note')),
        findsOneWidget,
      );
    },
  );
}

