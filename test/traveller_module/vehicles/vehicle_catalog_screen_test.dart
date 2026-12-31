import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/providers/theme_provider.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/data/demo_vehicle_data.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';
import 'package:true_travels/utils/screen_util.dart';
import '../../helpers/test_fixtures.dart';
import '../../helpers/test_helpers.dart';

Map<String, String> _parseFields(http.Request request) {
  final contentType = request.headers['content-type'] ??
      request.headers['Content-Type'] ??
      '';
  final match = RegExp(r'boundary=([^;\s]+)').firstMatch(contentType);
  if (match == null) return const <String, String>{};
  final boundary = '--${match.group(1)!}';
  final body = utf8.decode(request.bodyBytes, allowMalformed: true);
  final parts = body.split(boundary);
  final Map<String, String> fields = <String, String>{};
  for (final part in parts) {
    final headerEnd = part.indexOf('\r\n\r\n');
    if (headerEnd < 0) continue;
    final header = part.substring(0, headerEnd);
    var val = part.substring(headerEnd + 4);
    if (val.endsWith('\r\n')) val = val.substring(0, val.length - 2);
    final nameMatch = RegExp(r'name="([^"]+)"').firstMatch(header);
    if (nameMatch != null) fields[nameMatch.group(1)!] = val;
  }
  return fields;
}

