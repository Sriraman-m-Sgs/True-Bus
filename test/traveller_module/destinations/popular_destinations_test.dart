import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/traveller_module/features/destinations/data/demo_destination_data.dart';
import 'package:true_travels/traveller_module/features/destinations/models/destination_model.dart';
import 'package:true_travels/traveller_module/features/destinations/presentation/destination_details_screen.dart';
import 'package:true_travels/traveller_module/features/destinations/presentation/popular_destinations_screen.dart';
import 'package:true_travels/traveller_module/features/destinations/services/destination_distance_service.dart';
import 'package:true_travels/traveller_module/features/profile/domain/user_profile_service.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import '../../helpers/test_helpers.dart';

/// Test-only mock data source (fixture values only, not real postal data).
class _FakePincodeDistanceDataSource extends PincodeDistanceDataSource {
  final Map<String, int> distancesKm;

  const _FakePincodeDistanceDataSource(this.distancesKm);

  @override
  int? lookupApproximateDistanceKm({
    required String originPincode,
    required String destinationPincode,
  }) {
    return distancesKm['$originPincode->$destinationPincode'];
  }
}

void main() {
  testWidgets(
    'Customer Home connects See More and destination cards to PopularDestinationsScreen, DestinationDetailsScreen, and VehicleCatalogScreen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('popular_dest_dev');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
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

      await tester.ensureVisible(findVehiclesBtn);
      await tester.tap(findVehiclesBtn);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleCatalogScreen), findsOneWidget);
      expect(find.text('Available Vehicles'), findsOneWidget);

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
      DeviceInfoService.setTestDeviceId('popular_dest_dev');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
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

  group('DestinationDistanceService Unit Tests', () {
    test(
      'handles missing/invalid customer pincode, missing/invalid destination pincode, unbacked service, and mocked approved data source',
      () {
        const mockService = DestinationDistanceService(
          dataSource: _FakePincodeDistanceDataSource({
            '641001->624101': 175,
          }),
        );

        // 1. Missing or invalid customer pincode
        expect(
          mockService
              .calculateApproximateDistance(
                customerPincode: '',
                destinationPincode: '624101',
              )
              .status,
          DestinationDistanceStatus.invalidCustomerPincode,
        );
        expect(
          mockService
              .calculateApproximateDistance(
                customerPincode: '041001',
                destinationPincode: '624101',
              )
              .displayText,
          'Distance unavailable',
        );
        expect(
          mockService
              .calculateApproximateDistance(
                customerPincode: '1234',
                destinationPincode: '624101',
              )
              .status,
          DestinationDistanceStatus.invalidCustomerPincode,
        );

        // 2. Missing or invalid destination pincode
        expect(
          mockService
              .calculateApproximateDistance(
                customerPincode: '641001',
                destinationPincode: null,
              )
              .status,
          DestinationDistanceStatus.invalidDestinationPincode,
        );
        expect(
          mockService
              .calculateApproximateDistance(
                customerPincode: '641001',
                destinationPincode: 'invalid',
              )
              .displayText,
          'Distance unavailable',
        );

        // 3. Unbacked production default service never fabricates numeric distances
        const defaultService = DestinationDistanceService();
        expect(defaultService.hasApprovedDataSource, isFalse);
        final unbacked = defaultService.calculateApproximateDistance(
          customerPincode: '641001',
          destinationPincode: '624101',
        );
        expect(unbacked.status, DestinationDistanceStatus.sourceUnavailable);
        expect(unbacked.isAvailable, isFalse);
        expect(unbacked.displayText, 'Distance unavailable');

        // 4. Valid mocked approved data source returns formatted label
        final valid = mockService.calculateApproximateDistance(
          customerPincode: ' 641001 ',
          destinationPincode: '624101',
        );
        expect(valid.status, DestinationDistanceStatus.available);
        expect(valid.isAvailable, isTrue);
        expect(valid.approximateKm, 175);
        expect(valid.displayText, 'Approx. 175 km from your location');
      },
    );
  });

  group('Popular Destinations & Destination Details Distance UI', () {
    testWidgets(
      'displays distance strictly below destination images (never overlaid), supports 6 destinations, retrieves customer pincode from UserProfileService, and keeps Find Vehicles intact',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({});
        DeviceInfoService.setTestDeviceId('dist_ui_dev');
        UserProfileService.reset();
        addTearDown(() {
          UserProfileService.reset();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          DeviceInfoService.setTestDeviceId(null);
          FlutterSecureStorage.setMockInitialValues({});
        });

        // Fixture-only destinations representing approved future expansion (6 items)
        final sixFixtureDestinations = <DestinationModel>[
          const DestinationModel(
            id: 'kodaikanal',
            name: 'Kodaikanal',
            imageAsset:
                'Assets/traveller_module/home_assets/kodaikanal_example_image_1.png',
            description: 'Hill station fixture.',
            referencePincode: '624101',
            topAttractions: ['Coaker Walk', 'Kodai Lake'],
          ),
          const DestinationModel(
            id: 'ooty',
            name: 'Ooty',
            imageAsset:
                'Assets/traveller_module/home_assets/ooty_example_iamge_1.png',
            description: 'Nilgiri fixture.',
            referencePincode: '643001',
          ),
          const DestinationModel(
            id: 'dest_3',
            name: 'Fixture Spot 3',
            imageAsset:
                'Assets/traveller_module/home_assets/kodaikanal_example_image_1.png',
            description: 'Fixture description 3.',
            referencePincode: '636601',
          ),
          const DestinationModel(
            id: 'dest_4',
            name: 'Fixture Spot 4',
            imageAsset:
                'Assets/traveller_module/home_assets/ooty_example_iamge_1.png',
            description: 'Fixture description 4.',
          ),
          const DestinationModel(
            id: 'dest_5',
            name: 'Fixture Spot 5',
            imageAsset:
                'Assets/traveller_module/home_assets/kodaikanal_example_image_1.png',
            description: 'Fixture description 5.',
            referencePincode: '641002',
          ),
          const DestinationModel(
            id: 'dest_6',
            name: 'Fixture Spot 6',
            imageAsset:
                'Assets/traveller_module/home_assets/ooty_example_iamge_1.png',
            description: 'Fixture description 6.',
            referencePincode: '625001',
          ),
        ];

        const mockedDistanceService = DestinationDistanceService(
          dataSource: _FakePincodeDistanceDataSource({
            '641001->624101': 175,
            '641001->643001': 88,
          }),
        );

        // 1. Missing customer pincode -> displays "Distance unavailable" below image
        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: PopularDestinationsScreen(
                destinations: sixFixtureDestinations,
                distanceService: mockedDistanceService,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Distance unavailable'), findsWidgets);
        expect(
          find.byKey(const ValueKey('destination_grid_card_kodaikanal')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('destination_grid_card_dest_6')),
          findsOneWidget,
        );

        // 2. Customer profile pincode updated -> distance resolves dynamically below image
        UserProfileService.updateLocationDetails(
          pincode: '641001',
          city: 'Coimbatore',
          district: 'Coimbatore',
          state: 'Tamil Nadu',
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Approx. 175 km from your location'),
          findsOneWidget,
        );
        expect(find.text('Approx. 88 km from your location'), findsOneWidget);
        // Missing destination pincode / unmapped fixture still shows Distance unavailable
        expect(find.text('Distance unavailable'), findsWidgets);

        // Verify distance is strictly BELOW the destination image (not overlaid on it)
        final kodaiImg = find.byKey(
          const ValueKey('destination_grid_image_kodaikanal'),
        );
        final kodaiDist = find.byKey(
          const ValueKey('destination_grid_distance_kodaikanal'),
        );
        expect(
          find.descendant(of: kodaiImg, matching: kodaiDist),
          findsNothing,
        );
        expect(
          tester.getTopLeft(kodaiDist).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(kodaiImg).dy),
        );

        // 3. Navigate to DestinationDetailsScreen (Kodaikanal with verified attractions fixture)
        await tester.tap(
          find.byKey(const ValueKey('destination_grid_card_kodaikanal')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DestinationDetailsScreen), findsOneWidget);
        final detailsHero = find.byKey(
          const ValueKey('destination_details_hero_card'),
        );
        final detailsHeader = find.byKey(
          const ValueKey('destination_details_header_info'),
        );
        final detailsDist = find.byKey(
          const ValueKey('destination_details_distance_label'),
        );
        expect(
          find.descendant(of: detailsHero, matching: detailsDist),
          findsNothing,
        );
        expect(
          tester.getTopLeft(detailsHeader).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(detailsHero).dy),
        );
        expect(
          find.text('Approx. 175 km from your location'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('destination_details_attractions')),
          findsOneWidget,
        );
        expect(find.text('Coaker Walk'), findsOneWidget);

        // Find Vehicles button still navigates to VehicleCatalogScreen
        await tester.tap(
          find.byKey(const ValueKey('destination_find_vehicles_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VehicleCatalogScreen), findsOneWidget);

        // 4. DestinationDetailsScreen displays Demo distance & Top Attractions for Ooty, and hides Top Attractions / shows Distance unavailable when a destination lacks both
        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              key: const ValueKey('ooty_details_app'),
              theme: AppTheme.lightTheme,
              home: DestinationDetailsScreen(
                destination: DemoDestinationData.ooty,
                distanceService: mockedDistanceService,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('destination_details_attractions')),
          findsOneWidget,
        );
        expect(find.text('Ooty Lake'), findsOneWidget);
        expect(find.text('Demo distance'), findsOneWidget);
        expect(find.text('88 km from your location'), findsOneWidget);

        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              key: const ValueKey('empty_dist_details_app'),
              theme: AppTheme.lightTheme,
              home: DestinationDetailsScreen(
                destination: const DestinationModel(
                  id: 'unconfigured',
                  name: 'Test Place',
                  imageAsset:
                      'Assets/traveller_module/home_assets/ooty_example_iamge_1.png',
                ),
                distanceService: mockedDistanceService,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('destination_details_attractions')),
          findsNothing,
        );
        expect(find.text('Distance unavailable'), findsOneWidget);

        // 5. HomeScreen renders destination distance below image with zero overflow
        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              key: const ValueKey('home_distance_app'),
              theme: AppTheme.lightTheme,
              home: HomeScreen(
                popularDestinations: sixFixtureDestinations,
                destinationDistanceService: mockedDistanceService,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('home_destination_card_kodaikanal')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final homeImg = find.byKey(
          const ValueKey('home_destination_image_kodaikanal'),
        );
        final homeDist = find.byKey(
          const ValueKey('home_destination_distance_kodaikanal'),
        );
        expect(find.descendant(of: homeImg, matching: homeDist), findsNothing);
        expect(
          tester.getTopLeft(homeDist).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(homeImg).dy),
        );
        expect(
          find.text('Approx. 175 km from your location'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'PopularDestinationsScreen and DestinationDetailsScreen render distance labels with zero overflow across 320x640 and 800x360 at 1.4x text scale',
      (WidgetTester tester) async {
        FlutterSecureStorage.setMockInitialValues({});
        DeviceInfoService.setTestDeviceId('dist_resp_dev');
        UserProfileService.updateLocationDetails(
          pincode: '641001',
          city: 'Coimbatore',
          district: 'Coimbatore',
          state: 'Tamil Nadu',
        );
        addTearDown(() {
          UserProfileService.reset();
          tester.binding.setSurfaceSize(null);
          DeviceInfoService.setTestDeviceId(null);
          FlutterSecureStorage.setMockInitialValues({});
        });

        const kodaiWithPincodeFixture = DestinationModel(
          id: 'kodaikanal',
          name: 'Kodaikanal',
          imageAsset:
              'Assets/traveller_module/home_assets/kodaikanal_example_image_1.png',
          description:
              'Kodaikanal is a beautiful hill station in Tamil Nadu, known for its cool climate, scenic lakes, lush forests and peaceful natural surroundings.',
          referencePincode: '624101',
          topAttractions: ['Coaker Walk', 'Bryant Park'],
        );
        const mockedService = DestinationDistanceService(
          dataSource: _FakePincodeDistanceDataSource({
            '641001->624101': 175,
          }),
        );

        for (final size in <Size>[
          const Size(320, 640),
          const Size(800, 360),
        ]) {
          await tester.binding.setSurfaceSize(size);
          await tester.pumpWidget(
            wrapWithProviders(
              MaterialApp(
                key: ValueKey('grid_${size.width}'),
                theme: AppTheme.lightTheme,
                home: MediaQuery(
                  data: MediaQueryData(
                    size: size,
                    textScaler: const TextScaler.linear(1.4),
                  ),
                  child: const PopularDestinationsScreen(
                    destinations: [kodaiWithPincodeFixture, DemoDestinationData.ooty],
                    distanceService: mockedService,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            wrapWithProviders(
              MaterialApp(
                key: ValueKey('details_${size.width}'),
                theme: AppTheme.lightTheme,
                home: MediaQuery(
                  data: MediaQueryData(
                    size: size,
                    textScaler: const TextScaler.linear(1.4),
                  ),
                  child: const DestinationDetailsScreen(
                    destination: kodaiWithPincodeFixture,
                    distanceService: mockedService,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('Six Popular Destinations Expansion, Demo Distances & Top Attractions', () {
    test(
      'DemoDestinationData configures all six destinations with distinct images, reference pincodes for new cities, demo distances, and Top Attractions',
      () {
        final destinations = DemoDestinationData.popularDestinations;
        expect(destinations.length, 6);
        expect(
          destinations.map((d) => d.id).toList(),
          const ['kodaikanal', 'ooty', 'yercaud', 'valparai', 'madurai', 'rameswaram'],
        );
        expect(DemoDestinationData.yercaud.referencePincode, '636601');
        expect(DemoDestinationData.valparai.referencePincode, '642127');
        expect(DemoDestinationData.madurai.referencePincode, '625001');
        expect(DemoDestinationData.rameswaram.referencePincode, '623526');

        // Distinct image asset per destination
        final imageSet = destinations.map((d) => d.imageAsset).toSet();
        expect(imageSet.length, 6);

        // Demo distances & 4 Top Attractions for every destination
        for (final dest in destinations) {
          expect(dest.demoDistanceKm, isNotNull);
          expect(dest.demoDistanceKm!, greaterThan(0));
          expect(dest.topAttractions.length, 4);
        }
      },
    );

    testWidgets(
      'all six destinations render with Demo distance labels on HomeScreen & PopularDestinationsScreen and open complete DestinationDetailsScreen with Top Attractions',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({});
        DeviceInfoService.setTestDeviceId('six_dest_dev');
        UserProfileService.reset();
        addTearDown(() {
          UserProfileService.reset();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          DeviceInfoService.setTestDeviceId(null);
          FlutterSecureStorage.setMockInitialValues({});
        });

        // Verify HomeScreen lists all 6 destinations and labels distances as Demo distance
        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        for (final dest in DemoDestinationData.popularDestinations) {
          final homeCard = find.byKey(
            ValueKey('home_destination_card_${dest.id}'),
          );
          await tester.ensureVisible(homeCard);
          await tester.pumpAndSettle();
          expect(homeCard, findsOneWidget);
          expect(
            find.descendant(
              of: homeCard,
              matching: find.text('Demo distance'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: homeCard,
              matching: find.text('${dest.demoDistanceKm} km from your location'),
            ),
            findsOneWidget,
          );
        }

        // Open PopularDestinationsScreen and verify search + all 6 grid cards
        final seeMoreFinder = find.byKey(
          const ValueKey('home_popular_destinations_see_more'),
        );
        await tester.ensureVisible(seeMoreFinder);
        await tester.tap(seeMoreFinder);
        await tester.pumpAndSettle();

        for (final dest in DemoDestinationData.popularDestinations) {
          final card = find.byKey(
            ValueKey('destination_grid_card_${dest.id}'),
          );
          await tester.ensureVisible(card);
          await tester.pumpAndSettle();
          expect(card, findsOneWidget);
        }

        // Search for Madurai -> shows Madurai only -> open DestinationDetailsScreen
        await tester.enterText(
          find.byKey(const ValueKey('popular_destinations_search_input')),
          'Madurai',
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('popular_destinations_grid')),
            matching: find.text('Madurai'),
          ),
          findsOneWidget,
        );
        expect(find.text('Rameswaram'), findsNothing);

        // Verify DestinationDetailsScreen for every destination (Demo distance, below image, 4 attractions, Find Vehicles)
        for (final dest in DemoDestinationData.popularDestinations) {
          await tester.pumpWidget(
            wrapWithProviders(
              MaterialApp(
                key: ValueKey('verify_details_${dest.id}'),
                theme: AppTheme.lightTheme,
                home: DestinationDetailsScreen(destination: dest),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text(dest.name), findsAtLeastNWidgets(1));
          expect(find.text('Demo distance'), findsOneWidget);
          expect(
            find.text('${dest.demoDistanceKm} km from your location'),
            findsOneWidget,
          );
          expect(find.text('Top Attractions'), findsOneWidget);
          for (final attraction in dest.topAttractions) {
            expect(find.text(attraction), findsOneWidget);
          }

          final hero = find.byKey(
            const ValueKey('destination_details_hero_card'),
          );
          final dist = find.byKey(
            const ValueKey('destination_details_distance_label'),
          );
          expect(find.descendant(of: hero, matching: dist), findsNothing);
          expect(
            tester.getTopLeft(dist).dy,
            greaterThanOrEqualTo(tester.getBottomLeft(hero).dy),
          );
          expect(
            find.byKey(const ValueKey('destination_find_vehicles_button')),
            findsOneWidget,
          );
        }

        // Tapping Find Vehicles on the last details screen (Rameswaram) navigates to VehicleCatalogScreen
        final findVehiclesBtn = find.byKey(
          const ValueKey('destination_find_vehicles_button'),
        );
        await tester.ensureVisible(findVehiclesBtn);
        await tester.tap(findVehiclesBtn);
        await tester.pumpAndSettle();
        expect(find.byType(VehicleCatalogScreen), findsOneWidget);
      },
    );
  });
}

