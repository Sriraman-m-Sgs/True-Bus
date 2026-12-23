import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/services/firestore_service.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/listing_workspace_screen.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/data/demo_vehicle_data.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'Owner newly submitted vehicle stays visible in Owner Module as Verification Pending and never enters Customer discovery',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      FirestoreService.resetMockState();
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
        FirestoreService.resetMockState();
      });

      final listingProvider = OwnerVehicleListingProvider();
      addTearDown(listingProvider.dispose);

      listingProvider.setVehicleType('Luxury Bus');
      listingProvider.setSeatingCapacity('42');
      listingProvider.setMfgYear('2025');
      listingProvider.setLuggageSpace('Yes');
      listingProvider.setFuelType('Diesel');
      listingProvider.setSeatingConfiguration('Seater');
      listingProvider.setSeatingLayout('2+2');
      listingProvider.setSelectedAmenities(['AC', 'Reclining', 'GPS Tracker']);
      listingProvider.setAcFacilityType('Dual Chiller');
      listingProvider.setExteriorPhoto(
        'Assets/traveller_module/images/bus_example_1.png',
      );
      listingProvider.setInteriorPhoto(
        'Assets/traveller_module/images/bus_example_2.png',
      );
      listingProvider.addServiceDistrict('Coimbatore');
      listingProvider.toggleTripType('Round Trip');
      listingProvider.validateAndUploadDocument(
        docKey: 'rc',
        fileNameOrPath: 'owner_private_rc_doc.pdf',
        filePath: '/private/owner_private_rc_doc.pdf',
        fileSizeBytes: 12000,
      );
      listingProvider.validateAndUploadDocument(
        docKey: 'insurance',
        fileNameOrPath: 'owner_private_ins.jpg',
        filePath: '/private/owner_private_ins.jpg',
        fileSizeBytes: 12000,
      );
      listingProvider.validateAndUploadDocument(
        docKey: 'fitness',
        fileNameOrPath: 'owner_private_fc.pdf',
        filePath: '/private/owner_private_fc.pdf',
        fileSizeBytes: 12000,
      );

      // Preview stays 'Verification Pending' and Customer model stays unverified + document-free
      final preview = OwnerListingPreviewData.fromListingState(
        listingProvider,
        vehicleName: 'Pending Owner Liner',
        regNumber: 'TN 38 PN 9001',
      );
      expect(preview.verificationStatus, 'Verification Pending');
      final customerMapped = CustomerVehicleModel.fromOwnerPreview(preview);
      expect(customerMapped.isDocumentsVerified, isFalse);

      // Submitting locally adds pending vehicle to Owner fleet only with 'Verification Pending'
      final submitted = listingProvider.recordSubmittedPendingListing(
        vehicleName: 'Pending Owner Liner',
        regNumber: 'TN 38 PN 9001',
      );
      expect(submitted.status, 'under_review');
      expect(submitted.verificationBadge, 'Verification Pending');

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: listingProvider,
            child: const MaterialApp(
              home: Scaffold(body: ListingWorkspaceScreen()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pending Owner Liner'), findsOneWidget);
      expect(find.text('Verification Pending'), findsWidgets);

      // Owner preview from submitted pending vehicle still shows 'Verification Pending', not 'Verified'
      await tester.ensureVisible(find.text('Pending Owner Liner'));
      await tester.tap(find.text('Pending Owner Liner'));
      await tester.pumpAndSettle();
      expect(find.byType(OwnerListingPreviewScreen), findsOneWidget);
      expect(find.text('Verification Pending'), findsOneWidget);
      expect(find.text('Verified'), findsNothing);

      // Pending vehicle must NEVER appear in Customer discovery or Firestore approved stream
      final homeProvider = TravellerHomeProvider();
      addTearDown(homeProvider.dispose);
      expect(
        homeProvider.filteredHomeVehicles.any(
          (v) => (v['title'] ?? '').toString() == 'Pending Owner Liner',
        ),
        isFalse,
      );
      expect(
        homeProvider.filteredCatalogVehicles.any(
          (v) => (v['title'] ?? '').toString() == 'Pending Owner Liner',
        ),
        isFalse,
      );
      final approvedStreamItems =
          await FirestoreService.getApprovedVehiclesStream().first;
      expect(
        approvedStreamItems.any(
          (v) =>
              v.status != 'approved' ||
              v.verificationBadge != 'Verified Documents',
        ),
        isFalse,
      );
    },
  );

  test(
    'Customer discovery strictly excludes pending, unverified, paused, and rejected vehicles across Home, Catalogue, Search, and findVehicleById',
    () {
      final homeProvider = TravellerHomeProvider();
      addTearDown(homeProvider.dispose);

      final verifiedVehicle = {
        ...DemoVehicleData.verifiedApprovedDummyVehicle,
      };
      final pendingVehicle = <String, dynamic>{
        'vehicle_id': 'pend_01',
        'title': 'Pending Verification Bus',
        'category': 'Bus',
        'ownerVehicleType': 'Luxury Bus',
        'status': 'under_review',
        'verification_status': 'verification_pending',
        'verification_badge': 'Verification Pending',
        'isDocumentsVerified': false,
        'isDemo': false,
      };
      final approvedButUnverifiedVehicle = <String, dynamic>{
        'vehicle_id': 'unver_01',
        'title': 'Approved Without Docs Check',
        'category': 'Bus',
        'ownerVehicleType': 'Luxury Bus',
        'status': 'approved',
        'isDocumentsVerified': false,
        'isDemo': false,
      };
      final rejectedVehicle = <String, dynamic>{
        'vehicle_id': 'rej_01',
        'title': 'Rejected Compliance Coach',
        'category': 'Bus',
        'ownerVehicleType': 'Luxury Bus',
        'status': 'rejected',
        'verification_status': 'rejected',
        'verification_badge': 'Rejected',
        'isDocumentsVerified': false,
        'isDemo': false,
      };
      final pausedVehicle = <String, dynamic>{
        'vehicle_id': 'paused_01',
        'title': 'Paused Owner Bus',
        'category': 'Bus',
        'ownerVehicleType': 'Luxury Bus',
        'status': 'paused',
        'verification_status': 'verified',
        'isDocumentsVerified': true,
        'isDemo': false,
      };

      final incompleteFakeVerified = <String, dynamic>{
        'vehicle_id': 'incomplete_fake_01',
        'title': 'Incomplete Approved Bus',
        'category': 'Bus',
        'ownerVehicleType': 'Luxury Bus',
        'status': 'approved',
        'verification_status': 'verified',
        'isDocumentsVerified': true,
        'isDemo': false,
      };

      final mixedList = <Map<String, dynamic>>[
        verifiedVehicle,
        pendingVehicle,
        approvedButUnverifiedVehicle,
        rejectedVehicle,
        pausedVehicle,
        incompleteFakeVerified,
      ];

      homeProvider.setHomeVehicles(mixedList);
      homeProvider.setCatalogVehicles(mixedList);

      expect(
        homeProvider.filteredHomeVehicles.map((v) => v['vehicle_id']),
        equals(const ['verified_bus_scania_01']),
      );
      expect(
        homeProvider.filteredCatalogVehicles.map((v) => v['vehicle_id']),
        equals(const ['verified_bus_scania_01']),
      );
      expect(
        homeProvider.filterVehiclesByCategory('Bus').map((v) => v['vehicle_id']),
        equals(const ['verified_bus_scania_01']),
      );
      expect(homeProvider.findVehicleById('pend_01'), isNull);
      expect(homeProvider.findVehicleById('unver_01'), isNull);
      expect(homeProvider.findVehicleById('rej_01'), isNull);
      expect(homeProvider.findVehicleById('paused_01'), isNull);
      expect(homeProvider.findVehicleById('incomplete_fake_01'), isNull);
      expect(homeProvider.findVehicleById('verified_bus_scania_01'), isNotNull);

      homeProvider.setSearchQuery('Rejected');
      expect(homeProvider.filteredHomeVehicles, isEmpty);
      homeProvider.setSearchQuery('Pending');
      expect(homeProvider.filteredHomeVehicles, isEmpty);
      homeProvider.setSearchQuery('Incomplete');
      expect(homeProvider.filteredHomeVehicles, isEmpty);

      // Verify all 7 default legacy placeholders in Home & Catalog are Demo previews (never Verified or Approved)
      final defaultHomeProvider = TravellerHomeProvider();
      addTearDown(defaultHomeProvider.dispose);
      for (final id in const [
        'home_bus_01',
        'home_tempo_01',
        'home_bus_02',
        'home_tempo_02',
      ]) {
        final record = defaultHomeProvider.homeVehicles.firstWhere(
          (v) => v['vehicle_id'] == id,
        );
        expect(record['isDemo'], isTrue);
        expect(record['status'], isNull);
        expect(record['verification_status'], isNull);
        expect(record['isDocumentsVerified'], isNull);
        expect(record['regNumber'], isNull);
        expect(CustomerVehicleModel.fromMap(record).isVerifiedListing, isFalse);
      }
      for (final id in const ['cat_bus_01', 'cat_tempo_01', 'cat_bus_02']) {
        final record = defaultHomeProvider.catalogVehicles.firstWhere(
          (v) => v['vehicle_id'] == id,
        );
        expect(record['isDemo'], isTrue);
        expect(record['status'], isNull);
        expect(record['verification_status'], isNull);
        expect(record['isDocumentsVerified'], isNull);
        expect(record['regNumber'], isNull);
        expect(CustomerVehicleModel.fromMap(record).isVerifiedListing, isFalse);
      }
      // Only Scania Metrolink Executive is a complete Verified listing across default Home & Catalog
      expect(
        defaultHomeProvider.homeVehicleModels
            .where((m) => m.isVerifiedListing)
            .map((m) => m.vehicleId)
            .toList(),
        equals(const ['verified_bus_scania_01']),
      );
      expect(
        defaultHomeProvider.catalogVehicleModels
            .where((m) => m.isVerifiedListing)
            .map((m) => m.vehicleId)
            .toList(),
        equals(const ['verified_bus_scania_01']),
      );
    },
  );

  testWidgets(
    'Verified dummy vehicle appears in Customer Home and Catalogue, opens VehicleDetailsScreen with Verified status, and exposes zero private documents',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      // Verify dummy vehicle map omits any private RC / Insurance / Fitness document fields or paths
      final dummyMap = DemoVehicleData.verifiedApprovedDummyVehicle;
      expect(dummyMap.containsKey('documents'), isFalse);
      expect(dummyMap.containsKey('rc'), isFalse);
      expect(dummyMap.containsKey('insurance'), isFalse);
      expect(dummyMap.containsKey('fitness'), isFalse);

      // Verify typed CustomerVehicleModel retains all mandatory fields cleanly
      final dummyModel = DemoVehicleData.verifiedApprovedDummyVehicleModel;
      expect(dummyModel.vehicleName, 'Scania Metrolink Executive');
      expect(dummyModel.vehicleType, 'Luxury Bus');
      expect(dummyModel.category, 'Bus');
      expect(dummyModel.regNumber, 'TN 38 TB 4590');
      expect(dummyModel.seatingCapacity, 45);
      expect(dummyModel.mfgYear, 2025);
      expect(dummyModel.fuelType, 'Diesel');
      expect(dummyModel.seatingConfiguration, 'Seater');
      expect(dummyModel.seatingLayout, '2+2');
      expect(dummyModel.luggageSpace, 'Yes');
      expect(dummyModel.hasAc, isTrue);
      expect(dummyModel.acFacilityType, 'Dual Chiller');
      expect(dummyModel.serviceAreas.length, 8);
      expect(dummyModel.tripTypes.length, 4);
      expect(dummyModel.amenities.length, 11);
      expect(dummyModel.allPhotos.length, 4);
      expect(dummyModel.isDemo, isFalse);
      expect(dummyModel.isDocumentsVerified, isTrue);
      expect(dummyModel.rcVerified, isTrue);
      expect(dummyModel.insuranceVerified, isTrue);
      expect(dummyModel.fitnessVerified, isTrue);
      expect(dummyModel.isCustomerDiscoverable, isTrue);

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Appears in Customer Home "Where To Go" and navigates to VehicleDetailsScreen
      final homeFinder = find.text('Scania Metrolink Executive');
      await tester.ensureVisible(find.text('Where To Go'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        homeFinder,
        240,
        scrollable: find
            .byWidgetPredicate(
              (w) =>
                  w is Scrollable && w.axisDirection == AxisDirection.right,
            )
            .first,
      );
      expect(homeFinder, findsOneWidget);

      await tester.tap(homeFinder);
      await tester.pumpAndSettle();

      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Scania Metrolink Executive'), findsOneWidget);
      expect(find.text('Verified'), findsNWidgets(4));
      expect(find.text('Verification Pending'), findsNothing);

      // Step 1 mandatory fields & separated Configuration / Layout
      expect(find.text('Not specified'), findsNothing);
      expect(find.text('Luxury Bus'), findsWidgets);
      expect(find.text('TN 38 TB 4590'), findsWidgets);
      expect(find.text('45 Seater'), findsOneWidget);
      expect(find.text('2025 Model'), findsOneWidget);
      expect(find.text('Seater'), findsOneWidget);
      expect(find.text('2+2'), findsOneWidget);
      expect(find.text('Dual Chiller'), findsOneWidget);
      expect(find.text('Diesel'), findsOneWidget);
      expect(find.text('Yes'), findsOneWidget);

      // All 8 Service Areas
      for (final city in const [
        'Coimbatore',
        'Ooty',
        'Madurai',
        'Chennai',
        'Bangalore',
        'Salem',
        'Erode',
        'Tiruppur',
      ]) {
        expect(find.text(city), findsOneWidget);
      }

      // Renamed Suitable For section + all 4 options
      expect(find.text('Suitable For'), findsOneWidget);
      expect(find.text('Trip Types'), findsNothing);
      for (final tripType in const [
        'One Way',
        'Round Trip',
        'Local Trip',
        'Outstation',
      ]) {
        expect(find.text(tripType), findsOneWidget);
      }

      // All 11 approved amenities
      for (final amenity in const [
        'AC',
        'Reclining',
        'Music',
        'TV',
        'Wi-Fi',
        'Charging',
        'GPS Tracker',
        'First Aid Box',
        'Water Bottle Holder',
        'Reading Light',
        'Fire Extinguisher',
      ]) {
        expect(find.text(amenity), findsWidgets);
      }

      // All 4 gallery thumbnails (Exterior, Interior, 2 Additional)
      for (int i = 0; i < 4; i++) {
        expect(
          find.byKey(ValueKey('customer_details_thumbnail_$i')),
          findsOneWidget,
        );
      }

      // Privacy-safe Verification & Documents summary + RC, Insurance, Fitness Verified rows
      expect(find.text('Vehicle Status: Verified'), findsOneWidget);
      expect(find.text('Document Verification: Completed'), findsOneWidget);
      expect(find.text('Compliance Status: Verified'), findsOneWidget);
      for (final docCheck in const <(String, String)>[
        ('customer_doc_status_rc', 'Vehicle RC'),
        ('customer_doc_status_insurance', 'Insurance Certificate'),
        ('customer_doc_status_fitness', 'Fitness Certificate'),
      ]) {
        final rowFinder = find.byKey(ValueKey(docCheck.$1));
        expect(rowFinder, findsOneWidget);
        expect(
          find.descendant(of: rowFinder, matching: find.text(docCheck.$2)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: rowFinder, matching: find.text('Verified')),
          findsOneWidget,
        );
      }
      expect(find.textContaining('.pdf'), findsNothing);
      expect(find.textContaining('Download'), findsNothing);

      // Return to Home and open Vehicle Catalogue -> also present and opens VehicleDetailsScreen
      Navigator.of(tester.element(find.byType(VehicleDetailsScreen))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('nav_tab_2')));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleCatalogScreen), findsOneWidget);

      final catalogFinder = find.descendant(
        of: find.byType(VehicleCatalogScreen),
        matching: find.text('Scania Metrolink Executive'),
      );
      await tester.scrollUntilVisible(
        catalogFinder,
        250,
        scrollable: find.descendant(
          of: find.byType(VehicleCatalogScreen),
          matching: find.byType(Scrollable),
        ),
      );
      expect(catalogFinder, findsOneWidget);
      await tester.ensureVisible(catalogFinder);
      await tester.pumpAndSettle();

      await tester.tap(catalogFinder);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Not specified'), findsNothing);
      expect(find.text('45 Seater'), findsOneWidget);
      expect(find.text('2025 Model'), findsOneWidget);
      expect(find.text('Verified'), findsNWidgets(4));

      // Responsive overflow check at 320x640 and 1.4x font scale
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.4),
              ),
              child: VehicleDetailsScreen(
                vehicle: DemoVehicleData.verifiedApprovedDummyVehicleModel,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}

