import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'ListVehicleScreen Step 1 renders aligned Bus Details fields, excludes removed legacy fields, validates required vs optional fields, and responds cleanly on 360px width',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
        OwnerListingDropdownConfig.resetToDefaults();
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

      // Verify clean initial start (Listing Status = Active, State = Tamil Nadu)
      expect(find.text('Bus Details'), findsWidgets);
      expect(find.text('Amenities & Photos'), findsOneWidget);
      expect(find.text('Documents & Review'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.byKey(const ValueKey('listing_status_container')), findsOneWidget);
      expect(listingProvider.state, 'Tamil Nadu');
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('state_input')))
            .controller
            ?.text,
        'Tamil Nadu',
      );

      // Verify PHP website Step 1 vertical field ordering:
      // Bus Name -> Reg Number -> Category -> Seats/AC -> Layout -> Fuel Type -> Listing Status -> Price/km -> Base City/State -> Model Year -> Description
      final yVehicleName = tester
          .getTopLeft(find.byKey(const ValueKey('vehicle_name_container')))
          .dy;
      final yRegNumber = tester
          .getTopLeft(find.byKey(const ValueKey('reg_number_container')))
          .dy;
      final yCategory = tester
          .getTopLeft(find.byKey(const ValueKey('vehicle_category_container')))
          .dy;
      final ySeating = tester
          .getTopLeft(find.byKey(const ValueKey('seating_capacity_container')))
          .dy;
      final yLayout = tester
          .getTopLeft(find.byKey(const ValueKey('seating_layout_container')))
          .dy;
      final yFuel = tester
          .getTopLeft(find.byKey(const ValueKey('fuel_type_container')))
          .dy;
      final yListingStatus = tester
          .getTopLeft(find.byKey(const ValueKey('listing_status_container')))
          .dy;
      final yPricePerKm = tester
          .getTopLeft(find.byKey(const ValueKey('price_per_km_container')))
          .dy;
      final yBaseCity = tester
          .getTopLeft(find.byKey(const ValueKey('base_city_container')))
          .dy;
      final yState =
          tester.getTopLeft(find.byKey(const ValueKey('state_container'))).dy;
      final yMfgYear = tester
          .getTopLeft(find.byKey(const ValueKey('mfg_year_container')))
          .dy;
      final yDescription = tester
          .getTopLeft(
            find.byKey(const ValueKey('vehicle_description_container')),
          )
          .dy;

      expect(yVehicleName, lessThan(yRegNumber));
      expect(yRegNumber, lessThan(yCategory));
      expect(yCategory, lessThan(ySeating));
      expect(ySeating, lessThan(yLayout));
      expect(yLayout, lessThan(yFuel));
      expect(yFuel, lessThan(yListingStatus));
      expect(yListingStatus, lessThan(yPricePerKm));
      expect(yPricePerKm, lessThan(yBaseCity));
      expect(yBaseCity, equals(yState));
      expect(yState, lessThan(yMfgYear));
      expect(yMfgYear, lessThan(yDescription));

      // Verify Listing Status dropdown remains interactive in its new position
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_status_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_status_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Paused'));
      await tester.pumpAndSettle();
      expect(listingProvider.listingStatus, 'Paused');

      // State is editable and user edits (including Kerala or empty) are retained across step navigation
      await tester.ensureVisible(find.byKey(const ValueKey('state_input')));
      await tester.enterText(
        find.byKey(const ValueKey('state_input')),
        'Kerala',
      );
      await tester.pumpAndSettle();
      expect(listingProvider.state, 'Kerala');

      // Verify removed fields do NOT exist in Step 1
      expect(find.text('Seating Configuration'), findsNothing);
      expect(find.text('AC Facility Type'), findsNothing);
      expect(find.text('Luggage Space'), findsNothing);

      // Clicking Next immediately with empty mandatory fields highlights all 7 required fields and stays on Step 1
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step1_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step1_next_button')));
      await tester.pumpAndSettle();
      expect(listingProvider.currentStep, 1);
      expect(listingProvider.step1InvalidFields, {
        'vehicle_name',
        'reg_number',
        'vehicle_category',
        'seating_capacity',
        'ac_type',
        'price_per_km',
        'base_city',
      });

      // Fill required fields + test dropdowns
      await tester.ensureVisible(find.byKey(const ValueKey('vehicle_name_input')));
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Scania Touring HD',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'tn38ab4567',
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('reg_number_input')))
            .controller
            ?.text,
        'TN 38 AB 4567',
      );

      // Vehicle Category dropdown (list_id 899 options)
      await tester.ensureVisible(
        find.byKey(const ValueKey('vehicle_category_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('vehicle_category_dropdown')));
      await tester.pumpAndSettle();
      expect(find.text('Tourist Bus'), findsOneWidget);
      expect(find.text('Tempo Traveller'), findsOneWidget);
      expect(find.text('Mini Bus'), findsOneWidget);
      expect(find.text('Luxury Van'), findsOneWidget);
      expect(find.text('Sleeper Coach'), findsOneWidget);
      await tester.tap(find.text('Tourist Bus'));
      await tester.pumpAndSettle();
      expect(listingProvider.vehicleCategory, 'Tourist Bus');

      // Seating Capacity positive numeric input
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '45',
      );

      // AC Type dropdown (AC / Non-AC)
      await tester.ensureVisible(find.byKey(const ValueKey('ac_type_dropdown')));
      await tester.tap(find.byKey(const ValueKey('ac_type_dropdown')));
      await tester.pumpAndSettle();
      expect(find.text('AC'), findsOneWidget);
      expect(find.text('Non-AC'), findsOneWidget);
      await tester.tap(find.text('AC'));
      await tester.pumpAndSettle();
      expect(listingProvider.acType, 'AC');

      // Optional Seating Layout selection + Clear Selection reversibility
      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_layout_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('seating_layout_dropdown')));
      await tester.pumpAndSettle();
      expect(find.text('2+2 Pushback'), findsOneWidget);
      expect(find.text('1+1 Captain Chairs'), findsOneWidget);
      await tester.tap(find.text('2+2 Pushback'));
      await tester.pumpAndSettle();
      expect(listingProvider.seatingLayout, '2+2 Pushback');

      // Optional Fuel Type dropdown
      await tester.ensureVisible(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.tap(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.pumpAndSettle();
      expect(find.text('Diesel (BS-VI)'), findsOneWidget);
      expect(find.text('Electric'), findsOneWidget);
      await tester.tap(find.text('Diesel (BS-VI)'));
      await tester.pumpAndSettle();
      expect(listingProvider.fuelType, 'Diesel (BS-VI)');

      // Price per km (₹) * positive numeric validation (reject 0 first)
      await tester.ensureVisible(find.byKey(const ValueKey('price_per_km_input')));
      await tester.enterText(
        find.byKey(const ValueKey('price_per_km_input')),
        '0',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('base_city_input')));
      await tester.enterText(
        find.byKey(const ValueKey('base_city_input')),
        'Coimbatore',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step1_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step1_next_button')));
      await tester.pumpAndSettle();
      expect(listingProvider.currentStep, 1);
      expect(listingProvider.step1InvalidFields, {'price_per_km'});

      await tester.ensureVisible(find.byKey(const ValueKey('price_per_km_input')));
      await tester.enterText(
        find.byKey(const ValueKey('price_per_km_input')),
        '24.5',
      );

      // Invalid non-empty Model Year rejects progression; clearing it allows optional progression
      await tester.ensureVisible(find.byKey(const ValueKey('mfg_year_input')));
      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '2005');
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step1_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step1_next_button')));
      await tester.pumpAndSettle();
      expect(listingProvider.currentStep, 1);
      expect(listingProvider.step1InvalidFields, {'mfg_year'});

      await tester.ensureVisible(find.byKey(const ValueKey('mfg_year_input')));
      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '');

      // Clear Model Year -> advance cleanly to Step 2 and verify edited State persists on return to Step 1
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step1_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step1_next_button')));
      await tester.pumpAndSettle();

      expect(listingProvider.currentStep, 2);
      expect(listingProvider.state, 'Kerala');

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_back_button')));
      await tester.pumpAndSettle();
      expect(listingProvider.currentStep, 1);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('state_input')))
            .controller
            ?.text,
        'Kerala',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
