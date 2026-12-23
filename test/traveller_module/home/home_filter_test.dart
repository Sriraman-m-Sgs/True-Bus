import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/providers/theme_provider.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'HomeScreen filter bottom sheet renders with custom assets and sections',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        wrapWithProviders(const MaterialApp(home: HomeScreen())),
      );
      await tester.pumpAndSettle();

      // Find and tap the filter icon
      final filterIconFinder = find.byWidgetPredicate((widget) {
        return widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'Assets/traveller_module/home_assets/filter_icon_1.png';
      });
      expect(filterIconFinder, findsOneWidget);
      await tester.tap(filterIconFinder);
      await tester.pumpAndSettle();

      // Verify Bottom Sheet contents
      expect(find.text('Filter Vehicles'), findsOneWidget);
      expect(find.text('Reset All'), findsOneWidget);
      expect(find.text('Vehicle Type'), findsOneWidget);
      expect(find.text('Seating Capacity'), findsOneWidget);
      expect(find.text('Amenities'), findsOneWidget);
      expect(find.text('Fuel Type'), findsOneWidget);

      // Verify chips inside bottom sheet
      final sheetFinder = find.byType(BottomSheet);
      expect(
        find.descendant(of: sheetFinder, matching: find.text('Tourist Bus')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheetFinder,
          matching: find.text('Tempo Traveller'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('10-20 Seats')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheetFinder,
          matching: find.text('Air Conditioned'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('Petrol')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('Diesel')),
        findsOneWidget,
      );

      // Tap a chip
      await tester.tap(
        find.descendant(of: sheetFinder, matching: find.text('Tourist Bus')),
      );
      await tester.pumpAndSettle();

      // Tap Reset All
      await tester.tap(find.text('Reset All'));
      await tester.pumpAndSettle();

      // Find and tap the cross close button
      final closeFinder = find.byWidgetPredicate((widget) {
        return widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'Assets/traveller_module/home_assets/cross_icon_3.png';
      });
      expect(closeFinder, findsOneWidget);
      await tester.tap(closeFinder);
      await tester.pumpAndSettle();

      // Verify bottom sheet is dismissed
      expect(find.text('Filter Vehicles'), findsNothing);
    },
  );

  testWidgets(
    'Traveller Home live search updates category images and Where To Go cards, preserves navigation, wishlist, details, and filters',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final homeProvider = TravellerHomeProvider();
      final wishlistProvider = WishlistProvider();
      addTearDown(() {
        wishlistProvider.remove('Luxury Tourist Bus');
        wishlistProvider.remove('Tempo Traveller');
        homeProvider.dispose();
        wishlistProvider.dispose();
      });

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

      final searchField = find.byKey(const ValueKey('home_search_input'));
      expect(searchField, findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_search_clear_button')),
        findsNothing,
      );

      // Initially all 4 categories and all 4 Home cards appear
      expect(find.byKey(const ValueKey('home_category_bus')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('home_category_van')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_category_urbania')),
        findsOneWidget,
      );
      expect(find.text('Luxury Tourist Bus'), findsNWidgets(2));
      expect(find.text('Tempo Traveller'), findsNWidgets(2));

      // 1. Search "Bus" -> Bus image + Bus cards only
      await tester.enterText(searchField, 'Bus');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home_search_clear_button')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('home_category_bus')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('home_category_van')), findsNothing);
      expect(find.byKey(const ValueKey('home_category_urbania')), findsNothing);
      expect(find.text('Luxury Tourist Bus'), findsNWidgets(2));
      expect(find.text('Tempo Traveller'), findsNothing);

      // Wishlist and VehicleDetailsScreen still work on filtered Home cards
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
      await tester.pumpAndSettle();
      await tester.tap(homeFavIcon.first);
      await tester.pump();
      expect(wishlistProvider.isWishlisted('Luxury Tourist Bus'), isTrue);
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      await tester.ensureVisible(find.text('Luxury Tourist Bus').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luxury Tourist Bus').first);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(VehicleDetailsScreen))).pop();
      await tester.pumpAndSettle();

      // 2. Search "Tempo Traveller" -> Tempo Traveller image + Tempo Traveller cards
      await tester.enterText(searchField, 'Tempo Traveller');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('home_category_bus')), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is Text && w.data == 'Tempo Traveller',
        ),
        findsNWidgets(2),
      );
      expect(find.text('Luxury Tourist Bus'), findsNothing);

      // 3. Search "Traveler" (case-insensitive + spaces) -> same Tempo Traveller match
      await tester.enterText(searchField, '  tRaVeLeR  ');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('home_category_bus')), findsNothing);
      expect(find.text('Tempo Traveller'), findsNWidgets(2));

      // 4. Search "Van" -> Van category image + 2 demo Van cards
      await tester.enterText(searchField, 'Van');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home_category_van')), findsOneWidget);
      expect(find.byKey(const ValueKey('home_category_bus')), findsNothing);
      expect(find.text('Tourist Van'), findsOneWidget);
      expect(find.text('Premium Travel Van'), findsOneWidget);
      expect(find.text('Luxury Tourist Bus'), findsNothing);

      // 5. Search "Urbania" (mixed case) -> Urbania category image + 2 demo Urbania cards
      await tester.enterText(searchField, 'uRbAnIa');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home_category_urbania')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('home_category_van')), findsNothing);
      expect(find.text('Force Urbania 10 Seater'), findsOneWidget);
      expect(find.text('Force Urbania 17 Seater'), findsOneWidget);
      expect(find.text('Tourist Van'), findsNothing);

      // 6. Unknown query -> empty state + clear button restores full Home content
      await tester.enterText(searchField, 'Helicopter');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home_categories_empty')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('home_where_to_go_empty_state')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('home_empty_clear_search_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('home_empty_clear_search_button')),
      );
      await tester.pumpAndSettle();

      expect(homeProvider.searchQuery, isEmpty);
      expect(find.byKey(const ValueKey('home_category_bus')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('home_category_van')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_category_urbania')),
        findsOneWidget,
      );
      expect(find.text('Luxury Tourist Bus'), findsNWidgets(2));
      expect(find.text('Tempo Traveller'), findsNWidgets(2));

      // 7. Preserve advanced filters during search & verify search bar (X) clear
      homeProvider.applyFilters(
        vehicleType: 'Tourist Bus',
        capacity: 'Any',
        amenities: const {'Air Conditioned'},
        fuelType: 'Any',
      );
      await tester.enterText(searchField, 'Bus');
      await tester.pumpAndSettle();
      expect(homeProvider.selectedVehicleType, 'Tourist Bus');
      expect(homeProvider.selectedAmenities, contains('Air Conditioned'));

      // Category tap still navigates cleanly while search is active
      await tester.ensureVisible(find.byKey(const ValueKey('home_category_bus')));
      await tester.tap(find.byKey(const ValueKey('home_category_bus')));
      await tester.pumpAndSettle();
      expect(homeProvider.currentNavIndex, 2);
      expect(
        homeProvider.selectedCatalogCategory,
        TravellerHomeProvider.categoryBus,
      );

      // Return to Home: search text and advanced filters stay intact
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      expect(homeProvider.searchQuery, 'Bus');
      expect(homeProvider.selectedVehicleType, 'Tourist Bus');

      // Tap search bar (X) button restores all 4 categories; filters stay intact
      await tester.ensureVisible(
        find.byKey(const ValueKey('home_search_clear_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('home_search_clear_button')),
      );
      await tester.pumpAndSettle();
      expect(homeProvider.searchQuery, isEmpty);
      expect(homeProvider.selectedVehicleType, 'Tourist Bus');
      expect(find.byKey(const ValueKey('home_category_bus')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_category_urbania')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Phase 4 Journey 2 & 6: Catalog active category chip clears category/filters back to full fleet and round-trips cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final homeProvider = TravellerHomeProvider();
      addTearDown(homeProvider.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
            ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
            ChangeNotifierProvider<ProfileProvider>(create: (_) => ProfileProvider()),
            ChangeNotifierProvider<WishlistProvider>(create: (_) => WishlistProvider()),
            ChangeNotifierProvider<TravellerHomeProvider>.value(value: homeProvider),
            ChangeNotifierProvider<EnquiryProvider>(create: (_) => EnquiryProvider()),
            ChangeNotifierProvider<BookingProvider>(create: (_) => BookingProvider()),
          ],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Open Urbania category -> VehicleCatalogScreen shows clearable 'Urbania' chip + filtered vehicles
      await tester.ensureVisible(find.byKey(const ValueKey('home_category_urbania')));
      await tester.tap(find.byKey(const ValueKey('home_category_urbania')));
      await tester.pumpAndSettle();

      expect(find.byType(VehicleCatalogScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('catalog_active_filter_chip')), findsOneWidget);
      expect(find.text('Force Urbania 10 Seater'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsNothing);

      // Tap active chip inside Catalog -> restores complete fleet without needing empty state
      await tester.tap(find.byKey(const ValueKey('catalog_active_filter_chip')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('catalog_active_filter_chip')), findsNothing);
      expect(homeProvider.filteredCatalogVehicles.length, 8);
      expect(find.text('Tourist Bus'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Force Urbania 10 Seater'),
        300,
        scrollable: find.descendant(
          of: find.byType(VehicleCatalogScreen),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text('Force Urbania 10 Seater'), findsOneWidget);
    },
  );
}
