import 'dart:convert';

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
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import '../../helpers/test_fixtures.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'HomeScreen filter bottom sheet renders with custom assets and sections',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('home_filter_dev');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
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
      expect(find.text('AC Type'), findsOneWidget);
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
        find.descendant(of: sheetFinder, matching: find.text('Sleeper Coach')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('AC')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('Non-AC')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('10-20 Seats')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheetFinder,
          matching: find.text('USB Ports'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('Petrol')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('Diesel (BS-VI)')),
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
      homeProvider.setHomeVehicles(sampleHomeVehiclesForTests());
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
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('home_filter_dev');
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
        final catMatch = RegExp(
          r'name="category"\r\n\r\n([^\r\n]+)',
        ).firstMatch(body);
        final cat = catMatch?.group(1)?.trim();
        final allBuses = [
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
            'ac_type_name': 'AC',
            'price_per_km': 35,
            'city': 'Coimbatore',
            'status': '1',
            'status_name': 'Active',
            'is_verified': false,
            'verification_status': 'Verification Pending',
          },
        ];
        final items = cat == '6'
            ? allBuses.where((e) => e['category'] == '6').toList()
            : allBuses;
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Bus list',
            'count': items.length,
            'data': items,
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
      });

      final homeProvider = TravellerHomeProvider();
      addTearDown(homeProvider.dispose);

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
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Open Urbania category -> VehicleCatalogScreen pre-selects Urbania in Category dropdown & filters vehicles
      await tester.ensureVisible(find.byKey(const ValueKey('home_category_urbania')));
      await tester.tap(find.byKey(const ValueKey('home_category_urbania')));
      await tester.pumpAndSettle();

      expect(find.byType(VehicleCatalogScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('catalog_active_filter_chip')), findsNothing);
      final categoryDropdown = tester.widget<DropdownButtonFormField<String>>(
        find.byKey(const ValueKey('catalog_category_dropdown')),
      );
      expect(categoryDropdown.initialValue, 'Urbania');
      expect(find.text('Force Urbania 10 Seater'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsNothing);

      // Tap Reset Filters inside Catalog -> restores complete fleet cleanly
      await tester.tap(find.byKey(const ValueKey('catalog_reset_filters_button')));
      await tester.pumpAndSettle();

      expect(homeProvider.selectedCatalogCategory, isNull);
      expect(homeProvider.publicBusModels.length, 2);
      expect(find.text('Tourist Bus'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Force Urbania 10 Seater'),
        300,
        scrollable: find.descendant(
          of: find.byType(VehicleCatalogScreen),
          matching: find.byType(Scrollable),
        ).first,
      );
      expect(find.text('Force Urbania 10 Seater'), findsOneWidget);
    },
  );

  const List<List<String>> filterSections = [
    [
      'All',
      'Tourist Bus',
      'Tempo Traveller',
      'Mini Bus',
      'Luxury Van',
      'Sleeper Coach',
    ],
    ['Any', 'AC', 'Non-AC'],
    ['Any', '10-20 Seats', '25-35 Seats', '40-50+ Seats'],
    [
      'All',
      'USB Ports',
      'LED TV Audio',
      'Fast Wi-Fi',
      'Water Bottles',
      'First Aid Kit',
      'Fire Safety',
      'Pushback Seats',
      'Luggage Space',
      'Music System',
      'GPS Tracking',
    ],
    ['Any', 'Diesel (BS-VI)', 'Petrol', 'CNG', 'Electric'],
  ];

  Finder chipFinderFor(int sectionIndex, String label) {
    final wrapsFinder = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(Wrap),
    );
    return find
        .ancestor(
          of: find.descendant(
            of: wrapsFinder.at(sectionIndex),
            matching: find.text(label),
          ),
          matching: find.byType(GestureDetector),
        )
        .first;
  }

  Map<String, Rect> snapshotAllChipRects(WidgetTester tester) {
    final scrollContentFinder = find.descendant(
      of: find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(SingleChildScrollView),
      ),
      matching: find.byType(Column),
    );
    final Offset origin = tester.getTopLeft(scrollContentFinder.first);
    final Map<String, Rect> rects = {};
    for (int s = 0; s < filterSections.length; s++) {
      for (final label in filterSections[s]) {
        final chip = chipFinderFor(s, label);
        final Offset topLeft = tester.getTopLeft(chip) - origin;
        final Size size = tester.getSize(chip);
        rects['$s:$label'] = Rect.fromLTWH(
          topLeft.dx,
          topLeft.dy,
          size.width,
          size.height,
        );
      }
    }
    return rects;
  }

  void expectChipGeometryUnchanged(
    Map<String, Rect> baseline,
    Map<String, Rect> current,
    String stepContext,
  ) {
    expect(current.keys, equals(baseline.keys), reason: stepContext);
    for (final key in baseline.keys) {
      final Rect b = baseline[key]!;
      final Rect c = current[key]!;
      expect(
        c.left,
        closeTo(b.left, 0.01),
        reason: 'Chip $key left shifted during $stepContext',
      );
      expect(
        c.top,
        closeTo(b.top, 0.01),
        reason: 'Chip $key top shifted during $stepContext',
      );
      expect(
        c.width,
        closeTo(b.width, 0.01),
        reason: 'Chip $key width changed during $stepContext',
      );
      expect(
        c.height,
        closeTo(b.height, 0.01),
        reason: 'Chip $key height changed during $stepContext',
      );
    }
  }

  testWidgets(
    'Filter bottom sheet keeps identical chip dimensions and alignment across all selections, Reset All, and repeated toggles',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('home_filter_dev');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      final List<FlutterErrorDetails> flutterErrors = [];
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        flutterErrors.add(details);
        originalOnError?.call(details);
      };
      addTearDown(() {
        FlutterError.onError = originalOnError;
      });

      await tester.pumpWidget(
        wrapWithProviders(const MaterialApp(home: HomeScreen())),
      );
      await tester.pumpAndSettle();

      final filterIconFinder = find.byWidgetPredicate((widget) {
        return widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'Assets/traveller_module/home_assets/filter_icon_1.png';
      });
      await tester.tap(filterIconFinder);
      await tester.pumpAndSettle();

      // Default selections: All, Any, Any, All, Any -> 5 check icons
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byIcon(Icons.check),
        ),
        findsNWidgets(5),
      );

      final Map<String, Rect> baseline = snapshotAllChipRects(tester);

      Future<void> tapChipAndAssertStable(
        int sectionIndex,
        String label,
        String stepName,
      ) async {
        final chip = chipFinderFor(sectionIndex, label);
        await tester.ensureVisible(chip);
        await tester.pumpAndSettle();
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: stepName);
        expectChipGeometryUnchanged(
          baseline,
          snapshotAllChipRects(tester),
          stepName,
        );
      }

      // 1. Every Vehicle Type option
      for (final type in filterSections[0].skip(1)) {
        await tapChipAndAssertStable(0, type, 'Vehicle Type -> $type');
      }
      await tapChipAndAssertStable(0, 'All', 'Vehicle Type -> All');

      // 2. Every AC Type option
      for (final ac in filterSections[1].skip(1)) {
        await tapChipAndAssertStable(1, ac, 'AC Type -> $ac');
      }
      await tapChipAndAssertStable(1, 'Any', 'AC Type -> Any');

      // 3. Every Seating Capacity option
      for (final cap in filterSections[2].skip(1)) {
        await tapChipAndAssertStable(2, cap, 'Seating Capacity -> $cap');
      }
      await tapChipAndAssertStable(2, 'Any', 'Seating Capacity -> Any');

      // 4. Multi-select all Amenities combinations + deselection
      for (final amenity in filterSections[3].skip(1)) {
        await tapChipAndAssertStable(3, amenity, 'Amenity select -> $amenity');
      }
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byIcon(Icons.check),
        ),
        findsNWidgets(14), // All + Any + Any + 10 Amenities + Any
      );
      for (final amenity in filterSections[3].skip(1).take(3)) {
        await tapChipAndAssertStable(
          3,
          amenity,
          'Amenity deselect -> $amenity',
        );
      }
      await tapChipAndAssertStable(3, 'All', 'Amenity -> All');

      // 5. Every Fuel Type option
      for (final fuel in filterSections[4].skip(1)) {
        await tapChipAndAssertStable(4, fuel, 'Fuel Type -> $fuel');
      }
      await tapChipAndAssertStable(4, 'Any', 'Fuel Type -> Any');

      // 6. Combined multi-section selections + repeated select/deselect
      await tapChipAndAssertStable(0, 'Tempo Traveller', 'Combo Vehicle');
      await tapChipAndAssertStable(1, 'AC', 'Combo AC Type');
      await tapChipAndAssertStable(2, '25-35 Seats', 'Combo Capacity');
      await tapChipAndAssertStable(3, 'USB Ports', 'Combo Amenity 1');
      await tapChipAndAssertStable(3, 'Luggage Space', 'Combo Amenity 2');
      await tapChipAndAssertStable(4, 'Diesel (BS-VI)', 'Combo Fuel');
      await tapChipAndAssertStable(0, 'Tempo Traveller', 'Repeat tap Vehicle');
      await tapChipAndAssertStable(3, 'USB Ports', 'Deselect Amenity');
      await tapChipAndAssertStable(3, 'USB Ports', 'Reselect Amenity');

      // 7. Reset All restores defaults without shifting any chip
      await tester.ensureVisible(find.text('Reset All'));
      await tester.tap(find.text('Reset All'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byIcon(Icons.check),
        ),
        findsNWidgets(5),
      );
      expectChipGeometryUnchanged(
        baseline,
        snapshotAllChipRects(tester),
        'Reset All',
      );
      expect(flutterErrors, isEmpty);
    },
  );

  testWidgets(
    'Filter bottom sheet renders and scrolls without overflow across 320/360/390/412px widths and 1.0/1.2/1.4x text scales including insets',
    (WidgetTester tester) async {
      const List<double> widths = [320.0, 360.0, 390.0, 412.0];
      const List<double> textScales = [1.0, 1.2, 1.4];

      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('home_filter_dev_responsive');
      final List<FlutterErrorDetails> flutterErrors = [];
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        flutterErrors.add(details);
        originalOnError?.call(details);
      };
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetPadding();
        tester.view.resetViewInsets();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
        FlutterError.onError = originalOnError;
      });

      for (final width in widths) {
        for (final scale in textScales) {
          final Size viewport = Size(width, width == 320.0 ? 568.0 : 844.0);
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1.0;
          tester.view.padding = const FakeViewPadding(top: 24.0, bottom: 20.0);
          tester.view.viewInsets = width == 320.0 && scale == 1.4
              ? const FakeViewPadding(bottom: 120.0)
              : FakeViewPadding.zero;

          await tester.pumpWidget(
            wrapWithProviders(
              MaterialApp(
                builder: (context, child) {
                  return MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(scale),
                    ),
                    child: child!,
                  );
                },
                home: const HomeScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final filterIconFinder = find.byWidgetPredicate((widget) {
            return widget is Image &&
                widget.image is AssetImage &&
                (widget.image as AssetImage).assetName ==
                    'Assets/traveller_module/home_assets/filter_icon_1.png';
          });
          await tester.tap(filterIconFinder);
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Open bottom sheet ($width, $scale)',
          );

          final Map<String, Rect> baseline = snapshotAllChipRects(tester);

          // Select chips across sections including scrollable lower section
          for (final target in [
            (0, 'Tempo Traveller'),
            (1, 'AC'),
            (2, '40-50+ Seats'),
            (3, 'USB Ports'),
            (3, 'Luggage Space'),
            (4, 'Diesel (BS-VI)'),
          ]) {
            final chip = chipFinderFor(target.$1, target.$2);
            await tester.ensureVisible(chip);
            await tester.pumpAndSettle();
            await tester.tap(chip);
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Tap ${target.$2} ($width, $scale)',
            );
            expectChipGeometryUnchanged(
              baseline,
              snapshotAllChipRects(tester),
              'Width $width scale $scale -> ${target.$2}',
            );
          }

          // Close bottom sheet cleanly
          final closeIconFinder = find.byWidgetPredicate((widget) {
            return widget is Image &&
                widget.image is AssetImage &&
                (widget.image as AssetImage).assetName ==
                    'Assets/traveller_module/home_assets/cross_icon_3.png';
          });
          await tester.tap(closeIconFinder);
          await tester.pumpAndSettle();
          expect(find.byType(BottomSheet), findsNothing);
        }
      }

      expect(flutterErrors, isEmpty);
    },
  );
}
