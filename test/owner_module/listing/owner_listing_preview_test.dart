import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/document_picker_service.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import '../../helpers/test_helpers.dart';
import '../../helpers/mock_services.dart';
import '../../helpers/test_fixtures.dart';

void main() {
  testWidgets(
    'Owner Preview Listing opens from Step 3 with unchecked box, shows actual Owner data & documents read-only, and preserves Step 3 state on Back',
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

      // Step 1 – enter actual vehicle details
      provider.setVehicleType('Luxury Bus');
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo 9600 Coach',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 01 ZZ 7788',
      );
      provider.setSeatingCapacity('45 Seats');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      provider.confirmAcFacilitySelection(facilityType: 'Dual Chiller');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Step 2 – customize photos, amenities (with sub-amenity under Others), service area, trip types
      final tempDir = Directory.systemTemp.createTempSync('owner_preview_photo_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final additionalPhotoFile = File('${tempDir.path}/side_view.png')
        ..writeAsBytesSync(kValidPngBytes);
      provider.addPhoto({
        'label': 'Side View',
        'path': additionalPhotoFile.path,
      });
      provider.toggleAmenity('Others');
      provider.toggleAmenity('GPS Tracker');
      provider.addServiceDistrict('Chennai');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Step 3 – upload RC document; keep confirmation checkbox UNCHECKED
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

      expect(provider.confirmedAccuracy, isFalse);

      // Tap Preview Listing without checking confirmation box
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_preview_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_preview_button')));
      await tester.pumpAndSettle();

      expect(find.byType(OwnerListingPreviewScreen), findsOneWidget);
      expect(find.text('Listing Preview'), findsOneWidget);

      // Actual Step 1 & Step 2 data displayed
      expect(find.text('Volvo 9600 Coach'), findsOneWidget);
      expect(find.text('TN 01 ZZ 7788'), findsNWidgets(2));
      expect(find.text('Luxury Bus'), findsNWidgets(2));
      expect(find.text('45 Seater'), findsOneWidget);
      expect(find.text('2024 Model'), findsOneWidget);
      expect(find.text('Yes'), findsOneWidget);
      expect(find.textContaining('Chennai'), findsWidgets);
      expect(find.text('One Way'), findsOneWidget);
      expect(find.text('Round Trip'), findsOneWidget);
      expect(find.text('Outstation'), findsOneWidget);

      // Photos: Exterior primary + thumbnails (Interior, Side View) switchable on tap
      expect(find.text('Exterior'), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_preview_thumbnail_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_preview_thumbnail_1')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('owner_preview_thumbnail_1')));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsOneWidget);
      await tester.tap(find.text('Main Image'));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsNothing);

      // Amenities: selected core + GPS Tracker shown, 'Others' suppressed, unselected excluded
      await tester.scrollUntilVisible(
        find.text('GPS Tracker'),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('owner_preview_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('GPS Tracker'), findsOneWidget);
      expect(find.text('AC'), findsOneWidget);
      expect(find.text('Others'), findsNothing);
      expect(find.text('Wi-Fi'), findsNothing);

      // Documents: RC uploaded filename/status, others Not uploaded, no 'Verified' badge
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('owner_preview_doc_puc')),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('owner_preview_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.textContaining('volvo_rc_doc.png'), findsOneWidget);
      expect(find.text('Uploaded'), findsOneWidget);
      expect(find.text('Not uploaded'), findsNWidgets(4));
      expect(find.text('Verified'), findsNothing);

      // Strictly read-only: no customer booking / wishlist / share / enquiry / edit / submit controls
      expect(find.text('Book Now'), findsNothing);
      expect(find.text('Submit for Review'), findsNothing);
      expect(find.text('Upload'), findsNothing);
      expect(find.text('Per Km ₹159'), findsNothing);
      expect(find.text('(1.2k reviews)'), findsNothing);
      expect(find.byIcon(Icons.favorite_rounded), findsNothing);
      expect(find.byIcon(Icons.share_outlined), findsNothing);

      // Return to Step 3 via Preview Back button
      await tester.tap(find.byKey(const ValueKey('owner_preview_back_button')));
      await tester.pumpAndSettle();

      expect(find.byType(OwnerListingPreviewScreen), findsNothing);
      expect(find.byType(ListVehicleScreen), findsOneWidget);
      expect(provider.currentStep, 3);
      expect(provider.confirmedAccuracy, isFalse);
      expect(provider.uploadedDocuments, {'rc'});
      expect(
        provider.getSelectedDocument('rc')?.fileName,
        'volvo_rc_doc.png',
      );
      expect(provider.photos.length, 3);
      expect(provider.selectedAmenities, contains('GPS Tracker'));
      expect(provider.serviceDistricts, contains('Chennai'));
    },
  );

  testWidgets(
    'OwnerListingPreviewScreen distinguishes empty/missing listing fields without showing dummy placeholders',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      // Clear default seeded photos, amenities, service areas, and trip types
      provider.removePhotoAt(1);
      provider.removePhotoAt(0);
      for (final amenity in provider.selectedAmenities.toList()) {
        provider.toggleAmenity(amenity);
      }
      for (final area in provider.serviceDistricts.toList()) {
        provider.removeServiceDistrict(area);
      }
      for (final trip in provider.selectedTripTypes.toList()) {
        provider.toggleTripType(trip);
      }
      provider.setSeatingCapacity('');
      provider.setMfgYear('');
      provider.setLuggageSpace('');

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
      expect(find.text('No amenities selected'), findsOneWidget);
      expect(find.text('Not uploaded'), findsNWidgets(5));
      expect(find.text('Force Traveller'), findsNothing);
      expect(find.text('TN 38 AB 4567'), findsNothing);
      expect(find.text('Luxury Tourist Bus'), findsNothing);
    },
  );

  testWidgets(
    'OwnerListingPreviewScreen switches thumbnails cleanly with primary fallback & Main Image reset, and Step 2 preserves deletion/addition order across navigation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1. Exterior missing -> Interior primary, additional thumbnails without duplication, reset works
      final noExtProvider = OwnerVehicleListingProvider();
      addTearDown(noExtProvider.dispose);
      noExtProvider.clearExteriorPhoto();
      noExtProvider.addAdditionalPhoto(
        'Assets/traveller_module/home_assets/tembo_image_2.png',
        label: 'Side View',
      );
      noExtProvider.addAdditionalPhoto(
        'Assets/traveller_module/home_assets/tembo_image_3.png',
        label: 'Dashboard',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: OwnerListingPreviewScreen(
            data: OwnerListingPreviewData.fromListingState(
              noExtProvider,
              vehicleName: 'Volvo Coach',
              regNumber: 'TN 38 AB 4567',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Primary is Interior; thumbnail strip shows Side View (index 0) and Dashboard (index 1)
      expect(find.byKey(const ValueKey('owner_preview_thumbnail_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_preview_thumbnail_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_preview_thumbnail_2')), findsNothing);
      expect(find.text('Interior'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('owner_preview_thumbnail_1')));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsOneWidget);
      expect(find.text('Dashboard'), findsNWidgets(2));

      await tester.tap(find.text('Main Image'));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsNothing);
      expect(find.text('Interior'), findsOneWidget);

      // 2. Step 2 delete first additional photo, add new one, and verify canonical order across navigation
      final provider = OwnerVehicleListingProvider()..setCurrentStep(2);
      addTearDown(provider.dispose);
      provider.addAdditionalPhoto(
        'Assets/traveller_module/home_assets/tembo_image_2.png',
      );
      provider.addAdditionalPhoto(
        'Assets/traveller_module/home_assets/tembo_image_3.png',
      );
      provider.addAdditionalPhoto(
        'Assets/traveller_module/home_assets/tembo_image_4.png',
      );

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

      // Delete first additional photo ('Side View')
      await tester.ensureVisible(
        find.byKey(const ValueKey('remove_additional_photo_0')),
      );
      await tester.tap(
        find.byKey(const ValueKey('remove_additional_photo_0')),
      );
      await tester.pumpAndSettle();
      expect(provider.additionalPhotos.map((p) => p['label']).toList(), [
        'Dashboard',
        'Back View',
      ]);

      // Add a new photo -> appended with unused 'Side View'; verify Step 2 -> Step 3 -> Step 2 persistence
      provider.addAdditionalPhoto(
        'Assets/traveller_module/home_assets/tembo_image_5.png',
      );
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
      expect(
        provider.photos.map((p) => p['label']).toList(),
        ['Exterior', 'Interior', 'Dashboard', 'Back View', 'Side View'],
      );
    },
  );

  testWidgets(
    'OwnerListingPreviewScreen displays actual selected AC Facility Type instead of generic Available',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      provider.setVehicleType('Luxury Bus');
      provider.setSeatingCapacity('44');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      provider.confirmAcFacilitySelection(facilityType: 'Single Chiller');

      final previewData = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Volvo 9600',
        regNumber: 'TN 38 AB 1234',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: OwnerListingPreviewScreen(data: previewData),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('AC Facility'),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('owner_preview_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('AC Facility'), findsOneWidget);
      expect(find.text('Available'), findsOneWidget);
      expect(find.text('AC Facility Type'), findsOneWidget);
      expect(find.text('Single Chiller'), findsOneWidget);
    },
  );
}
