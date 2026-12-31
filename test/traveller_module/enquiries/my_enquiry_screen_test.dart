import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/services/firestore_service.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_details_screen.dart';
import 'package:true_travels/traveller_module/features/enquiries/presentation/my_enquiry_screen.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/data/demo_vehicle_data.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'MyEnquiryScreen renders header, filter chips, banner card, and enquiry cards',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      final enquiryProvider = EnquiryProvider();
      addTearDown(enquiryProvider.dispose);
      expect(enquiryProvider.countAll, 0);

      for (final trip in const [
        BookingTripItem(
          id: 'TTB426873',
          title: 'Tourist Bus',
          status: 'Confirmed',
          category: 'Upcoming',
          route: 'Coimbatore → Ooty',
          date: '12 Jan 2027',
          seatCapacity: '32 Seats Available',
          seatsBooked: '28 Seats',
          imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_2.jpg',
          vehicleFare: '₹ 28,000',
          taxesAndCharges: '₹ 2,800',
          totalPaid: '₹ 30,800',
          paymentStatus: 'Paid',
          paymentMode: 'UPI',
          transactionId: 'UPI786543218',
        ),
        BookingTripItem(
          id: 'TTB427105',
          title: 'Scania Metrolink Executive',
          status: 'Confirmed',
          category: 'Upcoming',
          route: 'Chennai → Kodaikanal',
          date: '28 Jan 2027',
          seatCapacity: '45 Seats Available',
          seatsBooked: '40 Seats',
          imageAsset: 'Assets/traveller_module/images/bus_example_1.png',
          tripPurpose: 'Corporate Outing',
          vehicleFare: '₹ 42,000',
          taxesAndCharges: '₹ 4,200',
          totalPaid: '₹ 46,200',
          paymentStatus: 'Paid',
          paymentMode: 'Card',
          transactionId: 'CRD912405632',
        ),
        BookingTripItem(
          id: 'TTB425890',
          title: 'Tempo Van',
          status: 'Completed',
          category: 'Completed',
          route: 'Coimbatore → Munnar',
          date: '14 Oct 2026',
          seatCapacity: '12 Seats Available',
          seatsBooked: '10 Seats',
          imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg',
          tripPurpose: 'Family Trip',
          vehicleFare: '₹ 14,000',
          taxesAndCharges: '₹ 1,400',
          totalPaid: '₹ 15,400',
          paymentStatus: 'Paid',
          paymentMode: 'UPI',
          transactionId: 'UPI654209114',
        ),
        BookingTripItem(
          id: 'TTB424618',
          title: 'Tempo Traveller',
          status: 'Completed',
          category: 'Completed',
          route: 'Madurai → Rameswaram',
          date: '28 Sep 2026',
          seatCapacity: '17 Seats Available',
          seatsBooked: '15 Seats',
          imageAsset:
              'Assets/traveller_module/home_assets/traveler_example_image_1.png',
          tripPurpose: 'Temple Tour',
          vehicleFare: '₹ 18,500',
          taxesAndCharges: '₹ 1,850',
          totalPaid: '₹ 20,350',
          paymentStatus: 'Paid',
          paymentMode: 'Net Banking',
          transactionId: 'NBK503817420',
        ),
      ]) {
        enquiryProvider.addBookingTrip(trip);
      }

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<EnquiryProvider>.value(
            value: enquiryProvider,
            child: const MaterialApp(home: Scaffold(body: MyEnquiryScreen())),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify top bar and website header titles
      expect(find.text('My bookings'), findsOneWidget);
      expect(find.text('My Bookings'), findsOneWidget);
      expect(find.text('(4)'), findsOneWidget);
      expect(
        find.text(
          'Track your trips: Request → Owner Approval → 20% Advance Payment → Confirmed.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('my_bookings_browse_vehicles_button')),
        findsOneWidget,
      );
      expect(find.text('Browse Vehicles'), findsOneWidget);
      expect(find.text('1. Requested'), findsWidgets);
      expect(find.text('2. Accepted'), findsWidgets);
      expect(find.text('3. 20% Paid'), findsWidgets);
      // Do not fabricate a Cancel button when no cancellation API exists
      expect(find.text('Cancel'), findsNothing);

      // Verify filter chips exist
      expect(find.byKey(const ValueKey('filter_chip_All')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('filter_chip_Upcoming')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('filter_chip_Completed')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('filter_chip_Cancelled')),
        findsOneWidget,
      );

      // Verify default 'All' state displays all 4 bookings (2 Upcoming, 2 Completed)
      expect(find.text('Tourist Bus'), findsOneWidget);
      expect(find.text('Scania Metrolink Executive'), findsOneWidget);

      // Tap 'Upcoming' filter chip -> exactly 2 upcoming bookings
      await tester.ensureVisible(
        find.byKey(const ValueKey('filter_chip_Upcoming')),
      );
      await tester.tap(find.byKey(const ValueKey('filter_chip_Upcoming')));
      await tester.pumpAndSettle();

      expect(find.text('Tourist Bus'), findsOneWidget);
      expect(find.text('Scania Metrolink Executive'), findsOneWidget);
      expect(find.text('Tempo Van'), findsNothing);
      expect(find.text('Tempo Traveller'), findsNothing);

      // Tap 'Completed' filter chip -> exactly 2 completed bookings
      await tester.ensureVisible(
        find.byKey(const ValueKey('filter_chip_Completed')),
      );
      await tester.tap(find.byKey(const ValueKey('filter_chip_Completed')));
      await tester.pumpAndSettle();

      expect(find.text('Tourist Bus'), findsNothing);
      expect(find.text('Scania Metrolink Executive'), findsNothing);
      expect(find.text('Tempo Van'), findsOneWidget);
      expect(find.text('Tempo Traveller'), findsOneWidget);

      // Switch back to Upcoming and All repeatedly -> no duplicate cards or mismatched status
      await tester.ensureVisible(
        find.byKey(const ValueKey('filter_chip_Upcoming')),
      );
      await tester.tap(find.byKey(const ValueKey('filter_chip_Upcoming')));
      await tester.pumpAndSettle();
      expect(find.text('Tourist Bus'), findsOneWidget);
      expect(find.text('Scania Metrolink Executive'), findsOneWidget);
      expect(find.text('Tempo Van'), findsNothing);

      // Verify concierge help banner
      final bannerScrollable = find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Need help with a trip?'),
        200,
        scrollable: bannerScrollable,
      );
      await tester.pumpAndSettle();
      expect(find.text('Need help with a trip?'), findsOneWidget);
      expect(find.text('24/7 dedicated travel concierge'), findsOneWidget);
      expect(find.text('Chat'), findsOneWidget);

      // Switch back to 'All' filter and tap View Details on ALL FOUR bookings
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('filter_chip_All')),
        -200,
        scrollable: bannerScrollable,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('filter_chip_All')));
      await tester.tap(find.byKey(const ValueKey('filter_chip_All')));
      await tester.pumpAndSettle();

      final listScrollable = find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first;

      const expectedBookings = <({
        String title,
        String id,
        String date,
        String route,
        String totalPaid,
        String txnId,
        String otherTitle,
        String otherId,
      })>[
        (
          title: 'Tourist Bus',
          id: 'TTB426873',
          date: '12 Jan 2027',
          route: 'Coimbatore → Ooty',
          totalPaid: '₹ 30,800',
          txnId: 'UPI786543218',
          otherTitle: 'Tempo Van',
          otherId: 'TTB427105',
        ),
        (
          title: 'Scania Metrolink Executive',
          id: 'TTB427105',
          date: '28 Jan 2027',
          route: 'Chennai → Kodaikanal',
          totalPaid: '₹ 46,200',
          txnId: 'CRD912405632',
          otherTitle: 'Tourist Bus',
          otherId: 'TTB426873',
        ),
        (
          title: 'Tempo Van',
          id: 'TTB425890',
          date: '14 Oct 2026',
          route: 'Coimbatore → Munnar',
          totalPaid: '₹ 15,400',
          txnId: 'UPI654209114',
          otherTitle: 'Tourist Bus',
          otherId: 'TTB426873',
        ),
        (
          title: 'Tempo Traveller',
          id: 'TTB424618',
          date: '28 Sep 2026',
          route: 'Madurai → Rameswaram',
          totalPaid: '₹ 20,350',
          txnId: 'NBK503817420',
          otherTitle: 'Tempo Van',
          otherId: 'TTB425890',
        ),
      ];

      for (final b in expectedBookings) {
        await tester.scrollUntilVisible(
          find.text(b.title),
          200,
          scrollable: listScrollable,
        );
        await tester.pumpAndSettle();

        final cardAncestor = find.ancestor(
          of: find.text(b.title),
          matching: find.byType(GestureDetector),
        );
        await tester.tap(
          find
              .descendant(
                of: cardAncestor.first,
                matching: find.text('View Details'),
              )
              .first,
        );
        await tester.pumpAndSettle();

        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(find.text('Booking Details'), findsOneWidget);
        expect(find.text('Booking information'), findsOneWidget);
        expect(find.text(b.title), findsOneWidget);
        expect(find.text(b.id), findsOneWidget);
        expect(find.text(b.date), findsNWidgets(2));
        expect(find.text(b.route), findsNWidgets(2));
        expect(find.text(b.totalPaid), findsOneWidget);
        expect(find.text(b.txnId), findsOneWidget);
        expect(find.text(b.otherTitle), findsNothing);
        expect(find.text(b.otherId), findsNothing);

        Navigator.of(tester.element(find.byType(BookingDetailsScreen))).pop();
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'MyEnquiryScreen forwards CustomerVehicleModel via BookingTripItem.vehicle and vehicleId lookup while parsing EnquiryModel.vehicle',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      // Verify EnquiryModel.fromFirestore parses nested vehicle safely & leaves legacy null
      final parsedWithVehicle = EnquiryModel.fromFirestore({
        'vehicle_id': 'enq_veh_01',
        'vehicle_name': 'BharatBenz Enquiry Coach',
        'vehicle': {
          'vehicle_id': 'enq_veh_01',
          'title': 'BharatBenz Enquiry Coach',
          'ownerVehicleType': 'Luxury Bus',
          'seatingCapacity': 44,
          'acFacilityType': 'Single Chiller',
          'serviceAreas': ['Madurai'],
          'tripTypes': ['Round Trip'],
        },
      }, 'enq_1');
      expect(parsedWithVehicle.vehicle, isNotNull);
      expect(parsedWithVehicle.vehicle!.acFacilityType, 'Single Chiller');
      final parsedLegacy = EnquiryModel.fromFirestore({
        'vehicle_id': 'legacy_id',
        'vehicle_name': 'Legacy Vehicle',
      }, 'enq_2');
      expect(parsedLegacy.vehicle, isNull);

      final enquiryProvider = EnquiryProvider();
      final homeProvider = TravellerHomeProvider();
      homeProvider.setCatalogVehicles([
        DemoVehicleData.vanAndUrbaniaVehicles.firstWhere(
          (v) => v['vehicle_id'] == 'demo_urbania_01',
        ),
      ]);
      addTearDown(enquiryProvider.dispose);
      addTearDown(homeProvider.dispose);

      // 1) Directly linked BookingTripItem.vehicle
      final directVehicle = CustomerVehicleModel(
        vehicleId: 'enq_direct_01',
        vehicleName: 'Eicher Enquiry Express',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        regNumber: 'TN 45 EN 9090',
        seatingCapacity: 38,
        mfgYear: 2024,
        luggageSpace: 'Yes',
        fuelType: 'Diesel',
        seatingConfiguration: 'Seater',
        seatingLayout: '2+2',
        hasAc: true,
        acFacilityType: 'Single Chiller',
        amenities: const ['AC', 'Reclining', 'Reading Light'],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
        interiorPhoto: 'Assets/traveller_module/images/bus_example_2.png',
        serviceAreas: const ['Madurai', 'Rameswaram'],
        tripTypes: const ['Round Trip'],
        rating: '4.9',
      );
      enquiryProvider.addBookingTrip(
        BookingTripItem(
          id: 'BK-901',
          title: 'Eicher Enquiry Express',
          status: 'Confirmed',
          category: 'Upcoming',
          route: 'Madurai → Rameswaram',
          date: '20 Dec 2026',
          seatCapacity: '38 Seats',
          rating: 4.9,
          imageAsset: 'Assets/traveller_module/images/bus_example_1.png',
          vehicleId: directVehicle.vehicleId,
          vehicle: directVehicle,
        ),
      );

      // 2) Linked via vehicleId matching known catalog vehicle (Demo Urbania)
      enquiryProvider.addBookingTrip(
        const BookingTripItem(
          id: 'BK-902',
          title: 'Urbania Enquiry Trip',
          status: 'Confirmed',
          category: 'Upcoming',
          route: 'Chennai → Mahabalipuram',
          date: '22 Dec 2026',
          seatCapacity: '10 Seats',
          rating: 4.7,
          imageAsset: 'Assets/traveller_module/home_assets/tembo_image_3.png',
          vehicleId: 'demo_urbania_01',
        ),
      );

      await tester.pumpWidget(
        wrapWithProviders(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<EnquiryProvider>.value(
                value: enquiryProvider,
              ),
              ChangeNotifierProvider<TravellerHomeProvider>.value(
                value: homeProvider,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: MyEnquiryScreen()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap direct linked enquiry card -> opens BookingDetailsScreen with actual data; tapping vehicle card opens VehicleDetailsScreen
      await tester.tap(find.text('Eicher Enquiry Express'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      expect(find.text('BK-901'), findsOneWidget);
      expect(find.text('Eicher Enquiry Express'), findsOneWidget);
      expect(find.text('20 Dec 2026'), findsNWidgets(2));
      expect(find.text('Madurai → Rameswaram'), findsNWidgets(2));
      expect(find.text('TTB426873'), findsNothing);
      expect(find.text('₹ 30,800'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey('booking_details_vehicle_card')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('38 Seater'), findsOneWidget);
      expect(find.text('2024 Model'), findsOneWidget);
      expect(find.text('Single Chiller'), findsOneWidget);
      expect(find.text('TN 45 EN 9090'), findsWidgets);
      expect(find.text('Madurai'), findsOneWidget);
      expect(find.text('Rameswaram'), findsOneWidget);
      expect(find.text('Round Trip'), findsOneWidget);
      expect(find.text('Reading Light'), findsWidgets);
      expect(
        find.byKey(const ValueKey('customer_details_thumbnail_1')),
        findsOneWidget,
      );

      Navigator.of(tester.element(find.byType(VehicleDetailsScreen))).pop();
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(BookingDetailsScreen))).pop();
      await tester.pumpAndSettle();

      // Tap vehicleId-linked Demo Urbania card -> opens BookingDetailsScreen, then vehicle card resolves Demo model cleanly
      await tester.tap(find.text('Urbania Enquiry Trip'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      expect(find.text('BK-902'), findsOneWidget);
      expect(find.text('Urbania Enquiry Trip'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('booking_details_vehicle_card')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Force Urbania 10 Seater'), findsOneWidget);
      expect(find.text('10 Seater'), findsOneWidget);
      expect(find.text('Demo Preview'), findsOneWidget);
    },
  );

  testWidgets(
    'MyEnquiryScreen opens BookingDetailsScreen for unlinked items and preserves legacy VehicleDetailsScreen fallback from BookingDetails vehicle card',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      final enquiryProvider = EnquiryProvider();
      addTearDown(enquiryProvider.dispose);
      enquiryProvider.addBookingTrip(
        const BookingTripItem(
          id: 'BK-LEGACY',
          title: 'Tempo Traveller',
          status: 'Confirmed',
          category: 'Upcoming',
          route: 'Salem → Yercaud',
          date: '30 Dec 2026',
          seatCapacity: '12 Seats Available',
          rating: 4.5,
          imageAsset:
              'Assets/traveller_module/home_assets/traveler_example_image_1.png',
        ),
      );

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<EnquiryProvider>.value(
            value: enquiryProvider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: MyEnquiryScreen()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Salem → Yercaud'));
      await tester.pumpAndSettle();

      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      expect(find.text('BK-LEGACY'), findsOneWidget);
      expect(find.text('Salem → Yercaud'), findsNWidgets(2));

      await tester.tap(
        find.byKey(const ValueKey('booking_details_vehicle_card')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Tempo Traveller'), findsOneWidget);
      expect(find.text('Tempo Information'), findsOneWidget);
      expect(find.text('30 Seater'), findsOneWidget);
    },
  );

  testWidgets(
    'MyEnquiryScreen categorizes Pending/Accepted/Confirmed under Upcoming, Completed under Completed, and Cancelled/Rejected under Cancelled with accurate counts and empty state',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      final enquiryProvider = EnquiryProvider();
      addTearDown(enquiryProvider.dispose);

      for (final trip in const [
        BookingTripItem(
          id: 'B-1',
          bookingCode: 'TBK-1',
          bookingStatusCode: '1',
          title: 'Pending Bus',
          status: 'Pending',
          category: 'Upcoming',
          route: 'A → B',
          date: '10 Feb 2027',
          seatCapacity: '40 Seats',
          imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_2.jpg',
        ),
        BookingTripItem(
          id: 'B-2',
          bookingCode: 'TBK-2',
          bookingStatusCode: '2',
          title: 'Accepted Bus',
          status: 'Accepted',
          category: 'Upcoming',
          route: 'C → D',
          date: '12 Feb 2027',
          seatCapacity: '30 Seats',
          imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_2.jpg',
        ),
        BookingTripItem(
          id: 'B-3',
          bookingCode: 'TBK-3',
          bookingStatusCode: '3',
          title: 'Confirmed Bus',
          status: 'Confirmed',
          category: 'Upcoming',
          route: 'E → F',
          date: '14 Feb 2027',
          seatCapacity: '45 Seats',
          imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_2.jpg',
        ),
        BookingTripItem(
          id: 'B-4',
          bookingCode: 'TBK-4',
          bookingStatusCode: '6',
          title: 'Completed Bus',
          status: 'Completed',
          category: 'Completed',
          route: 'G → H',
          date: '15 Jan 2027',
          seatCapacity: '20 Seats',
          imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg',
        ),
        BookingTripItem(
          id: 'B-5',
          bookingCode: 'TBK-5',
          bookingStatusCode: '5',
          title: 'Customer Cancelled Bus',
          status: 'Cancelled',
          category: 'Cancelled',
          route: 'I → J',
          date: '16 Feb 2027',
          seatCapacity: '25 Seats',
          imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg',
        ),
        BookingTripItem(
          id: 'B-6',
          bookingCode: 'TBK-6',
          bookingStatusCode: '4',
          title: 'Owner Rejected Bus',
          status: 'Rejected',
          category: 'Cancelled',
          route: 'K → L',
          date: '18 Feb 2027',
          seatCapacity: '18 Seats',
          imageAsset: 'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg',
        ),
      ]) {
        enquiryProvider.addBookingTrip(trip);
      }

      expect(enquiryProvider.countAll, 6);
      expect(enquiryProvider.countUpcoming, 3);
      expect(enquiryProvider.countCompleted, 1);
      expect(enquiryProvider.countCancelled, 2);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<EnquiryProvider>.value(
            value: enquiryProvider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: MyEnquiryScreen()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Upcoming filter shows Pending, Accepted, Confirmed only
      await tester.ensureVisible(
        find.byKey(const ValueKey('filter_chip_Upcoming')),
      );
      await tester.tap(find.byKey(const ValueKey('filter_chip_Upcoming')));
      await tester.pumpAndSettle();
      expect(find.text('Pending Bus'), findsOneWidget);
      expect(find.text('Accepted Bus'), findsOneWidget);
      expect(find.text('Confirmed Bus'), findsOneWidget);
      expect(find.text('Completed Bus'), findsNothing);
      expect(find.text('Customer Cancelled Bus'), findsNothing);
      expect(find.text('Owner Rejected Bus'), findsNothing);

      // Completed filter excludes Cancelled & Rejected strictly
      await tester.ensureVisible(
        find.byKey(const ValueKey('filter_chip_Completed')),
      );
      await tester.tap(find.byKey(const ValueKey('filter_chip_Completed')));
      await tester.pumpAndSettle();
      expect(find.text('Completed Bus'), findsOneWidget);
      expect(find.text('Customer Cancelled Bus'), findsNothing);
      expect(find.text('Owner Rejected Bus'), findsNothing);

      // Cancelled filter includes both Cancelled and Rejected
      final cancelledChip = find.byKey(const ValueKey('filter_chip_Cancelled'));
      await tester.ensureVisible(cancelledChip);
      await tester.tap(cancelledChip);
      await tester.pumpAndSettle();
      expect(find.text('Customer Cancelled Bus'), findsOneWidget);
      expect(find.text('Owner Rejected Bus'), findsOneWidget);
      expect(find.text('Completed Bus'), findsNothing);
      expect(find.text('Pending Bus'), findsNothing);

      // Empty states for Upcoming, Completed, and Cancelled when no items match
      final emptyProvider = EnquiryProvider();
      addTearDown(emptyProvider.dispose);
      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<EnquiryProvider>.value(
            value: emptyProvider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: MyEnquiryScreen()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      emptyProvider.setSelectedTab('Upcoming');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('my_bookings_empty_state')), findsOneWidget);
      expect(find.text('No upcoming bookings found'), findsOneWidget);

      emptyProvider.setSelectedTab('Completed');
      await tester.pumpAndSettle();
      expect(find.text('No completed bookings found'), findsOneWidget);

      emptyProvider.setSelectedTab('Cancelled');
      await tester.pumpAndSettle();
      expect(find.text('No cancelled bookings found'), findsOneWidget);
    },
  );
}
