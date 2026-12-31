import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/data/demo_vehicle_data.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';

void main() {
  test(
    'CustomerVehicleModel constructs cleanly from maps and OwnerListingPreviewData without fabricating missing fields',
    () {
      // 1. Direct & fromMap construction with deduplication and photo ordering
      final fromMap = CustomerVehicleModel.fromMap({
        'vehicle_id': 'veh_custom_01',
        'title': '  BharatBenz Glider  ',
        'ownerVehicleType': 'Luxury Bus',
        'category': 'Bus',
        'regNumber': 'TN 38 XY 1020',
        'seatingCapacity': 45,
        'mfgYear': 2024,
        'luggageSpace': 'Yes',
        'fuelType': 'Diesel',
        'seatingConfiguration': 'Sleeper',
        'seatingLayout': '2+1',
        'hasAc': true,
        'acFacilityType': 'Dual Chiller',
        'amenities': ['AC', 'Reclining', 'AC', 'Music', '  ', 'Wi-Fi'],
        'exteriorPhoto': 'Assets/traveller_module/images/bus_example_1.png',
        'interiorPhoto': 'Assets/traveller_module/images/bus_example_2.png',
        'additionalPhotos': ['/tmp/side.png', '/tmp/back.png'],
        'serviceAreas': ['Coimbatore', 'Ooty', 'coimbatore'],
        'tripTypes': ['One Way', 'Outstation', 'one way'],
        'rating': '4.9',
      });

      expect(fromMap.vehicleName, 'BharatBenz Glider');
      expect(fromMap.vehicleType, 'Luxury Bus');
      expect(fromMap.category, 'Bus');
      expect(fromMap.regNumber, 'TN 38 XY 1020');
      expect(fromMap.seatingCapacity, 45);
      expect(fromMap.mfgYear, 2024);
      expect(fromMap.luggageSpace, 'Yes');
      expect(fromMap.fuelType, 'Diesel');
      expect(fromMap.seatingConfiguration, 'Sleeper');
      expect(fromMap.seatingLayout, '2+1');
      expect(fromMap.effectiveHasAc, isTrue);
      expect(fromMap.acFacilityType, 'Dual Chiller');
      expect(fromMap.amenities, equals(const ['AC', 'Reclining', 'Music', 'Wi-Fi']));
      expect(
        fromMap.allPhotos,
        equals(const [
          'Assets/traveller_module/images/bus_example_1.png',
          'Assets/traveller_module/images/bus_example_2.png',
          '/tmp/side.png',
          '/tmp/back.png',
        ]),
      );
      expect(fromMap.serviceAreas, equals(const ['Coimbatore', 'Ooty']));
      expect(fromMap.tripTypes, equals(const ['One Way', 'Outstation']));
      expect(
        CustomerVehicleModel.photoSourceType(fromMap.allPhotos[0]),
        CustomerVehiclePhotoSourceType.asset,
      );
      expect(
        CustomerVehicleModel.photoSourceType(fromMap.allPhotos[2]),
        CustomerVehiclePhotoSourceType.file,
      );
      expect(
        CustomerVehicleModel.photoSourceType('https://cdn.truebus.in/v1.jpg'),
        CustomerVehiclePhotoSourceType.network,
      );

      // 2. OwnerListingPreviewData -> CustomerVehicleModel mapping preserves Step 1 & Step 2
      final ownerProvider = OwnerVehicleListingProvider();
      addTearDown(ownerProvider.dispose);
      ownerProvider.setVehicleCategory('Tempo Traveller');
      ownerProvider.setSeatingCapacity('17');
      ownerProvider.setAcType('AC');
      ownerProvider.setMfgYear('2023');
      ownerProvider.setFuelType('Electric');
      ownerProvider.setSeatingLayout('2+1 Recliner');
      ownerProvider.setPricePerKm('24');
      ownerProvider.setBaseCity('Madurai');
      ownerProvider.setState('Tamil Nadu');
      ownerProvider.toggleAmenity('LED TV Audio');
      ownerProvider.toggleAmenity('GPS Tracking');
      ownerProvider.toggleAmenity('Water Bottles');
      ownerProvider.toggleAmenity('Luggage Space');
      ownerProvider.setCoverPhoto('/tmp/cover_main.png');
      ownerProvider.addGalleryPhoto('/tmp/custom_z_extra.png', label: 'Gallery 1');

      final preview = OwnerListingPreviewData.fromListingState(
        ownerProvider,
        vehicleName: 'Force Traveler EV',
        regNumber: 'TN 58 AB 9900',
      );
      final customerFromOwner = CustomerVehicleModel.fromOwnerPreview(preview);

      expect(customerFromOwner.vehicleName, 'Force Traveler EV');
      expect(customerFromOwner.vehicleType, 'Tempo Traveller');
      expect(customerFromOwner.category, 'Tempo Traveller');
      expect(customerFromOwner.seatingCapacity, 17);
      expect(customerFromOwner.mfgYear, 2023);
      expect(customerFromOwner.luggageSpace, 'Yes');
      expect(customerFromOwner.fuelType, 'Electric');
      expect(customerFromOwner.seatingLayout, '2+1 Recliner');
      expect(customerFromOwner.effectiveHasAc, isTrue);
      expect(
        customerFromOwner.amenities,
        containsAll(const [
          'LED TV Audio',
          'Water Bottles',
          'Luggage Space',
          'GPS Tracking',
        ]),
      );
      expect(customerFromOwner.exteriorPhoto, '/tmp/cover_main.png');
      expect(customerFromOwner.additionalPhotos, ['/tmp/custom_z_extra.png']);
      expect(customerFromOwner.serviceAreas, ['Madurai']);
      expect(customerFromOwner.priceText, '₹24/km');

      // 3. DemoVehicleData typed models leave missing fields null without fabrication
      final demoModels = DemoVehicleData.vanAndUrbaniaModels;
      expect(demoModels.length, 4);
      expect(demoModels.first.fuelType, isNull);
      expect(demoModels.first.mfgYear, isNull);
      expect(demoModels.first.serviceAreas, isEmpty);
      expect(demoModels.first.tripTypes, isEmpty);
      expect(demoModels.first.allPhotos.length, 1);
    },
  );

  test(
    'Topic 1.3 Specification mapping normalizes registration uppercase & luggage space, isolates AC availability vs AC Facility Type, handles empty specs, and keeps Suitable For empty',
    () {
      final ownerProvider = OwnerVehicleListingProvider();
      addTearDown(ownerProvider.dispose);

      ownerProvider.setVehicleCategory('Tourist Bus');
      ownerProvider.setSeatingCapacity('44');
      ownerProvider.setMfgYear('2024');
      ownerProvider.setFuelType('CNG');
      ownerProvider.setSeatingLayout('2+1 Recliner');
      ownerProvider.setAcType('AC');
      ownerProvider.setPricePerKm('25');
      ownerProvider.setBaseCity('Coimbatore');
      ownerProvider.toggleAmenity('Luggage Space');
      ownerProvider.toggleAmenity('USB Ports');

      // Step navigation retention across 1 -> 2 -> 3 -> 1
      ownerProvider.setCurrentStep(2);
      ownerProvider.setCurrentStep(3);
      ownerProvider.setCurrentStep(1);

      final previewAcOn = OwnerListingPreviewData.fromListingState(
        ownerProvider,
        vehicleName: 'BharatBenz Touring',
        regNumber: 'tn 38 xy 4567',
      );
      expect(previewAcOn.regNumber, 'TN 38 XY 4567');
      expect(previewAcOn.selectedAmenities, contains('Luggage Space'));
      expect(previewAcOn.mfgYear, 2024);
      expect(previewAcOn.fuelType, 'CNG');
      expect(previewAcOn.seatingLayout, '2+1 Recliner');
      expect(previewAcOn.hasAcAmenity, isTrue);
      expect(previewAcOn.acType, 'AC');
      expect(previewAcOn.suitableFor, isNull);

      final customerAcOn = CustomerVehicleModel.fromOwnerPreview(previewAcOn);
      expect(customerAcOn.regNumber, 'TN 38 XY 4567');
      expect(customerAcOn.luggageSpace, 'Yes');
      expect(customerAcOn.mfgYear, 2024);
      expect(customerAcOn.fuelType, 'CNG');
      expect(customerAcOn.seatingLayout, '2+1 Recliner');
      expect(customerAcOn.effectiveHasAc, isTrue);
      expect(customerAcOn.suitableFor, isEmpty);

      // Switching AC Type to Non-AC & removing Luggage Space preserves other specifications
      ownerProvider.setAcType('Non-AC');
      ownerProvider.toggleAmenity('Luggage Space');
      final previewAcOff = OwnerListingPreviewData.fromListingState(
        ownerProvider,
        vehicleName: 'BharatBenz Touring',
        regNumber: 'tn 38 xy 4567',
      );
      expect(previewAcOff.hasAcAmenity, isFalse);
      expect(previewAcOff.acType, 'Non-AC');
      expect(previewAcOff.luggageSpace, isNull);
      expect(previewAcOff.seatingLayout, '2+1 Recliner');
      expect(previewAcOff.fuelType, 'CNG');

      final customerAcOff = CustomerVehicleModel.fromOwnerPreview(previewAcOff);
      expect(customerAcOff.effectiveHasAc, isFalse);
      expect(customerAcOff.acFacilityType, isNull);
      expect(customerAcOff.seatingLayout, '2+1 Recliner');
      expect(customerAcOff.fuelType, 'CNG');

      // Map normalization for lowercase reg_number and luggage_space + stale AC suppression
      final normalizedMap = CustomerVehicleModel.fromMap({
        'title': 'Scania Intercity',
        'reg_number': 'ka 01 ab 1234',
        'luggage_space': '  no ',
        'has_ac': false,
        'ac_facility_type': 'Single Chiller',
        'mfg_year': '2022',
      });
      expect(normalizedMap.regNumber, 'KA 01 AB 1234');
      expect(normalizedMap.luggageSpace, 'No');
      expect(normalizedMap.effectiveHasAc, isFalse);
      expect(normalizedMap.mfgYear, 2022);
      expect(normalizedMap.suitableFor, isEmpty);

      // Missing specification values do not fabricate defaults
      final emptyMap = CustomerVehicleModel.fromMap({'title': 'Plain Bus'});
      expect(emptyMap.regNumber, isNull);
      expect(emptyMap.mfgYear, isNull);
      expect(emptyMap.luggageSpace, isNull);
      expect(emptyMap.fuelType, isNull);
      expect(emptyMap.seatingConfiguration, isNull);
      expect(emptyMap.seatingLayout, isNull);
      expect(emptyMap.effectiveHasAc, isNull);
      expect(emptyMap.acFacilityType, isNull);
      expect(emptyMap.suitableFor, isEmpty);
      expect(emptyMap.isDocumentsVerified, isFalse);
    },
  );

  test(
    'CustomerVehicleModel strips all Owner private verification documents and defaults verification to admin-pending false',
    () {
      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      provider.setVehicleCategory('Tourist Bus');
      provider.setSeatingCapacity('45');
      provider.setMfgYear('2024');
      provider.setFuelType('Diesel (BS-VI)');
      provider.setSeatingLayout('2+1 Recliner');
      provider.setAcType('AC');
      provider.setPricePerKm('30');
      provider.setBaseCity('Coimbatore');

      expect(
        provider.validateAndUploadDocument(
          docKey: 'rc',
          fileNameOrPath: '/private/owner_secret_rc_tn38.pdf',
          filePath: '/private/owner_secret_rc_tn38.pdf',
          fileSizeBytes: 2048,
        ),
        isNull,
      );
      expect(
        provider.validateAndUploadDocument(
          docKey: 'permit',
          fileNameOrPath: '/private/owner_secret_permit.png',
          filePath: '/private/owner_secret_permit.png',
          fileSizeBytes: 4096,
        ),
        isNull,
      );
      expect(
        provider.validateAndUploadDocument(
          docKey: 'fitness',
          fileNameOrPath: '/private/owner_secret_fitness.jpg',
          filePath: '/private/owner_secret_fitness.jpg',
          fileSizeBytes: 4096,
        ),
        isNull,
      );

      final preview = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Volvo Privacy Coach',
        regNumber: 'TN 38 XY 7788',
      );
      expect(preview.documents['rc']?.isUploaded, isTrue);

      final customerModel = CustomerVehicleModel.fromOwnerPreview(preview);
      expect(customerModel.vehicleName, 'Volvo Privacy Coach');
      expect(customerModel.fuelType, 'Diesel (BS-VI)');
      expect(customerModel.seatingLayout, '2+1 Recliner');
      expect(customerModel.effectiveHasAc, isTrue);
      expect(customerModel.serviceAreas, contains('Coimbatore'));
      // Admin verification is strictly backend/admin-controlled, never auto-true from Owner uploads
      expect(customerModel.isDocumentsVerified, isFalse);

      // Admin-verified backend payload maps isDocumentsVerified = true (never Demo)
      final verifiedMap = CustomerVehicleModel.fromMap({
        'title': 'Admin Approved Coach',
        'verification_status': 'verified',
      });
      expect(verifiedMap.isDocumentsVerified, isTrue);

      final demoVerifiedAttempt = CustomerVehicleModel.fromMap({
        'title': 'Demo Guarded',
        'isDemo': true,
        'isDocumentsVerified': true,
      });
      expect(demoVerifiedAttempt.isDocumentsVerified, isFalse);
    },
  );

  test(
    'CustomerVehicleModel toMap, copyWith, custom AC Facility Type backend resolution, and completeness invariants round-trip cleanly',
    () {
      // Backend map with acFacilityType: 'Other' + customAcFacilityType
      final backendOtherAc = CustomerVehicleModel.fromMap({
        'vehicle_id': 'backend_custom_ac_01',
        'title': 'BharatBenz Custom Climate',
        'ownerVehicleType': 'Luxury Bus',
        'category': 'Bus',
        'reg_number': 'tn 38 bk 9090',
        'seating_capacity': 40,
        'mfg_year': 2025,
        'luggage_space': 'Yes',
        'fuel_type': 'Diesel',
        'seating_configuration': 'Seater',
        'seating_layout': '2+2',
        'has_ac': true,
        'ac_facility_type': 'Other',
        'custom_ac_facility_type': 'Roof Mounted Dual Unit',
        'amenities': ['AC', 'Wi-Fi', 'TV', 'Music'],
        'exterior_photo': 'Assets/traveller_module/images/bus_example_1.png',
        'interior_photo': 'Assets/traveller_module/images/bus_example_2.png',
        'service_areas': ['Coimbatore', 'Salem'],
        'trip_types': ['One Way', 'Round Trip'],
        'status': 'approved',
        'is_documents_verified': true,
        'rc_verified': true,
        'insurance_verified': true,
        'fitness_verified': true,
      });

      expect(backendOtherAc.acFacilityType, 'Roof Mounted Dual Unit');
      expect(backendOtherAc.luggageSpace, 'Yes');
      expect(backendOtherAc.amenities, equals(const ['AC', 'Wi-Fi', 'TV', 'Music']));
      expect(backendOtherAc.isVerifiedListing, isTrue);

      // toMap() -> fromMap() round-trip preserves all public fields & omits private document paths
      final serialized = backendOtherAc.toMap();
      expect(serialized.containsKey('documents'), isFalse);
      expect(serialized.containsKey('rc'), isFalse);
      final roundTripped = CustomerVehicleModel.fromMap(serialized);
      expect(roundTripped.vehicleName, backendOtherAc.vehicleName);
      expect(roundTripped.acFacilityType, 'Roof Mounted Dual Unit');
      expect(roundTripped.luggageSpace, 'Yes');
      expect(roundTripped.amenities, backendOtherAc.amenities);
      expect(roundTripped.isVerifiedListing, isTrue);

      // copyWith() preserves invariants & disables verified status if mandatory fields become incomplete
      final acOffCopy = roundTripped.copyWith(hasAc: false, amenities: const ['TV', 'Music']);
      expect(acOffCopy.effectiveHasAc, isFalse);
      expect(acOffCopy.amenities, equals(const ['TV', 'Music']));
      expect(acOffCopy.luggageSpace, 'Yes');

      final incompleteCopy = roundTripped.copyWith(serviceAreas: const []);
      expect(incompleteCopy.hasCompleteMandatoryInfo, isFalse);
      expect(incompleteCopy.isVerifiedListing, isFalse);

      // Backend map sending unresolved acFacilityType: 'Other' without custom value is incomplete for verified listing
      final unresolvedOtherAc = CustomerVehicleModel.fromMap({
        ...serialized,
        'acFacilityType': 'Other',
      });
      expect(unresolvedOtherAc.hasCompleteMandatoryInfo, isFalse);
      expect(unresolvedOtherAc.isVerifiedListing, isFalse);
    },
  );

  test(
    'CustomerVehicleModel resolves displayDescription cleanly for actual, null, empty, and whitespace-only descriptions without mutating stored data',
    () {
      const String expectedFallback =
          'A comfortable and reliable travel option for your journey, with suitable facilities to make your trip convenient.';
      expect(CustomerVehicleModel.fallbackDescription, expectedFallback);

      final actualModel = CustomerVehicleModel(
        vehicleName: 'Actual Desc Coach',
        description: '  Executive AC highway coach with extra legroom.  ',
      );
      expect(
        actualModel.description,
        'Executive AC highway coach with extra legroom.',
      );
      expect(
        actualModel.displayDescription,
        'Executive AC highway coach with extra legroom.',
      );
      expect(
        CustomerVehicleModel.resolveDisplayDescription(
          '  Executive AC highway coach with extra legroom.  ',
        ),
        'Executive AC highway coach with extra legroom.',
      );

      final nullModel = CustomerVehicleModel(
        vehicleName: 'Null Desc Coach',
        description: null,
      );
      expect(nullModel.description, isNull);
      expect(nullModel.toMap().containsKey('description'), isFalse);
      expect(nullModel.displayDescription, expectedFallback);
      expect(CustomerVehicleModel.resolveDisplayDescription(null), expectedFallback);

      final emptyModel = CustomerVehicleModel(
        vehicleName: 'Empty Desc Coach',
        description: '',
      );
      expect(emptyModel.description, isNull);
      expect(emptyModel.toMap().containsKey('description'), isFalse);
      expect(emptyModel.displayDescription, expectedFallback);
      expect(CustomerVehicleModel.resolveDisplayDescription(''), expectedFallback);

      final whitespaceModel = CustomerVehicleModel(
        vehicleName: 'Whitespace Desc Coach',
        description: '   \n\t  ',
      );
      expect(whitespaceModel.description, isNull);
      expect(whitespaceModel.toMap().containsKey('description'), isFalse);
      expect(whitespaceModel.displayDescription, expectedFallback);
      expect(
        CustomerVehicleModel.resolveDisplayDescription('   \n\t  '),
        expectedFallback,
      );
    },
  );
}
