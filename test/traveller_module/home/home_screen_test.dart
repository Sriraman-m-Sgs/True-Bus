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
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/providers/theme_provider.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/traveller_module/home_screen/widgets/curved_bottom_navigation_bar.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import '../../helpers/test_fixtures.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'CurvedBottomNavigationBar renders 4 tabs with assets and responds to tap',
    (WidgetTester tester) async {
      int selectedIndex = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: const SizedBox(),
            bottomNavigationBar: StatefulBuilder(
              builder: (context, setState) {
                return CurvedBottomNavigationBar(
                  currentIndex: selectedIndex,
                  onTap: (index) {
                    setState(() => selectedIndex = index);
                  },
                  tabs: const [
                    CurvedBottomNavTab(
                      label: 'Home',
                      inactiveIconAsset: 'Assets/traveller_module/home_assets/main_home_icon.png',
                      activeIconAsset: 'Assets/traveller_module/home_assets/dark_home_icon.png',
                    ),
                    CurvedBottomNavTab(
                      label: 'My Booking',
                      inactiveIconAsset: 'Assets/traveller_module/home_assets/main_calender_icon.png',
                      activeIconAsset: 'Assets/traveller_module/home_assets/dark_calender_icon.png',
                    ),
                    CurvedBottomNavTab(
                      label: 'Vehicle',
                      inactiveIconAsset: 'Assets/traveller_module/home_assets/main_van_icon.png',
                      activeIconAsset: 'Assets/traveller_module/home_assets/dark_van_icon.png',
                    ),
                    CurvedBottomNavTab(
                      label: 'Profile',
                      inactiveIconAsset: 'Assets/traveller_module/home_assets/main_profile_icon.png',
                      activeIconAsset: 'Assets/traveller_module/home_assets/dark_profile_icon.png',
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CurvedBottomNavigationBar), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('My Booking'), findsOneWidget);
      expect(find.text('Vehicle'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Tap 'My Booking' tab (tab 1)
      await tester.tap(find.byKey(const ValueKey('nav_tab_1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(selectedIndex, 1);

      // Tap 'Vehicle' tab (tab 2)
      await tester.tap(find.byKey(const ValueKey('nav_tab_2')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(selectedIndex, 2);

      // Tap 'Profile' tab (tab 3)
      await tester.tap(find.byKey(const ValueKey('nav_tab_3')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(selectedIndex, 3);

      // Tap 'Home' tab (tab 0)
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(selectedIndex, 0);
    },
  );

  testWidgets(
    'Customer HomeScreen: Where To Go See More opens Vehicle tab and entire vehicle card opens VehicleDetailsScreen without breaking favourite or scroll',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('home_screen_dev_1');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('home_screen_dev_2');
      addTearDown(() {
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      final homeProvider = TravellerHomeProvider();
      homeProvider.setHomeVehicles(sampleHomeVehiclesForTests());
      final wishlistProvider = WishlistProvider();
      addTearDown(homeProvider.dispose);
      addTearDown(wishlistProvider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<TravellerHomeProvider>.value(
                value: homeProvider,
              ),
              ChangeNotifierProvider<WishlistProvider>.value(
                value: wishlistProvider,
              ),
            ],
            child: MaterialApp(
              key: UniqueKey(),
              theme: AppTheme.lightTheme,
              home: const HomeScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tap arrow icon inside "Where To Go" -> "See More" area
      final whereToGoHeaderRow = find.ancestor(
        of: find.text('Where To Go'),
        matching: find.byType(Row),
      ).first;
      await tester.ensureVisible(whereToGoHeaderRow);
      await tester.pumpAndSettle();

      final seeMoreArrow = find.descendant(
        of: whereToGoHeaderRow,
        matching: find.byIcon(Icons.arrow_forward_rounded),
      );
      await tester.tap(seeMoreArrow);
      await tester.pumpAndSettle();

      expect(homeProvider.currentNavIndex, 2);
      final bottomBar = tester.widget<CurvedBottomNavigationBar>(
        find.byType(CurvedBottomNavigationBar),
      );
      expect(bottomBar.currentIndex, 2);

      // Return to Home tab and also verify tapping 'See More' text navigates to Vehicle tab
      homeProvider.switchToHome();
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: whereToGoHeaderRow,
          matching: find.text('See More'),
        ),
      );
      await tester.pumpAndSettle();
      expect(homeProvider.currentNavIndex, 2);

      // Return to Home tab to test vehicle cards
      homeProvider.switchToHome();
      await tester.pumpAndSettle();

      // 2. Tap favourite icon -> toggles Wishlist ONLY (no navigation)
      await tester.ensureVisible(find.text('Luxury Tourist Bus').first);
      await tester.pumpAndSettle();
      final favButton = find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName ==
                'Assets/traveller_module/home_assets/hear_icon_2.png',
      );
      await tester.ensureVisible(favButton.first);
      await tester.pumpAndSettle();
      await tester.tap(favButton.first);
      await tester.pump();
      expect(wishlistProvider.items.length, 1);
      expect(find.byType(VehicleDetailsScreen), findsNothing);
      await tester.tap(find.byIcon(Icons.favorite_rounded).first);
      await tester.pump();
      expect(wishlistProvider.items.length, 0);
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      // 3. Tap vehicle card title -> opens VehicleDetailsScreen once with correct vehicle data
      await tester.ensureVisible(find.text('Luxury Tourist Bus').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luxury Tourist Bus').first);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(
        tester
            .widget<VehicleDetailsScreen>(find.byType(VehicleDetailsScreen))
            .initialTitle,
        'Luxury Tourist Bus',
      );
      Navigator.of(
        tester.element(find.byType(VehicleDetailsScreen)),
      ).pop();
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      // 4. Tap Verified badge -> opens VehicleDetailsScreen
      await tester.ensureVisible(find.text('Verified').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verified').first);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      Navigator.of(
        tester.element(find.byType(VehicleDetailsScreen)),
      ).pop();
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      // 5. Tap View Details button -> single navigation (no duplicate route push)
      await tester.ensureVisible(find.text('View Details').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('View Details').first);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      Navigator.of(
        tester.element(find.byType(VehicleDetailsScreen)),
      ).pop();
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      // 6. Horizontal scroll still works and tapping second card passes Tempo Traveller data
      final horizontalCarousel = find.ancestor(
        of: find.text('Luxury Tourist Bus').first,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SingleChildScrollView &&
              widget.scrollDirection == Axis.horizontal,
        ),
      );
      await tester.ensureVisible(horizontalCarousel.first);
      await tester.pumpAndSettle();
      await tester.drag(horizontalCarousel.first, const Offset(-180, 0));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Tempo Traveller').first);
      await tester.tap(find.text('Tempo Traveller').first);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(
        tester
            .widget<VehicleDetailsScreen>(find.byType(VehicleDetailsScreen))
            .initialTitle,
        'Tempo Traveller',
      );
    },
  );

  testWidgets(
    'Home category taps filter Vehicle tab via IndexedStack, empty states recover, and direct tab shows full fleet',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('home_cat_test_dev');
      OwnerListingDropdownConfig.resetToDefaults();
      WishlistService.items.value = {};

      int mockMode = 0; // 0 = default fleet, 1 = bus-only empty-van test, 2 = 4-type fleet
      ApiWrapper.client = MockClient((request) async {
        final body = utf8.decode(request.bodyBytes, allowMalformed: true);
        if (body.contains('name="type"\r\n\r\n2508')) {
          return http.Response(
            jsonEncode({
              'error': false,
              'list_ids': {'899': 'vehicle_category', '900': 'ac_type'},
              'data': {
                '899': [
                  {'value': '1', 'name': 'Tourist Bus'},
                  {'value': '2', 'name': 'Tempo Traveller'},
                  {'value': '4', 'name': 'Luxury Van'},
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
        if (body.contains('name="type"\r\n\r\n2514')) {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus details',
              'data': {
                'id': 303,
                'bus_name': 'Executive Coach Van',
                'bus_number': 'TN 38 EC 3030',
                'category': '4',
                'category_name': 'Coach Van',
                'seats': 12,
                'ac_type': '1',
                'ac_type_name': 'AC',
                'price_per_km': 28,
                'city': 'Coimbatore',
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
        final catMatch = RegExp(
          r'name="category"\r\n\r\n([^\r\n]+)',
        ).firstMatch(body);
        final cat = catMatch?.group(1)?.trim();
        final List<Map<String, dynamic>> dataset;
        if (mockMode == 1) {
          dataset = [
            {
              'id': 1,
              'bus_name': 'Tourist Bus',
              'bus_number': 'TN 38 TB 1001',
              'category': '1',
              'category_name': 'Tourist Bus',
              'seats': 44,
              'ac_type': '1',
              'ac_type_name': 'AC',
              'price_per_km': 48,
              'city': 'Coimbatore',
              'status': '1',
              'status_name': 'Active',
            },
          ];
        } else if (mockMode == 2) {
          dataset = [
            {
              'id': 301,
              'bus_name': 'Mercedes Luxury Coach',
              'category': '1',
              'category_name': 'Tourist Bus',
              'seats': 45,
              'ac_type_name': 'AC',
              'price_per_km': 55,
              'city': 'Coimbatore',
              'status': '1',
            },
            {
              'id': 302,
              'bus_name': 'Force Tempo Traveler',
              'category': '2',
              'category_name': 'Tempo Traveller',
              'seats': 17,
              'ac_type_name': 'AC',
              'price_per_km': 28,
              'city': 'Coimbatore',
              'status': '1',
            },
            {
              'id': 303,
              'bus_name': 'Executive Coach Van',
              'category': '4',
              'category_name': 'Coach Van',
              'seats': 12,
              'ac_type_name': 'AC',
              'price_per_km': 26,
              'city': 'Coimbatore',
              'status': '1',
            },
            {
              'id': 304,
              'bus_name': 'Force Urbania Premium',
              'category': '6',
              'category_name': 'Urbania',
              'seats': 16,
              'ac_type_name': 'AC',
              'price_per_km': 42,
              'city': 'Coimbatore',
              'status': '1',
            },
          ];
        } else {
          dataset = [
            {
              'id': 1,
              'bus_name': 'Tourist Bus',
              'bus_number': 'TN 38 TB 1001',
              'category': '1',
              'category_name': 'Tourist Bus',
              'seats': 45,
              'ac_type_name': 'AC',
              'price_per_km': 48,
              'city': 'Coimbatore',
              'status': '1',
            },
            {
              'id': 2,
              'bus_name': 'Traveller Van',
              'bus_number': 'TN 38 TV 2002',
              'category': '2',
              'category_name': 'Tempo Traveller',
              'seats': 17,
              'ac_type_name': 'AC',
              'price_per_km': 28,
              'city': 'Coimbatore',
              'status': '1',
            },
            {
              'id': 3,
              'bus_name': 'Tourist Van',
              'category': '4',
              'category_name': 'Coach Van',
              'seats': 14,
              'ac_type_name': 'AC',
              'price_per_km': 26,
              'city': 'Coimbatore',
              'status': '1',
            },
            {
              'id': 4,
              'bus_name': 'Premium Travel Van',
              'category': '4',
              'category_name': 'Coach Van',
              'seats': 14,
              'ac_type_name': 'AC',
              'price_per_km': 30,
              'city': 'Coimbatore',
              'status': '1',
            },
          ];
        }
        final filtered = (cat != null && cat.isNotEmpty)
            ? dataset.where((e) => e['category'] == cat).toList()
            : dataset;
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Bus list',
            'count': filtered.length,
            'data': filtered,
          }),
          200,
        );
      });

      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        OwnerListingDropdownConfig.resetToDefaults();
        WishlistService.items.value = {};
        FlutterSecureStorage.setMockInitialValues({});
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('home_screen_dev_2');
      addTearDown(() {
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      final homeProvider = TravellerHomeProvider();
      homeProvider.setHomeVehicles(sampleHomeVehiclesForTests());
      final wishlistProvider = WishlistProvider();
      addTearDown(homeProvider.dispose);
      addTearDown(wishlistProvider.dispose);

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

      // 1. Tap Bus category on Home -> opens Vehicle tab filtered to Bus
      await tester.ensureVisible(find.byKey(const ValueKey('home_category_bus')));
      await tester.tap(find.byKey(const ValueKey('home_category_bus')));
      await tester.pumpAndSettle();

      expect(homeProvider.currentNavIndex, 2);
      expect(
        homeProvider.selectedCatalogCategory,
        TravellerHomeProvider.categoryBus,
      );
      expect(find.text('Available Vehicles'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsWidgets);
      expect(find.text('Traveller Van'), findsNothing);

      // 2. Return Home and tap Vehicle tab directly -> clears category filter and shows full fleet
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav_tab_2')));
      await tester.pumpAndSettle();
      expect(homeProvider.currentNavIndex, 2);
      expect(homeProvider.selectedCatalogCategory, isNull);
      expect(find.text('Tourist Bus'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Traveller Van'),
        250,
        scrollable: find.descendant(
          of: find.byType(VehicleCatalogScreen),
          matching: find.byType(Scrollable),
        ).first,
      );
      expect(find.text('Traveller Van'), findsOneWidget);

      // 3. Return Home and tap Tempo Traveller -> filters to Traveller Van
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
      );
      await tester.tap(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
      );
      await tester.pumpAndSettle();
      expect(homeProvider.currentNavIndex, 2);
      expect(
        homeProvider.selectedCatalogCategory,
        TravellerHomeProvider.categoryTempoTraveller,
      );
      expect(find.text('Traveller Van'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsNothing);

      // 4. Return Home and tap Van -> shows the 2 demo Van vehicles
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('home_category_van')));
      await tester.tap(find.byKey(const ValueKey('home_category_van')));
      await tester.pumpAndSettle();
      expect(
        homeProvider.selectedCatalogCategory,
        TravellerHomeProvider.categoryVan,
      );
      expect(find.text('Tourist Van'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Premium Travel Van'),
        250,
        scrollable: find.descendant(
          of: find.byType(VehicleCatalogScreen),
          matching: find.byType(Scrollable),
        ).first,
      );
      expect(find.text('Premium Travel Van'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsNothing);

      // 5. Verify empty category state and View All Vehicles recovery when a fleet has 0 Vans
      mockMode = 1;
      await homeProvider.fetchPublicBuses(
        category: TravellerHomeProvider.categoryVan,
        forceRefresh: true,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('vehicle_catalog_empty_state')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('vehicle_catalog_show_all_button')),
      );
      await tester.pumpAndSettle();
      expect(homeProvider.selectedCatalogCategory, isNull);
      expect(find.text('Tourist Bus'), findsWidgets);

      // 6. Populate catalog with all 4 Owner types and verify Van, Urbania, and details/wishlist
      mockMode = 2;

      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('home_category_urbania')),
      );
      await tester.tap(find.byKey(const ValueKey('home_category_urbania')));
      await tester.pumpAndSettle();
      expect(find.text('Force Urbania Premium'), findsOneWidget);
      expect(find.text('Executive Coach Van'), findsNothing);
      expect(find.text('Force Tempo Traveler'), findsNothing);
      expect(find.text('Mercedes Luxury Coach'), findsNothing);

      // Verify switching category dynamically while Vehicle tab is open
      homeProvider.selectCategoryAndOpenVehicles(
        TravellerHomeProvider.categoryVan,
      );
      await tester.pumpAndSettle();
      expect(find.text('Executive Coach Van'), findsOneWidget);
      expect(find.text('Force Urbania Premium'), findsNothing);

      // Verify Wishlist favourite toggle still works without triggering navigation
      final catalogFavHeart = find.descendant(
        of: find.byType(VehicleCatalogScreen),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  'Assets/traveller_module/home_assets/hear_icon_2.png',
        ),
      );
      await tester.tap(catalogFavHeart.first);
      await tester.pumpAndSettle();
      expect(
        wishlistProvider.isVehicleWishlisted(
          vehicleId: '303',
          title: 'Executive Coach Van',
        ),
        isTrue,
      );
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      // Verify View Details / card tap opens VehicleDetailsScreen with selected vehicle
      await tester.tap(find.text('Executive Coach Van'));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Executive Coach Van'), findsWidgets);
    },
  );

  testWidgets(
    'HomeScreen forwards full populated CustomerVehicleModel via Where To Go card tap and preserves complete model in Wishlist',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        WishlistService.remove('Scania Home Grand');
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('home_screen_dev_2');
      addTearDown(() {
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      final homeProvider = TravellerHomeProvider();
      homeProvider.setHomeVehicles(sampleHomeVehiclesForTests());
      final wishlistProvider = WishlistProvider();
      addTearDown(homeProvider.dispose);
      addTearDown(wishlistProvider.dispose);

      homeProvider.setHomeVehicles([
        {
          'vehicle_id': 'home_full_01',
          'title': 'Scania Home Grand',
          'ownerVehicleType': 'Luxury Bus',
          'category': TravellerHomeProvider.categoryBus,
          'regNumber': 'TN 38 HM 7777',
          'seatingCapacity': 45,
          'mfgYear': 2025,
          'luggageSpace': 'Yes',
          'fuelType': 'Diesel',
          'seatingConfiguration': 'Sleeper',
          'seatingLayout': '2+1',
          'hasAc': true,
          'acFacilityType': 'Dual Chiller',
          'amenities': ['AC', 'Reclining', 'GPS Tracker', 'Reading Light'],
          'exteriorPhoto': 'Assets/traveller_module/images/bus_example_1.png',
          'interiorPhoto': 'Assets/traveller_module/images/bus_example_2.png',
          'additionalPhotos': [
            'Assets/traveller_module/images/bus_example_3.png',
          ],
          'serviceAreas': ['Coimbatore', 'Ooty', 'Kodaikanal'],
          'tripTypes': ['One Way', 'Round Trip', 'Outstation'],
          'rating': '4.9',
          'description': 'Full Home injected coach.',
          'isDemo': false,
        },
      ]);

      await tester.pumpWidget(
        wrapWithProviders(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<TravellerHomeProvider>.value(
                value: homeProvider,
              ),
              ChangeNotifierProvider<WishlistProvider>.value(
                value: wishlistProvider,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const HomeScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Home favorite heart -> stores full CustomerVehicleModel inside WishlistItem
      final homeFavIcon = find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  'Assets/traveller_module/home_assets/hear_icon_2.png',
        ),
      );
      await tester.ensureVisible(homeFavIcon.first);
      await tester.tap(homeFavIcon.first);
      await tester.pumpAndSettle();

      final savedItem = wishlistProvider.items['Scania Home Grand'];
      expect(savedItem, isNotNull);
      expect(savedItem!.vehicle, isNotNull);
      expect(savedItem.vehicle!.regNumber, 'TN 38 HM 7777');
      expect(savedItem.vehicle!.acFacilityType, 'Dual Chiller');

      // Tap card -> VehicleDetailsScreen receives & displays all 16 model fields
      await tester.ensureVisible(find.text('Scania Home Grand').first);
      await tester.tap(find.text('Scania Home Grand').first);
      await tester.pumpAndSettle();

      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('45 Seater'), findsOneWidget);
      expect(find.text('2025 Model'), findsOneWidget);
      expect(find.text('TN 38 HM 7777'), findsWidgets);
      expect(find.text('Diesel'), findsOneWidget);
      expect(find.text('Sleeper'), findsOneWidget);
      expect(find.text('2+1'), findsOneWidget);
      expect(find.text('Dual Chiller'), findsOneWidget);
      expect(find.text('Yes'), findsOneWidget);
      expect(find.text('Coimbatore'), findsOneWidget);
      expect(find.text('Ooty'), findsOneWidget);
      expect(find.text('Kodaikanal'), findsOneWidget);
      expect(find.text('One Way'), findsOneWidget);
      expect(find.text('Round Trip'), findsOneWidget);
      expect(find.text('Outstation'), findsOneWidget);
      expect(find.text('GPS Tracker'), findsWidgets);
      expect(find.text('Reading Light'), findsWidgets);
      expect(
        find.byKey(const ValueKey('customer_details_thumbnail_2')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Bottom adventure hero banner matches website overlay design, navigates to Vehicle Listing on CTA tap, travel-type cards navigate cleanly, and renders cleanly across 320x640 and 800x1280 at 1.4x text scale',
    (WidgetTester tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('dev_home_banner');
      ApiWrapper.client = MockClient((request) async {
        return http.Response(
          jsonEncode({'error': false, 'count': 0, 'data': const []}),
          200,
        );
      });
      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('home_screen_dev_2');
      addTearDown(() {
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      final homeProvider = TravellerHomeProvider();
      addTearDown(homeProvider.dispose);

      // 1. Mobile compact (320x640 at 1.4x text scale) -> zero overflow & verifies content/image/overlay/CTA
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<TravellerHomeProvider>.value(
            value: homeProvider,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.4),
              ),
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: const HomeScreen(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final bannerFinder =
          find.byKey(const ValueKey('home_adventure_hero_banner'));
      await tester.ensureVisible(bannerFinder);
      await tester.pumpAndSettle();

      expect(bannerFinder, findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_adventure_badge')),
        findsOneWidget,
      );
      expect(find.text('START EXPLORING'), findsOneWidget);
      expect(find.textContaining('Where can your next'), findsOneWidget);
      expect(find.textContaining('take you?'), findsOneWidget);
      expect(
        find.textContaining('company team retreats to pilgrimage tours'),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  'Assets/traveller_module/home_assets/adventure_hero_banner.jpg',
        ),
        findsOneWidget,
      );

      final ctaBtn =
          find.byKey(const ValueKey('home_adventure_explore_vehicles_button'));
      await tester.ensureVisible(ctaBtn);
      await tester.tap(ctaBtn);
      await tester.pumpAndSettle();

      expect(homeProvider.currentNavIndex, 2);
      expect(find.byType(VehicleCatalogScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. Travel-type cards navigate to Customer Vehicle Listing while preserving filters
      homeProvider.setNavIndex(0);
      homeProvider.applyFilters(
        vehicleType: 'Bus',
        capacity: 'Any',
        amenities: const {'AC'},
        fuelType: 'Any',
      );
      await tester.pumpAndSettle();

      for (final keyName in const [
        'home_travel_type_family',
        'home_travel_type_group',
        'home_travel_type_weekend',
        'home_travel_type_devotional',
      ]) {
        homeProvider.setNavIndex(0);
        await tester.pumpAndSettle();
        final card = find.byKey(ValueKey(keyName));
        await tester.ensureVisible(card);
        await tester.tap(card);
        await tester.pumpAndSettle();
        expect(homeProvider.currentNavIndex, 2);
        expect(homeProvider.selectedVehicleType, 'Bus');
        expect(homeProvider.selectedAmenities, contains('AC'));
      }

      // 3. Large tablet layout (800x1280) -> wider hero spacing, zero overflow
      homeProvider.setNavIndex(0);
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<TravellerHomeProvider>.value(
            value: homeProvider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const HomeScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('home_adventure_explore_vehicles_button')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomeScreen displays actual vehicle description when present and common fallback for null, empty, and whitespace descriptions',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('home_desc_fallback_dev');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      const String fallbackText =
          'A comfortable and reliable travel option for your journey, with suitable facilities to make your trip convenient.';

      final homeProvider = TravellerHomeProvider();
      addTearDown(homeProvider.dispose);
      homeProvider.setHomeVehicles([
        {
          'vehicle_id': 'desc_actual',
          'title': 'Actual Desc Bus',
          'category': TravellerHomeProvider.categoryBus,
          'feature': '₹50 / km',
          'description': '  Spacious touring coach for group trips.  ',
          'exteriorPhoto': 'Assets/traveller_module/images/bus_example_1.png',
        },
        {
          'vehicle_id': 'desc_null',
          'title': 'Null Desc Bus',
          'category': TravellerHomeProvider.categoryBus,
          'feature': '₹45 / km',
          'description': null,
          'exteriorPhoto': 'Assets/traveller_module/images/bus_example_1.png',
        },
        {
          'vehicle_id': 'desc_empty',
          'title': 'Empty Desc Bus',
          'category': TravellerHomeProvider.categoryBus,
          'feature': '₹42 / km',
          'description': '',
          'exteriorPhoto': 'Assets/traveller_module/images/bus_example_1.png',
        },
        {
          'vehicle_id': 'desc_whitespace',
          'title': 'Whitespace Desc Bus',
          'category': TravellerHomeProvider.categoryBus,
          'feature': '₹40 / km',
          'description': '   \n\t  ',
          'exteriorPhoto': 'Assets/traveller_module/images/bus_example_1.png',
        },
      ]);

      // Verify raw model data is preserved (null/empty/whitespace not overwritten)
      expect(
        homeProvider.homeVehicleModels[0].description,
        'Spacious touring coach for group trips.',
      );
      expect(homeProvider.homeVehicleModels[1].description, isNull);
      expect(homeProvider.homeVehicleModels[2].description, isNull);
      expect(homeProvider.homeVehicleModels[3].description, isNull);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<TravellerHomeProvider>.value(
            value: homeProvider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const HomeScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Spacious touring coach for group trips.'),
        findsOneWidget,
      );
      // 3 cards with null, empty, and whitespace-only description each show the fallback
      expect(find.text(fallbackText), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    },
  );
}
