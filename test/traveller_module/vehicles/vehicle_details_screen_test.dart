import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/providers/theme_provider.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import '../../helpers/test_helpers.dart';
import '../../helpers/test_fixtures.dart';

void main() {
  testWidgets(
    'VehicleDetailsScreen renders overview, specs, amenities, and book button',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('vehicle_details_dev_1');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        wrapWithProviders(
          const MaterialApp(
            home: VehicleDetailsScreen(
              initialTitle: 'Luxury Tourist Bus',
              initialRating: '4.8',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify AppBar title
      expect(find.text('Vehicle Details'), findsOneWidget);

      // Verify Vehicle Title and Specs
      expect(find.text('Luxury Tourist Bus'), findsOneWidget);
      expect(find.text('49 Seater'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsOneWidget);
      expect(find.text('2023 Model'), findsOneWidget);

      // Verify Book Now button navigates to BookingScreen
      expect(find.text('Book Now'), findsOneWidget);
      await tester.tap(find.text('Book Now'));
      await tester.pumpAndSettle();

      expect(find.text('Booking'), findsOneWidget);
      expect(find.text('Plan your group trip'), findsOneWidget);
    },
  );

  testWidgets(
    'VehicleDetailsScreen renders Tempo Traveller details and specs correctly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('vehicle_details_dev_2');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        wrapWithProviders(
          const MaterialApp(
            home: VehicleDetailsScreen(
              initialTitle: 'Tempo Traveller',
              initialImage: 'Assets/traveller_module/home_assets/traveler_example_image_1.png',
              initialRating: '4.7',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify AppBar title
      expect(find.text('Vehicle Details'), findsOneWidget);

      // Verify Tempo Title, specs and unavailable rate when unconfigured
      expect(find.text('Tempo Traveller'), findsOneWidget);
      expect(find.text('Rate Not Specified'), findsOneWidget);
      expect(find.text('30 Seater'), findsOneWidget);
      expect(find.text('Tempo'), findsOneWidget);
      expect(find.text('Tempo Information'), findsOneWidget);
      expect(find.text('Temple Tours'), findsOneWidget);
      expect(
        find.text('Verification & compliance details are unavailable for this vehicle.'),
        findsOneWidget,
      );

      // Verify Book Now button navigates to BookingScreen
      expect(find.text('Book Now'), findsOneWidget);
      await tester.tap(find.text('Book Now'));
      await tester.pumpAndSettle();

      expect(find.text('Booking'), findsOneWidget);
      expect(find.text('30 Seater · 1 + 1 Executive'), findsOneWidget);
    },
  );

  testWidgets(
    'VehicleDetailsScreen dynamically renders ordered asset + local-file gallery, Owner-aligned amenities without aliases, empty amenities, service areas, trip types, and specs',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('details_topic13_dev');
      OwnerListingDropdownConfig.resetToDefaults();
      ApiWrapper.client = MockClient((request) async {
        final body = utf8.decode(request.bodyBytes, allowMalformed: true);
        if (body.contains('name="type"\r\n\r\n2508')) {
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
        if (body.contains('name="type"\r\n\r\n2514')) {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus details',
              'data': {
                'id': 501,
                'bus_name': 'Mercedes Intercity',
                'bus_number': 'TN 01 AA 4321',
                'category': '1',
                'category_name': 'Luxury Bus',
                'seats': 40,
                'ac_type': '1',
                'ac_type_name': 'AC',
                'ac_facility_type': 'Single Chiller',
                'seating_configuration': 'Semi-Sleeper',
                'seating_layout_name': '2+2',
                'fuel_type_name': 'Diesel',
                'luggage_space': 'Yes',
                'year': 2025,
                'price_per_km': 48,
                'city': 'Coimbatore',
                'amenity_names': ['AC', 'Reclining', 'Charging', 'Music', 'TV'],
                'service_areas': ['Coimbatore'],
                'trip_types': ['Outstation'],
                'status': '1',
                'status_name': 'Active',
                'booked_dates': const [],
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Bus list',
            'count': 1,
            'data': [
              {
                'id': 501,
                'bus_name': 'Mercedes Intercity',
                'bus_number': 'TN 01 AA 4321',
                'category': '1',
                'category_name': 'Luxury Bus',
                'seats': 40,
                'ac_type': '1',
                'ac_type_name': 'AC',
                'price_per_km': 48,
                'city': 'Coimbatore',
                'status': '1',
                'status_name': 'Active',
              },
            ],
          }),
          200,
        );
      });
      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        OwnerListingDropdownConfig.resetToDefaults();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      final tempDir = Directory.systemTemp.createTempSync('tb_customer_gallery_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final localExtraFile = File('${tempDir.path}/extra_view.png');
      localExtraFile.writeAsBytesSync(kValidPngBytes);

      final vehicle = CustomerVehicleModel(
        vehicleId: 'cust_dyn_01',
        vehicleName: 'Scania Touring Coach',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        regNumber: 'TN 37 ZZ 1122',
        seatingCapacity: 40,
        mfgYear: 2024,
        luggageSpace: 'Yes',
        fuelType: 'Diesel',
        seatingConfiguration: 'Seater',
        seatingLayout: '2+2',
        hasAc: true,
        acFacilityType: 'Single Chiller',
        amenities: const [
          'AC',
          'Reclining',
          'Music',
          'Water Bottle Holder',
          'Charging',
          'GPS Tracker',
          'Solar Roof',
        ],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
        interiorPhoto: 'Assets/traveller_module/images/bus_example_2.png',
        additionalPhotos: [localExtraFile.path],
        serviceAreas: const ['Coimbatore', 'Ooty', 'Madurai'],
        tripTypes: const ['One Way', 'Outstation'],
        rating: '4.9',
        description: 'Custom dynamic bus listing.',
      );

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: vehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Gallery: 3 ordered thumbnails (asset exterior, asset interior, local file additional)
      expect(find.byKey(const ValueKey('customer_details_thumbnail_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('customer_details_thumbnail_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('customer_details_thumbnail_2')), findsOneWidget);
      expect(find.byKey(const ValueKey('customer_details_thumbnail_3')), findsNothing);

      // Verify local file image widget renders for additional thumbnail
      expect(
        find.byWidgetPredicate(
          (w) => w is Image && w.image is FileImage && (w.image as FileImage).file.path == localExtraFile.path,
        ),
        findsOneWidget,
      );

      // Select local-file thumbnail -> updates featured hero to FileImage & shows Main Image reset
      await tester.tap(find.byKey(const ValueKey('customer_details_thumbnail_2')));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is Image && w.image is FileImage && (w.image as FileImage).file.path == localExtraFile.path,
        ),
        findsNWidgets(2),
      );
      await tester.tap(find.text('Main Image'));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsNothing);

      // Specs verification
      expect(find.text('Scania Touring Coach'), findsOneWidget);
      expect(find.text('TN 37 ZZ 1122'), findsWidgets);
      expect(find.text('40 Seater'), findsOneWidget);
      expect(find.text('Luxury Bus'), findsOneWidget);
      expect(find.text('2024 Model'), findsOneWidget);
      expect(find.text('Single Chiller'), findsOneWidget);
      expect(find.text('Seater'), findsOneWidget);
      expect(find.text('2+2'), findsOneWidget);
      expect(find.text('Diesel'), findsOneWidget);
      expect(find.text('Yes'), findsOneWidget);

      // Service Areas & Suitable For
      expect(find.text('Service Areas'), findsOneWidget);
      expect(find.text('Coimbatore'), findsOneWidget);
      expect(find.text('Ooty'), findsOneWidget);
      expect(find.text('Madurai'), findsOneWidget);
      expect(find.text('Suitable For'), findsOneWidget);
      expect(find.text('One Way'), findsOneWidget);
      expect(find.text('Outstation'), findsOneWidget);
      expect(find.text('Round Trip'), findsNothing);
      expect(find.text('Local Trip'), findsNothing);

      // Dynamic Amenities without invented aliases
      expect(find.text('Reclining'), findsWidgets);
      expect(find.text('Music'), findsWidgets);
      expect(find.text('Water Bottle Holder'), findsWidgets);
      expect(find.text('Charging'), findsWidgets);
      expect(find.text('GPS Tracker'), findsWidgets);
      expect(find.text('Solar Roof'), findsWidgets);
      expect(find.text('LED TV Audio'), findsNothing);
      expect(find.text('Water Bottles'), findsNothing);
      expect(find.text('USB Charging'), findsNothing);
      expect(find.text('Pushback Seats'), findsNothing);

      // Empty amenities & single-photo gallery handling (no thumbnails, no fake amenities)
      final emptyVehicle = CustomerVehicleModel(
        vehicleName: 'Basic Minibus',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        amenities: const [],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
        serviceAreas: const [],
        tripTypes: const [],
      );
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: emptyVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('customer_details_thumbnail_0')), findsNothing);
      expect(find.text('No amenities listed'), findsOneWidget);
      expect(find.text('LED TV Audio'), findsNothing);
      expect(find.text('Service Areas'), findsOneWidget);
      expect(find.text('Suitable For'), findsOneWidget);
      expect(find.text('Not specified'), findsWidgets);
    },
  );

  testWidgets(
    'Topic 1.3 Owner-to-Customer specifications and Home/Catalog/Details consistency verify all 8 specs, AC independence, Luggage separation, and unconfirmed Suitable For behavior',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('details_topic13_dev');
      OwnerListingDropdownConfig.resetToDefaults();
      ApiWrapper.client = MockClient((request) async {
        final body = utf8.decode(request.bodyBytes, allowMalformed: true);
        if (body.contains('name="type"\r\n\r\n2508')) {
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
        if (body.contains('name="type"\r\n\r\n2514')) {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus details',
              'data': {
                'id': 501,
                'bus_name': 'Mercedes Intercity',
                'bus_number': 'TN 01 AA 4321',
                'category': '1',
                'category_name': 'Luxury Bus',
                'seats': 40,
                'ac_type': '1',
                'ac_type_name': 'AC',
                'ac_facility_type': 'Single Chiller',
                'seating_configuration': 'Semi-Sleeper',
                'seating_layout_name': '2+2',
                'fuel_type_name': 'Diesel',
                'luggage_space': 'Yes',
                'year': 2025,
                'price_per_km': 48,
                'city': 'Coimbatore',
                'amenity_names': ['AC', 'Reclining', 'Charging', 'Music', 'TV'],
                'service_areas': ['Coimbatore'],
                'trip_types': ['Outstation'],
                'status': '1',
                'status_name': 'Active',
                'booked_dates': const [],
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Bus list',
            'count': 1,
            'data': [
              {
                'id': 501,
                'bus_name': 'Mercedes Intercity',
                'bus_number': 'TN 01 AA 4321',
                'category': '1',
                'category_name': 'Luxury Bus',
                'seats': 40,
                'ac_type': '1',
                'ac_type_name': 'AC',
                'price_per_km': 48,
                'city': 'Coimbatore',
                'status': '1',
                'status_name': 'Active',
              },
            ],
          }),
          200,
        );
      });
      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        OwnerListingDropdownConfig.resetToDefaults();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      // 1. Legacy/Workspace Owner Preview -> CustomerVehicleModel -> VehicleDetailsScreen
      const previewOn = OwnerListingPreviewData(
        vehicleType: 'Luxury Bus',
        vehicleName: 'Volvo B11R Coach',
        regNumber: 'TN 38 ZZ 9012',
        seatingCapacity: 45,
        seatingCapacityText: '45 Seats',
        mfgYear: 2024,
        mfgYearText: '2024',
        luggageSpace: 'Yes',
        fuelType: 'Diesel',
        sleeperType: 'Sleeper',
        seatingLayout: '2+1',
        acFacilityType: 'Dual Chiller',
        selectedAmenities: ['AC', 'Reclining', 'Music', 'TV', 'Charging'],
        verificationStatus: 'Verification Pending',
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: OwnerListingPreviewScreen(data: previewOn),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Volvo B11R Coach'), findsOneWidget);
      expect(find.text('TN 38 ZZ 9012'), findsWidgets);
      expect(find.text('45 Seater'), findsOneWidget);
      expect(find.text('2024 Model'), findsOneWidget);
      expect(find.text('Yes'), findsOneWidget);
      expect(find.text('Sleeper'), findsOneWidget);
      expect(find.text('2+1'), findsOneWidget);
      expect(find.text('Diesel'), findsOneWidget);
      expect(find.text('AC Facility'), findsOneWidget);
      expect(find.text('Available'), findsOneWidget);
      expect(find.text('AC Facility Type'), findsOneWidget);
      expect(find.text('Dual Chiller'), findsOneWidget);

      final customerOn = CustomerVehicleModel.fromOwnerPreview(previewOn);
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: customerOn),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TN 38 ZZ 9012'), findsWidgets);
      expect(find.text('45 Seater'), findsOneWidget);
      expect(find.text('2024 Model'), findsOneWidget);
      expect(find.text('Sleeper'), findsOneWidget);
      expect(find.text('2+1'), findsOneWidget);
      expect(find.text('Diesel'), findsOneWidget);
      expect(find.text('Yes'), findsOneWidget);
      expect(find.text('AC Facility'), findsNothing);
      expect(find.text('AC Facility Type'), findsOneWidget);
      expect(find.text('Dual Chiller'), findsOneWidget);
      expect(find.text('Family Trips'), findsNothing);
      expect(find.text('Corporate Tours'), findsNothing);

      // Without AC -> Preview shows 'No' and Details hides AC chip & AC Facility Type
      const previewOff = OwnerListingPreviewData(
        vehicleType: 'Luxury Bus',
        vehicleName: 'Volvo B11R Coach',
        regNumber: 'TN 38 ZZ 9012',
        seatingCapacity: 45,
        seatingCapacityText: '45 Seats',
        mfgYear: 2024,
        mfgYearText: '2024',
        luggageSpace: 'Yes',
        fuelType: 'Diesel',
        sleeperType: 'Sleeper',
        seatingLayout: '2+1',
        acFacilityType: 'Dual Chiller',
        selectedAmenities: ['Reclining', 'Music', 'TV', 'Charging'],
        verificationStatus: 'Verification Pending',
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: OwnerListingPreviewScreen(data: previewOff),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('AC Facility'), findsOneWidget);
      expect(find.text('No'), findsOneWidget);
      expect(find.text('Dual Chiller'), findsNothing);

      final customerOff = CustomerVehicleModel.fromOwnerPreview(previewOff);
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: customerOff),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('AC Facility'), findsNothing);
      expect(find.text('AC Facility Type'), findsNothing);
      expect(find.text('No'), findsNothing);
      expect(find.text('Dual Chiller'), findsNothing);

      // 2. Same vehicle displayed consistently across Home -> Details and Catalog -> Details
      final sharedVehicleMap = <String, dynamic>{
        'vehicle_id': 'sync_bus_01',
        'title': 'Mercedes Intercity',
        'ownerVehicleType': 'Luxury Bus',
        'category': 'Bus',
        'reg_number': 'tn 01 aa 4321',
        'seatingCapacity': 40,
        'mfgYear': 2025,
        'luggage_space': 'yes',
        'fuelType': 'Diesel',
        'seatingConfiguration': 'Semi-Sleeper',
        'seatingLayout': '2+2',
        'hasAc': true,
        'acFacilityType': 'Single Chiller',
        'rating': '4.8',
        'exteriorPhoto': 'Assets/traveller_module/images/bus_example_1.png',
        'amenities': ['AC', 'Reclining', 'Charging', 'Music', 'TV'],
        'serviceAreas': ['Coimbatore'],
        'tripTypes': ['Outstation'],
      };

      final homeProvider = TravellerHomeProvider();
      addTearDown(homeProvider.dispose);
      homeProvider.setHomeVehicles([sharedVehicleMap]);
      homeProvider.setCatalogVehicles([sharedVehicleMap]);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
            ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
            ChangeNotifierProvider<ProfileProvider>(create: (_) => ProfileProvider()),
            ChangeNotifierProvider<OwnerVehicleListingProvider>(
              create: (_) => OwnerVehicleListingProvider(),
            ),
            ChangeNotifierProvider<WishlistProvider>(create: (_) => WishlistProvider()),
            ChangeNotifierProvider<TravellerHomeProvider>.value(value: homeProvider),
            ChangeNotifierProvider<EnquiryProvider>(create: (_) => EnquiryProvider()),
            ChangeNotifierProvider<BookingProvider>(create: (_) => BookingProvider()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Mercedes Intercity'));
      await tester.tap(find.text('Mercedes Intercity'));
      await tester.pumpAndSettle();

      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('TN 01 AA 4321'), findsWidgets);
      expect(find.text('40 Seater'), findsOneWidget);
      expect(find.text('2025 Model'), findsOneWidget);
      expect(find.text('Semi-Sleeper'), findsOneWidget);
      expect(find.text('2+2'), findsOneWidget);
      expect(find.text('Diesel'), findsOneWidget);
      expect(find.text('Yes'), findsOneWidget);
      expect(find.text('Single Chiller'), findsOneWidget);
      expect(find.text('Suitable For'), findsOneWidget);
      expect(find.text('Family Trips'), findsNothing);
      expect(find.text('Corporate Tours'), findsNothing);

      Navigator.of(tester.element(find.byType(VehicleDetailsScreen))).pop();
      await tester.pumpAndSettle();

      // Switch to Vehicle Catalog tab -> tap same vehicle -> identical specifications
      await tester.tap(find.byKey(const ValueKey('nav_tab_2')));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleCatalogScreen), findsOneWidget);

      await tester.tap(find.text('Mercedes Intercity'));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('TN 01 AA 4321'), findsWidgets);
      expect(find.text('40 Seater'), findsOneWidget);
      expect(find.text('2025 Model'), findsOneWidget);
      expect(find.text('Semi-Sleeper'), findsOneWidget);
      expect(find.text('2+2'), findsOneWidget);
      expect(find.text('Diesel'), findsOneWidget);
      expect(find.text('Yes'), findsOneWidget);
      expect(find.text('Single Chiller'), findsOneWidget);
      expect(find.text('Suitable For'), findsOneWidget);
      expect(find.text('Family Trips'), findsNothing);
      expect(find.text('Corporate Tours'), findsNothing);

      // 3. Missing specification values on structured vehicle do not fabricate placeholders
      final sparseVehicle = CustomerVehicleModel.fromMap({
        'vehicle_id': 'sparse_01',
        'title': 'Bare Chassis Coach',
        'ownerVehicleType': 'Luxury Bus',
        'exteriorPhoto': 'Assets/traveller_module/images/bus_example_1.png',
        'amenities': const <String>[],
      });
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: sparseVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('AC Facility'), findsNothing);
      expect(find.text('AC Facility Type'), findsNothing);
      expect(find.text('No'), findsNothing);
      expect(find.text('Diesel'), findsNothing);
      expect(find.text('Dual Chiller'), findsNothing);
      expect(find.text('Suitable For'), findsOneWidget);
      expect(find.text('Family Trips'), findsNothing);
      expect(find.text('Corporate Tours'), findsNothing);
    },
  );

  testWidgets(
    'VehicleDetailsScreen hides Owner private documents, avoids false Verified claims on pending listings, and respects Demo and Admin-verified flags',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('details_topic13_dev');
      OwnerListingDropdownConfig.resetToDefaults();
      ApiWrapper.client = MockClient((request) async {
        final body = utf8.decode(request.bodyBytes, allowMalformed: true);
        if (body.contains('name="type"\r\n\r\n2508')) {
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
        if (body.contains('name="type"\r\n\r\n2514')) {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus details',
              'data': {
                'id': 501,
                'bus_name': 'Mercedes Intercity',
                'bus_number': 'TN 01 AA 4321',
                'category': '1',
                'category_name': 'Luxury Bus',
                'seats': 40,
                'ac_type': '1',
                'ac_type_name': 'AC',
                'ac_facility_type': 'Single Chiller',
                'seating_configuration': 'Semi-Sleeper',
                'seating_layout_name': '2+2',
                'fuel_type_name': 'Diesel',
                'luggage_space': 'Yes',
                'year': 2025,
                'price_per_km': 48,
                'city': 'Coimbatore',
                'amenity_names': ['AC', 'Reclining', 'Charging', 'Music', 'TV'],
                'service_areas': ['Coimbatore'],
                'trip_types': ['Outstation'],
                'status': '1',
                'status_name': 'Active',
                'booked_dates': const [],
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Bus list',
            'count': 1,
            'data': [
              {
                'id': 501,
                'bus_name': 'Mercedes Intercity',
                'bus_number': 'TN 01 AA 4321',
                'category': '1',
                'category_name': 'Luxury Bus',
                'seats': 40,
                'ac_type': '1',
                'ac_type_name': 'AC',
                'price_per_km': 48,
                'city': 'Coimbatore',
                'status': '1',
                'status_name': 'Active',
              },
            ],
          }),
          200,
        );
      });
      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        OwnerListingDropdownConfig.resetToDefaults();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      provider.setVehicleCategory('Tourist Bus');
      provider.setSeatingCapacity('45');
      provider.setAcType('AC');
      provider.setMfgYear('2024');
      provider.setFuelType('Diesel (BS-VI)');
      provider.setSeatingLayout('2+2 Pushback');
      provider.setPricePerKm('25');
      provider.setBaseCity('Coimbatore');
      provider.validateAndUploadDocument(
        docKey: 'rc',
        fileNameOrPath: 'owner_private_rc_secret.pdf',
        fileSizeBytes: 1024,
      );
      provider.validateAndUploadDocument(
        docKey: 'permit',
        fileNameOrPath: 'owner_private_permit.png',
        fileSizeBytes: 1024,
      );

      final preview = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Scania Unverified Coach',
        regNumber: 'TN 37 AB 5555',
      );
      final pendingVehicle = CustomerVehicleModel.fromOwnerPreview(preview);

      // 1. Unverified Owner-derived listing: no 'Verified' badge, no RC/Permit rows, no filenames/paths leaked
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: pendingVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Verification Pending'), findsOneWidget);
      expect(find.text('Verified'), findsNothing);
      expect(
        find.byKey(const ValueKey('customer_pending_verification_notice')),
        findsOneWidget,
      );
      expect(find.textContaining('owner_private_rc_secret'), findsNothing);
      expect(find.textContaining('owner_private_ins'), findsNothing);
      expect(find.text('Vehicle RC'), findsNothing);
      expect(find.text('Tourist Permit'), findsNothing);

      // 2. Demo vehicle: Demo Preview notice only
      final demoVehicle = CustomerVehicleModel(
        vehicleName: 'Demo Tourist Bus',
        category: 'Bus',
        isDemo: true,
        isDocumentsVerified: true,
      );
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: demoVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Demo Preview'), findsOneWidget);
      expect(find.text('Verified'), findsNothing);
      expect(
        find.byKey(const ValueKey('customer_demo_docs_notice')),
        findsOneWidget,
      );

      // 3. Incomplete listing claiming isDocumentsVerified: true must NOT display Verified (cannot bypass completeness)
      final incompleteClaimedVerified = CustomerVehicleModel(
        vehicleName: 'Incomplete Claimed Coach',
        category: 'Bus',
        isDemo: false,
        isDocumentsVerified: true,
      );
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: incompleteClaimedVerified),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Verified'), findsNothing);
      expect(find.text('Verification Pending'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('customer_admin_verified_notice')),
        findsNothing,
      );

      // 4. Complete Admin-verified vehicle: shows Verified status notice & RC/Insurance/Fitness without leaking filenames/URLs
      final verifiedVehicle = CustomerVehicleModel(
        vehicleName: 'Admin Approved Coach',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        regNumber: 'TN 38 AD 1111',
        seatingCapacity: 45,
        mfgYear: 2025,
        luggageSpace: 'Yes',
        fuelType: 'Diesel',
        seatingConfiguration: 'Seater',
        seatingLayout: '2+2',
        hasAc: true,
        acFacilityType: 'Dual Chiller',
        amenities: const ['AC', 'Reclining'],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
        interiorPhoto: 'Assets/traveller_module/images/bus_example_2.png',
        serviceAreas: const ['Coimbatore'],
        tripTypes: const ['Round Trip'],
        isDemo: false,
        isDocumentsVerified: true,
        rcVerified: true,
        insuranceVerified: true,
        fitnessVerified: true,
      );
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: verifiedVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Verified'), findsNWidgets(4));
      expect(
        find.byKey(const ValueKey('customer_admin_verified_notice')),
        findsOneWidget,
      );
      expect(find.text('Vehicle Status: Verified'), findsOneWidget);
      expect(find.text('Document Verification: Completed'), findsOneWidget);
      expect(find.text('Compliance Status: Verified'), findsOneWidget);
      expect(find.text('Vehicle RC'), findsOneWidget);
      expect(find.text('Insurance Certificate'), findsOneWidget);
      expect(find.text('Fitness Certificate'), findsOneWidget);
      expect(find.textContaining('.pdf'), findsNothing);

      // Partial per-document verification (missing Insurance) must NOT display overall Verified status
      final partialVerifiedVehicle = CustomerVehicleModel(
        vehicleName: 'Partial Verified Coach',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        regNumber: 'TN 38 PV 2222',
        seatingCapacity: 45,
        mfgYear: 2025,
        luggageSpace: 'Yes',
        fuelType: 'Diesel',
        seatingConfiguration: 'Seater',
        seatingLayout: '2+2',
        hasAc: true,
        acFacilityType: 'Dual Chiller',
        amenities: const ['AC', 'Reclining'],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
        interiorPhoto: 'Assets/traveller_module/images/bus_example_2.png',
        serviceAreas: const ['Coimbatore'],
        tripTypes: const ['Round Trip'],
        isDemo: false,
        isDocumentsVerified: true,
        rcVerified: true,
        insuranceVerified: false,
        fitnessVerified: true,
      );
      expect(partialVerifiedVehicle.isVerifiedListing, isFalse);
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: partialVerifiedVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Verified'), findsNothing);
      expect(find.text('Verification Pending'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('customer_admin_verified_notice')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'VehicleDetailsScreen displays actual description when present and common fallback for null, empty, and whitespace-only descriptions',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      const String fallbackText =
          'A comfortable and reliable travel option for your journey, with suitable facilities to make your trip convenient.';

      Future<void> verifyCase({
        required String? rawDescription,
        String? initialDescription,
        required String expectedDisplayed,
      }) async {
        final model = CustomerVehicleModel(
          vehicleName: 'Test Tourist Coach',
          vehicleType: 'Luxury Bus',
          category: 'Bus',
          regNumber: 'TN 38 TD 1234',
          seatingCapacity: 40,
          mfgYear: 2024,
          fuelType: 'Diesel',
          amenities: const ['AC'],
          hasAc: true,
          exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
          serviceAreas: const ['Coimbatore'],
          description: rawDescription,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: VehicleDetailsScreen(
                vehicle: model,
                initialDescription: initialDescription,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final descWidget = tester.widget<Text>(
          find.byKey(const ValueKey('vehicle_details_description_text')),
        );
        expect(descWidget.data, expectedDisplayed);
      }

      // 1. Actual description is displayed
      await verifyCase(
        rawDescription: 'Custom panoramic coach with ergonomic seating.',
        expectedDisplayed: 'Custom panoramic coach with ergonomic seating.',
      );

      // 2. Null description uses common fallback
      await verifyCase(
        rawDescription: null,
        expectedDisplayed: fallbackText,
      );

      // 3. Empty description uses common fallback
      await verifyCase(
        rawDescription: '',
        initialDescription: '',
        expectedDisplayed: fallbackText,
      );

      // 4. Whitespace-only description uses common fallback
      await verifyCase(
        rawDescription: '   \n\t  ',
        initialDescription: '   ',
        expectedDisplayed: fallbackText,
      );
    },
  );
}
