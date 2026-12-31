import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/document_picker_service.dart';

void main() {
  test(
    'OwnerListingDropdownConfig exposes list_ids 899–904 with zero invented backend IDs and supports future API 2508 reconfiguration',
    () {
      addTearDown(OwnerListingDropdownConfig.resetToDefaults);

      expect(OwnerListingDropdownConfig.vehicleCategoryListId, 899);
      expect(OwnerListingDropdownConfig.acTypeListId, 900);
      expect(OwnerListingDropdownConfig.seatingLayoutListId, 901);
      expect(OwnerListingDropdownConfig.fuelTypeListId, 902);
      expect(OwnerListingDropdownConfig.amenitiesListId, 903);
      expect(OwnerListingDropdownConfig.listingStatusListId, 904);

      for (final list in [
        OwnerListingDropdownConfig.vehicleCategoryEntries,
        OwnerListingDropdownConfig.acTypeEntries,
        OwnerListingDropdownConfig.seatingLayoutEntries,
        OwnerListingDropdownConfig.fuelTypeEntries,
        OwnerListingDropdownConfig.amenityEntries,
        OwnerListingDropdownConfig.listingStatusEntries,
      ]) {
        for (final entry in list) {
          expect(entry.id, isNull);
        }
      }

      expect(OwnerListingDropdownConfig.vehicleCategoryOptions, [
        'Tourist Bus',
        'Tempo Traveller',
        'Mini Bus',
        'Luxury Van',
        'Sleeper Coach',
      ]);
      expect(OwnerListingDropdownConfig.acTypeOptions, ['AC', 'Non-AC']);
      expect(OwnerListingDropdownConfig.seatingLayoutOptions, [
        '2+2 Pushback',
        '2+1 Recliner',
        '1+1 Captain Chairs',
        'Sleeper + Seater',
        'Normal Seater',
      ]);
      expect(OwnerListingDropdownConfig.fuelTypeOptions, [
        'Diesel (BS-VI)',
        'Petrol',
        'CNG',
        'Electric',
      ]);
      expect(OwnerListingDropdownConfig.amenitiesOptions, [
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
      ]);
      expect(OwnerListingDropdownConfig.amenitiesOptions, isNot(contains('AC')));
      expect(
        OwnerListingDropdownConfig.listingStatusOptions,
        ['Active', 'Paused', 'Under Maintenance'],
      );
      expect(OwnerListingDropdownConfig.defaultListingStatus, 'Active');

      // Reconfiguring from future API 2508 updates provider options cleanly
      OwnerListingDropdownConfig.configure(
        vehicleCategories: const [
          OwnerListingDropdownOption(label: 'Executive Coach', id: '899_1'),
        ],
      );
      expect(OwnerVehicleListingProvider.vehicleCategoryOptions, [
        'Executive Coach',
      ]);
      expect(
        OwnerListingDropdownConfig.vehicleCategoryEntries.single.id,
        '899_1',
      );
    },
  );

  test(
    'New OwnerVehicleListingProvider starts clean with empty owner-entered data, Tamil Nadu default State, no asset photos, and Active listing status',
    () {
      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      expect(provider.currentStep, 1);
      expect(provider.vehicleCategory, '');
      expect(provider.seatingCapacity, '');
      expect(provider.acType, '');
      expect(provider.seatingLayout, '');
      expect(provider.fuelType, '');
      expect(provider.pricePerKm, '');
      expect(provider.baseCity, '');
      expect(provider.state, 'Tamil Nadu');
      expect(provider.mfgYear, '');
      expect(provider.vehicleDescription, '');
      expect(provider.listingStatus, 'Active');
      expect(provider.photos, isEmpty);
      expect(provider.coverPhoto, isNull);
      expect(provider.galleryPhotos, isEmpty);
      expect(provider.selectedAmenities, isEmpty);
      expect(provider.uploadedDocuments, isEmpty);
      expect(provider.confirmedAccuracy, isFalse);

      // Owner can edit or clear State, and resetListingForm restores Tamil Nadu + Active
      provider.setState('Kerala');
      expect(provider.state, 'Kerala');
      provider.setState('');
      expect(provider.state, '');
      provider.setListingStatus('Paused');
      provider.resetListingForm();
      expect(provider.state, 'Tamil Nadu');
      expect(provider.listingStatus, 'Active');
    },
  );

  test(
    'OwnerVehicleListingProvider validates required and optional Step 1 fields and builds local payload without fabricating IDs or sending Listing Status',
    () {
      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      final currentYear = DateTime.now().year;

      // Empty submission fails all 7 required Step 1 fields only
      expect(
        provider.validateStep1OnSubmit(vehicleName: '', regNumber: ''),
        isFalse,
      );
      expect(provider.step1InvalidFields, {
        'vehicle_name',
        'reg_number',
        'vehicle_category',
        'seating_capacity',
        'ac_type',
        'price_per_km',
        'base_city',
      });
      // Optional fields are NOT marked invalid when empty
      expect(
        provider.step1InvalidFields,
        isNot(contains('seating_layout')),
      );
      expect(provider.step1InvalidFields, isNot(contains('fuel_type')));
      expect(provider.step1InvalidFields, isNot(contains('state')));
      expect(provider.step1InvalidFields, isNot(contains('mfg_year')));
      expect(provider.step1InvalidFields, isNot(contains('description')));
      expect(provider.step1InvalidFields, isNot(contains('listing_status')));

      // Populate only the 7 mandatory fields -> Step 1 succeeds even with optional fields empty
      provider.setVehicleCategory('Tourist Bus');
      provider.setSeatingCapacity('45');
      provider.setAcType('AC');
      provider.setPricePerKm('24.5');
      provider.setBaseCity('Coimbatore');
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Volvo B11R',
          regNumber: 'TN 38 AB 4567',
        ),
        isTrue,
      );

      // Invalid non-empty Model Year fails validation; clearing or fixing passes
      provider.setMfgYear('2009');
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Volvo B11R',
          regNumber: 'TN 38 AB 4567',
        ),
        isFalse,
      );
      expect(provider.step1InvalidFields, {'mfg_year'});

      provider.setMfgYear('${currentYear + 1}');
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Volvo B11R',
          regNumber: 'TN 38 AB 4567',
        ),
        isFalse,
      );

      provider.setMfgYear('2024');
      provider.setSeatingLayout('2+2 Pushback');
      provider.setFuelType('Diesel (BS-VI)');
      provider.setState('Tamil Nadu');
      provider.setVehicleDescription('Executive highway coach');
      provider.setListingStatus('Paused');

      final detailsPayload = provider.buildSaveDetailsPayload(
        vehicleName: 'Volvo B11R',
        regNumber: 'tn38ab4567',
      );
      expect(detailsPayload, isNotNull);
      expect(detailsPayload!['bus_name'], 'Volvo B11R');
      expect(detailsPayload['bus_number'], 'TN 38 AB 4567');
      expect(detailsPayload['category'], 'Tourist Bus');
      expect(detailsPayload.containsKey('category_id'), isFalse);
      expect(detailsPayload['seats'], 45);
      expect(detailsPayload['ac_type'], 'AC');
      expect(detailsPayload['seating_layout'], '2+2 Pushback');
      expect(detailsPayload['fuel_type'], 'Diesel (BS-VI)');
      expect(detailsPayload['price_per_km'], 24.5);
      expect(detailsPayload['city'], 'Coimbatore');
      expect(detailsPayload['state'], 'Tamil Nadu');
      expect(detailsPayload['year'], 2024);
      expect(detailsPayload['description'], 'Executive highway coach');
      // Listing Status must NOT be included in insert payload unless confirmed for 2512
      expect(detailsPayload.containsKey('listing_status'), isFalse);
      expect(provider.listingStatus, 'Paused');
    },
  );

  test(
    'IndianVehicleRegNumberFormatter & FormValidationHelper handle formats, cursor positions, decimals, and 4 MB media checks',
    () {
      const regFormatter = IndianVehicleRegNumberFormatter();

      for (final valid in [
        'TN 38 AB 4567',
        'TN 37 A 4567',
        'TN 01 ABC 1234',
        'KA 05 AB 1234',
        'KL 07 A 1234',
      ]) {
        expect(
          FormValidationHelper.isValidIndianVehicleRegNumber(valid),
          isTrue,
        );
      }

      for (final invalid in [
        '',
        'TN 38 ABCD 4567',
        '1234567890',
        'TN 38 AB',
        'TN 38 AB 45678',
      ]) {
        expect(
          FormValidationHelper.isValidIndianVehicleRegNumber(invalid),
          isFalse,
        );
      }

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

      expect(FormValidationHelper.parsePositiveDecimal('0'), isNull);
      expect(FormValidationHelper.parsePositiveDecimal('-12'), isNull);
      expect(FormValidationHelper.parsePositiveDecimal('abc'), isNull);
      expect(FormValidationHelper.parsePositiveDecimal('25'), 25.0);
      expect(FormValidationHelper.parsePositiveDecimal('22.75'), 22.75);

      // Photos: JPG/JPEG/PNG/WEBP <= 4 MB, reject bundled Assets & > 4 MB & PDF
      expect(FormValidationHelper.maxVehiclePhotoSizeBytes, 4 * 1024 * 1024);
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: 'Assets/traveller_module/home_assets/tembo_image_1.png',
          fileSizeBytes: 1024,
        ),
        contains('Bundled'),
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/cover.webp',
          fileSizeBytes: 4 * 1024 * 1024,
        ),
        isNull,
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/cover.png',
          fileSizeBytes: (4 * 1024 * 1024) + 1,
        ),
        contains('4 MB'),
      );

      // Documents: JPG/JPEG/PNG/WEBP/PDF <= 4 MB
      expect(FormValidationHelper.maxDocumentSizeBytes, 4 * 1024 * 1024);
      expect(
        FormValidationHelper.validateDocumentFile(
          fileNameOrPath: 'rc_scan.webp',
          fileSizeBytes: 4 * 1024 * 1024,
        ),
        isNull,
      );
      expect(
        FormValidationHelper.validateDocumentFile(
          fileNameOrPath: 'rc_scan.pdf',
          fileSizeBytes: (4 * 1024 * 1024) + 1,
        ),
        contains('4 MB'),
      );
    },
  );

  test(
    'OwnerVehicleListingProvider enforces 10 website amenities, asset-free Cover+Gallery photos (up to 36), and 3 optional documents only',
    () {
      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      // Amenities: only website labels allowed, no 'AC' or 'Others'
      provider.setSelectedAmenities([
        'usb ports',
        'Luggage Space',
        'AC',
        'Others',
        'GPS Tracking',
      ]);
      expect(
        provider.orderedSelectedAmenities,
        ['USB Ports', 'Luggage Space', 'GPS Tracking'],
      );

      // Bundled assets cannot be added as Cover or Gallery photos
      expect(
        provider.setCoverPhoto('Assets/traveller_module/images/bus.png'),
        isFalse,
      );
      expect(
        provider.addGalleryPhoto('assets/sample.jpg'),
        isFalse,
      );
      expect(provider.photos, isEmpty);

      // Cover photo + Gallery up to 36 photos
      expect(provider.setCoverPhoto('/tmp/cover_bus.jpg'), isTrue);
      for (int i = 0; i < 36; i++) {
        expect(provider.addGalleryPhoto('/tmp/gallery_$i.webp'), isTrue);
      }
      expect(provider.addGalleryPhoto('/tmp/gallery_36.webp'), isFalse);
      expect(provider.galleryPhotos.length, 36);
      expect(provider.photos.length, 37);

      // Documents: only rc, permit, fitness are supported; insurance/puc rejected
      expect(
        provider.validateAndUploadDocument(
          docKey: 'insurance',
          fileNameOrPath: 'ins.pdf',
          fileSizeBytes: 1024,
        ),
        contains('Unsupported'),
      );
      expect(
        provider.validateAndUploadDocument(
          docKey: 'puc',
          fileNameOrPath: 'puc.pdf',
          fileSizeBytes: 1024,
        ),
        contains('Unsupported'),
      );
      expect(
        provider.applyPickedDocument(
          'permit',
          PickedDocumentData(
            fileName: 'permit_page.webp',
            bytes: Uint8List.fromList([1, 2, 3, 4]),
            fileSizeBytes: 4,
          ),
        ),
        isNull,
      );
      expect(provider.getSelectedDocument('permit')?.isImage, isTrue);

      // Mapping website categories to Traveller category preserves compatibility
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Tourist Bus',
        ),
        'Bus',
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Tempo Traveller',
        ),
        'Tempo Traveller',
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Luxury Van',
        ),
        'Van',
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Sleeper Coach',
        ),
        'Bus',
      );
    },
  );
}
