import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/document_picker_service.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import '../../helpers/test_helpers.dart';
import '../../helpers/mock_services.dart';
import '../../helpers/test_fixtures.dart';

void main() {
  testWidgets(
    'Owner Preview Listing opens from Step 3 with unchecked box, shows updated Bus Details, Cover+Gallery photos, Amenities, Listing Status, and 3 Documents read-only',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      final fakePicker = FakeDocumentPickerService();

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ListVehicleScreen(
                documentPickerService: fakePicker,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Step 1 – enter Bus Details
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo 9600 Coach',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 01 ZZ 7788',
      );
      provider.setVehicleCategory('Tourist Bus');
      provider.setSeatingCapacity('45');
      provider.setAcType('AC');
      provider.setSeatingLayout('2+2 Pushback');
      provider.setFuelType('Diesel (BS-VI)');
      provider.setPricePerKm('28');
      provider.setBaseCity('Chennai');
      provider.setState('Tamil Nadu');
      provider.setMfgYear('2024');
      provider.setListingStatus('Paused');
      provider.setVehicleDescription('Panoramic touring coach');
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step1_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step1_next_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Step 2 – customize Cover Photo, Gallery Photo, and Website Amenities
      final tempDir = Directory.systemTemp.createTempSync('owner_preview_photo_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final coverPhotoFile = File('${tempDir.path}/cover_photo.png')
        ..writeAsBytesSync(kValidPngBytes);
      final galleryPhotoFile1 = File('${tempDir.path}/gallery_1.png')
        ..writeAsBytesSync(kValidPngBytes);
      final galleryPhotoFile2 = File('${tempDir.path}/gallery_2.png')
        ..writeAsBytesSync(kValidPngBytes);
      expect(provider.setCoverPhoto(coverPhotoFile.path), isTrue);
      expect(provider.addGalleryPhoto(galleryPhotoFile1.path), isTrue);
      expect(provider.addGalleryPhoto(galleryPhotoFile2.path), isTrue);
      provider.setSelectedAmenities(['USB Ports', 'GPS Tracking', 'Pushback Seats']);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_next_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Step 3 – upload Vehicle RC document; keep confirmation checkbox UNCHECKED
      fakePicker.nextCameraResult = PickedDocumentData(
        fileName: 'volvo_rc_doc.png',
        bytes: kValidPngBytes,
        fileSizeBytes: kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_upload_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_upload_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_camera')));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_preview_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_preview_button')));
      await tester.pumpAndSettle();

      expect(find.byType(OwnerListingPreviewScreen), findsOneWidget);
      expect(find.text('Volvo 9600 Coach'), findsOneWidget);
      expect(find.text('TN 01 ZZ 7788'), findsNWidgets(2));
      expect(find.text('Tourist Bus'), findsNWidgets(2));
      expect(find.text('45 Seater'), findsOneWidget);
      expect(find.text('2024 Model'), findsOneWidget);
      expect(find.text('₹28/km'), findsOneWidget);
      expect(find.text('Status: Paused'), findsOneWidget);
      expect(find.text('Panoramic touring coach'), findsOneWidget);
      expect(find.textContaining('Chennai'), findsWidgets);
      expect(find.text('AC Type'), findsOneWidget);
      expect(find.text('2+2 Pushback'), findsOneWidget);
      expect(find.text('Diesel (BS-VI)'), findsOneWidget);

      // Photos: Cover Photo primary + thumbnails switchable on tap
      expect(find.text('Cover Photo'), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_preview_thumbnail_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_preview_thumbnail_1')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('owner_preview_thumbnail_1')));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsOneWidget);
      await tester.tap(find.text('Main Image'));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsNothing);

      // Website Amenities rendered
      await tester.scrollUntilVisible(
        find.text('GPS Tracking'),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('owner_preview_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('USB Ports'), findsOneWidget);
      expect(find.text('GPS Tracking'), findsOneWidget);
      expect(find.text('Pushback Seats'), findsOneWidget);

      // Only the 3 documents shown (no Insurance or PUC)
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('owner_preview_doc_fitness')),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('owner_preview_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.byKey(const ValueKey('owner_preview_doc_rc')), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_preview_doc_permit')), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_preview_doc_fitness')), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_preview_doc_insurance')), findsNothing);
      expect(find.byKey(const ValueKey('owner_preview_doc_puc')), findsNothing);
      expect(find.textContaining('volvo_rc_doc.png'), findsOneWidget);
      expect(find.text('Uploaded'), findsOneWidget);
      expect(find.text('Not uploaded'), findsNWidgets(2));

      // Back to Step 3 preserves state
      await tester.tap(find.byKey(const ValueKey('owner_preview_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(ListVehicleScreen), findsOneWidget);
      expect(provider.currentStep, 3);
      expect(provider.uploadedDocuments, {'rc'});
    },
  );

  testWidgets(
    'OwnerListingPreviewScreen distinguishes empty/missing fields cleanly on a blank listing',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      final data = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: '   ',
        regNumber: '',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: OwnerListingPreviewScreen(data: data),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No vehicle photos uploaded'), findsOneWidget);
      expect(find.text('Not provided'), findsWidgets);
      expect(find.text('Tamil Nadu'), findsOneWidget);
      expect(find.text('No amenities selected'), findsOneWidget);
      expect(find.text('Not uploaded'), findsNWidgets(3));
      expect(find.text('Service Areas'), findsNothing);
    },
  );
}
