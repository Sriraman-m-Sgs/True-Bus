import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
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
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'VehicleCatalogScreen renders available fleet with vehicles and tags',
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

      expect(find.text('Vehicle'), findsOneWidget);
      expect(find.text('Available Fleet'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsWidgets);
      expect(find.text('Traveller Van'), findsOneWidget);
      expect(find.text('Audio & Mic System'), findsWidgets);
      expect(find.text('View Details'), findsWidgets);

      // Verify Heart like button toggles wishlist without navigating
      expect(WishlistService.isWishlisted('Traveller Van'), isFalse);
      final heartFinder = find.byType(Consumer<WishlistProvider>);
      expect(heartFinder, findsWidgets);
      await tester.tap(heartFinder.at(1));
      await tester.pumpAndSettle();
      expect(WishlistService.isWishlisted('Traveller Van'), isTrue);
      expect(find.byType(VehicleDetailsScreen), findsNothing);
      WishlistService.remove('Traveller Van');

      // Tap anywhere on the vehicle card (e.g. title) -> opens VehicleDetailsScreen once
      await tester.tap(find.text('Traveller Van'));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(
        tester
            .widget<VehicleDetailsScreen>(find.byType(VehicleDetailsScreen))
            .initialTitle,
        'Traveller Van',
      );
      Navigator.of(
        tester.element(find.byType(VehicleDetailsScreen)),
      ).pop();
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      // Tap View Details button -> opens VehicleDetailsScreen once (no duplicate route)
      await tester.tap(find.text('View Details').at(1));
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
      addTearDown(() {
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
      expect(find.text('Traveller Van'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Force Urbania 17 Seater'),
        300,
        scrollable: find.descendant(
          of: find.byType(VehicleCatalogScreen),
          matching: find.byType(Scrollable),
        ),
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
      await tester.tap(
        find.descendant(of: sheet, matching: find.text('Wi-Fi')),
      );
      await tester.pumpAndSettle();
      expect(homeProvider.selectedAmenities, contains('Wi-Fi'));
      await tester.tap(find.text('Reset All'));
      await tester.pumpAndSettle();
      expect(homeProvider.selectedAmenities, equals({'All'}));
      await tester.tap(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  'Assets/traveller_module/home_assets/cross_icon_3.png',
        ),
      );
      await tester.pumpAndSettle();

      // 6. Wishlist & VehicleDetailsScreen work for demo Urbania record
      await tester.ensureVisible(
        find.byKey(const ValueKey('home_category_urbania')),
      );
      await tester.tap(find.byKey(const ValueKey('home_category_urbania')));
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
      await tester.tap(catalogHeart.first);
      await tester.pumpAndSettle();
      expect(wishlistProvider.isWishlisted('Force Urbania 10 Seater'), isTrue);
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      await tester.tap(find.text('Force Urbania 10 Seater'));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Force Urbania 10 Seater'), findsOneWidget);
      expect(find.text('10 Seater'), findsOneWidget);
      expect(find.text('Urbania'), findsOneWidget);
      expect(find.text('Demo Preview'), findsOneWidget);
      expect(find.text('Demo Rate (N/A)'), findsOneWidget);
      expect(find.text('Verified'), findsNothing);
    },
  );

  testWidgets(
    'VehicleCatalogScreen passes CustomerVehicleModel with dynamic Service Areas, Trip Types, Specs, and Amenities to VehicleDetailsScreen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      final homeProvider = TravellerHomeProvider();
      addTearDown(homeProvider.dispose);
      homeProvider.setCatalogVehicles([
        {
          'vehicle_id': 'custom_cat_01',
          'title': 'Eicher Skyline Coach',
          'ownerVehicleType': 'Luxury Bus',
          'category': 'Bus',
          'seatingCapacity': 36,
          'mfgYear': 2024,
          'luggageSpace': 'Yes',
          'fuelType': 'CNG',
          'seatingConfiguration': 'Seater',
          'seatingLayout': '2+2',
          'hasAc': true,
          'acFacilityType': 'Dual Chiller',
          'rating': '4.8',
          'reviews': '(55)',
          'image': 'Assets/traveller_module/images/bus_example_1.png',
          'exteriorPhoto': 'Assets/traveller_module/images/bus_example_1.png',
          'interiorPhoto': 'Assets/traveller_module/images/bus_example_2.png',
          'amenities': ['AC', 'Reclining', 'Reading Light'],
          'serviceAreas': ['Chennai', 'Pondicherry'],
          'tripTypes': ['Round Trip', 'Local Trip'],
          'tags': [
            {
              'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
              'label': '36 Seater',
            },
          ],
          'featureIcon': 'Assets/traveller_module/home_assets/ac_icone_1.png',
          'feature': 'Dual Chiller AC',
        },
      ]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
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
      expect(find.text('Dual Chiller'), findsOneWidget);
      expect(find.text('CNG'), findsOneWidget);
      expect(find.text('Chennai'), findsOneWidget);
      expect(find.text('Pondicherry'), findsOneWidget);
      expect(find.text('Round Trip'), findsOneWidget);
      expect(find.text('Local Trip'), findsOneWidget);
      expect(find.text('Reading Light'), findsWidgets);
      expect(find.byKey(const ValueKey('customer_details_thumbnail_1')), findsOneWidget);
    },
  );

  testWidgets(
    'VehicleCatalogScreen renders cards safely when optional tags, reviews, and featureIcon fields are omitted',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      final homeProvider = TravellerHomeProvider();
      addTearDown(homeProvider.dispose);
      homeProvider.setCatalogVehicles([
        {
          'title': 'Minimal Owner Coach',
          'ownerVehicleType': 'Coach Van',
          'seatingCapacity': 15,
          'exteriorPhoto': 'Assets/traveller_module/home_assets/tembo_image_1.png',
          'amenities': ['AC', 'GPS Tracker'],
          'serviceAreas': ['Trichy'],
          'tripTypes': ['One Way'],
        },
      ]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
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
      expect(find.text('AC'), findsOneWidget);

      await tester.tap(find.text('Minimal Owner Coach'));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('GPS Tracker'), findsWidgets);
      expect(find.text('Trichy'), findsOneWidget);
      expect(find.text('One Way'), findsOneWidget);
    },
  );
}
