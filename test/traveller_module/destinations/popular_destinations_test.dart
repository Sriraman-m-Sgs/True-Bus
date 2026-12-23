import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/traveller_module/features/destinations/data/demo_destination_data.dart';
import 'package:true_travels/traveller_module/features/destinations/presentation/destination_details_screen.dart';
import 'package:true_travels/traveller_module/features/destinations/presentation/popular_destinations_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'Customer Home connects See More and destination cards to PopularDestinationsScreen, DestinationDetailsScreen, and VehicleCatalogScreen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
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
            theme: AppTheme.lightTheme,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll down to Popular Destinations on HomeScreen
      final seeMoreFinder = find.byKey(
        const ValueKey('home_popular_destinations_see_more'),
      );
      await tester.ensureVisible(seeMoreFinder);
      await tester.pumpAndSettle();

      // 1. Direct Home destination card tap: Kodaikanal -> DestinationDetailsScreen -> Back
      await tester.tap(
        find.byKey(const ValueKey('home_destination_card_kodaikanal')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DestinationDetailsScreen), findsOneWidget);
      expect(find.text('Destination Details'), findsOneWidget);
      expect(find.text('Kodaikanal'), findsOneWidget);
      // Verify hero card is top-aligned immediately below AppBar (not vertically centered)
      final appBarBottom = tester.getBottomLeft(find.byType(AppBar)).dy;
      final heroTop = tester
          .getTopLeft(find.byKey(const ValueKey('destination_details_hero_card')))
          .dy;
      expect(heroTop - appBarBottom, lessThanOrEqualTo(20.0));
      expect(
        find.text(
          'Kodaikanal is a beautiful hill station in Tamil Nadu, known for its cool climate, scenic lakes, lush forests and peaceful natural surroundings.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Nilgiri Hills'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('destination_details_description')),
          matching: find.byKey(const ValueKey('destination_find_vehicles_button')),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Coimbatore'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey('destination_details_back_button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      // 2. Direct Home destination card tap: Ooty -> DestinationDetailsScreen -> Back
      await tester.tap(
        find.byKey(const ValueKey('home_destination_card_ooty')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DestinationDetailsScreen), findsOneWidget);
      expect(find.text('Ooty'), findsOneWidget);
      expect(
        find.text(
          'Ooty is a popular hill station in the Nilgiri Hills, known for its beautiful tea gardens, pleasant climate and scenic mountain landscapes.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('scenic lakes'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey('destination_details_back_button')),
      );
      await tester.pumpAndSettle();

      // 3. Home "See More" -> PopularDestinationsScreen
      await tester.ensureVisible(seeMoreFinder);
      await tester.tap(seeMoreFinder);
      await tester.pumpAndSettle();

      expect(find.byType(PopularDestinationsScreen), findsOneWidget);
      expect(find.text('Popular Destinations'), findsOneWidget);
      expect(find.text('Search destinations'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('destination_grid_card_kodaikanal')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('destination_grid_card_ooty')),
        findsOneWidget,
      );

      // Reuse exact existing image assets
      final gridImages = tester
          .widgetList<Image>(
            find.descendant(
              of: find.byKey(const ValueKey('popular_destinations_grid')),
              matching: find.byType(Image),
            ),
          )
          .map((img) => (img.image as AssetImage).assetName)
          .toList();
      expect(
        gridImages,
        containsAll(const [
          'Assets/traveller_module/home_assets/kodaikanal_example_image_1.png',
          'Assets/traveller_module/home_assets/ooty_example_iamge_1.png',
        ]),
      );

      // Search filters to Kodaikanal only
      final searchField = find.byKey(
        const ValueKey('popular_destinations_search_input'),
      );
      await tester.enterText(searchField, 'kodai');
      await tester.pumpAndSettle();
      expect(find.text('Kodaikanal'), findsOneWidget);
      expect(find.text('Ooty'), findsNothing);

      // Non-matching search shows empty state, Clear Search restores both
      await tester.enterText(searchField, 'Mysore');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('popular_destinations_empty_state')),
        findsOneWidget,
      );
      expect(find.text('No destinations found'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('popular_destinations_empty_clear_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kodaikanal'), findsOneWidget);
      expect(find.text('Ooty'), findsOneWidget);

      // Search filters to Ooty and opens Ooty DestinationDetailsScreen
      await tester.enterText(searchField, 'ooty');
      await tester.pumpAndSettle();
      expect(find.text('Ooty'), findsOneWidget);
      expect(find.text('Kodaikanal'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey('destination_grid_card_ooty')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DestinationDetailsScreen), findsOneWidget);
      expect(find.text('Ooty'), findsOneWidget);
      expect(
        find.text(
          'Ooty is a popular hill station in the Nilgiri Hills, known for its beautiful tea gardens, pleasant climate and scenic mountain landscapes.',
        ),
        findsOneWidget,
      );

      final heroImage = tester.widget<Image>(
        find.descendant(
          of: find.byKey(const ValueKey('destination_details_hero_card')),
          matching: find.byType(Image),
        ),
      );
      expect(
        (heroImage.image as AssetImage).assetName,
        'Assets/traveller_module/home_assets/ooty_example_iamge_1.png',
      );

      // Find Vehicles button styling & navigation into VehicleCatalogScreen
      final findVehiclesBtn = find.byKey(
        const ValueKey('destination_find_vehicles_button'),
      );
      expect(findVehiclesBtn, findsOneWidget);
      final elevated = tester.widget<ElevatedButton>(findVehiclesBtn);
      expect(
        elevated.style?.backgroundColor?.resolve(<WidgetState>{}),
        DestinationDetailsScreen.tealPrimary,
      );
      expect(
        find.descendant(
          of: findVehiclesBtn,
          matching: find.byIcon(Icons.directions_bus_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: findVehiclesBtn,
          matching: find.text('Find Vehicles'),
        ),
        findsOneWidget,
      );

      await tester.tap(findVehiclesBtn);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleCatalogScreen), findsOneWidget);
      expect(find.text('Available Fleet'), findsOneWidget);

      // Back navigation chain: VehicleCatalogScreen -> DestinationDetailsScreen -> PopularDestinationsScreen -> HomeScreen
      await tester.tap(find.byIcon(Icons.arrow_back).first);
      await tester.pumpAndSettle();
      expect(find.byType(DestinationDetailsScreen), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('destination_details_back_button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PopularDestinationsScreen), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('popular_destinations_back_button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );

  testWidgets(
    'DestinationDetailsScreen displays Kodaikanal and Ooty descriptions cleanly inside the description card without Route Information or overflow on 320x640 at 1.4x',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      // 1. Kodaikanal on 320x640 @ 1.4x
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MediaQuery(
              data: MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.4),
              ),
              child: DestinationDetailsScreen(
                destination: DemoDestinationData.kodaikanal,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Kodaikanal'), findsOneWidget);
      expect(
        find.text(
          'Kodaikanal is a beautiful hill station in Tamil Nadu, known for its cool climate, scenic lakes, lush forests and peaceful natural surroundings.',
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('destination_details_description')),
          matching: find.byKey(const ValueKey('destination_find_vehicles_button')),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Coimbatore'), findsNothing);

      // 2. Ooty on 320x640 @ 1.4x
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MediaQuery(
              data: MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.4),
              ),
              child: DestinationDetailsScreen(
                destination: DemoDestinationData.ooty,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Ooty'), findsOneWidget);
      expect(
        find.text(
          'Ooty is a popular hill station in the Nilgiri Hills, known for its beautiful tea gardens, pleasant climate and scenic mountain landscapes.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Coimbatore'), findsNothing);

      // 3. PopularDestinationsScreen also renders cleanly on 320x640 at 1.4x text scale
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MediaQuery(
              data: MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.4),
              ),
              child: PopularDestinationsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Popular Destinations'), findsOneWidget);
    },
  );
}