void main() {
  testWidgets(
    'VehicleCatalogScreen renders available fleet with vehicles and tags',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('catalog_test_1');
      OwnerListingDropdownConfig.resetToDefaults();
      ApiWrapper.client = MockClient((request) async {
        final fields = _parseFields(request);
        final type = fields['type'];
        if (type == '2508') {
          return http.Response(
            jsonEncode({
              'error': false,
              'list_ids': {'899': 'vehicle_category', '900': 'ac_type'},
              'data': {
                '899': [
                  {'value': '1', 'name': 'Tourist Bus'},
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
              'count': 2,
              'data': [
                {
                  'id': 1,
                  'bus_name': 'Tourist Bus',
                  'bus_number': 'TN 38 TB 1001',
                  'category': '1',
                  'category_name': 'Tourist Bus',
                  'seats': 45,
                  'ac_type': '1',
                  'ac_type_name': 'AC',
                  'price_per_km': 48,
                  'city': 'Coimbatore',
                  'amenity_names': ['AC', 'Audio & Mic System'],
                  'status': '1',
                  'status_name': 'Active',
                  'verification_status': 'Verified',
                  'is_verified': true,
                },
                {
                  'id': 2,
                  'bus_name': 'Traveller Van',
                  'bus_number': 'TN 38 TV 2002',
                  'category': '2',
                  'category_name': 'Tempo Traveller',
                  'seats': 17,
                  'ac_type': '1',
                  'ac_type_name': 'AC',
                  'price_per_km': 28,
                  'city': 'Coimbatore',
                  'amenity_names': ['AC', 'Audio & Mic System'],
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
          final id = fields['id'];
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus details',
              'data': {
                'id': int.tryParse(id ?? '2') ?? 2,
                'bus_name': id == '1' ? 'Tourist Bus' : 'Traveller Van',
                'bus_number': id == '1' ? 'TN 38 TB 1001' : 'TN 38 TV 2002',
                'category_name': id == '1' ? 'Tourist Bus' : 'Tempo Traveller',
                'seats': id == '1' ? 45 : 17,
                'ac_type_name': 'AC',
                'price_per_km': id == '1' ? 48 : 28,
                'city': 'Coimbatore',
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

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const VehicleCatalogScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Find Vehicles'), findsOneWidget);
      expect(find.text('Available Vehicles'), findsOneWidget);
      expect(find.text('2 vehicles'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsWidgets);
      expect(find.text('45 Seater'), findsOneWidget);
      expect(find.text('TN 38 TB 1001'), findsOneWidget);
      expect(find.text('View Details'), findsWidgets);

      final scrollableFinder = find.descendant(
        of: find.byType(VehicleCatalogScreen),
        matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(
        find.text('Traveller Van'),
        250,
        scrollable: scrollableFinder,
      );
      await tester.pumpAndSettle();
      expect(find.text('Traveller Van'), findsOneWidget);
      expect(find.text('17 Seater'), findsOneWidget);

      // Verify Heart like button toggles wishlist without navigating
      expect(WishlistService.isWishlisted('Traveller Van'), isFalse);
      final travellerHeart = find.byKey(
        const ValueKey('catalog_vehicle_heart_2'),
      );
      await tester.ensureVisible(travellerHeart);
      await tester.pumpAndSettle();
      await tester.tap(travellerHeart);
      await tester.pumpAndSettle();
      expect(WishlistService.isWishlisted('Traveller Van'), isTrue);
      expect(find.byType(VehicleDetailsScreen), findsNothing);
      WishlistService.remove('Traveller Van');

      // Tap anywhere on the vehicle card (e.g. title) -> opens VehicleDetailsScreen once
      await tester.ensureVisible(find.text('Traveller Van'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Traveller Van'));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(
        tester
            .widget<VehicleDetailsScreen>(find.byType(VehicleDetailsScreen))
            .busId,
        '2',
      );
      Navigator.of(
        tester.element(find.byType(VehicleDetailsScreen)),
      ).pop();
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      // Dismiss any wishlist SnackBar at the bottom, then tap View Details button -> opens VehicleDetailsScreen once
      ScaffoldMessenger.of(
        tester.element(find.byType(VehicleCatalogScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      final travellerViewDetails = find.byKey(
        const ValueKey('catalog_view_details_2'),
      );
      await tester.ensureVisible(travellerViewDetails);
      await tester.pumpAndSettle();
      await tester.tap(travellerViewDetails);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      Navigator.of(
        tester.element(find.byType(VehicleDetailsScreen)),
      ).pop();
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsNothing);
    },
  );

  testWidgets(
    'Demo Van and Urbania vehicles work with category navigation, direct Vehicle tab, advanced filters, Reset All, Wishlist, and VehicleDetailsScreen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('catalog_test_2');
      OwnerListingDropdownConfig.resetToDefaults();
      ApiWrapper.client = MockClient((request) async {
        final fields = _parseFields(request);
        final type = fields['type'];
        if (type == '2508') {
          return http.Response(
            jsonEncode({
              'error': false,
              'list_ids': {'899': 'vehicle_category', '900': 'ac_type'},
              'data': {
                '899': [
                  {'value': '1', 'name': 'Tourist Bus'},
                  {'value': '6', 'name': 'Urbania'},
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
          final category = fields['category'];
          final allItems = <Map<String, dynamic>>[
            {
              'id': 1,
              'bus_name': 'Tourist Bus',
              'bus_number': 'TN 38 TB 1001',
              'category': '1',
              'category_name': 'Tourist Bus',
              'seats': 45,
              'ac_type': '1',
              'ac_type_name': 'AC',
              'price_per_km': 48,
              'city': 'Coimbatore',
              'status': '1',
              'status_name': 'Active',
              'is_verified': true,
              'verification_status': 'Verified',
            },
            {
              'id': 2,
              'bus_name': 'Traveller Van',
              'bus_number': 'TN 38 TV 2002',
              'category': '2',
              'category_name': 'Tempo Traveller',
              'seats': 17,
              'ac_type': '1',
              'ac_type_name': 'AC',
              'price_per_km': 28,
              'city': 'Coimbatore',
              'status': '1',
              'status_name': 'Active',
              'is_verified': true,
              'verification_status': 'Verified',
            },
            {
              'id': 10,
              'bus_name': 'Force Urbania 10 Seater',
              'bus_number': 'TN 38 UR 1010',
              'category': '6',
              'category_name': 'Urbania',
              'seats': 10,
              'ac_type': '1',
              'ac_type_name': 'AC',
              'price_per_km': 35,
              'city': 'Coimbatore',
              'status': '1',
              'status_name': 'Active',
              'is_verified': false,
              'verification_status': 'Verification Pending',
            },
            {
              'id': 17,
              'bus_name': 'Force Urbania 17 Seater',
              'bus_number': 'TN 38 UR 1717',
              'category': '6',
              'category_name': 'Urbania',
              'seats': 17,
              'ac_type': '1',
              'ac_type_name': 'AC',
              'price_per_km': 42,
              'city': 'Coimbatore',
              'status': '1',
              'status_name': 'Active',
              'is_verified': true,
              'verification_status': 'Verified',
            },
          ];
          final filtered = (category == '6')
              ? allItems.where((e) => e['category'] == '6').toList()
              : allItems;
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus list',
              'count': filtered.length,
              'data': filtered,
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
                'id': 10,
                'bus_name': 'Force Urbania 10 Seater',
                'bus_number': 'TN 38 UR 1010',
                'category': '6',
                'category_name': 'Urbania',
                'seats': 10,
                'ac_type_name': 'AC',
                'price_per_km': 35,
                'city': 'Coimbatore',
                'status': '1',
                'status_name': 'Active',
                'is_verified': false,
                'verification_status': 'Verification Pending',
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
        FlutterSecureStorage.setMockInitialValues({});
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1. Validate dedicated DemoVehicleData structure and explicit demo markers
      expect(DemoVehicleData.vanAndUrbaniaVehicles.length, 4);
      final demoVans = DemoVehicleData.vanAndUrbaniaVehicles
          .where((v) => v['category'] == TravellerHomeProvider.categoryVan)
          .toList();
      final demoUrbanias = DemoVehicleData.vanAndUrbaniaVehicles
          .where((v) => v['category'] == TravellerHomeProvider.categoryUrbania)
          .toList();
      expect(demoVans.length, 2);
      expect(demoUrbanias.length, 2);
      for (final demo in DemoVehicleData.vanAndUrbaniaVehicles) {
        expect(demo['isDemo'], isTrue);
        expect(demo['vehicle_id'], isA<String>());
        expect(demo['seatingCapacity'], isA<int>());
        expect(demo.containsKey('fuelType'), isFalse);
        expect(demo.containsKey('price'), isFalse);
      }

      final homeProvider = TravellerHomeProvider();
      homeProvider.setCatalogVehicles(sampleCatalogVehiclesForTests());
      final wishlistProvider = WishlistProvider();
      addTearDown(() {
        wishlistProvider.remove('Force Urbania 10 Seater');
        wishlistProvider.remove('Tourist Van');
        homeProvider.dispose();
        wishlistProvider.dispose();
      });

      // 2. Verify advanced filters against demo records (no fabricated Fuel Type)
      homeProvider.applyFilters(
        vehicleType: 'Luxury Van',
        capacity: '10-20 Seats',
        amenities: const {'Wi-Fi'},
        fuelType: 'Any',
      );
      expect(
        homeProvider.filteredCatalogVehicles.map((e) => e['title']),
        equals(const ['Premium Travel Van']),
      );

      // Filtering by Diesel returns only the verified approved dummy vehicle; Petrol returns empty
      homeProvider.applyFilters(
        vehicleType: 'All',
        capacity: 'Any',
        amenities: const {'All'},
        fuelType: 'Diesel',
      );
      expect(
        homeProvider.filteredCatalogVehicles.map((e) => e['title']),
        equals(const ['Scania Metrolink Executive']),
      );
      homeProvider.applyFilters(
        vehicleType: 'All',
        capacity: 'Any',
        amenities: const {'All'},
        fuelType: 'Petrol',
      );
      expect(homeProvider.filteredCatalogVehicles, isEmpty);

      // Reset All restores full 8-vehicle catalog (3 existing + 1 verified dummy + 4 demo)
      homeProvider.resetFilters();
      expect(homeProvider.filteredCatalogVehicles.length, 8);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
            ChangeNotifierProvider<ThemeProvider>(
              create: (_) => ThemeProvider(),
            ),
            ChangeNotifierProvider<ProfileProvider>(
              create: (_) => ProfileProvider(),
            ),
            ChangeNotifierProvider<OwnerVehicleListingProvider>(
              create: (_) => OwnerVehicleListingProvider(),
            ),
            ChangeNotifierProvider<WishlistProvider>.value(
              value: wishlistProvider,
            ),
            ChangeNotifierProvider<TravellerHomeProvider>.value(
              value: homeProvider,
            ),
            ChangeNotifierProvider<EnquiryProvider>(
              create: (_) => EnquiryProvider(),
            ),
            ChangeNotifierProvider<BookingProvider>(
              create: (_) => BookingProvider(),
            ),
          ],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // 3. Direct Vehicle tab displays existing + demo vehicles across categories
      await tester.tap(find.byKey(const ValueKey('nav_tab_2')));
      await tester.pumpAndSettle();
      expect(find.text('Tourist Bus'), findsWidgets);
      final catalogScroll = find.descendant(
        of: find.byType(VehicleCatalogScreen),
        matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(
        find.text('Traveller Van'),
        250,
        scrollable: catalogScroll,
      );
      expect(find.text('Traveller Van'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Force Urbania 17 Seater'),
        300,
        scrollable: catalogScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('Force Urbania 17 Seater'), findsOneWidget);

      // 4. Tapping Urbania Home category shows only the 2 Urbania demo records
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('home_category_urbania')),
      );
      await tester.tap(find.byKey(const ValueKey('home_category_urbania')));
      await tester.pumpAndSettle();
      expect(homeProvider.currentNavIndex, 2);
      expect(find.text('Force Urbania 10 Seater'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Force Urbania 17 Seater'),
        250,
        scrollable: find.descendant(
          of: find.byType(VehicleCatalogScreen),
          matching: find.byType(Scrollable),
        ).first,
      );
      expect(find.text('Force Urbania 17 Seater'), findsOneWidget);
      expect(find.text('Tourist Van'), findsNothing);
      expect(find.text('Tourist Bus'), findsNothing);

      // 5. Reset All in filter sheet works cleanly
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      final filterBtn = find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName ==
                'Assets/traveller_module/home_assets/filter_icon_1.png',
      );
      await tester.ensureVisible(filterBtn);
      await tester.pumpAndSettle();
      await tester.tap(filterBtn);
      await tester.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      final fastWifiChip = find.descendant(
        of: sheet,
        matching: find.text('Fast Wi-Fi'),
      );
      await tester.ensureVisible(fastWifiChip);
      await tester.pumpAndSettle();
      await tester.tap(fastWifiChip);
      await tester.pumpAndSettle();
      expect(homeProvider.selectedAmenities, contains('Fast Wi-Fi'));
      await tester.ensureVisible(find.text('Reset All'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset All'));
      await tester.pumpAndSettle();
      expect(homeProvider.selectedAmenities, equals({'All'}));
      final closeSheetBtn = find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName ==
                'Assets/traveller_module/home_assets/cross_icon_3.png',
      );
      await tester.ensureVisible(closeSheetBtn);
      await tester.pumpAndSettle();
      await tester.tap(closeSheetBtn);
      await tester.pumpAndSettle();

      // 6. Wishlist & VehicleDetailsScreen work for demo Urbania record
      await tester.ensureVisible(
        find.byKey(const ValueKey('home_category_urbania')),
      );
      await tester.tap(find.byKey(const ValueKey('home_category_urbania')));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(VehicleCatalogScreen),
          matching: find.byType(Scrollable),
        ).first,
        const Offset(0, 1200),
      );
      await tester.pumpAndSettle();

      final catalogHeart = find.descendant(
        of: find.byType(VehicleCatalogScreen),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  'Assets/traveller_module/home_assets/hear_icon_2.png',
        ),
      );
      await tester.ensureVisible(catalogHeart.first);
      await tester.pumpAndSettle();
      await tester.tap(catalogHeart.first);
      await tester.pumpAndSettle();
      expect(
        wishlistProvider.isVehicleWishlisted(
          vehicleId: '10',
          title: 'Force Urbania 10 Seater',
        ),
        isTrue,
      );
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      await tester.tap(find.text('Force Urbania 10 Seater'));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Force Urbania 10 Seater'), findsOneWidget);
      expect(find.text('10 Seater'), findsOneWidget);
      expect(find.text('Urbania'), findsOneWidget);
      expect(find.text('Verification Pending'), findsWidgets);
    },
  );

  testWidgets(
    'VehicleCatalogScreen passes CustomerVehicleModel with dynamic Service Areas, Trip Types, Specs, and Amenities to VehicleDetailsScreen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('catalog_test_3');
      OwnerListingDropdownConfig.resetToDefaults();
      ApiWrapper.client = MockClient((request) async {
        final fields = _parseFields(request);
        final type = fields['type'];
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
                  'id': 36,
                  'bus_name': 'Eicher Skyline Coach',
                  'bus_number': 'TN 38 SK 3600',
                  'category': '1',
                  'category_name': 'Luxury Bus',
                  'seats': 36,
                  'ac_type': '1',
                  'ac_type_name': 'AC',
                  'price_per_km': 45,
                  'city': 'Chennai',
                  'status': '1',
                  'status_name': 'Active',
                  'is_verified': true,
                  'verification_status': 'Verified',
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
                'id': 36,
                'bus_name': 'Eicher Skyline Coach',
                'bus_number': 'TN 38 SK 3600',
                'category': '1',
                'category_name': 'Luxury Bus',
                'seats': 36,
                'ac_type': '1',
                'ac_type_name': 'Dual Chiller',
                'seating_layout_name': '2+2',
                'fuel_type_name': 'CNG',
                'price_per_km': 45,
                'city': 'Chennai',
                'year': 2024,
                'amenity_names': ['AC', 'Reclining', 'Reading Light'],
                'service_areas': ['Chennai', 'Pondicherry'],
                'trip_types': ['Round Trip', 'Local Trip'],
                'status': '1',
                'status_name': 'Active',
                'is_verified': true,
                'verification_status': 'Verified',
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

      final homeProvider = TravellerHomeProvider();
      addTearDown(homeProvider.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<OwnerVehicleListingProvider>(
              create: (_) => OwnerVehicleListingProvider(),
            ),
            ChangeNotifierProvider<TravellerHomeProvider>.value(value: homeProvider),
            ChangeNotifierProvider<WishlistProvider>(create: (_) => WishlistProvider()),
            ChangeNotifierProvider<BookingProvider>(create: (_) => BookingProvider()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const VehicleCatalogScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Eicher Skyline Coach'));
      await tester.pumpAndSettle();

      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('36 Seater'), findsOneWidget);
      expect(find.text('2024 Model'), findsOneWidget);
      expect(find.text('AC'), findsWidgets);
      expect(find.text('CNG'), findsOneWidget);
      expect(find.text('Chennai'), findsWidgets);
      expect(find.text('Reading Light'), findsWidgets);
    },
  );

  testWidgets(
    'VehicleCatalogScreen renders cards safely when optional tags, reviews, and featureIcon fields are omitted',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('catalog_test_4');
      OwnerListingDropdownConfig.resetToDefaults();
      ApiWrapper.client = MockClient((request) async {
        final fields = _parseFields(request);
        final type = fields['type'];
        if (type == '2508') {
          return http.Response(
            jsonEncode({'error': false, 'list_ids': {}, 'data': {}}),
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
                  'id': 15,
                  'bus_name': 'Minimal Owner Coach',
                  'bus_number': 'TN 38 MN 1500',
                  'category_name': 'Coach Van',
                  'seats': 15,
                  'ac_type_name': 'AC',
                  'price_per_km': 25,
                  'city': 'Trichy',
                  'amenity_names': ['AC', 'GPS Tracker'],
                  'status': '1',
                  'status_name': 'Active',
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
                'id': 15,
                'bus_name': 'Minimal Owner Coach',
                'bus_number': 'TN 38 MN 1500',
                'category_name': 'Coach Van',
                'seats': 15,
                'ac_type_name': 'AC',
                'price_per_km': 25,
                'city': 'Trichy',
                'amenity_names': ['AC', 'GPS Tracker'],
                'status': '1',
                'status_name': 'Active',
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

      final homeProvider = TravellerHomeProvider();
      addTearDown(homeProvider.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<OwnerVehicleListingProvider>(
              create: (_) => OwnerVehicleListingProvider(),
            ),
            ChangeNotifierProvider<TravellerHomeProvider>.value(value: homeProvider),
            ChangeNotifierProvider<WishlistProvider>(create: (_) => WishlistProvider()),
            ChangeNotifierProvider<BookingProvider>(create: (_) => BookingProvider()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const VehicleCatalogScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Minimal Owner Coach'), findsOneWidget);
      expect(find.text('15 Seater'), findsOneWidget);
      expect(find.text('AC'), findsWidgets);

      await tester.tap(find.text('Minimal Owner Coach'));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('GPS Tracker'), findsWidgets);
      expect(find.text('Trichy'), findsWidgets);
    },
  );

  group('Find Vehicles Redesign – Search, Filters, Cards & Responsive', () {
    testWidgets(
      'Renders Find Vehicles header, debounced search + clear, Category/AC Type/City/Sort filters combined with Apply & Reset, and zero overflow across mobile widths',
      (WidgetTester tester) async {
        for (final size in const [
          Size(360, 800),
          Size(393, 852),
          Size(320, 640),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          FlutterSecureStorage.setMockInitialValues({});
          DeviceInfoService.setTestDeviceId('find_vehicles_redesign_dev');
          OwnerListingDropdownConfig.resetToDefaults();
          WishlistService.items.value = {};

          final List<Map<String, String>> captured2515Calls = [];
          ApiWrapper.client = MockClient((request) async {
            final fields = _parseFields(request);
            final type = fields['type'];
            if (type == '2508') {
              return http.Response(
                jsonEncode({
                  'error': false,
                  'list_ids': {
                    '899': 'vehicle_category',
                    '900': 'ac_type',
                    '911': 'sort',
                  },
                  'data': {
                    '899': [
                      {'value': '1', 'name': 'Tourist Bus'},
                      {'value': '3', 'name': 'Mini Bus'},
                    ],
                    '900': [
                      {'value': '1', 'name': 'AC'},
                      {'value': '2', 'name': 'Non-AC'},
                    ],
                    '911': [
                      {'value': '1', 'name': 'Price Low to High'},
                      {'value': '3', 'name': 'Seats High to Low'},
                    ],
                  },
                }),
                200,
              );
            }
            if (type == '2515') {
              captured2515Calls.add(Map<String, String>.from(fields));
              final hasFilter =
                  (fields['category'] ?? '').isNotEmpty ||
                  (fields['ac_type'] ?? '').isNotEmpty ||
                  (fields['city'] ?? '').isNotEmpty ||
                  (fields['q'] ?? '').isNotEmpty;
              if (fields['q'] == 'nonexistent') {
                return http.Response(
                  jsonEncode({'error': false, 'count': 0, 'data': []}),
                  200,
                );
              }
              return http.Response(
                jsonEncode({
                  'error': false,
                  'error_msg': 'Bus list',
                  'count': hasFilter ? 1 : 2,
                  'data': [
                    {
                      'id': 41,
                      'bus_name': 'Kovai Mini Coach',
                      'bus_number': 'TN 38 MK 4100',
                      'category': '3',
                      'category_name': 'Mini Bus',
                      'seats': 28,
                      'ac_type': '2',
                      'ac_type_name': 'Non-AC',
                      'year': 2024,
                      'price_per_km': 32,
                      'city': 'Madurai',
                      'description': '',
                      'status': '1',
                      'status_name': 'Active',
                    },
                    if (!hasFilter)
                      {
                        'id': 42,
                        'bus_name': 'Cholan Luxury Liner',
                        'bus_number': 'TN 38 CH 4200',
                        'category': '1',
                        'category_name': 'Tourist Bus',
                        'seats': 45,
                        'ac_type': '1',
                        'ac_type_name': 'AC',
                        'rating': '4.8',
                        'city': 'Coimbatore',
                        'description': 'Flagship AC touring coach.',
                        'status': '1',
                        'status_name': 'Active',
                      },
                  ],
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
            WishlistService.items.value = {};
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            FlutterSecureStorage.setMockInitialValues({});
          });

          await tester.pumpWidget(
            wrapWithProviders(
              MaterialApp(
                theme: AppTheme.lightTheme,
                home: const VehicleCatalogScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Header, Search, Filter card, Available Vehicles + count, fallback description
          expect(find.text('Find Vehicles'), findsOneWidget);
          expect(find.text('Available Vehicles'), findsOneWidget);
          expect(find.byKey(const ValueKey('catalog_results_count')), findsOneWidget);
          expect(find.text('2 vehicles'), findsOneWidget);
          expect(find.text('Kovai Mini Coach'), findsOneWidget);
          expect(find.text('TN 38 MK 4100'), findsOneWidget);
          expect(find.text('28 Seater'), findsOneWidget);
          expect(find.text('Non-AC'), findsOneWidget);
          expect(find.text('2024 Model'), findsOneWidget);
          expect(find.text('Madurai'), findsOneWidget);
          expect(
            find.text(
              'A comfortable and reliable travel option for your journey, with suitable facilities to make your trip convenient.',
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // Test full interaction sequence on primary mobile size (360x800)
          if (size == const Size(360, 800)) {
            final initialCallCount = captured2515Calls.length;

            // Debounced search: typing does not send immediately until 350ms passes
            await tester.enterText(
              find.byKey(const ValueKey('catalog_search_field')),
              'Mini',
            );
            await tester.pump(const Duration(milliseconds: 150));
            expect(captured2515Calls.length, initialCallCount);
            await tester.pump(const Duration(milliseconds: 300));
            await tester.pumpAndSettle();
            expect(captured2515Calls.length, initialCallCount + 1);
            expect(captured2515Calls.last['q'], 'Mini');

            // Clear search resets q cleanly
            await tester.tap(
              find.byKey(const ValueKey('catalog_search_clear_button')),
            );
            await tester.pumpAndSettle();
            expect(captured2515Calls.last.containsKey('q'), isFalse);

            // Multi-filter selection sends 0 calls until Apply Filters is tapped
            final callsBeforeFilterDraft = captured2515Calls.length;

            await tester.tap(
              find.byKey(const ValueKey('catalog_category_dropdown')),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text('Mini Bus').last);
            await tester.pumpAndSettle();

            await tester.tap(
              find.byKey(const ValueKey('catalog_ac_type_dropdown')),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text('Non-AC').last);
            await tester.pumpAndSettle();

            await tester.enterText(
              find.byKey(const ValueKey('catalog_city_input')),
              'Madurai',
            );
            await tester.pump();

            await tester.tap(
              find.byKey(const ValueKey('catalog_sort_button')),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text('Seats High to Low'));
            await tester.pumpAndSettle();

            // Zero duplicate requests before Apply Filters
            expect(captured2515Calls.length, callsBeforeFilterDraft);

            // Tap Apply Filters -> single API 2515 request with all parameters
            await tester.tap(
              find.byKey(const ValueKey('catalog_apply_filters_button')),
            );
            await tester.pumpAndSettle();
            expect(captured2515Calls.length, callsBeforeFilterDraft + 1);
            expect(captured2515Calls.last['category'], '3');
            expect(captured2515Calls.last['ac_type'], '2');
            expect(captured2515Calls.last['city'], 'Madurai');
            expect(captured2515Calls.last['sort'], '3');
            expect(find.text('1 vehicle'), findsOneWidget);

            // Reset Filters clears all filter parameters and reloads full fleet
            await tester.tap(
              find.byKey(const ValueKey('catalog_reset_filters_button')),
            );
            await tester.pumpAndSettle();
            expect(captured2515Calls.last.containsKey('category'), isFalse);
            expect(captured2515Calls.last.containsKey('ac_type'), isFalse);
            expect(captured2515Calls.last.containsKey('city'), isFalse);
            expect(captured2515Calls.last.containsKey('sort'), isFalse);
            expect(find.text('2 vehicles'), findsOneWidget);

            // Empty search result shows empty state + View All Vehicles button
            await tester.enterText(
              find.byKey(const ValueKey('catalog_search_field')),
              'nonexistent',
            );
            await tester.pump(const Duration(milliseconds: 450));
            await tester.pumpAndSettle();
            expect(
              find.byKey(const ValueKey('vehicle_catalog_empty_state')),
              findsOneWidget,
            );
            await tester.tap(
              find.byKey(const ValueKey('vehicle_catalog_show_all_button')),
            );
            await tester.pumpAndSettle();
            expect(find.text('Kovai Mini Coach'), findsOneWidget);
          }

          await tester.pumpWidget(const SizedBox.shrink());
        }
      },
    );
  });
}
