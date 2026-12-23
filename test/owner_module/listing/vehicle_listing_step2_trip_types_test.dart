import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import '../../helpers/test_helpers.dart';

void main() {
  test(
    'OwnerVehicleListingProvider Step 2 Trip Types support multi-selection, deselection validation, and Preview mapping',
    () {
      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      expect(
        provider.selectedTripTypes,
        equals(const {'One Way', 'Round Trip', 'Outstation'}),
      );

      // Toggle Local Trip on
      provider.toggleTripType('Local Trip');
      expect(
        provider.selectedTripTypes,
        equals(const {'One Way', 'Round Trip', 'Outstation', 'Local Trip'}),
      );

      // Deselect all -> step2FieldErrors requires at least one trip type
      for (final t in provider.selectedTripTypes.toList()) {
        provider.toggleTripType(t);
      }
      expect(provider.selectedTripTypes, isEmpty);
      expect(
        provider.computeStep2FieldErrors()['trip_types'],
        'Please select at least one trip type.',
      );
      expect(provider.validateStep2OnSubmit(), isFalse);
      expect(provider.step2InvalidFields, contains('trip_types'));

      // Re-select two trip types -> validation passes & Preview reflects exact selection
      provider.toggleTripType('Local Trip');
      provider.toggleTripType('Outstation');
      expect(provider.validateStep2OnSubmit(), isTrue);
      expect(provider.step2InvalidFields, isEmpty);

      final preview = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Tempo Executive',
        regNumber: 'TN 38 EF 5566',
      );
      expect(preview.selectedTripTypes, equals(const ['Local Trip', 'Outstation']));
    },
  );

  testWidgets(
    'ListVehicleScreen Step 2 Trip Types validate empty selection, persist across Back/Next, and render only selected types in Preview',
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
        ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ListVehicleScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Fill Step 1 mandatory fields cleanly so Step 1 <-> Step 2 forward navigation succeeds
      await tester.tap(
        find.byKey(const ValueKey('vehicle_type_dropdown_toggle')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luxury Bus'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo Coach',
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
      await tester.ensureVisible(
        find.byKey(const ValueKey('fuel_type_dropdown')),
      );
      await tester.tap(
        find.byKey(const ValueKey('fuel_type_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diesel').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.tap(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Seater').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_layout_dropdown')),
      );
      await tester.tap(
        find.byKey(const ValueKey('seating_layout_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('2+2').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Deselect all 3 pre-selected trip types in UI
      for (final label in ['One Way', 'Round Trip', 'Outstation']) {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(provider.selectedTripTypes, isEmpty);

      // Click Next: Documents -> blocked with inline error & red container border
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);
      expect(
        find.byKey(const ValueKey('step2_trip_types_error_text')),
        findsOneWidget,
      );
      final tripContainer = tester.widget<Container>(
        find.byKey(const ValueKey('trip_types_container')),
      );
      expect(
        ((tripContainer.decoration! as BoxDecoration).border! as Border)
            .top
            .color,
        FormValidationHelper.errorBorderColor,
      );

      // Select Local Trip and Round Trip -> advances to Step 3 cleanly
      await tester.ensureVisible(find.text('Local Trip'));
      await tester.tap(find.text('Local Trip'));
      await tester.ensureVisible(find.text('Round Trip'));
      await tester.tap(find.text('Round Trip'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Navigate Back Step 3 -> Step 2 -> Step 1 -> Step 2 -> verify selection preserved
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

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(
        provider.selectedTripTypes,
        equals(const {'Local Trip', 'Round Trip'}),
      );

      // Proceed to Step 3 & open Preview -> shows selected Trip Types only
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_preview_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_preview_button')));
      await tester.pumpAndSettle();

      expect(find.byType(OwnerListingPreviewScreen), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Suitable For'),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('owner_preview_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Local Trip'), findsOneWidget);
      expect(find.text('Round Trip'), findsOneWidget);
      expect(find.text('One Way'), findsNothing);
      expect(find.text('Outstation'), findsNothing);
    },
  );

  testWidgets(
    'Phase 2 End-to-End Integration: Trip Types matrix, Photos, Service Areas, Step 1+2 retention, Owner Preview, and Customer VehicleDetailsScreen alignment',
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

      // Helper to clear trip types cleanly
      void clearTrips() {
        for (final t in provider.selectedTripTypes.toList()) {
          provider.toggleTripType(t);
        }
      }

      // Check single-selection cases (One Way only, Round Trip only) & all 4
      clearTrips();
      provider.toggleTripType('One Way');
      expect(
        OwnerListingPreviewData.fromListingState(
          provider,
          vehicleName: 'Bus',
          regNumber: 'TN 38 AA 1111',
        ).selectedTripTypes,
        equals(const ['One Way']),
      );

      clearTrips();
      provider.toggleTripType('Round Trip');
      expect(
        OwnerListingPreviewData.fromListingState(
          provider,
          vehicleName: 'Bus',
          regNumber: 'TN 38 AA 1111',
        ).selectedTripTypes,
        equals(const ['Round Trip']),
      );

      // Full Step 1 + Step 2 setup
      provider.setVehicleType('Traveler');
      provider.setSeatingCapacity('17 Seats');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+1');
      provider.confirmAcFacilitySelection(facilityType: 'Single Chiller');
      provider.toggleAmenity('Music');
      provider.toggleAmenity('Charging');
      provider.setVehicleDescription('Clean 17-seater highway traveller.');

      // Step 2: 4 ordered photos (Exterior, Interior, 2 additional), deduplicated service areas, all 4 -> 2 trip types
      provider.addAdditionalPhoto(
        'Assets/traveller_module/home_assets/tembo_image_2.png',
        label: 'Side View',
      );
      provider.addAdditionalPhoto(
        'Assets/traveller_module/home_assets/tembo_image_3.png',
        label: 'Dashboard',
      );
      expect(provider.addServiceDistrict('  madurai '), isTrue);
      expect(provider.addServiceDistrict('Madurai'), isFalse);
      provider.removeServiceDistrict('Ooty');

      clearTrips();
      provider.toggleTripType('Outstation');
      provider.toggleTripType('One Way');

      // Step navigation persistence: Step 2 -> 1 -> 2 -> 3 -> 2
      provider.setCurrentStep(2);
      provider.setCurrentStep(1);
      provider.setCurrentStep(2);
      provider.setCurrentStep(3);
      provider.setCurrentStep(2);

      final previewData = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Force Urbania 17',
        regNumber: 'tn 38 ef 7788',
      );
      // Canonical Trip Type order preserved without forcing unselected Local Trip / Round Trip
      expect(previewData.selectedTripTypes, equals(const ['One Way', 'Outstation']));
      expect(previewData.serviceAreas, equals(const ['Coimbatore', 'madurai']));
      expect(
        previewData.allPhotos.map((p) => p.label).toList(),
        equals(const ['Exterior', 'Interior', 'Side View', 'Dashboard']),
      );

      // Verify Owner Preview & Customer Details consistency
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: OwnerListingPreviewScreen(data: previewData),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Force Urbania 17'), findsOneWidget);
      expect(find.text('TN 38 EF 7788'), findsWidgets);
      expect(find.text('One Way'), findsOneWidget);
      expect(find.text('Outstation'), findsOneWidget);
      expect(find.text('Local Trip'), findsNothing);
      expect(find.text('Round Trip'), findsNothing);
      expect(find.text('Family Trip'), findsNothing);

      final customerVehicle = CustomerVehicleModel.fromOwnerPreview(previewData);
      expect(customerVehicle.allPhotos.length, 4);
      expect(customerVehicle.serviceAreas, equals(const ['Coimbatore', 'madurai']));
      expect(customerVehicle.tripTypes, equals(const ['One Way', 'Outstation']));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: customerVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('customer_details_thumbnail_3')), findsOneWidget);
      expect(find.text('Service Areas'), findsOneWidget);
      expect(find.text('Coimbatore'), findsOneWidget);
      expect(find.text('madurai'), findsOneWidget);
      expect(find.text('Ooty'), findsNothing);
      expect(find.text('Suitable For'), findsOneWidget);
      expect(find.text('One Way'), findsOneWidget);
      expect(find.text('Outstation'), findsOneWidget);
      expect(find.text('Local Trip'), findsNothing);
      expect(find.text('Round Trip'), findsNothing);
      expect(find.text('Family Trip'), findsNothing);
      expect(find.text('Single Chiller'), findsOneWidget);
      expect(find.text('Clean 17-seater highway traveller.'), findsOneWidget);
      expect(find.text('Reclining'), findsWidgets);
      expect(find.text('Music'), findsWidgets);
      expect(find.text('Charging'), findsWidgets);
    },
  );
}

