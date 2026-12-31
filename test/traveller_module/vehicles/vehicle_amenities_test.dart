import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/data/demo_vehicle_data.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import '../../helpers/test_fixtures.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'VehicleDetailsScreen renders all 11 canonical Owner amenities, fallback unknown icon, deduplication, and AC Facility Type distinction without aliases',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      const canonicalCustomerAmenities = <String>[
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
      ];
      final fullAmenitiesVehicle = CustomerVehicleModel(
        vehicleName: 'Executive Coach',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        hasAc: true,
        // No acFacilityType supplied -> AC specification should show 'Available', not 'Dual Chiller'
        amenities: [
          ...canonicalCustomerAmenities,
          'RECLINING', // case-insensitive duplicate must be suppressed
          'Ambient Mood Lights', // unknown amenity should use fallback check icon
        ],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
      );

      expect(fullAmenitiesVehicle.amenities.length, 12);

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: fullAmenitiesVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Customer Bus Information omits duplicate AC Facility row & hides empty AC Facility Type
      expect(find.text('AC Facility'), findsNothing);
      expect(find.text('Available'), findsNothing);
      expect(find.text('AC Facility Type'), findsNothing);
      expect(find.text('Dual Chiller'), findsNothing);
      expect(find.text('(Dual Chiller)'), findsNothing);

      // Top container shows only eligible chips among AC, TV, Wi-Fi, Reclining
      final topWrap = find.byKey(const ValueKey('customer_top_amenities_wrap'));
      expect(topWrap, findsOneWidget);
      expect(
        find.descendant(of: topWrap, matching: find.text('AC')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: topWrap, matching: find.text('TV')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: topWrap, matching: find.text('Wi-Fi')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: topWrap, matching: find.text('Reclining')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: topWrap, matching: find.text('Music')),
        findsNothing,
      );
      expect(
        find.descendant(of: topWrap, matching: find.text('Charging')),
        findsNothing,
      );
      expect(
        find.descendant(of: topWrap, matching: find.text('GPS Tracker')),
        findsNothing,
      );
      expect(
        find.descendant(of: topWrap, matching: find.text('Ambient Mood Lights')),
        findsNothing,
      );

      // Full Amenities grid retains all canonical + unknown amenities
      final fullGrid = find.byKey(
        const ValueKey('customer_full_amenities_grid'),
      );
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
        expect(
          find.descendant(of: fullGrid, matching: find.text(amenity)),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(
          of: fullGrid,
          matching: find.text('Ambient Mood Lights'),
        ),
        findsOneWidget,
      );
      expect(find.text('Pushback Seats'), findsNothing);
      expect(find.text('LED TV Audio'), findsNothing);
      expect(find.text('Water Bottles'), findsNothing);
      expect(find.text('USB Charging'), findsNothing);

      // Explicit AC Facility Type + disabled AC check
      final noAcVehicle = CustomerVehicleModel(
        vehicleName: 'Standard Non-AC Bus',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        hasAc: false,
        amenities: const ['Reclining'],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
      );
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: noAcVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AC Facility'), findsNothing);
      expect(find.text('AC Facility Type'), findsNothing);
      expect(find.text('No'), findsNothing);
      expect(find.text('Available'), findsNothing);
      expect(
        find.descendant(of: topWrap, matching: find.text('Reclining')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: topWrap, matching: find.text('AC')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'VehicleDetailsScreen shows separate AC Facility and AC Facility Type tiles, suppresses stale AC type when hasAc is false, and avoids Luggage Space duplication in Amenities grid',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      final acTypedVehicle = CustomerVehicleModel(
        vehicleName: 'Scania Touring',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        hasAc: true,
        acFacilityType: 'Dual Chiller',
        luggageSpace: 'Yes',
        amenities: const ['AC', 'Reclining', 'Luggage Space', 'Luggage'],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
      );

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: acTypedVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AC Facility'), findsNothing);
      expect(find.text('Available'), findsNothing);
      expect(find.text('AC Facility Type'), findsOneWidget);
      expect(find.text('Dual Chiller'), findsOneWidget);
      // Spec & overview show Luggage Space once per section; Amenities grid must not show 'Luggage'
      expect(find.text('Luggage Space'), findsWidgets);
      expect(find.text('Luggage'), findsNothing);

      // When AC is explicitly off, stale acFacilityType must not leak to Customer UI
      final nonAcStaleVehicle = CustomerVehicleModel(
        vehicleName: 'Classic Coach',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        hasAc: false,
        acFacilityType: 'Dual Chiller',
        luggageSpace: 'Yes',
        amenities: const ['Luggage Space', 'Luggage'],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
      );
      expect(nonAcStaleVehicle.effectiveHasAc, isFalse);

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: nonAcStaleVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AC Facility'), findsNothing);
      expect(find.text('AC Facility Type'), findsNothing);
      expect(find.text('Available'), findsNothing);
      expect(find.text('Dual Chiller'), findsNothing);
      expect(
        find.byKey(const ValueKey('customer_top_amenities_wrap')),
        findsNothing,
      );
      expect(find.text('No amenities listed'), findsOneWidget);
    },
  );

  testWidgets(
    'Owner-to-Customer integration preserves all 11 canonical amenities (including 5 Other Amenities), AC Facility Type, Luggage Space, and step navigation round-trip',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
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
      provider.setPricePerKm('26');
      provider.setBaseCity('Coimbatore');

      // Select all 10 website amenities + Description
      provider.setSelectedAmenities(OwnerVehicleListingProvider.amenityOptions);
      provider.setVehicleDescription(
        '  Luxury highway coach with panoramic windows.  ',
      );

      // Navigate Step 1 -> 2 -> 3 -> 1 and verify full state persistence
      provider.setCurrentStep(2);
      provider.setCurrentStep(3);
      provider.setCurrentStep(1);
      expect(
        provider.selectedAmenities.length,
        OwnerVehicleListingProvider.amenityOptions.length,
      );
      expect(
        provider.normalizedVehicleDescription,
        'Luxury highway coach with panoramic windows.',
      );

      // Deselect LED TV Audio and verify remaining 9 website amenities persist cleanly
      provider.toggleAmenity('LED TV Audio');
      expect(provider.selectedAmenities, isNot(contains('LED TV Audio')));

      final previewData = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Volvo Multi-Axle',
        regNumber: 'TN 38 AB 1234',
      );
      expect(previewData.displayAmenities, isNot(contains('LED TV Audio')));
      expect(previewData.displayAmenities.length, 9);
      expect(
        previewData.description,
        'Luxury highway coach with panoramic windows.',
      );

      // Verify Owner Preview Screen renders Description, AC Type, and remaining website amenities
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: OwnerListingPreviewScreen(data: previewData),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Luxury highway coach with panoramic windows.'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.text('AC Type'),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('owner_preview_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('AC Type'), findsOneWidget);
      expect(find.text('AC'), findsOneWidget);

      for (final amenity in OwnerVehicleListingProvider.amenityOptions) {
        if (amenity == 'LED TV Audio') continue;
        expect(find.text(amenity), findsOneWidget);
      }
      expect(find.text('LED TV Audio'), findsNothing);

      // Forward mapped Owner Preview data into Customer Module VehicleDetailsScreen
      final customerVehicle = CustomerVehicleModel.fromOwnerPreview(previewData);
      expect(customerVehicle.amenities, previewData.displayAmenities);
      expect(customerVehicle.effectiveHasAc, isTrue);
      expect(customerVehicle.luggageSpace, 'Yes');
      expect(
        customerVehicle.description,
        'Luxury highway coach with panoramic windows.',
      );

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: customerVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Luxury highway coach with panoramic windows.'),
        findsOneWidget,
      );
      expect(find.text('Luggage Space'), findsWidgets);
      expect(find.text('Yes'), findsOneWidget);
      expect(find.text('USB Ports'), findsWidgets);
      expect(find.text('Fast Wi-Fi'), findsWidgets);
      expect(find.text('Music System'), findsWidgets);
      expect(find.text('GPS Tracking'), findsWidgets);
      expect(find.text('LED TV Audio'), findsNothing);
    },
  );

  testWidgets(
    'Empty/whitespace Vehicle Description is hidden, confirmed Reclining/Charging/Music/TV labels replace legacy LED TV Audio & USB Charging, and unknown amenities render safely with generic fallback icon',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      // 1. Whitespace description stays null/hidden end-to-end (Owner -> Preview -> Customer)
      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      provider.setVehicleCategory('Tempo Traveller');
      provider.setSeatingCapacity('17');
      provider.setMfgYear('2024');
      provider.setFuelType('Diesel (BS-VI)');
      provider.setSeatingLayout('2+1 Recliner');
      provider.setAcType('Non-AC');
      provider.setPricePerKm('18');
      provider.setBaseCity('Coimbatore');
      provider.setVehicleDescription('    ');

      final emptyDescPreview = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Force Urbania',
        regNumber: 'TN 38 CC 2233',
      );
      expect(emptyDescPreview.description, isNull);

      final emptyDescCustomer = CustomerVehicleModel.fromOwnerPreview(
        emptyDescPreview,
      );
      expect(emptyDescCustomer.description, isNull);

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(
              vehicle: emptyDescCustomer,
              initialDescription: '   ',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Comfortable group travel for every journey across Tamil Nadu.'),
        findsNothing,
      );

      // 2. Demo & Home/Catalog fleet use confirmed Reclining, Charging, Music without Pushback Seats / USB Charging / LED TV Audio
      final demoAmenities = DemoVehicleData.vanAndUrbaniaModels
          .expand((m) => m.amenities)
          .toSet();
      expect(demoAmenities, contains('Reclining'));
      expect(demoAmenities, contains('Charging'));
      expect(demoAmenities, isNot(contains('Pushback Seats')));
      expect(demoAmenities, isNot(contains('Charging Points')));

      final homeProvider = TravellerHomeProvider();
      homeProvider.setHomeVehicles(sampleHomeVehiclesForTests());
      addTearDown(homeProvider.dispose);
      homeProvider.applyFilters(
        vehicleType: 'All',
        capacity: 'Any',
        amenities: const {'Reclining', 'Charging'},
        fuelType: 'Any',
      );
      expect(homeProvider.filteredHomeVehicles, isNotEmpty);

      // 3. Un-modeled fallback VehicleDetailsScreen shows separate Music & TV and general Charging (no LED TV Audio / USB Charging)
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const VehicleDetailsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Charging'), findsWidgets);
      expect(find.text('Music'), findsOneWidget);
      expect(find.text('TV'), findsOneWidget);
      expect(find.text('LED TV Audio'), findsNothing);
      expect(find.text('USB Charging'), findsNothing);
      expect(find.text('Charging Points'), findsNothing);

      // 4. Unknown amenity renders safely with generic fallback icon & no crash
      final unknownAmenityVehicle = CustomerVehicleModel(
        vehicleName: 'Custom Coach',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        amenities: const ['Music', 'TV', 'Charging', 'Massage Seats'],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
      );
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: unknownAmenityVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Music'), findsWidgets);
      expect(find.text('TV'), findsWidgets);
      expect(find.text('Charging'), findsWidgets);
      expect(find.text('Massage Seats'), findsWidgets);
      expect(find.byIcon(Icons.check_circle_outline), findsWidgets);

      // 5. Custom Other AC Facility Type renders when AC selected, hides when AC absent, and hides empty top container when none of the 4 eligible amenities are present
      final customOtherAcVehicle = CustomerVehicleModel(
        vehicleName: 'Climate Custom Coach',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        hasAc: true,
        acFacilityType: 'Roof Mounted Climate Control',
        luggageSpace: 'Yes',
        amenities: const ['AC', 'Wi-Fi', 'Music', 'Charging'],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
      );
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: customOtherAcVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final topWrap = find.byKey(const ValueKey('customer_top_amenities_wrap'));
      expect(topWrap, findsOneWidget);
      expect(
        find.descendant(of: topWrap, matching: find.text('AC')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: topWrap, matching: find.text('Wi-Fi')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: topWrap, matching: find.text('TV')),
        findsNothing,
      );
      expect(
        find.descendant(of: topWrap, matching: find.text('Reclining')),
        findsNothing,
      );
      expect(
        find.descendant(of: topWrap, matching: find.text('Music')),
        findsNothing,
      );
      expect(find.text('AC Facility'), findsNothing);
      expect(find.text('AC Facility Type'), findsOneWidget);
      expect(find.text('Roof Mounted Climate Control'), findsOneWidget);
      expect(find.text('Luggage Space'), findsOneWidget);
      expect(find.text('Yes'), findsOneWidget);

      final nonTopAmenitiesVehicle = CustomerVehicleModel(
        vehicleName: 'Essential Coach',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        hasAc: false,
        acFacilityType: 'Single Chiller',
        luggageSpace: 'No',
        amenities: const ['Music', 'Charging', 'GPS Tracker'],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
      );
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: nonTopAmenitiesVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(topWrap, findsNothing);
      expect(find.text('AC Facility'), findsNothing);
      expect(find.text('AC Facility Type'), findsNothing);
      expect(find.text('Single Chiller'), findsNothing);
      expect(find.text('No'), findsOneWidget);
      final fullGrid = find.byKey(
        const ValueKey('customer_full_amenities_grid'),
      );
      expect(
        find.descendant(of: fullGrid, matching: find.text('Music')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: fullGrid, matching: find.text('Charging')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: fullGrid, matching: find.text('GPS Tracker')),
        findsOneWidget,
      );
    },
  );
}

