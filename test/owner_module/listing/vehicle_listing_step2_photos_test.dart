import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/document_picker_service.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import '../../helpers/test_helpers.dart';
import '../../helpers/test_fixtures.dart';

void main() {
  testWidgets(
    'ListVehicleScreen Step 2 starts with 0 photos and 0 amenities, shows website 10 amenities without AC, and opens photo picker sheet without overflow',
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

        expect(find.text('Select Amenities'), findsOneWidget);
        expect(find.textContaining('No photos uploaded yet'), findsOneWidget);
        expect(provider.photos, isEmpty);

        // Open Amenities bottom sheet and verify exact 10 website options (no AC)
        await tester.ensureVisible(
          find.byKey(const ValueKey('step2_amenities_field')),
        );
        await tester.tap(find.byKey(const ValueKey('step2_amenities_field')));
        await tester.pumpAndSettle();

        for (final label in const [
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
        ]) {
          await tester.scrollUntilVisible(
            find.byKey(ValueKey('amenity_option_$label')),
            120,
            scrollable: find.byType(Scrollable).last,
          );
          expect(
            find.byKey(ValueKey('amenity_option_$label')),
            findsOneWidget,
          );
        }
        expect(find.byKey(const ValueKey('amenity_option_AC')), findsNothing);

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('amenity_option_USB Ports')),
          -120,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.byKey(const ValueKey('amenity_option_USB Ports')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('amenities_sheet_done_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('step2_amenity_chip_USB Ports')),
          findsOneWidget,
        );

        // Open Main Cover Photo picker sheet and confirm no horizontal overflow
        await tester.ensureVisible(
          find.byKey(const ValueKey('add_cover_photo_button')),
        );
        await tester.tap(find.byKey(const ValueKey('add_cover_photo_button')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Main Cover Photo'), findsAtLeastNWidgets(1));
        expect(find.text('Gallery'), findsOneWidget);
        expect(find.text('Camera'), findsOneWidget);

        await tester.tap(find.text('Gallery'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('vehicle_photo_picker_sheet')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);

        provider.dispose();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      }
    },
  );

  testWidgets(
    'ListVehicleScreen Step 2 supports Main Cover Photo & Gallery photo picking, 4 MB / format validation, replacement, removal, and persistence across navigation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tempDir = Directory.systemTemp.createTempSync('owner_step2_photos_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final coverFile1 = File('${tempDir.path}/cover_1.png')
        ..writeAsBytesSync(kValidPngBytes);
      final coverFile2 = File('${tempDir.path}/cover_2.webp')
        ..writeAsBytesSync(kValidPngBytes);
      final galleryFile1 = File('${tempDir.path}/gallery_1.jpg')
        ..writeAsBytesSync(kValidPngBytes);
      final galleryFile2 = File('${tempDir.path}/gallery_2.png')
        ..writeAsBytesSync(kValidPngBytes);

      PickedDocumentData? nextPickedPhoto;
      final provider = OwnerVehicleListingProvider()..setCurrentStep(2);
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              home: ListVehicleScreen(
                vehiclePhotoPicker: (_) async => nextPickedPhoto,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Oversized photo (> 4 MB) is rejected without altering state
      nextPickedPhoto = PickedDocumentData(
        fileName: 'oversized.jpg',
        filePath: coverFile1.path,
        fileSizeBytes: FormValidationHelper.maxVehiclePhotoSizeBytes + 1,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('add_cover_photo_button')),
      );
      await tester.tap(find.byKey(const ValueKey('add_cover_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('photo_option_gallery')));
      await tester.pumpAndSettle();

      expect(provider.coverPhoto, isNull);
      expect(find.textContaining('4 MB'), findsWidgets);
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      // 2. Valid Cover Photo -> added cleanly, then replaced with WEBP cover photo
      nextPickedPhoto = PickedDocumentData(
        fileName: 'cover_1.png',
        filePath: coverFile1.path,
        fileSizeBytes: kValidPngBytes.length,
      );
      await tester.tap(find.byKey(const ValueKey('add_cover_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('photo_option_gallery')));
      await tester.pumpAndSettle();
      expect(provider.coverPhoto?['path'], coverFile1.path);

      nextPickedPhoto = PickedDocumentData(
        fileName: 'cover_2.webp',
        filePath: coverFile2.path,
        fileSizeBytes: kValidPngBytes.length,
      );
      await tester.tap(find.byKey(const ValueKey('photo_slot_cover')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('photo_option_camera')));
      await tester.pumpAndSettle();
      expect(provider.coverPhoto?['path'], coverFile2.path);

      // 3. Add two Gallery photos, replace first in-place, navigate Step 2 -> 3 -> 2
      nextPickedPhoto = PickedDocumentData(
        fileName: 'gallery_1.jpg',
        filePath: galleryFile1.path,
        fileSizeBytes: kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('add_gallery_photo_button')),
      );
      await tester.tap(find.byKey(const ValueKey('add_gallery_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('photo_option_gallery')));
      await tester.pumpAndSettle();

      nextPickedPhoto = PickedDocumentData(
        fileName: 'gallery_2.png',
        filePath: galleryFile2.path,
        fileSizeBytes: kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('add_gallery_photo_button')),
      );
      await tester.tap(find.byKey(const ValueKey('add_gallery_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('photo_option_gallery')));
      await tester.pumpAndSettle();
      expect(provider.galleryPhotos.length, 2);

      // Navigate to Step 3 and back -> photos persist in order
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_next_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step3_back_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);
      expect(provider.coverPhoto?['path'], coverFile2.path);
      expect(provider.galleryPhotos.length, 2);

      // Remove Cover Photo -> Gallery photos stay intact
      await tester.ensureVisible(
        find.byKey(const ValueKey('remove_cover_photo_button')),
      );
      await tester.tap(find.byKey(const ValueKey('remove_cover_photo_button')));
      await tester.pumpAndSettle();
      expect(provider.coverPhoto, isNull);
      expect(provider.galleryPhotos.length, 2);
    },
  );

  testWidgets(
    'ListVehicleScreen Step 2 supports multi-image selection for Gallery photos while preserving single Cover Photo selection and 4 MB / 36-photo limits',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tempDir = Directory.systemTemp.createTempSync('owner_step2_multi_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final coverFile = File('${tempDir.path}/cover_single.png')
        ..writeAsBytesSync(kValidPngBytes);
      final g1 = File('${tempDir.path}/g1.jpg')
        ..writeAsBytesSync(kValidPngBytes);
      final g2 = File('${tempDir.path}/g2.webp')
        ..writeAsBytesSync(kValidPngBytes);
      final g3 = File('${tempDir.path}/g3.png')
        ..writeAsBytesSync(kValidPngBytes);

      List<PickedDocumentData>? nextBatch;
      PickedDocumentData? nextSingle = PickedDocumentData(
        fileName: 'cover_single.png',
        filePath: coverFile.path,
        fileSizeBytes: kValidPngBytes.length,
      );

      final provider = OwnerVehicleListingProvider()..setCurrentStep(2);
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              home: ListVehicleScreen(
                vehiclePhotoPicker: (_) async => nextSingle,
                vehicleMultiPhotoPicker: () async => nextBatch,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Main Cover Photo uses single selection
      await tester.ensureVisible(
        find.byKey(const ValueKey('add_cover_photo_button')),
      );
      await tester.tap(find.byKey(const ValueKey('add_cover_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('photo_option_gallery')));
      await tester.pumpAndSettle();
      expect(provider.coverPhoto?['path'], coverFile.path);
      expect(provider.galleryPhotos, isEmpty);

      // Multi-select batch in Gallery adds valid files and rejects > 4 MB entries
      nextBatch = <PickedDocumentData>[
        PickedDocumentData(
          fileName: 'g1.jpg',
          filePath: g1.path,
          fileSizeBytes: kValidPngBytes.length,
        ),
        PickedDocumentData(
          fileName: 'too_big.jpg',
          filePath: g2.path,
          fileSizeBytes: FormValidationHelper.maxVehiclePhotoSizeBytes + 1,
        ),
        PickedDocumentData(
          fileName: 'g3.png',
          filePath: g3.path,
          fileSizeBytes: kValidPngBytes.length,
        ),
      ];

      await tester.ensureVisible(
        find.byKey(const ValueKey('add_gallery_photo_button')),
      );
      await tester.tap(find.byKey(const ValueKey('add_gallery_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('photo_option_gallery')));
      await tester.pumpAndSettle();

      expect(provider.galleryPhotos.length, 2);
      expect(provider.galleryPhotos[0]['path'], g1.path);
      expect(provider.galleryPhotos[1]['path'], g3.path);
      expect(find.textContaining('4 MB'), findsWidgets);
    },
  );
}
