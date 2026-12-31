import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/features/common/services/firestore_service.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/listing_workspace_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/data/demo_vehicle_data.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import '../../helpers/test_fixtures.dart';
import '../../helpers/test_helpers.dart';

String _extractMultipartType(http.Request request) {
  final body = utf8.decode(request.bodyBytes, allowMalformed: true);
  final match = RegExp(
    r'name="type"\r\n\r\n([^\r\n]+)',
  ).firstMatch(body);
  return match?.group(1)?.trim() ?? '';
}

void main() {
  testWidgets(
    'Owner newly submitted vehicle stays visible in Owner Module as Verification Pending and never enters Customer discovery',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'owner_visibility_test_token',
      });
      DeviceInfoService.setTestDeviceId('visibility_test_dev');
      FirestoreService.resetMockState();
      OwnerListingDropdownConfig.resetToDefaults();

      ApiWrapper.client = MockClient((request) async {
        final type = _extractMultipartType(request);
        if (type == '2516') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'My buses',
              'count': 1,
              'data': [
                {
                  'id': 91,
                  'bus_name': 'Pending Owner Liner',
                  'bus_number': 'TN 38 PN 9001',
                  'category': '1',
                  'category_name': 'Tourist Bus',
                  'seats': 42,
                  'ac_type': '1',
                  'ac_type_name': 'AC',
                  'price_per_km': 25,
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
        if (type == '2514') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus details',
              'data': {
                'id': 91,
                'bus_name': 'Pending Owner Liner',
                'bus_number': 'TN 38 PN 9001',
                'category': '1',
                'category_name': 'Tourist Bus',
                'seats': 42,
                'ac_type': '1',
                'ac_type_name': 'AC',
                'seating_layout_name': '2+2 Pushback',
                'fuel_type_name': 'Diesel (BS-VI)',
                'price_per_km': 25,
                'city': 'Coimbatore',
                'year': 2025,
                'status': '1',
                'status_name': 'Active',
                'verification_status': 'Verification Pending',
                'is_verified': false,
                'rc_doc': '/private/owner_private_rc_doc.pdf',
                'booked_dates': const [],
              },
            }),
            200,
          );
        }
        return http.Response('{"error": false, "data": {}}', 200);
      });

      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        OwnerListingDropdownConfig.resetToDefaults();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
        FirestoreService.resetMockState();
      });

      final listingProvider = OwnerVehicleListingProvider();
      addTearDown(listingProvider.dispose);

      listingProvider.setVehicleCategory('Tourist Bus');
      listingProvider.setSeatingCapacity('42');
      listingProvider.setAcType('AC');
      listingProvider.setSeatingLayout('2+2 Pushback');
      listingProvider.setFuelType('Diesel (BS-VI)');
      listingProvider.setPricePerKm('25');
      listingProvider.setBaseCity('Coimbatore');
      listingProvider.setMfgYear('2025');
      listingProvider.setSelectedAmenities(['Pushback Seats', 'GPS Tracking']);
      listingProvider.validateAndUploadDocument(
        docKey: 'rc',
        fileNameOrPath: 'owner_private_rc_doc.pdf',
        filePath: '/private/owner_private_rc_doc.pdf',
        fileSizeBytes: 12000,
      );
      listingProvider.validateAndUploadDocument(
        docKey: 'permit',
        fileNameOrPath: 'owner_private_permit.jpg',
        filePath: '/private/owner_private_permit.jpg',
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

      // Tapping Owner bus opens Bus Detail View (API 2514), staying Verification Pending
      await tester.ensureVisible(find.text('Pending Owner Liner'));
      await tester.tap(find.text('Pending Owner Liner'));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Verification Pending'), findsWidgets);
      expect(find.text('Verified'), findsNothing);
      expect(find.textContaining('.pdf'), findsNothing);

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
      expect(approvedStreamItems, isEmpty);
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

      // Runtime TravellerHomeProvider initializes empty (no hardcoded demo vehicles)
      final defaultHomeProvider = TravellerHomeProvider();
      addTearDown(defaultHomeProvider.dispose);
      expect(defaultHomeProvider.homeVehicles, isEmpty);
      expect(defaultHomeProvider.catalogVehicles, isEmpty);

      // Verify test fixture placeholders stay unverified Demo previews (never Verified or Approved)
      final fixtureProvider = TravellerHomeProvider();
      addTearDown(fixtureProvider.dispose);
      fixtureProvider.setHomeVehicles(sampleHomeVehiclesForTests());
      fixtureProvider.setCatalogVehicles(sampleCatalogVehiclesForTests());
      for (final id in const [
        'home_bus_01',
        'home_tempo_01',
        'home_bus_02',
        'home_tempo_02',
      ]) {
        final record = fixtureProvider.homeVehicles.firstWhere(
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
        final record = fixtureProvider.catalogVehicles.firstWhere(
          (v) => v['vehicle_id'] == id,
        );
        expect(record['isDemo'], isTrue);
        expect(record['status'], isNull);
        expect(record['verification_status'], isNull);
        expect(record['isDocumentsVerified'], isNull);
        expect(record['regNumber'], isNull);
        expect(CustomerVehicleModel.fromMap(record).isVerifiedListing, isFalse);
      }
      expect(
        fixtureProvider.homeVehicleModels
            .where((m) => m.isVerifiedListing)
            .map((m) => m.vehicleId)
            .toList(),
        equals(const ['verified_bus_scania_01']),
      );
      expect(
        fixtureProvider.catalogVehicleModels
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
      DeviceInfoService.setTestDeviceId('visibility_test_dev_3');
      OwnerListingDropdownConfig.resetToDefaults();
      ApiWrapper.client = MockClient((request) async {
        final type = _extractMultipartType(request);
        if (type == '2508') {
          return http.Response(
            jsonEncode({
              'error': false,
              'list_ids': {'899': 'vehicle_category', '900': 'ac_type'},
              'data': {
                '899': [
                  {'value': '1', 'name': 'Luxury Bus'},
                ],
                '900': [
                  {'value': '1', 'name': 'AC'},
                ],
              },
            }),
            200,
          );
        }
        if (type == '2515') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus list',
              'count': 1,
              'data': [
                {
                  'id': 101,
                  'bus_name': 'Scania Metrolink Executive',
                  'bus_number': 'TN 38 TB 4590',
                  'category': '1',
                  'category_name': 'Luxury Bus',
                  'seats': 45,
                  'ac_type': '1',
                  'ac_type_name': 'AC',
                  'price_per_km': 53,
                  'city': 'Coimbatore',
                  'status': '1',
                  'status_name': 'Active',
                  'verification_status': 'Verified',
                  'is_verified': true,
                },
              ],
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
                'id': 101,
                'bus_name': 'Scania Metrolink Executive',
                'bus_number': 'TN 38 TB 4590',
                'category': '1',
                'category_name': 'Luxury Bus',
                'seats': 45,
                'ac_type': '1',
                'ac_type_name': 'AC',
                'ac_facility_type': 'Dual Chiller',
                'seating_configuration': 'Seater',
                'seating_layout_name': '2+2',
                'fuel_type_name': 'Diesel',
                'luggage_space': 'Yes',
                'price_per_km': 53,
                'city': 'Coimbatore',
                'year': 2025,
                'cover_photo': 'Assets/traveller_module/images/bus_example_1.png',
                'gallery': [
                  'Assets/traveller_module/images/bus_example_1.png',
                  'Assets/traveller_module/images/bus_example_2.png',
                  'Assets/traveller_module/images/bus_example_3.png',
                  'Assets/traveller_module/images/bus_example_4.png',
                ],
                'service_areas': [
                  'Coimbatore',
                  'Ooty',
                  'Madurai',
                  'Chennai',
                  'Bangalore',
                  'Salem',
                  'Erode',
                  'Tiruppur',
                ],
                'trip_types': [
                  'One Way',
                  'Round Trip',
                  'Local Trip',
                  'Outstation',
                ],
                'amenity_names': [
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
                ],
                'status': '1',
                'status_name': 'Active',
                'verification_status': 'Verified',
                'is_verified': true,
                'booked_dates': const [],
              },
            }),
            200,
          );
        }
        return http.Response('{"error": false, "data": {}}', 200);
      });
      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        OwnerListingDropdownConfig.resetToDefaults();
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
        ).first,
      );
      expect(catalogFinder, findsOneWidget);
      await tester.ensureVisible(catalogFinder);
      await tester.pumpAndSettle();

      await tester.tap(catalogFinder);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('45 Seater'), findsOneWidget);
      expect(find.text('2025 Model'), findsOneWidget);
      expect(find.text('2+2'), findsOneWidget);
      expect(find.text('Diesel'), findsOneWidget);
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

