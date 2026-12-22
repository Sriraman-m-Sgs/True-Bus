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
      ownerProvider.setVehicleType('Traveler');
      ownerProvider.setSeatingCapacity('17');
      ownerProvider.setMfgYear('2023');
      ownerProvider.setLuggageSpace('Yes');
      ownerProvider.setFuelType('Electric');
      ownerProvider.setSeatingConfiguration('Semi-Sleeper');
      ownerProvider.setSeatingLayout('2+1');
      ownerProvider.confirmAcFacilitySelection(facilityType: 'Single Chiller');
      // 'Reclining' is pre-selected by default on OwnerVehicleListingProvider.
      ownerProvider.toggleAmenity('TV');
      ownerProvider.toggleAmenity('GPS Tracker');
      ownerProvider.toggleAmenity('Water Bottle Holder');
      ownerProvider.addAdditionalPhoto('/tmp/custom_z_extra.png', label: 'Side View');
      ownerProvider.addServiceDistrict('Madurai');

      final preview = OwnerListingPreviewData.fromListingState(
        ownerProvider,
        vehicleName: 'Force Traveler EV',
        regNumber: 'TN 58 AB 9900',
      );
      final customerFromOwner = CustomerVehicleModel.fromOwnerPreview(preview);

      expect(customerFromOwner.vehicleName, 'Force Traveler EV');
      expect(customerFromOwner.vehicleType, 'Traveler');
      expect(customerFromOwner.category, 'Tempo Traveller');
      expect(customerFromOwner.seatingCapacity, 17);
      expect(customerFromOwner.mfgYear, 2023);
      expect(customerFromOwner.luggageSpace, 'Yes');
      expect(customerFromOwner.fuelType, 'Electric');
      expect(customerFromOwner.seatingConfiguration, 'Semi-Sleeper');
      expect(customerFromOwner.seatingLayout, '2+1');
      expect(customerFromOwner.effectiveHasAc, isTrue);
      expect(customerFromOwner.acFacilityType, 'Single Chiller');
      expect(
        customerFromOwner.amenities,
        containsAll(const [
          'AC',
          'Reclining',
          'TV',
          'GPS Tracker',
          'Water Bottle Holder',
        ]),
      );
      expect(customerFromOwner.exteriorPhoto, isNotNull);
      expect(customerFromOwner.interiorPhoto, isNotNull);
      expect(customerFromOwner.additionalPhotos, ['/tmp/custom_z_extra.png']);
      expect(customerFromOwner.serviceAreas, containsAll(const ['Coimbatore', 'Ooty', 'Madurai']));
      expect(customerFromOwner.tripTypes, containsAll(const ['One Way', 'Round Trip', 'Outstation']));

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

      ownerProvider.setVehicleType('Luxury Bus');
      ownerProvider.setSeatingCapacity('44 Seats');
      ownerProvider.setMfgYear('2024');
      ownerProvider.setLuggageSpace('  yEs ');
      ownerProvider.setFuelType('Other');
      ownerProvider.setCustomFuelType('Bio-CNG');
      ownerProvider.setSeatingConfiguration('Other');
      ownerProvider.setCustomSeatingConfiguration('Sleeper + Recline');
      ownerProvider.setSeatingLayout('2+1');
      ownerProvider.confirmAcFacilitySelection(facilityType: 'Dual Chiller');
      ownerProvider.toggleAmenity('Charging');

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
      expect(previewAcOn.luggageSpace, 'Yes');
      expect(previewAcOn.mfgYear, 2024);
      expect(previewAcOn.fuelType, 'Bio-CNG');
      expect(previewAcOn.sleeperType, 'Sleeper + Recline');
      expect(previewAcOn.seatingLayout, '2+1');
      expect(previewAcOn.hasAcAmenity, isTrue);
      expect(previewAcOn.acFacilityType, 'Dual Chiller');
      expect(previewAcOn.suitableFor, isNull);

      final customerAcOn = CustomerVehicleModel.fromOwnerPreview(previewAcOn);
      expect(customerAcOn.regNumber, 'TN 38 XY 4567');
      expect(customerAcOn.luggageSpace, 'Yes');
      expect(customerAcOn.mfgYear, 2024);
      expect(customerAcOn.fuelType, 'Bio-CNG');
      expect(customerAcOn.seatingConfiguration, 'Sleeper + Recline');
      expect(customerAcOn.seatingLayout, '2+1');
      expect(customerAcOn.effectiveHasAc, isTrue);
      expect(customerAcOn.acFacilityType, 'Dual Chiller');
      expect(customerAcOn.suitableFor, isEmpty);

      // Deselecting AC hides AC Facility Type while retaining all other specifications
      ownerProvider.toggleAmenity('AC');
      ownerProvider.setLuggageSpace('NO');
      final previewAcOff = OwnerListingPreviewData.fromListingState(
        ownerProvider,
        vehicleName: 'BharatBenz Touring',
        regNumber: 'tn 38 xy 4567',
      );
      expect(previewAcOff.hasAcAmenity, isFalse);
      expect(previewAcOff.acFacilityType, isNull);
      expect(previewAcOff.luggageSpace, 'No');
      expect(previewAcOff.seatingLayout, '2+1');
      expect(previewAcOff.fuelType, 'Bio-CNG');

      final customerAcOff = CustomerVehicleModel.fromOwnerPreview(previewAcOff);
      expect(customerAcOff.effectiveHasAc, isFalse);
      expect(customerAcOff.acFacilityType, isNull);
      expect(customerAcOff.luggageSpace, 'No');
      expect(customerAcOff.seatingConfiguration, 'Sleeper + Recline');
      expect(customerAcOff.seatingLayout, '2+1');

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
    },
  );
}
