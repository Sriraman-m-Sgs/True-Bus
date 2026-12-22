import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';

void main() {
  test(
    'OwnerVehicleListingProvider validates editable vehicle fields, normalizes values, and builds typed save_details payload without fabricating IDs',
    () {
      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      final currentYear = DateTime.now().year;

      // 1. Vehicle Type preset vs manual custom value
      provider.setVehicleType('Traveler');
      expect(provider.isPresetVehicleType, isTrue);
      expect(provider.vehicleTypeError, isNull);

      provider.setVehicleType('Sleeper Coach');
      expect(provider.isPresetVehicleType, isFalse);
      expect(provider.vehicleTypeError, isNull);

      // 2. Seating Capacity positive integer validation
      provider.setSeatingCapacity('17 Seats');
      expect(provider.seatingCapacityInt, 17);
      expect(provider.seatingCapacityError, isNull);

      provider.setSeatingCapacity('28');
      expect(provider.seatingCapacityInt, 28);
      expect(provider.seatingCapacityError, isNull);

      for (final invalidSeats in ['0', '-4', '12.5', 'abc', '']) {
        provider.setSeatingCapacity(invalidSeats);
        expect(provider.seatingCapacityInt, isNull);
        expect(provider.seatingCapacityError, isNotNull);
      }
      provider.setSeatingCapacity('24');

      // 3. Manufacturing Year range (2010..currentYear) validation
      provider.setMfgYear('2010');
      expect(provider.mfgYearInt, 2010);
      expect(provider.mfgYearError, isNull);

      provider.setMfgYear('$currentYear');
      expect(provider.mfgYearInt, currentYear);
      expect(provider.mfgYearError, isNull);

      for (final invalidYear in ['2009', '${currentYear + 1}', '22', '202x', '']) {
        provider.setMfgYear(invalidYear);
        expect(provider.mfgYearInt, isNull);
        expect(provider.mfgYearError, isNotNull);
      }
      provider.setMfgYear('2023');

      // 4. Luggage Space case-insensitive validation and normalization
      provider.setLuggageSpace('YeS');
      expect(provider.normalizedLuggageSpace, 'yes');
      expect(provider.luggageSpaceError, isNull);

      provider.setLuggageSpace('  no  ');
      expect(provider.normalizedLuggageSpace, 'no');
      expect(provider.luggageSpaceError, isNull);

      for (final invalidLuggage in ['maybe', '1', '']) {
        provider.setLuggageSpace(invalidLuggage);
        expect(provider.normalizedLuggageSpace, isNull);
        expect(provider.luggageSpaceError, isNotNull);
      }
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      provider.setAcFacilityType('Dual Chiller');

      // 5. Payload uses integer types & normalized luggage_space; does not invent vehicle_type_id
      final customPayload = provider.buildSaveDetailsPayload(
        vehicleName: 'Force Traveller',
        regNumber: 'TN 38 AB 4567',
      );
      expect(customPayload, isNotNull);
      expect(customPayload!['vehicle_type_id'], isNull);
      expect(customPayload['vehicle_name'], 'Force Traveller');
      expect(customPayload['reg_number'], 'TN 38 AB 4567');
      expect(customPayload['seating_capacity'], 24);
      expect(customPayload['seating_capacity'], isA<int>());
      expect(customPayload['mfg_year'], 2023);
      expect(customPayload['mfg_year'], isA<int>());
      expect(customPayload['luggage_space'], 'yes');

      // When backend map is provided for presets, preset ID resolves; custom stays null
      const mockBackendMap = {'Luxury Bus': 1, 'Traveler': 2};
      provider.setVehicleType('Traveler');
      final presetPayload = provider.buildSaveDetailsPayload(
        vehicleName: 'Eicher Starline',
        regNumber: 'TN 38 CD 1122',
        vehicleTypeIds: mockBackendMap,
      );
      expect(presetPayload?['vehicle_type_id'], 2);

      provider.setVehicleType('Custom Coach');
      final unmappedPayload = provider.buildSaveDetailsPayload(
        vehicleName: 'Custom Coach',
        regNumber: 'TN 38 CD 1122',
        vehicleTypeIds: mockBackendMap,
      );
      expect(unmappedPayload?['vehicle_type_id'], isNull);
    },
  );

  test(
    'IndianVehicleRegNumberFormatter & SeatingCapacitySeatsFormatter handle all formats, cursor positions, and validation rules',
    () {
      const regFormatter = IndianVehicleRegNumberFormatter();
      const seatsFormatter = SeatingCapacitySeatsFormatter();

      // Valid formats (1/2 RTO digits, 1/2/3 series letters, 1..4 reg digits)
      for (final valid in [
        'TN 38 AB 4567',
        'TN 37 A 4567',
        'TN 01 ABC 1234',
        'KA 05 AB 1234',
        'KL 07 A 1234',
        'TN 7 A 1',
        'DL 1 C 123',
      ]) {
        expect(
          FormValidationHelper.isValidIndianVehicleRegNumber(valid),
          isTrue,
          reason: '$valid should be valid',
        );
      }

      // Invalid formats
      for (final invalid in [
        '',
        'TN 38 ABCD 4567',
        'TN 38 123 4567',
        '1234567890',
        'TN 38 AB',
        'TN 38 AB 45678',
      ]) {
        expect(
          FormValidationHelper.isValidIndianVehicleRegNumber(invalid),
          isFalse,
          reason: '$invalid should be invalid',
        );
      }

      // Middle-of-string cursor preservation for reg formatter: 'TN 38 A|B 4567' -> insert 'c' -> 'TN 38 AC|B 4567'
      final regEdited = regFormatter.formatEditUpdate(
        const TextEditingValue(
          text: 'TN 38 AB 4567',
          selection: TextSelection.collapsed(offset: 7),
        ),
        const TextEditingValue(
          text: 'TN 38 AcB 4567',
          selection: TextSelection.collapsed(offset: 8),
        ),
      );
      expect(regEdited.text, 'TN 38 ACB 4567');
      expect(regEdited.selection.extentOffset, 8);

      // Seating formatter: numeric -> '49 Seats', duplicate prevented, backspace from end works
      final seatsTyped = seatsFormatter.formatEditUpdate(
        const TextEditingValue(text: '', selection: TextSelection.collapsed(offset: 0)),
        const TextEditingValue(text: '49', selection: TextSelection.collapsed(offset: 2)),
      );
      expect(seatsTyped.text, '49 Seats');
      expect(seatsTyped.selection.extentOffset, 2);

      final noDuplicate = seatsFormatter.formatEditUpdate(
        seatsTyped,
        const TextEditingValue(
          text: '49 Seats Seats',
          selection: TextSelection.collapsed(offset: 14),
        ),
      );
      expect(noDuplicate.text, '49 Seats');

      final backspaced = seatsFormatter.formatEditUpdate(
        const TextEditingValue(
          text: '49 Seats',
          selection: TextSelection.collapsed(offset: 8),
        ),
        const TextEditingValue(
          text: '49 Seat',
          selection: TextSelection.collapsed(offset: 7),
        ),
      );
      expect(backspaced.text, '4 Seats');
      expect(backspaced.selection.extentOffset, 1);
    },
  );

  test(
    'Unified Owner-to-Traveller vehicle category mapping handles presets and legacy values',
    () {
      expect(
        OwnerVehicleListingProvider.vehicleTypeOptions,
        equals(const ['Luxury Bus', 'Traveler', 'Coach Van', 'Urbania']),
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Luxury Bus',
        ),
        TravellerHomeProvider.categoryBus,
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Traveler',
        ),
        TravellerHomeProvider.categoryTempoTraveller,
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Coach Van',
        ),
        TravellerHomeProvider.categoryVan,
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Urbania',
        ),
        TravellerHomeProvider.categoryUrbania,
      );
      // Backward compatibility for legacy records
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Mini Bus',
        ),
        TravellerHomeProvider.categoryBus,
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Tempo Traveller',
        ),
        TravellerHomeProvider.categoryTempoTraveller,
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Van',
        ),
        TravellerHomeProvider.categoryVan,
      );

      final ownerProvider = OwnerVehicleListingProvider();
      addTearDown(ownerProvider.dispose);
      ownerProvider.setVehicleType('Coach Van');
      expect(
        ownerProvider.mappedTravellerCategory,
        TravellerHomeProvider.categoryVan,
      );
      expect(ownerProvider.isPresetVehicleType, isTrue);
    },
  );

  test(
    'OwnerVehicleListingProvider validates Fuel Type, Seating Configuration, Seating Layout, conditional AC Facility Type, and Other custom values',
    () {
      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      expect(
        OwnerVehicleListingProvider.fuelTypeOptions,
        equals(const ['Diesel', 'Petrol', 'CNG', 'Electric', 'Other']),
      );
      expect(
        OwnerVehicleListingProvider.seatingConfigurationOptions,
        equals(const ['Seater', 'Sleeper', 'Semi-Sleeper', 'Other']),
      );
      expect(
        OwnerVehicleListingProvider.seatingLayoutOptions,
        equals(const ['2+2', '2+1', '3+2']),
      );
      expect(
        OwnerVehicleListingProvider.acFacilityTypeOptions,
        equals(const ['Single Chiller', 'Dual Chiller', 'Other']),
      );

      provider.setVehicleType('Luxury Bus');
      provider.setSeatingCapacity('40 Seats');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('Yes');

      // AC is unselected initially so AC Facility Type is hidden & not required in Step 1
      expect(provider.hasAcAmenitySelected, isFalse);
      expect(provider.shouldShowAcFacilityTypeInStep1, isFalse);
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Volvo Coach',
          regNumber: 'TN 38 AB 1234',
        ),
        isFalse,
      );
      expect(provider.step1InvalidFields, {
        'fuel_type',
        'seating_configuration',
        'seating_layout',
      });

      // Invalid AC selection in confirmAcFacilitySelection fails and keeps AC unselected
      expect(
        provider.confirmAcFacilitySelection(facilityType: ''),
        isNotNull,
      );
      expect(
        provider.confirmAcFacilitySelection(
          facilityType: 'Other',
          customFacilityType: '   ',
        ),
        isNotNull,
      );
      expect(provider.hasAcAmenitySelected, isFalse);

      // Selecting Other without custom text in Step 1 fails validation once AC is enabled
      provider.setFuelType('Other');
      provider.setSeatingConfiguration('Other');
      provider.setSeatingLayout('2+2');
      provider.confirmAcFacilitySelection(
        facilityType: 'Other',
        customFacilityType: 'Roof Split AC',
      );
      expect(provider.hasAcAmenitySelected, isTrue);
      expect(provider.shouldShowAcFacilityTypeInStep1, isTrue);
      provider.setCustomAcFacilityType('');
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Volvo Coach',
          regNumber: 'TN 38 AB 1234',
        ),
        isFalse,
      );
      expect(provider.step1InvalidFields, {
        'custom_fuel_type',
        'custom_seating_configuration',
        'custom_ac_facility_type',
      });
      // Step 2 also blocks progression if AC is selected without a valid facility type
      expect(provider.validateStep2OnSubmit(), isFalse);
      expect(provider.step2InvalidFields, contains('ac_facility_type'));

      // Entering custom values passes & does NOT mutate dropdown option lists
      provider.setCustomFuelType('Bio-Diesel');
      provider.setCustomSeatingConfiguration('Lounge Chair');
      provider.confirmAcFacilitySelection(
        facilityType: 'Other',
        customFacilityType: 'Roof Split AC',
      );
      expect(
        OwnerVehicleListingProvider.fuelTypeOptions.contains('Bio-Diesel'),
        isFalse,
      );
      expect(provider.resolvedFuelType, 'Bio-Diesel');
      expect(provider.resolvedSeatingConfiguration, 'Lounge Chair');
      expect(provider.resolvedAcFacilityType, 'Roof Split AC');
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Volvo Coach',
          regNumber: 'TN 38 AB 1234',
        ),
        isTrue,
      );

      // Switching from Other back to predefined clears custom values cleanly
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setAcFacilityType('Dual Chiller');
      expect(provider.customFuelType, isEmpty);
      expect(provider.customSeatingConfiguration, isEmpty);
      expect(provider.customAcFacilityType, isEmpty);
      expect(provider.resolvedFuelType, 'Diesel');
      expect(provider.resolvedSeatingConfiguration, 'Seater');
      expect(provider.resolvedAcFacilityType, 'Dual Chiller');

      // Deselecting AC preserves AC value internally, omits resolved/preview/submission
      // AC value while hidden, and does not fail validation when AC is unselected
      provider.toggleAmenity('AC');
      expect(provider.hasAcAmenitySelected, isFalse);
      expect(provider.shouldShowAcFacilityTypeInStep1, isFalse);
      expect(provider.acFacilityType, 'Dual Chiller');
      expect(provider.resolvedAcFacilityType, isEmpty);
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Volvo Coach',
          regNumber: 'TN 38 AB 1234',
        ),
        isTrue,
      );

      final previewWithoutAc = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Volvo Coach',
        regNumber: 'TN 38 AB 1234',
      );
      expect(previewWithoutAc.fuelType, 'Diesel');
      expect(previewWithoutAc.sleeperType, 'Seater');
      expect(previewWithoutAc.seatingLayout, '2+2');
      expect(previewWithoutAc.acFacilityType, isNull);

      provider.toggleConfirmedAccuracy();
      for (final docKey in ['rc', 'insurance', 'fitness']) {
        provider.validateAndUploadDocument(
          docKey: docKey,
          fileNameOrPath: '$docKey.pdf',
          fileSizeBytes: 1024,
        );
      }
      final payloadWithoutAc = provider.buildSubmitReviewPayload(
        vehicleName: 'Volvo Coach',
        regNumber: 'TN 38 AB 1234',
      );
      expect(payloadWithoutAc, isNotNull);
      expect(payloadWithoutAc!['amenities'] as List, isNot(contains('AC')));

      // Re-confirming AC restores AC Facility Type without data loss
      provider.confirmAcFacilitySelection(facilityType: 'Dual Chiller');
      expect(provider.hasAcAmenitySelected, isTrue);
      expect(provider.shouldShowAcFacilityTypeInStep1, isTrue);
      expect(provider.resolvedAcFacilityType, 'Dual Chiller');
      final previewWithAc = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Volvo Coach',
        regNumber: 'TN 38 AB 1234',
      );
      expect(previewWithAc.acFacilityType, 'Dual Chiller');
    },
  );

  test(
    'OwnerVehicleListingProvider enforces 11 canonical amenities, 5 extra amenities, case-insensitive deduplication, and Luggage/Others exclusion',
    () {
      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      expect(
        OwnerVehicleListingProvider.amenityOptions,
        const [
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
        ],
      );
      expect(
        OwnerVehicleListingProvider.extraAmenityOptions,
        const [
          'GPS Tracker',
          'First Aid Box',
          'Water Bottle Holder',
          'Reading Light',
          'Fire Extinguisher',
        ],
      );

      provider.setVehicleType('Luxury Bus');
      provider.setSeatingCapacity('45');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');

      // Reject legacy sentinels and deduplicate case variants cleanly
      provider.setSelectedAmenities([
        'ac',
        'RECLINING',
        'gps tracker',
        'GPS TRACKER',
        'first aid box',
        'water bottle holder',
        'reading light',
        'fire extinguisher',
        'Others',
        'Luggage',
        'luggage space',
        '  ',
      ]);
      expect(provider.selectedAmenities, contains('AC'));
      expect(provider.selectedAmenities, contains('Reclining'));
      expect(provider.selectedAmenities, contains('GPS Tracker'));
      expect(provider.selectedAmenities, contains('First Aid Box'));
      expect(provider.selectedAmenities, contains('Water Bottle Holder'));
      expect(provider.selectedAmenities, contains('Reading Light'));
      expect(provider.selectedAmenities, contains('Fire Extinguisher'));
      expect(provider.selectedAmenities, isNot(contains('Others')));
      expect(provider.selectedAmenities, isNot(contains('Luggage')));
      expect(provider.selectedAmenities.length, 7);

      // Toggling with lowercase targets the canonical amenity rather than adding a duplicate
      provider.toggleAmenity('wi-fi');
      expect(provider.selectedAmenities, contains('Wi-Fi'));
      expect(provider.selectedAmenities, isNot(contains('wi-fi')));
      provider.toggleAmenity('Wi-Fi');
      expect(provider.selectedAmenities, isNot(contains('Wi-Fi')));

      // Legacy Others / Luggage remain blocked on toggleAmenity as well
      provider.toggleAmenity('Others');
      provider.toggleAmenity('Luggage');
      expect(provider.selectedAmenities, isNot(contains('Others')));
      expect(provider.selectedAmenities, isNot(contains('Luggage')));

      final preview = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Volvo 9600',
        regNumber: 'TN 38 AB 1234',
      );
      expect(preview.hasAcAmenity, isTrue);
      expect(preview.luggageSpace, 'Yes');
      expect(preview.otherAmenities, OwnerVehicleListingProvider.extraAmenityOptions);
      expect(
        preview.displayAmenities,
        const [
          'AC',
          'Reclining',
          'GPS Tracker',
          'First Aid Box',
          'Water Bottle Holder',
          'Reading Light',
          'Fire Extinguisher',
        ],
      );

      // Direct OwnerListingPreviewData.displayAmenities filters sentinel/duplicate items
      const dirtyPreview = OwnerListingPreviewData(
        vehicleType: 'Luxury Bus',
        vehicleName: 'Test Bus',
        regNumber: 'TN 01 AA 1111',
        seatingCapacity: 40,
        mfgYearText: '2024',
        selectedAmenities: ['AC', 'Others', 'Luggage', 'Music', 'music'],
        otherAmenities: ['GPS Tracker', 'gps tracker', 'Others', 'Luggage'],
      );
      expect(
        dirtyPreview.displayAmenities,
        const ['AC', 'Music', 'GPS Tracker'],
      );
    },
  );
}
