import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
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
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final homeProvider = TravellerHomeProvider();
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
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final homeProvider = TravellerHomeProvider();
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
      expect(find.text('Available Fleet'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsNWidgets(2));
      expect(find.text('Traveller Van'), findsNothing);

      // 2. Return Home and tap Vehicle tab directly -> clears category filter and shows full fleet
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav_tab_2')));
      await tester.pumpAndSettle();
      expect(homeProvider.currentNavIndex, 2);
      expect(homeProvider.selectedCatalogCategory, isNull);
      expect(find.text('Tourist Bus'), findsNWidgets(2));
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
      expect(find.text('Premium Travel Van'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsNothing);

      // 5. Verify empty category state and View All Vehicles recovery when a fleet has 0 Vans
      homeProvider.setCatalogVehicles(const [
        {
          'title': 'Tourist Bus',
          'ownerVehicleType': 'Luxury Bus',
          'rating': '4.7',
          'reviews': '(210)',
          'image':
              'Assets/traveller_module/home_assets/vehicle_example_image_1 (1).png',
          'tags': [
            {
              'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
              'label': '44 Seater',
            },
          ],
          'featureIcon': 'Assets/traveller_module/home_assets/music_icon_1.png',
          'feature': 'Audio & Mic System',
        },
      ]);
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
      expect(find.text('Tourist Bus'), findsOneWidget);

      // 6. Populate catalog with all 4 Owner types and verify Van, Urbania, and details/wishlist
      const seatTagIcon =
          'Assets/traveller_module/home_assets/seat_icon_1.png';
      const acTagIcon = 'Assets/traveller_module/home_assets/ac_icone_1.png';
      const musicFeatureIcon =
          'Assets/traveller_module/home_assets/music_icon_1.png';
      const busAsset =
          'Assets/traveller_module/home_assets/vehicle_example_image_1 (1).png';
      const vanAsset =
          'Assets/traveller_module/home_assets/vehicle_example_image_2.png';

      homeProvider.setCatalogVehicles(const [
        {
          'title': 'Mercedes Luxury Coach',
          'ownerVehicleType': 'Luxury Bus',
          'rating': '4.9',
          'reviews': '(40)',
          'description': 'Luxury coach for long trips',
          'image': busAsset,
          'featureIcon': musicFeatureIcon,
          'feature': 'Audio & Mic System',
          'tags': [
            {'icon': seatTagIcon, 'label': '45 Seater'},
            {'icon': acTagIcon, 'label': 'AC'},
          ],
        },
        {
          'title': 'Force Tempo Traveler',
          'ownerVehicleType': 'Traveler',
          'rating': '4.8',
          'reviews': '(25)',
          'description': 'Comfortable group traveler',
          'image': vanAsset,
          'featureIcon': musicFeatureIcon,
          'feature': 'USB Ports onboard',
          'tags': [
            {'icon': seatTagIcon, 'label': '17 Seater'},
            {'icon': acTagIcon, 'label': 'AC'},
          ],
        },
        {
          'title': 'Executive Coach Van',
          'ownerVehicleType': 'Coach Van',
          'rating': '4.7',
          'reviews': '(18)',
          'description': 'Compact coach van',
          'image': vanAsset,
          'featureIcon': musicFeatureIcon,
          'feature': 'USB Ports onboard',
          'tags': [
            {'icon': seatTagIcon, 'label': '12 Seater'},
            {'icon': acTagIcon, 'label': 'AC'},
          ],
        },
        {
          'title': 'Force Urbania Premium',
          'ownerVehicleType': 'Urbania',
          'rating': '5.0',
          'reviews': '(32)',
          'description': 'Premium Urbania van',
          'image': vanAsset,
          'featureIcon': musicFeatureIcon,
          'feature': 'Audio & Mic System',
          'tags': [
            {'icon': seatTagIcon, 'label': '16 Seater'},
            {'icon': acTagIcon, 'label': 'AC'},
          ],
        },
      ]);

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
      expect(wishlistProvider.isWishlisted('Executive Coach Van'), isTrue);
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

      final homeProvider = TravellerHomeProvider();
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
}
