import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/document_picker_service.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import '../../helpers/test_helpers.dart';
import '../../helpers/test_fixtures.dart';

void main() {
  testWidgets(
    'ListVehicleScreen Step 2 Add Vehicle Photo bottom sheet renders without horizontal overflow on narrow and regular mobile widths',
    (WidgetTester tester) async {
      for (final screenSize in [const Size(320, 640), const Size(412, 915)]) {
        tester.view.physicalSize = screenSize;
        tester.view.devicePixelRatio = 1.0;

        final provider = OwnerVehicleListingProvider()..setCurrentStep(2);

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

        await tester.ensureVisible(
          find.byKey(const ValueKey('add_photo_button')),
        );
        await tester.tap(find.byKey(const ValueKey('add_photo_button')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Add Vehicle Photo'), findsOneWidget);
        expect(
          find.text('Upload photos from gallery or capture with camera'),
          findsOneWidget,
        );
        expect(find.text('Gallery'), findsOneWidget);
        expect(find.text('Camera'), findsOneWidget);

        // Verify subtitle stays inside screen width bounds without clipping
        final subtitleRect = tester.getRect(
          find.text('Upload photos from gallery or capture with camera'),
        );
        expect(subtitleRect.right, lessThanOrEqualTo(screenSize.width));

        // Verify Gallery option triggers cleanly and dismisses bottom sheet
        await tester.tap(find.text('Gallery'));
        await tester.pumpAndSettle();
        expect(find.text('Add Vehicle Photo'), findsNothing);
        expect(tester.takeException(), isNull);

        // Reopen and verify Camera option works cleanly too
        await tester.ensureVisible(
          find.byKey(const ValueKey('add_photo_button')),
        );
        await tester.tap(find.byKey(const ValueKey('add_photo_button')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Camera'));
        await tester.pumpAndSettle();
        expect(find.text('Add Vehicle Photo'), findsNothing);
        expect(tester.takeException(), isNull);

        provider.dispose();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      }
    },
  );

  test(
    'Step 2 unit rules: photo validation rejects PDF/invalid/empty/>=5MB, slots stay independent, Others never enters amenities, and step2FieldErrors populate clearly',
    () {
      // Photo validator rules (distinct from Step 3 PDF rules)
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '',
          fileSizeBytes: 1024,
        ),
        isNotNull,
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/rc_doc.pdf',
          fileSizeBytes: 1024,
        ),
        contains('PDF'),
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/readme.txt',
          fileSizeBytes: 1024,
        ),
        contains('Invalid photo format'),
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/empty.jpg',
          fileSizeBytes: 0,
        ),
        contains('empty'),
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/unverified.jpg',
          fileSizeBytes: null,
        ),
        isNotNull,
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/exact5mb.jpg',
          fileSizeBytes: FormValidationHelper.maxVehiclePhotoSizeBytes,
        ),
        'Photo size must be below 5 MB.',
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/over_5_17_mib.jpg',
          fileSizeBytes: FormValidationHelper.maxVehiclePhotoSizeBytes + 178258,
        ),
        'Photo size must be below 5 MB.',
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/just_under_5mib.jpg',
          fileSizeBytes: FormValidationHelper.maxVehiclePhotoSizeBytes - 1,
        ),
        isNull,
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/valid.webp',
          fileSizeBytes: 512000,
        ),
        isNull,
      );

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      // Independent Exterior & Interior slot deletion/replacement
      expect(provider.hasExteriorPhoto, isTrue);
      expect(provider.hasInteriorPhoto, isTrue);
      provider.clearExteriorPhoto();
      expect(provider.hasExteriorPhoto, isFalse);
      expect(provider.hasInteriorPhoto, isTrue);
      expect(provider.interiorPhoto?['label'], 'Interior');

      expect(provider.validateStep2OnSubmit(), isFalse);
      expect(provider.step2InvalidFields, contains('photos'));
      expect(
        provider.step2FieldErrors['photos'],
        'Please add an Exterior vehicle photo.',
      );

      // Invalid photo does not populate Exterior slot
      final badPhotoErr = provider.validateAndSetVehiclePhoto(
        slot: OwnerVehicleListingProvider.exteriorPhotoSlot,
        fileNameOrPath: '/tmp/wrong.pdf',
        fileSizeBytes: 1024,
      );
      expect(badPhotoErr, isNotNull);
      expect(provider.hasExteriorPhoto, isFalse);

      // Valid Exterior photo restores Exterior while preserving Interior
      final okExteriorErr = provider.validateAndSetVehiclePhoto(
        slot: OwnerVehicleListingProvider.exteriorPhotoSlot,
        fileNameOrPath: '/tmp/new_exterior.png',
        fileSizeBytes: 2048,
      );
      expect(okExteriorErr, isNull);
      expect(provider.hasExteriorPhoto, isTrue);
      expect(provider.exteriorPhoto?['label'], 'Exterior');
      expect(provider.hasInteriorPhoto, isTrue);

      // Deleting Interior independently gives Interior error
      provider.clearInteriorPhoto();
      expect(provider.hasExteriorPhoto, isTrue);
      expect(provider.hasInteriorPhoto, isFalse);
      expect(provider.validateStep2OnSubmit(), isFalse);
      expect(
        provider.step2FieldErrors['photos'],
        'Please add an Interior vehicle photo.',
      );

      // Restore Interior & verify max 5 photos
      expect(
        provider.validateAndSetVehiclePhoto(
          slot: OwnerVehicleListingProvider.interiorPhotoSlot,
          fileNameOrPath: '/tmp/new_interior.jpg',
          fileSizeBytes: 2048,
        ),
        isNull,
      );
      for (int i = 0; i < 3; i++) {
        expect(
          provider.validateAndSetVehiclePhoto(
            slot: OwnerVehicleListingProvider.additionalPhotoSlot,
            fileNameOrPath: '/tmp/extra_$i.jpg',
            fileSizeBytes: 1024,
          ),
          isNull,
        );
      }
      expect(provider.photos.length, 5);
      expect(
        provider.validateAndSetVehiclePhoto(
          slot: OwnerVehicleListingProvider.additionalPhotoSlot,
          fileNameOrPath: '/tmp/extra_overflow.jpg',
          fileSizeBytes: 1024,
        ),
        contains('Maximum of 5'),
      );

      // Others & Luggage markers cannot be saved into selectedAmenities or exported payloads
      provider.toggleAmenity('Others');
      provider.toggleAmenity('Luggage');
      provider.toggleAmenity('GPS Tracker');
      provider.toggleAmenity('First Aid Box');
      expect(provider.selectedAmenities, isNot(contains('Others')));
      expect(provider.selectedAmenities, isNot(contains('Luggage')));
      expect(provider.selectedExtraAmenitiesCount, 2);

      // Prepare Step 1 + Step 3 minimally to inspect payload & preview cleanliness
      provider.setVehicleType('Luxury Bus');
      provider.setSeatingCapacity('44 Seats');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      provider.setAcFacilityType('Single Chiller');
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
        vehicleName: 'Volvo B11R',
        regNumber: 'TN 38 AB 4567',
      );
      expect(preview.selectedAmenities, isNot(contains('Others')));
      expect(preview.selectedAmenities, isNot(contains('Luggage')));
      expect(
        preview.otherAmenities,
        containsAll(['GPS Tracker', 'First Aid Box']),
      );
      final payload = provider.buildSubmitReviewPayload(
        vehicleName: 'Volvo B11R',
        regNumber: 'TN 38 AB 4567',
      );
      expect(payload, isNotNull);
      expect((payload!['amenities'] as List), isNot(contains('Others')));
      expect((payload['amenities'] as List), isNot(contains('Luggage')));
      expect(
        (payload['amenities'] as List),
        containsAll(['GPS Tracker', 'First Aid Box']),
      );

      // Service Area and Trip Types field-level error messages
      provider.removeServiceDistrict('Coimbatore');
      provider.removeServiceDistrict('Ooty');
      provider.toggleTripType('One Way');
      provider.toggleTripType('Round Trip');
      provider.toggleTripType('Outstation');
      expect(provider.validateStep2OnSubmit(), isFalse);
      expect(
        provider.step2FieldErrors['service_area'],
        'Please add at least one service area.',
      );
      expect(
        provider.step2FieldErrors['trip_types'],
        'Please select at least one trip type.',
      );
    },
  );

  testWidgets(
    'ListVehicleScreen Step 2 maintains independent Exterior/Interior slots, validates picked photos, excludes Others sentinel from amenities, shows inline errors, and preserves slots across Back/Next',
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

      final tempDir = Directory.systemTemp.createTempSync('true_bus_step2_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final validPngFile = File('${tempDir.path}/picked_photo.png')
        ..writeAsBytesSync(kValidPngBytes);
      final validExtraFile = File('${tempDir.path}/picked_extra.jpg')
        ..writeAsBytesSync(kValidPngBytes);

      PickedDocumentData? nextPickedPhoto;
      ImageSource? lastPickedSource;

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ListVehicleScreen(
                vehiclePhotoPicker: (source) async {
                  lastPickedSource = source;
                  return nextPickedPhoto;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Advance cleanly from Step 1 to Step 2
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
      expect(find.byKey(const ValueKey('ac_facility_type_dropdown')), findsNothing);

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('vehicle_photos_card')), findsOneWidget);

      // 1. Delete Exterior -> Interior remains intact; Exterior empty slot shown
      await tester.ensureVisible(
        find.byKey(const ValueKey('remove_photo_exterior_button')),
      );
      await tester.tap(find.byKey(const ValueKey('remove_photo_exterior_button')));
      await tester.pumpAndSettle();
      expect(provider.hasExteriorPhoto, isFalse);
      expect(provider.hasInteriorPhoto, isTrue);
      expect(
        find.byKey(const ValueKey('add_exterior_photo_button')),
        findsOneWidget,
      );
      expect(find.text('Interior'), findsOneWidget);

      // Trigger Step 2 Next validation -> inline photo error appears below card
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('step2_photos_error_text')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('step2_photos_error_text')),
            )
            .data,
        'Please add an Exterior vehicle photo.',
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // 2. Tap + Add Photo when Exterior is missing -> rejects PDF & oversized >= 5 MB
      await tester.ensureVisible(find.byKey(const ValueKey('add_photo_button')));
      nextPickedPhoto = const PickedDocumentData(
        fileName: 'bad_doc.pdf',
        filePath: '/tmp/bad_doc.pdf',
        fileSizeBytes: 2048,
      );
      await tester.tap(find.byKey(const ValueKey('add_photo_button')));
      await tester.pumpAndSettle();
      expect(find.text('Exterior Photo'), findsOneWidget);
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(provider.hasExteriorPhoto, isFalse);
      expect(
        find.text(
          'PDF files are not allowed for vehicle photos. Please choose a JPG, PNG, or WEBP image.',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Oversized >= 5 MiB (e.g. exact 5 MiB and > 5 MiB) rejected
      nextPickedPhoto = PickedDocumentData(
        fileName: 'huge.jpg',
        filePath: '/tmp/huge.jpg',
        fileSizeBytes: FormValidationHelper.maxVehiclePhotoSizeBytes + 178258,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('add_exterior_photo_button')),
      );
      await tester.tap(find.byKey(const ValueKey('add_exterior_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(lastPickedSource, ImageSource.gallery);
      expect(provider.hasExteriorPhoto, isFalse);
      expect(find.text('Photo size must be below 5 MB.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Valid < 5 MB PNG via Camera fills Exterior slot independently
      nextPickedPhoto = PickedDocumentData(
        fileName: 'picked_photo.png',
        filePath: validPngFile.path,
        fileSizeBytes: kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('add_exterior_photo_button')),
      );
      await tester.tap(find.byKey(const ValueKey('add_exterior_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Camera'));
      await tester.pumpAndSettle();
      expect(lastPickedSource, ImageSource.camera);
      expect(provider.hasExteriorPhoto, isTrue);
      expect(provider.exteriorPhoto?['path'], validPngFile.path);
      expect(provider.exteriorPhoto?['label'], 'Exterior');
      expect(provider.hasInteriorPhoto, isTrue);

      // Oversized replacement on populated Exterior does not overwrite existing Exterior
      nextPickedPhoto = PickedDocumentData(
        fileName: 'oversized_replace.jpg',
        filePath: '/tmp/oversized_replace.jpg',
        fileSizeBytes: FormValidationHelper.maxVehiclePhotoSizeBytes + 500000,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('photo_slot_exterior')),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('photo_slot_exterior')),
          matching: find.byType(Image),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(provider.exteriorPhoto?['path'], validPngFile.path);
      expect(find.text('Photo size must be below 5 MB.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Replacing Interior independently leaves Exterior intact
      nextPickedPhoto = PickedDocumentData(
        fileName: 'picked_interior_replace.jpg',
        filePath: validExtraFile.path,
        fileSizeBytes: kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('photo_slot_interior')),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('photo_slot_interior')),
          matching: find.byType(Image),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(provider.exteriorPhoto?['path'], validPngFile.path);
      expect(provider.interiorPhoto?['path'], validExtraFile.path);

      // Optional Additional photos up to 5-photo limit
      for (int i = 0; i < 3; i++) {
        nextPickedPhoto = PickedDocumentData(
          fileName: 'picked_extra_$i.jpg',
          filePath: validExtraFile.path,
          fileSizeBytes: kValidPngBytes.length,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('add_photo_button')),
        );
        await tester.tap(find.byKey(const ValueKey('add_photo_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Gallery'));
        await tester.pumpAndSettle();
      }
      expect(provider.additionalPhotos.length, 3);
      expect(provider.photos.length, 5);
      expect(find.byKey(const ValueKey('add_photo_button')), findsNothing);

      // Remove 2 optional Additional photos so remaining checks keep 1 additional photo
      await tester.ensureVisible(
        find.byKey(const ValueKey('remove_additional_photo_2')),
      );
      await tester.tap(
        find.byKey(const ValueKey('remove_additional_photo_2')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('remove_additional_photo_1')),
      );
      await tester.tap(
        find.byKey(const ValueKey('remove_additional_photo_1')),
      );
      await tester.pumpAndSettle();
      expect(provider.additionalPhotos.length, 1);

      // 3. Step 2 no longer renders old Amenities / Others / Luggage amenity UI
      expect(find.byKey(const ValueKey('amenity_tile_Others')), findsNothing);
      expect(find.byKey(const ValueKey('amenity_tile_Luggage')), findsNothing);
      expect(find.text('Others'), findsNothing);
      provider.toggleAmenity('GPS Tracker');
      provider.toggleAmenity('First Aid Box');
      expect(provider.selectedAmenities, isNot(contains('Others')));
      expect(provider.selectedAmenities, isNot(contains('Luggage')));
      expect(provider.selectedAmenities, containsAll(['GPS Tracker', 'First Aid Box']));

      // 4. Back -> Next preserves Exterior, Interior & Additional photo slots
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_back_button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.exteriorPhoto?['path'], validPngFile.path);
      expect(provider.hasInteriorPhoto, isTrue);
      expect(provider.additionalPhotos.length, 1);

      // 5. Missing Service Area and Trip Types show inline field errors on Next click
      provider.removeServiceDistrict('Coimbatore');
      provider.removeServiceDistrict('Ooty');
      provider.toggleTripType('One Way');
      provider.toggleTripType('Round Trip');
      provider.toggleTripType('Outstation');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('step2_service_area_error_text')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('step2_service_area_error_text')),
            )
            .data,
        'Please add at least one service area.',
      );
      expect(
        find.byKey(const ValueKey('step2_trip_types_error_text')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('step2_trip_types_error_text')),
            )
            .data,
        'Please select at least one trip type.',
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Restore Service Area & Trip Type -> Next succeeds cleanly to Step 3
      provider.addServiceDistrict('Coimbatore');
      provider.toggleTripType('One Way');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(find.text('Submit for Review'), findsOneWidget);
      expect(provider.step2FieldErrors, isEmpty);
    },
  );

  test(
    'OwnerVehicleListingProvider.replaceAdditionalPhotoAt replaces targeted index safely, preserves label & order, enforces validation, and blocks 6th photo',
    () {
      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      // Invalid indices and blank paths fail cleanly without modifying _photos
      expect(provider.replaceAdditionalPhotoAt(0, '/tmp/x.jpg'), isFalse);
      expect(provider.addAdditionalPhoto('/tmp/side_v1.jpg'), isTrue);
      expect(provider.addAdditionalPhoto('/tmp/dash_v1.jpg'), isTrue);
      expect(provider.photos.length, 4);

      expect(provider.replaceAdditionalPhotoAt(-1, '/tmp/bad.jpg'), isFalse);
      expect(provider.replaceAdditionalPhotoAt(2, '/tmp/bad.jpg'), isFalse);
      expect(provider.replaceAdditionalPhotoAt(0, '   '), isFalse);

      // Replace first additional photo below 5-photo limit -> preserves 'Side View' & count
      expect(
        provider.validateAndSetVehiclePhoto(
          slot: OwnerVehicleListingProvider.additionalPhotoSlot,
          additionalIndex: 0,
          fileNameOrPath: '/tmp/side_v2.png',
          fileSizeBytes: 2048,
        ),
        isNull,
      );
      expect(provider.photos.length, 4);
      expect(provider.additionalPhotos.length, 2);
      expect(provider.additionalPhotos[0]['label'], 'Side View');
      expect(provider.additionalPhotos[0]['path'], '/tmp/side_v2.png');
      expect(provider.additionalPhotos[1]['label'], 'Dashboard');
      expect(provider.additionalPhotos[1]['path'], '/tmp/dash_v1.jpg');

      // Add 3rd additional photo (5/5 total), then confirm 6th addition is blocked
      expect(
        provider.validateAndSetVehiclePhoto(
          slot: OwnerVehicleListingProvider.additionalPhotoSlot,
          fileNameOrPath: '/tmp/back_v1.jpg',
          fileSizeBytes: 2048,
        ),
        isNull,
      );
      expect(provider.photos.length, 5);
      expect(
        provider.validateAndSetVehiclePhoto(
          slot: OwnerVehicleListingProvider.additionalPhotoSlot,
          fileNameOrPath: '/tmp/extra_6.jpg',
          fileSizeBytes: 2048,
        ),
        contains('Maximum of 5'),
      );

      // Invalid / >= 5 MB replacement at index 1 keeps '/tmp/dash_v1.jpg' unchanged
      expect(
        provider.validateAndSetVehiclePhoto(
          slot: OwnerVehicleListingProvider.additionalPhotoSlot,
          additionalIndex: 1,
          fileNameOrPath: '/tmp/bad.pdf',
          fileSizeBytes: 1024,
        ),
        contains('PDF files are not allowed'),
      );
      expect(
        provider.validateAndSetVehiclePhoto(
          slot: OwnerVehicleListingProvider.additionalPhotoSlot,
          additionalIndex: 1,
          fileNameOrPath: '/tmp/huge.jpg',
          fileSizeBytes: FormValidationHelper.maxVehiclePhotoSizeBytes,
        ),
        'Photo size must be below 5 MB.',
      );
      expect(provider.additionalPhotos[1]['path'], '/tmp/dash_v1.jpg');

      // Replacing index 2 at 5/5 succeeds without changing count, labels, or order
      expect(
        provider.validateAndSetVehiclePhoto(
          slot: OwnerVehicleListingProvider.additionalPhotoSlot,
          additionalIndex: 2,
          fileNameOrPath: '/tmp/back_v2.webp',
          fileSizeBytes: 4096,
        ),
        isNull,
      );
      expect(provider.photos.length, 5);
      expect(provider.additionalPhotos.length, 3);
      expect(provider.additionalPhotos.map((p) => p['label']).toList(), [
        'Side View',
        'Dashboard',
        'Back View',
      ]);
      expect(provider.additionalPhotos.map((p) => p['path']).toList(), [
        '/tmp/side_v2.png',
        '/tmp/dash_v1.jpg',
        '/tmp/back_v2.webp',
      ]);
    },
  );

  testWidgets(
    'ListVehicleScreen Step 2 replaces tapped Additional photos (<5 and at 5/5 limit), enforces validation, blocks 6th photo, and persists across step navigation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tempDir = Directory.systemTemp.createTempSync('add_photo_replace_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      PickedDocumentData makeImg(String name) {
        final file = File('${tempDir.path}/$name')
          ..writeAsBytesSync(kValidPngBytes);
        return PickedDocumentData(
          fileName: name,
          filePath: file.path,
          fileSizeBytes: kValidPngBytes.length,
        );
      }

      PickedDocumentData? nextPickedPhoto;
      final provider = OwnerVehicleListingProvider()
        ..setVehicleType('Luxury Bus')
        ..setSeatingCapacity('44 Seats')
        ..setMfgYear('2024')
        ..setLuggageSpace('Yes')
        ..setFuelType('Diesel')
        ..setSeatingConfiguration('Seater')
        ..setSeatingLayout('2+2')
        ..setCurrentStep(2);
      addTearDown(provider.dispose);

      final initialExteriorPath = provider.exteriorPhoto?['path'];
      final initialInteriorPath = provider.interiorPhoto?['path'];

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ListVehicleScreen(
                vehiclePhotoPicker: (_) async => nextPickedPhoto,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pre-fill 2 additional photos below 5 limit (total 4): Side View & Dashboard
      for (final img in [makeImg('side_1.png'), makeImg('dash_1.png')]) {
        nextPickedPhoto = img;
        await tester.ensureVisible(find.byKey(const ValueKey('add_photo_button')));
        await tester.tap(find.byKey(const ValueKey('add_photo_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Gallery'));
        await tester.pumpAndSettle();
      }
      expect(provider.photos.length, 4);
      expect(provider.additionalPhotos.length, 2);

      // 1. Replace first additional photo (Side View) when < 5 photos exist
      final sideReplacement = makeImg('side_replaced.png');
      nextPickedPhoto = sideReplacement;
      await tester.ensureVisible(
        find.byKey(const ValueKey('photo_slot_additional_0')),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('photo_slot_additional_0')),
          matching: find.byType(Image),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();

      expect(provider.photos.length, 4);
      expect(provider.additionalPhotos.length, 2);
      expect(provider.additionalPhotos[0]['label'], 'Side View');
      expect(provider.additionalPhotos[0]['path'], sideReplacement.filePath);
      expect(provider.additionalPhotos[1]['label'], 'Dashboard');
      expect(provider.exteriorPhoto?['path'], initialExteriorPath);
      expect(provider.interiorPhoto?['path'], initialInteriorPath);

      // 2. Replace second additional photo (Dashboard) via Camera
      final dashReplacement = makeImg('dash_replaced.jpg');
      nextPickedPhoto = dashReplacement;
      await tester.ensureVisible(
        find.byKey(const ValueKey('photo_slot_additional_1')),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('photo_slot_additional_1')),
          matching: find.byType(Image),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Camera'));
      await tester.pumpAndSettle();

      expect(provider.photos.length, 4);
      expect(provider.additionalPhotos[1]['label'], 'Dashboard');
      expect(provider.additionalPhotos[1]['path'], dashReplacement.filePath);

      // 3. Add 3rd additional photo (Back View) -> 5/5 total, + Add Photo hidden
      final backInitial = makeImg('back_1.png');
      nextPickedPhoto = backInitial;
      await tester.ensureVisible(find.byKey(const ValueKey('add_photo_button')));
      await tester.tap(find.byKey(const ValueKey('add_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();

      expect(provider.photos.length, 5);
      expect(provider.additionalPhotos.length, 3);
      expect(find.byKey(const ValueKey('add_photo_button')), findsNothing);
      expect(provider.addAdditionalPhoto('${tempDir.path}/sixth.png'), isFalse);

      // 4. Invalid (PDF) and oversized (>= 5 MB) replacement at 5/5 keep original photo intact
      final pdfFile = File('${tempDir.path}/not_photo.pdf')
        ..writeAsBytesSync([0x25, 0x50, 0x44, 0x46]);
      nextPickedPhoto = PickedDocumentData(
        fileName: 'not_photo.pdf',
        filePath: pdfFile.path,
        fileSizeBytes: 512,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('photo_slot_additional_2')),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('photo_slot_additional_2')),
          matching: find.byType(Image),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(provider.additionalPhotos[2]['path'], backInitial.filePath);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      nextPickedPhoto = PickedDocumentData(
        fileName: 'oversized.jpg',
        filePath: '${tempDir.path}/oversized.jpg',
        fileSizeBytes: FormValidationHelper.maxVehiclePhotoSizeBytes,
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('photo_slot_additional_2')),
          matching: find.byType(Image),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(find.text('Photo size must be below 5 MB.'), findsOneWidget);
      expect(provider.additionalPhotos[2]['path'], backInitial.filePath);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // 5. Valid replacement of additional photo when total count == 5 succeeds
      final backReplacement = makeImg('back_replaced.webp');
      nextPickedPhoto = backReplacement;
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('photo_slot_additional_2')),
          matching: find.byType(Image),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();

      expect(provider.photos.length, 5);
      expect(provider.additionalPhotos.length, 3);
      expect(provider.additionalPhotos.map((p) => p['label']).toList(), [
        'Side View',
        'Dashboard',
        'Back View',
      ]);
      expect(provider.additionalPhotos.map((p) => p['path']).toList(), [
        sideReplacement.filePath,
        dashReplacement.filePath,
        backReplacement.filePath,
      ]);

      // 6. Navigate Step 2 -> Step 3 -> Back -> Step 2 -> Back -> Step 1 -> Next -> Step 2:
      // replacements, order, and count persist cleanly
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
      expect(provider.currentStep, 2);

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo 9600',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 38 AB 4567',
      );
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      expect(provider.photos.length, 5);
      expect(provider.additionalPhotos.map((p) => p['label']).toList(), [
        'Side View',
        'Dashboard',
        'Back View',
      ]);
      expect(provider.additionalPhotos.map((p) => p['path']).toList(), [
        sideReplacement.filePath,
        dashReplacement.filePath,
        backReplacement.filePath,
      ]);
      expect(provider.exteriorPhoto?['path'], initialExteriorPath);
      expect(provider.interiorPhoto?['path'], initialInteriorPath);
    },
  );

  test(
    'OwnerListingPreviewData & OwnerVehicleListingProvider enforce explicit slot classification, fallback rules, canonical ordering, unique labels after deletion, and primary/gallery fallbacks',
    () {
      // 1. Slot resolution precedence & fallback rules
      expect(
        OwnerVehicleListingProvider.slotForPhoto({
          'slot': 'exterior',
          'label': 'Front Shot',
        }),
        OwnerVehicleListingProvider.exteriorPhotoSlot,
      );
      expect(
        OwnerVehicleListingProvider.slotForPhoto({
          'slot': 'interior',
          'label': 'Cabin View',
        }),
        OwnerVehicleListingProvider.interiorPhotoSlot,
      );
      expect(
        OwnerVehicleListingProvider.slotForPhoto({
          'slot': 'additional',
          'label': 'Exterior',
        }),
        OwnerVehicleListingProvider.additionalPhotoSlot,
      );
      expect(
        OwnerVehicleListingProvider.slotForPhoto({
          'slot': 'additional',
          'label': 'Interior',
        }),
        OwnerVehicleListingProvider.additionalPhotoSlot,
      );
      expect(
        OwnerVehicleListingProvider.slotForPhoto({'label': 'Exterior'}),
        OwnerVehicleListingProvider.exteriorPhotoSlot,
      );
      expect(
        OwnerVehicleListingProvider.slotForPhoto({'label': 'Interior'}),
        OwnerVehicleListingProvider.interiorPhotoSlot,
      );
      expect(
        OwnerVehicleListingProvider.slotForPhoto({
          'slot': 'unrecognized_slot',
          'label': 'Interior',
        }),
        OwnerVehicleListingProvider.interiorPhotoSlot,
      );
      expect(
        OwnerVehicleListingProvider.slotForPhoto({
          'slot': 'unrecognized_slot',
          'label': 'Side View',
        }),
        OwnerVehicleListingProvider.additionalPhotoSlot,
      );

      // 2. Preview slot classification respects explicit slots even out of order,
      // never misclassifying an explicit additional photo labeled 'Exterior'
      final slotProvider = OwnerVehicleListingProvider();
      addTearDown(slotProvider.dispose);
      slotProvider.photos
        ..clear()
        ..addAll([
          {
            'slot': OwnerVehicleListingProvider.additionalPhotoSlot,
            'label': 'Exterior',
            'path': '/tmp/add_tricky.jpg',
          },
          {
            'slot': OwnerVehicleListingProvider.interiorPhotoSlot,
            'label': 'Cabin',
            'path': '/tmp/cabin.jpg',
          },
          {
            'slot': OwnerVehicleListingProvider.exteriorPhotoSlot,
            'label': 'Front',
            'path': '/tmp/front.jpg',
          },
          {
            'label': 'Dashboard',
            'path': '/tmp/dash.jpg',
          },
        ]);

      final preview = OwnerListingPreviewData.fromListingState(
        slotProvider,
        vehicleName: 'Volvo Coach',
        regNumber: 'TN 38 AB 4567',
      );
      expect(preview.exteriorPhoto?.pathOrUrl, '/tmp/front.jpg');
      expect(preview.exteriorPhoto?.label, 'Front');
      expect(preview.interiorPhoto?.pathOrUrl, '/tmp/cabin.jpg');
      expect(preview.interiorPhoto?.label, 'Cabin');
      expect(
        preview.additionalPhotos.map((p) => p.pathOrUrl).toList(),
        ['/tmp/add_tricky.jpg', '/tmp/dash.jpg'],
      );
      expect(
        preview.allPhotos.map((p) => p.pathOrUrl).toList(),
        ['/tmp/front.jpg', '/tmp/cabin.jpg', '/tmp/add_tricky.jpg', '/tmp/dash.jpg'],
      );
      expect(preview.primaryPhoto?.pathOrUrl, '/tmp/front.jpg');
      expect(
        preview.galleryThumbnails.map((p) => p.pathOrUrl).toList(),
        ['/tmp/cabin.jpg', '/tmp/add_tricky.jpg', '/tmp/dash.jpg'],
      );

      // 3. Label assignment after deletion preserves existing order & ensures uniqueness
      final orderProvider = OwnerVehicleListingProvider();
      addTearDown(orderProvider.dispose);
      expect(orderProvider.addAdditionalPhoto('/tmp/side_1.jpg'), isTrue);
      expect(orderProvider.addAdditionalPhoto('/tmp/dash_1.jpg'), isTrue);
      expect(orderProvider.addAdditionalPhoto('/tmp/back_1.jpg'), isTrue);
      expect(orderProvider.additionalPhotos.map((p) => p['label']).toList(), [
        'Side View',
        'Dashboard',
        'Back View',
      ]);

      // Delete first additional photo ('Side View') -> remaining stay Dashboard, Back View
      orderProvider.removeAdditionalPhotoAt(0);
      expect(orderProvider.additionalPhotos.map((p) => p['label']).toList(), [
        'Dashboard',
        'Back View',
      ]);
      expect(orderProvider.additionalPhotos.map((p) => p['path']).toList(), [
        '/tmp/dash_1.jpg',
        '/tmp/back_1.jpg',
      ]);

      // Add a new photo -> appended at end with unused default 'Side View'; existing labels untouched
      expect(orderProvider.addAdditionalPhoto('/tmp/side_new.jpg'), isTrue);
      expect(orderProvider.additionalPhotos.map((p) => p['label']).toList(), [
        'Dashboard',
        'Back View',
        'Side View',
      ]);
      expect(orderProvider.additionalPhotos.map((p) => p['path']).toList(), [
        '/tmp/dash_1.jpg',
        '/tmp/back_1.jpg',
        '/tmp/side_new.jpg',
      ]);

      // Clear Exterior so < 5 photos exist, then add another photo -> unique fallback when all defaults used
      orderProvider.clearExteriorPhoto();
      expect(orderProvider.photos.length, 4);
      expect(orderProvider.addAdditionalPhoto('/tmp/extra_4.jpg'), isTrue);
      expect(orderProvider.additionalPhotos[3]['label'], 'Photo 6');
      // Verify uniqueness when collision label exists
      orderProvider.removeAdditionalPhotoAt(3);
      orderProvider.replaceAdditionalPhotoAt(2, '/tmp/side_new.jpg');
      orderProvider.clearInteriorPhoto();
      expect(orderProvider.addAdditionalPhoto('/tmp/p6.jpg', label: 'Photo 6'), isTrue);
      expect(orderProvider.addAdditionalPhoto('/tmp/p7.jpg'), isTrue);
      expect(orderProvider.additionalPhotos.last['label'], 'Photo 7');

      // 4. Primary image & gallery thumbnail fallbacks when Exterior and Interior are absent
      final noExtProvider = OwnerVehicleListingProvider();
      addTearDown(noExtProvider.dispose);
      noExtProvider.addAdditionalPhoto('/tmp/add_a.jpg', label: 'Side View');
      noExtProvider.addAdditionalPhoto('/tmp/add_b.jpg', label: 'Dashboard');
      noExtProvider.clearExteriorPhoto();

      final noExtPreview = OwnerListingPreviewData.fromListingState(
        noExtProvider,
        vehicleName: 'Volvo Coach',
        regNumber: 'TN 38 AB 4567',
      );
      expect(noExtPreview.primaryPhoto?.label, 'Interior');
      expect(
        noExtPreview.galleryThumbnails.map((p) => p.label).toList(),
        ['Side View', 'Dashboard'],
      );

      noExtProvider.clearInteriorPhoto();
      final addOnlyPreview = OwnerListingPreviewData.fromListingState(
        noExtProvider,
        vehicleName: 'Volvo Coach',
        regNumber: 'TN 38 AB 4567',
      );
      expect(addOnlyPreview.primaryPhoto?.label, 'Side View');
      expect(
        addOnlyPreview.galleryThumbnails.map((p) => p.label).toList(),
        ['Dashboard'],
      );
    },
  );

  testWidgets(
    'Regression Task 3: End-to-end photo persistence across Scenarios A-E (replacement, deletion, combined ops, Step 2<->1 backward nav, and Preview consistency)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tempDir = Directory.systemTemp.createTempSync('photo_regression_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      PickedDocumentData makeImg(String name) {
        final file = File('${tempDir.path}/$name')
          ..writeAsBytesSync(kValidPngBytes);
        return PickedDocumentData(
          fileName: name,
          filePath: file.path,
          fileSizeBytes: kValidPngBytes.length,
        );
      }

      PickedDocumentData? nextPickedPhoto;
      final provider = OwnerVehicleListingProvider()
        ..setVehicleType('Luxury Bus')
        ..setSeatingCapacity('44 Seats')
        ..setMfgYear('2024')
        ..setLuggageSpace('Yes')
        ..setFuelType('Diesel')
        ..setSeatingConfiguration('Seater')
        ..setSeatingLayout('2+2');
      addTearDown(provider.dispose);

      final initialExteriorPath = provider.exteriorPhoto?['path'];
      final initialInteriorPath = provider.interiorPhoto?['path'];
      expect(initialExteriorPath, isNotNull);
      expect(initialInteriorPath, isNotNull);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ListVehicleScreen(
                vehiclePhotoPicker: (_) async => nextPickedPhoto,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Fill Step 1 text inputs so Step 1 <-> Step 2 forward validation passes seamlessly
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo 9600 Coach',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 38 AB 4567',
      );
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Seed 3 additional photos via UI: Side View, Dashboard, Back View (total 5)
      final sideV1 = makeImg('side_v1.png');
      final dashV1 = makeImg('dash_v1.png');
      final backV1 = makeImg('back_v1.png');
      for (final img in [sideV1, dashV1, backV1]) {
        nextPickedPhoto = img;
        await tester.ensureVisible(find.byKey(const ValueKey('add_photo_button')));
        await tester.tap(find.byKey(const ValueKey('add_photo_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Gallery'));
        await tester.pumpAndSettle();
      }
      expect(provider.photos.length, 5);

      // Scenario A – Replacement persistence across Step 2 -> Step 3 -> Step 2
      final sideV2 = makeImg('side_v2.jpg');
      nextPickedPhoto = sideV2;
      await tester.ensureVisible(
        find.byKey(const ValueKey('photo_slot_additional_0')),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('photo_slot_additional_0')),
          matching: find.byType(Image),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();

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
      expect(provider.currentStep, 2);

      expect(provider.photos.length, 5);
      expect(
        provider.additionalPhotos[0]['slot'],
        OwnerVehicleListingProvider.additionalPhotoSlot,
      );
      expect(provider.additionalPhotos[0]['label'], 'Side View');
      expect(provider.additionalPhotos[0]['path'], sideV2.filePath);
      expect(provider.additionalPhotos[1]['path'], dashV1.filePath);
      expect(provider.additionalPhotos[2]['path'], backV1.filePath);

      // Scenario B – Deletion persistence across Step 2 -> Step 3 -> Step 2
      await tester.ensureVisible(
        find.byKey(const ValueKey('remove_additional_photo_1')),
      );
      await tester.tap(
        find.byKey(const ValueKey('remove_additional_photo_1')),
      );
      await tester.pumpAndSettle();
      expect(provider.photos.length, 4);

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.pumpAndSettle();

      expect(provider.photos.length, 4);
      expect(provider.additionalPhotos.map((p) => p['label']).toList(), [
        'Side View',
        'Back View',
      ]);
      expect(provider.additionalPhotos.map((p) => p['path']).toList(), [
        sideV2.filePath,
        backV1.filePath,
      ]);

      // Scenario C – Combined operations (replace Back View, delete Side View, add new) + Step 2 -> 3 -> 2
      final backV2 = makeImg('back_v2.webp');
      nextPickedPhoto = backV2;
      await tester.ensureVisible(
        find.byKey(const ValueKey('photo_slot_additional_1')),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('photo_slot_additional_1')),
          matching: find.byType(Image),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Camera'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('remove_additional_photo_0')),
      );
      await tester.tap(
        find.byKey(const ValueKey('remove_additional_photo_0')),
      );
      await tester.pumpAndSettle();

      final addedSideV3 = makeImg('added_side_v3.png');
      nextPickedPhoto = addedSideV3;
      await tester.ensureVisible(find.byKey(const ValueKey('add_photo_button')));
      await tester.tap(find.byKey(const ValueKey('add_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.pumpAndSettle();

      expect(provider.photos.length, 4);
      expect(
        provider.photos.length,
        lessThanOrEqualTo(OwnerVehicleListingProvider.maxVehiclePhotos),
      );
      expect(provider.additionalPhotos.map((p) => p['label']).toList(), [
        'Back View',
        'Side View',
      ]);
      expect(provider.additionalPhotos.map((p) => p['path']).toList(), [
        backV2.filePath,
        addedSideV3.filePath,
      ]);

      // Scenario D – Replace Exterior & Interior, navigate Step 2 -> Back to Step 1 -> Step 2
      final newExterior = makeImg('ext_new.png');
      final newInterior = makeImg('int_new.png');
      nextPickedPhoto = newExterior;
      await tester.ensureVisible(
        find.byKey(const ValueKey('photo_slot_exterior')),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('photo_slot_exterior')),
          matching: find.byType(Image),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();

      nextPickedPhoto = newInterior;
      await tester.ensureVisible(
        find.byKey(const ValueKey('photo_slot_interior')),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('photo_slot_interior')),
          matching: find.byType(Image),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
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
      expect(provider.currentStep, 2);

      expect(provider.exteriorPhoto?['path'], newExterior.filePath);
      expect(provider.interiorPhoto?['path'], newInterior.filePath);
      expect(provider.photos.map((p) => p['label']).toList(), [
        'Exterior',
        'Interior',
        'Back View',
        'Side View',
      ]);
      expect(provider.photos.map((p) => p['path']).toList(), [
        newExterior.filePath,
        newInterior.filePath,
        backV2.filePath,
        addedSideV3.filePath,
      ]);

      // Scenario E – Preview consistency & returning to Step 2 preserves Provider state
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_preview_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_preview_button')));
      await tester.pumpAndSettle();

      expect(find.byType(OwnerListingPreviewScreen), findsOneWidget);
      final previewScreen = tester.widget<OwnerListingPreviewScreen>(
        find.byType(OwnerListingPreviewScreen),
      );
      expect(previewScreen.data.primaryPhoto?.label, 'Exterior');
      expect(previewScreen.data.primaryPhoto?.pathOrUrl, newExterior.filePath);
      expect(
        previewScreen.data.galleryThumbnails.map((p) => p.label).toList(),
        ['Interior', 'Back View', 'Side View'],
      );
      expect(
        previewScreen.data.galleryThumbnails.map((p) => p.pathOrUrl).toList(),
        [newInterior.filePath, backV2.filePath, addedSideV3.filePath],
      );

      // Select a thumbnail in Preview, reset to Main Image, then navigate back to Step 2
      await tester.tap(find.byKey(const ValueKey('owner_preview_thumbnail_1')));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsOneWidget);
      await tester.tap(find.text('Main Image'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('owner_preview_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(OwnerListingPreviewScreen), findsNothing);
      expect(provider.currentStep, 3);

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Provider remains single source of truth with exact modified photos intact
      expect(provider.photos.map((p) => p['label']).toList(), [
        'Exterior',
        'Interior',
        'Back View',
        'Side View',
      ]);
      expect(provider.photos.map((p) => p['path']).toList(), [
        newExterior.filePath,
        newInterior.filePath,
        backV2.filePath,
        addedSideV3.filePath,
      ]);
    },
  );
}
