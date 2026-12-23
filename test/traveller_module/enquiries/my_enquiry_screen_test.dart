import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/services/firestore_service.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_details_screen.dart';
import 'package:true_travels/traveller_module/features/enquiries/presentation/my_enquiry_screen.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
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

      await tester.pumpWidget(
        wrapWithProviders(
          const MaterialApp(home: Scaffold(body: MyEnquiryScreen())),
        ),
      );
      await tester.pumpAndSettle();

      // Verify top bar and header titles
      expect(find.text('My bookings'), findsOneWidget);
      expect(find.text('My Bookings'), findsOneWidget);
      expect(find.text('4 Trips'), findsOneWidget);
      expect(
        find.text('Manage your scheduled & past journeys'),
        findsOneWidget,
      );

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
      await tester.tap(find.byKey(const ValueKey('filter_chip_Upcoming')));
      await tester.pumpAndSettle();
      expect(find.text('Tourist Bus'), findsOneWidget);
      expect(find.text('Scania Metrolink Executive'), findsOneWidget);
      expect(find.text('Tempo Van'), findsNothing);

      // Verify concierge help banner
      expect(find.text('Need help with a trip?'), findsOneWidget);
      expect(find.text('24/7 dedicated travel concierge'), findsOneWidget);
      expect(find.text('Chat'), findsOneWidget);

      // Switch back to 'All' filter and tap View Details on ALL FOUR bookings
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
}
