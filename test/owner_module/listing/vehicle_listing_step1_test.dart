import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'ListVehicleScreen Step 1 supports selecting and typing all 4 dropdowns with validation and small-screen responsiveness',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      final listingProvider = OwnerVehicleListingProvider();
      addTearDown(listingProvider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: listingProvider,
            child: const MaterialApp(
              home: ListVehicleScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Vehicle Type: select existing preset, then manually type custom value
      await tester.tap(find.byKey(const ValueKey('vehicle_type_dropdown_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('Luxury Bus'), findsOneWidget);
      expect(find.text('Traveler'), findsOneWidget);
      expect(find.text('Coach Van'), findsOneWidget);
      expect(find.text('Urbania'), findsOneWidget);
      await tester.tap(find.text('Traveler'));
      await tester.pumpAndSettle();
      expect(listingProvider.vehicleType, 'Traveler');
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('vehicle_type_input')))
            .controller
            ?.text,
        'Traveler',
      );

      await tester.enterText(
        find.byKey(const ValueKey('vehicle_type_input')),
        'Sleeper Coach',
      );
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Force Traveller',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 38 AB 4567',
      );
      await tester.pumpAndSettle();
      expect(listingProvider.vehicleType, 'Sleeper Coach');

      // 2. Seating Capacity: select option, type valid integer, and test invalid value
      await tester.tap(
        find.byKey(const ValueKey('seating_capacity_dropdown_toggle')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('21 Seats').last);
      await tester.pumpAndSettle();
      expect(listingProvider.seatingCapacityInt, 21);

      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '0',
      );
      await tester.pumpAndSettle();
      // Validation highlights on Next click only (not while typing)
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(listingProvider.currentStep, 1);
      expect(find.text('Enter a positive integer'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '26',
      );
      await tester.pumpAndSettle();
      // Red border/error persists while typing until Next is clicked again
      expect(listingProvider.step1InvalidFields, contains('seating_capacity'));

      // 3. Mfg. Year: select option, test invalid/out-of-range on Next click, then enter valid year
      await tester.tap(find.byKey(const ValueKey('mfg_year_dropdown_toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2024').last);
      await tester.pumpAndSettle();
      expect(listingProvider.mfgYearInt, 2024);

      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '2009');
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(listingProvider.currentStep, 1);
      expect(listingProvider.step1InvalidFields, contains('mfg_year'));
      expect(listingProvider.step1InvalidFields, isNot(contains('seating_capacity')));

      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '2035');
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(listingProvider.step1InvalidFields, contains('mfg_year'));

      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '2018');
      await tester.pumpAndSettle();
      expect(listingProvider.mfgYearInt, 2018);

      // 4. Luggage Space: select No/Yes, type case-insensitive & invalid values
      await tester.tap(
        find.byKey(const ValueKey('luggage_space_dropdown_toggle')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('No').last);
      await tester.pumpAndSettle();
      expect(listingProvider.normalizedLuggageSpace, 'no');

      await tester.enterText(
        find.byKey(const ValueKey('luggage_space_input')),
        'Maybe',
      );
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(listingProvider.currentStep, 1);
      expect(listingProvider.step1InvalidFields, contains('luggage_space'));

      await tester.enterText(
        find.byKey(const ValueKey('luggage_space_input')),
        'yEs',
      );
      await tester.pumpAndSettle();
      expect(listingProvider.normalizedLuggageSpace, 'yes');
      // Red border stays until Next is clicked again
      expect(listingProvider.step1InvalidFields, contains('luggage_space'));

      // 5. Simulate soft keyboard open on 360x800 small screen without layout overflow
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      listingProvider.setFuelType('Diesel');
      listingProvider.setSeatingConfiguration('Seater');
      listingProvider.setSeatingLayout('2+2');
      listingProvider.setAcFacilityType('Single Chiller');
      await tester.pumpAndSettle();

      // Valid values allow advancing to Step 2 and retain final typed payload values
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(listingProvider.currentStep, 2);

      final finalPayload = listingProvider.buildSaveDetailsPayload(
        vehicleName: 'Force Traveller',
        regNumber: 'TN 38 AB 4567',
      );
      expect(finalPayload, {
        'vehicle_type_id': null,
        'vehicle_name': 'Force Traveller',
        'reg_number': 'TN 38 AB 4567',
        'seating_capacity': 26,
        'mfg_year': 2018,
        'luggage_space': 'yes',
      });
    },
  );

  testWidgets(
    'ListVehicleScreen Step 1 starts empty with hints, validates blank fields, formats registration numbers & seating capacity, and preserves cursor',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: const MaterialApp(
              home: ListVehicleScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Text fields start empty with visible hints (not prefilled dummy values)
      for (final key in [
        'vehicle_type_input',
        'vehicle_name_input',
        'reg_number_input',
        'seating_capacity_input',
        'mfg_year_input',
        'luggage_space_input',
      ]) {
        final field = tester.widget<TextField>(find.byKey(ValueKey(key)));
        expect(field.controller?.text, isEmpty);
      }
      expect(find.text('Select or enter vehicle type'), findsOneWidget);
      expect(find.text('e.g. Force Traveller'), findsOneWidget);
      final regHint = tester
          .widget<TextField>(find.byKey(const ValueKey('reg_number_input')))
          .decoration
          ?.hintText;
      expect(regHint, isNotNull);
      expect(regHint, isNotEmpty);
      expect(find.text(regHint!), findsOneWidget);
      expect(find.text('e.g. 17 Seats'), findsOneWidget);
      expect(find.text('e.g. 2022'), findsOneWidget);
      expect(find.text('Yes / No'), findsOneWidget);

      // Hint text does not pass mandatory validation on Next click
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(
        provider.step1InvalidFields,
        {
          'vehicle_type',
          'vehicle_name',
          'reg_number',
          'seating_capacity',
          'mfg_year',
          'luggage_space',
          'fuel_type',
          'seating_configuration',
          'seating_layout',
        },
      );

      // 2. Dropdown selections still work cleanly
      await tester.ensureVisible(
        find.byKey(const ValueKey('vehicle_type_dropdown_toggle')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('vehicle_type_dropdown_toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Traveler'));
      await tester.pumpAndSettle();
      expect(provider.vehicleType, 'Traveler');

      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Urbania Executive',
      );
      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '2024');
      await tester.enterText(find.byKey(const ValueKey('luggage_space_input')), 'Yes');

      // 3. Seating Capacity formatter: appends 'Seats', never duplicates, passes int in API payload
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '49',
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('seating_capacity_input')))
            .controller
            ?.text,
        '49 Seats',
      );
      expect(provider.seatingCapacityInt, 49);

      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '32 Seats',
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('seating_capacity_input')))
            .controller
            ?.text,
        '32 Seats',
      );
      expect(provider.seatingCapacityInt, 32);

      // 4. Registration Number validation rejects invalid structures and blocks Step 2
      for (final invalidReg in [
        'TN 38 ABCD 4567',
        'TN 38 123 4567',
        '1234567890',
        'TN 38 AB',
        'TN 38 AB 45678',
      ]) {
        await tester.enterText(
          find.byKey(const ValueKey('reg_number_input')),
          invalidReg,
        );
        await tester.ensureVisible(find.text('Next: Services & Photos'));
        await tester.tap(find.text('Next: Services & Photos'));
        await tester.pumpAndSettle();
        expect(provider.currentStep, 1);
        expect(provider.step1InvalidFields, contains('reg_number'));
      }

      // 5. Lowercase / unspaced valid formats auto-format and pass validation
      for (final pair in [
        ('tn37a4567', 'TN 37 A 4567'),
        ('tn01abc1234', 'TN 01 ABC 1234'),
        ('tn38ab4567', 'TN 38 AB 4567'),
      ]) {
        await tester.enterText(
          find.byKey(const ValueKey('reg_number_input')),
          pair.$1,
        );
        await tester.pumpAndSettle();
        final displayed = tester
            .widget<TextField>(find.byKey(const ValueKey('reg_number_input')))
            .controller
            ?.text;
        expect(displayed, pair.$2);
      }

      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      provider.setAcFacilityType('Dual Chiller');
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      final payload = provider.buildSaveDetailsPayload(
        vehicleName: 'Urbania Executive',
        regNumber: 'TN 38 AB 4567',
      );
      expect(payload?['reg_number'], 'TN 38 AB 4567');
      expect(payload?['seating_capacity'], 32);
      expect(payload?['seating_capacity'], isA<int>());
    },
  );

  testWidgets(
    'ListVehicleScreen Step 1 Amenities field displays individual removable wrapping chips, scrollable 11-option bottom sheet, commits only on Done, and removes Step 2 Amenities UI',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ListVehicleScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Amenities field appears in Step 1 between Mfg. Year / Luggage Space and Fuel Type
      expect(find.byKey(const ValueKey('step1_amenities_field')), findsOneWidget);
      final luggageTop = tester
          .getTopLeft(find.byKey(const ValueKey('luggage_space_input')))
          .dy;
      final amenitiesTop = tester
          .getTopLeft(find.byKey(const ValueKey('step1_amenities_field')))
          .dy;
      final fuelTop = tester
          .getTopLeft(find.byKey(const ValueKey('fuel_type_container')))
          .dy;
      expect(amenitiesTop, greaterThan(luggageTop));
      expect(amenitiesTop, lessThan(fuelTop));

      // Obsolete Luggage amenity is absent from seeded & allowed options while Luggage Space remains
      expect(find.byKey(const ValueKey('luggage_space_input')), findsOneWidget);
      expect(provider.selectedAmenities, isNot(contains('Luggage')));
      expect(OwnerVehicleListingProvider.amenityOptions, hasLength(11));
      expect(
        OwnerVehicleListingProvider.amenityOptions,
        isNot(contains('Luggage')),
      );
      expect(
        OwnerVehicleListingProvider.amenityOptions,
        isNot(contains('Others')),
      );

      // Seeded state has 'Reclining' only -> rendered as an individual removable chip
      expect(
        find.byKey(const ValueKey('step1_amenity_chip_Reclining')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('remove_amenity_chip_Reclining')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('step1_amenities_placeholder')),
        findsNothing,
      );
      final double singleRowHeight = tester
          .getSize(find.byKey(const ValueKey('step1_amenities_container')))
          .height;

      // 2. Open bottom sheet via field/dropdown arrow -> all 11 options present with Clear & Done
      await tester.ensureVisible(
        find.byKey(const ValueKey('step1_amenities_field')),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('step1_amenities_field')),
          matching: find.byIcon(Icons.keyboard_arrow_down_rounded),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(
              find.descendant(
                of: find.byKey(
                  const ValueKey('amenities_sheet_selected_count'),
                ),
                matching: find.byType(Text),
              ),
            )
            .data,
        '1 selected',
      );
      expect(
        find.byKey(const ValueKey('amenities_sheet_clear_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('amenities_sheet_done_button')),
        findsOneWidget,
      );

      for (final opt in OwnerVehicleListingProvider.amenityOptions) {
        final optionFinder = find.byKey(ValueKey('amenity_option_$opt'));
        await tester.scrollUntilVisible(
          optionFinder,
          120,
          scrollable: find.byType(Scrollable).last,
        );
        expect(optionFinder, findsOneWidget);
      }
      expect(find.byKey(const ValueKey('amenity_option_Luggage')), findsNothing);
      expect(find.byKey(const ValueKey('amenity_option_Others')), findsNothing);

      // 3. Temporary changes + Clear discarded if dismissed outside without Done
      await tester.tap(find.byKey(const ValueKey('amenities_sheet_clear_button')));
      await tester.pumpAndSettle();
      expect(find.text('0 selected'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('amenity_option_Music')),
        -120,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(const ValueKey('amenity_option_Music')));
      await tester.tap(find.byKey(const ValueKey('amenity_option_TV')));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);

      // Dismiss by tapping scrim outside -> temporary selections NOT applied
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(provider.selectedAmenities, {'Reclining'});

      // Reopen via field's empty area -> shows saved selections ('Reclining')
      final amenitiesRect = tester.getRect(
        find.byKey(const ValueKey('step1_amenities_field')),
      );
      await tester.tapAt(Offset(amenitiesRect.right - 40, amenitiesRect.center.dy));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);

      // Clear + Done clears all amenities -> Step 1 shows 'Select Amenities'
      await tester.tap(find.byKey(const ValueKey('amenities_sheet_clear_button')));
      await tester.pumpAndSettle();
      expect(find.text('0 selected'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('amenities_sheet_done_button')));
      await tester.pumpAndSettle();
      expect(provider.selectedAmenities, isEmpty);
      expect(find.text('Select Amenities'), findsOneWidget);
      expect(find.byKey(const ValueKey('luggage_space_input')), findsOneWidget);

      // 4. Select multiple amenities -> each renders as a wrapping chip, expandable container, zero overflow
      await tester.tap(find.byKey(const ValueKey('step1_amenities_field')));
      await tester.pumpAndSettle();
      for (final opt in [
        'Reclining',
        'Music',
        'TV',
        'Water Bottle Holder',
        'Fire Extinguisher',
      ]) {
        final optionFinder = find.byKey(ValueKey('amenity_option_$opt'));
        await tester.scrollUntilVisible(
          optionFinder,
          (opt == 'Water Bottle Holder' || opt == 'Fire Extinguisher')
              ? 120
              : -120,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(optionFinder);
        await tester.pumpAndSettle();
      }
      expect(find.text('5 selected'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('amenities_sheet_done_button')));
      await tester.pumpAndSettle();

      for (final opt in [
        'Reclining',
        'Music',
        'TV',
        'Water Bottle Holder',
        'Fire Extinguisher',
      ]) {
        expect(find.byKey(ValueKey('step1_amenity_chip_$opt')), findsOneWidget);
        expect(find.byKey(ValueKey('remove_amenity_chip_$opt')), findsOneWidget);
      }

      // Chips wrap onto multiple lines and expand the container vertically
      final double multiRowHeight = tester
          .getSize(find.byKey(const ValueKey('step1_amenities_container')))
          .height;
      expect(multiRowHeight, greaterThan(singleRowHeight));
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('step1_amenity_chip_Fire Extinguisher')))
            .dy,
        greaterThan(
          tester
              .getTopLeft(find.byKey(const ValueKey('step1_amenity_chip_Reclining')))
              .dy,
        ),
      );

      // Tapping X on one chip removes ONLY that amenity without opening bottom sheet
      await tester.tap(find.byKey(const ValueKey('remove_amenity_chip_Music')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('amenities_sheet_done_button')), findsNothing);
      expect(find.byKey(const ValueKey('step1_amenity_chip_Music')), findsNothing);
      expect(provider.selectedAmenities, {
        'Reclining',
        'TV',
        'Water Bottle Holder',
        'Fire Extinguisher',
      });
      expect(find.byKey(const ValueKey('step1_amenity_chip_TV')), findsOneWidget);

      // 5. Complete Step 1 (including Luggage Space Yes/No) -> Step 2 hides old Amenities UI
      await tester.ensureVisible(
        find.byKey(const ValueKey('vehicle_type_dropdown_toggle')),
      );
      await tester.tap(find.byKey(const ValueKey('vehicle_type_dropdown_toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luxury Bus'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo 9600',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 38 AB 4567',
      );
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '44',
      );
      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '2024');
      await tester.enterText(
        find.byKey(const ValueKey('luggage_space_input')),
        'Yes',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.tap(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diesel'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.tap(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Seater'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_layout_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('seating_layout_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2+2'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Step 2 no longer displays old Amenities section or Luggage/Others tiles
      expect(find.byKey(const ValueKey('amenity_tile_Others')), findsNothing);
      expect(find.byKey(const ValueKey('amenity_tile_Luggage')), findsNothing);
      expect(
        find.textContaining('Amenities', findRichText: true),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('vehicle_photos_card')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('service_area_container')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Service Area', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('Suitable For', findRichText: true),
        findsOneWidget,
      );

      // Step 3 preview & payload retain selected amenities (with Music removed) without Luggage/Others
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      provider.toggleConfirmedAccuracy();
      for (final docKey in ['rc', 'insurance', 'fitness']) {
        provider.validateAndUploadDocument(
          docKey: docKey,
          fileNameOrPath: '$docKey.pdf',
          fileSizeBytes: 1024,
        );
      }
      final preview = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Volvo 9600',
        regNumber: 'TN 38 AB 4567',
      );
      expect(preview.luggageSpace, 'Yes');
      expect(
        preview.displayAmenities,
        unorderedEquals([
          'Reclining',
          'TV',
          'Water Bottle Holder',
          'Fire Extinguisher',
        ]),
      );
      expect(preview.displayAmenities, isNot(contains('Music')));
      expect(preview.displayAmenities, isNot(contains('Luggage')));
      expect(preview.displayAmenities, isNot(contains('Others')));

      final payload = provider.buildSubmitReviewPayload(
        vehicleName: 'Volvo 9600',
        regNumber: 'TN 38 AB 4567',
      );
      expect(payload?['luggage_space'], 'yes');
      expect(
        payload?['amenities'],
        unorderedEquals([
          'Reclining',
          'TV',
          'Water Bottle Holder',
          'Fire Extinguisher',
        ]),
      );
      expect(payload?['amenities'], isNot(contains('Luggage')));
      expect(payload?['amenities'], isNot(contains('Others')));
    },
  );

  testWidgets(
    'Owner Vehicle Listing Step 1 dropdown displays exact 4 updated vehicle types',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      await tester.pumpWidget(
        wrapWithProviders(
          const MaterialApp(home: ListVehicleScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('vehicle_type_dropdown_toggle')));
      await tester.pumpAndSettle();

      expect(find.text('Luxury Bus'), findsOneWidget);
      expect(find.text('Traveler'), findsOneWidget);
      expect(find.text('Coach Van'), findsOneWidget);
      expect(find.text('Urbania'), findsOneWidget);
      expect(find.text('Mini Bus'), findsNothing);
      expect(find.text('Mini-Bus'), findsNothing);
    },
  );

  testWidgets(
    'ListVehicleScreen Step 1 renders Fuel Type, Seating Configuration, Seating Layout, and conditional AC Facility Type with Other inputs and Back/Next persistence',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ListVehicleScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Fill existing 6 Step 1 fields cleanly
      await tester.tap(find.byKey(const ValueKey('vehicle_type_dropdown_toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luxury Bus'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo B11R',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 38 AB 4567',
      );
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '44',
      );
      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '2024');
      await tester.enterText(
        find.byKey(const ValueKey('luggage_space_input')),
        'Yes',
      );

      // 1. Check Fuel Type options & Other custom input hint + validation
      await tester.ensureVisible(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.tap(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.pumpAndSettle();
      for (final opt in ['Diesel', 'Petrol', 'CNG', 'Electric', 'Other']) {
        expect(find.text(opt), findsOneWidget);
      }
      await tester.tap(find.text('Other'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('custom_fuel_type_input')), findsOneWidget);
      expect(find.text('Enter your vehicle fuel type'), findsOneWidget);

      // 2. Check Seating Configuration options & Other custom input hint
      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.tap(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.pumpAndSettle();
      for (final opt in ['Seater', 'Sleeper', 'Semi-Sleeper', 'Other']) {
        expect(
          find.descendant(
            of: find.byType(PopupMenuItem<String>),
            matching: find.text(opt),
          ),
          findsOneWidget,
        );
      }
      await tester.tap(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('Other'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('custom_seating_configuration_input')),
        findsOneWidget,
      );
      expect(find.text('Enter seating configuration'), findsOneWidget);

      // 3. Check Seating Layout has exact 3 options and NO Other option
      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_layout_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('seating_layout_dropdown')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('2+2'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('2+1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('3+2'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('Other'),
        ),
        findsNothing,
      );
      await tester.tap(find.text('2+1'));
      await tester.pumpAndSettle();

      // 4. AC Facility Type MUST be hidden initially in Step 1 before Step 2 AC selection
      expect(find.byKey(const ValueKey('ac_facility_type_dropdown')), findsNothing);
      expect(find.text('AC Facility Type *'), findsNothing);

      // Submitting with blank Other custom inputs must fail and highlight custom fields
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(provider.step1InvalidFields, {
        'custom_fuel_type',
        'custom_seating_configuration',
      });

      // Enter custom text for Other fields
      await tester.ensureVisible(
        find.byKey(const ValueKey('custom_fuel_type_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('custom_fuel_type_input')),
        'Hydrogen',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('custom_seating_configuration_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('custom_seating_configuration_input')),
        'Custom Executive',
      );
      await tester.pumpAndSettle();

      // Advance to Step 2 and return Back to Step 1 -> custom values preserved; AC still hidden
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_back_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(provider.resolvedFuelType, 'Hydrogen');
      expect(provider.resolvedSeatingConfiguration, 'Custom Executive');
      expect(provider.seatingLayout, '2+1');
      expect(find.byKey(const ValueKey('ac_facility_type_dropdown')), findsNothing);

      // Switching Fuel Type from Other to Diesel clears custom text & hides input
      await tester.ensureVisible(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.tap(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diesel'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('custom_fuel_type_input')), findsNothing);
      expect(provider.customFuelType, isEmpty);
      expect(provider.resolvedFuelType, 'Diesel');
    },
  );

  testWidgets(
    'ListVehicleScreen Step 1 AC chip selection reveals inline AC Facility Type dropdown without popup, validates manual selection & Other input, hides on chip removal, and preserves prior value on re-select',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ListVehicleScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. AC Facility Type is hidden initially in Step 1; Luggage Space is visible
      expect(find.byKey(const ValueKey('ac_facility_type_dropdown')), findsNothing);
      expect(find.byKey(const ValueKey('luggage_space_input')), findsOneWidget);
      expect(provider.hasAcAmenitySelected, isFalse);

      // 2. Selecting AC + Music in Step 1 Amenities bottom sheet & Done does NOT open any popup
      await tester.ensureVisible(
        find.byKey(const ValueKey('step1_amenities_field')),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('step1_amenities_field')),
          matching: find.byIcon(Icons.keyboard_arrow_down_rounded),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('amenity_option_AC')));
      await tester.tap(find.byKey(const ValueKey('amenity_option_Music')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('amenities_sheet_done_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('ac_facility_dialog')), findsNothing);
      expect(provider.currentStep, 1);
      expect(provider.hasAcAmenitySelected, isTrue);
      expect(provider.selectedAmenities, containsAll(['AC', 'Reclining', 'Music']));
      expect(find.byKey(const ValueKey('step1_amenity_chip_AC')), findsOneWidget);
      expect(find.byKey(const ValueKey('step1_amenity_chip_Music')), findsOneWidget);

      // AC Facility Type dropdown appears directly in Step 1
      await tester.ensureVisible(
        find.byKey(const ValueKey('ac_facility_type_dropdown')),
      );
      expect(
        find.byKey(const ValueKey('ac_facility_type_dropdown')),
        findsOneWidget,
      );

      // Fill remaining Step 1 fields (except AC Facility Type) -> Next is blocked until AC Facility Type is selected
      await tester.ensureVisible(
        find.byKey(const ValueKey('vehicle_type_dropdown_toggle')),
      );
      await tester.tap(find.byKey(const ValueKey('vehicle_type_dropdown_toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luxury Bus'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo 9600',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 38 AB 4567',
      );
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '44',
      );
      await tester.enterText(
        find.byKey(const ValueKey('mfg_year_input')),
        '2024',
      );
      await tester.enterText(
        find.byKey(const ValueKey('luggage_space_input')),
        'Yes',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.tap(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diesel'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.tap(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Seater'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_layout_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('seating_layout_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2+2'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(provider.step1InvalidFields, contains('ac_facility_type'));

      // 3. Manually select Single Chiller from inline Step 1 dropdown -> Next succeeds and value persists
      await tester.ensureVisible(
        find.byKey(const ValueKey('ac_facility_type_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('ac_facility_type_dropdown')));
      await tester.pumpAndSettle();
      for (final opt in ['Single Chiller', 'Dual Chiller', 'Other']) {
        expect(
          find.descendant(
            of: find.byType(PopupMenuItem<String>),
            matching: find.text(opt),
          ),
          findsOneWidget,
        );
      }
      await tester.tap(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('Single Chiller'),
        ),
      );
      await tester.pumpAndSettle();
      expect(provider.resolvedAcFacilityType, 'Single Chiller');

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // 4. Removing AC chip immediately hides AC Facility Type while preserving Single Chiller & Luggage Space
      await tester.ensureVisible(
        find.byKey(const ValueKey('remove_amenity_chip_AC')),
      );
      await tester.tap(find.byKey(const ValueKey('remove_amenity_chip_AC')));
      await tester.pumpAndSettle();
      expect(provider.hasAcAmenitySelected, isFalse);
      expect(provider.acFacilityType, 'Single Chiller');
      expect(find.byKey(const ValueKey('step1_amenity_chip_AC')), findsNothing);
      expect(find.byKey(const ValueKey('step1_amenity_chip_Music')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('ac_facility_type_dropdown')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('luggage_space_input')), findsOneWidget);

      // 5. Re-selecting AC restores Single Chiller inline without opening any popup
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('step1_amenities_field')),
          matching: find.byIcon(Icons.keyboard_arrow_down_rounded),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('amenity_option_AC')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('amenities_sheet_done_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('ac_facility_dialog')), findsNothing);
      await tester.ensureVisible(
        find.byKey(const ValueKey('ac_facility_type_dropdown')),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('ac_facility_type_dropdown')),
          matching: find.text('Single Chiller'),
        ),
        findsOneWidget,
      );

      // 6. Select Other manually -> custom input appears & rejects blank; valid value persists across deselect/reselect
      await tester.tap(find.byKey(const ValueKey('ac_facility_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('Other'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('custom_ac_facility_type_input')),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(provider.step1InvalidFields, contains('custom_ac_facility_type'));

      await tester.ensureVisible(
        find.byKey(const ValueKey('custom_ac_facility_type_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('custom_ac_facility_type_input')),
        'Roof Top Chiller',
      );
      await tester.pumpAndSettle();
      expect(provider.resolvedAcFacilityType, 'Roof Top Chiller');

      // Remove AC via chip -> hides dropdown & custom field; reselect AC -> restores Other + Roof Top Chiller
      await tester.ensureVisible(
        find.byKey(const ValueKey('remove_amenity_chip_AC')),
      );
      await tester.tap(find.byKey(const ValueKey('remove_amenity_chip_AC')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('ac_facility_type_dropdown')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('custom_ac_facility_type_input')),
        findsNothing,
      );

      final amenitiesRect2 = tester.getRect(
        find.byKey(const ValueKey('step1_amenities_field')),
      );
      await tester.tapAt(
        Offset(amenitiesRect2.right - 40, amenitiesRect2.center.dy),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('amenity_option_AC')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('amenities_sheet_done_button')));
      await tester.pumpAndSettle();
      expect(provider.resolvedAcFacilityType, 'Roof Top Chiller');
      await tester.ensureVisible(
        find.byKey(const ValueKey('custom_ac_facility_type_input')),
      );
      final step1CustomField = tester.widget<TextField>(
        find.byKey(const ValueKey('custom_ac_facility_type_input')),
      );
      expect(step1CustomField.controller?.text, 'Roof Top Chiller');
    },
  );

  testWidgets(
    'ListVehicleScreen Step 1 optional Vehicle Description saves to provider, never blocks Step 1 when empty, and persists across step navigation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ListVehicleScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Fill required Step 1 fields while leaving Vehicle Description empty
      provider.setVehicleType('Luxury Bus');
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo B11R',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 38 BB 9001',
      );
      provider.setSeatingCapacity('45');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      await tester.pumpAndSettle();

      expect(provider.vehicleDescription, isEmpty);
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Return to Step 1, enter description, navigate 1 -> 2 -> 3 -> 1
      await tester.tap(find.byKey(const ValueKey('stepper_step_1')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      await tester.ensureVisible(
        find.byKey(const ValueKey('vehicle_description_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_description_input')),
        'Spacious executive coach for corporate and temple tours.',
      );
      await tester.pumpAndSettle();
      expect(
        provider.vehicleDescription,
        'Spacious executive coach for corporate and temple tours.',
      );

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      await tester.tap(find.byKey(const ValueKey('stepper_step_1')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      final descField = tester.widget<TextField>(
        find.byKey(const ValueKey('vehicle_description_input')),
      );
      expect(
        descField.controller?.text,
        'Spacious executive coach for corporate and temple tours.',
      );
      expect(
        provider.normalizedVehicleDescription,
        'Spacious executive coach for corporate and temple tours.',
      );
    },
  );
}
