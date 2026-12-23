import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/owner_module/listing/presentation/document_preview_dialog.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/document_picker_service.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import '../../helpers/test_helpers.dart';
import '../../helpers/mock_services.dart';
import '../../helpers/test_fixtures.dart';

void main() {
  testWidgets(
    'ListVehicleScreen Steps 2 & 3 validate mandatory/optional/conditional fields, file format/size, checkbox dependency, and backend error mapping',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      // File format & strictly-below-5-MB validation across all 5 document fields
      for (final docKey in ['rc', 'insurance', 'fitness', 'permit', 'puc']) {
        provider.removeUploadedDocument(docKey);
        expect(
          provider.validateAndUploadDocument(
            docKey: docKey,
            fileNameOrPath: '$docKey.exe',
            fileSizeBytes: 1024,
          ),
          isNotNull,
        );
        expect(provider.uploadedDocuments.contains(docKey), isFalse);

        // Exact 5 MB (5 * 1024 * 1024 bytes) must be rejected
        expect(
          provider.validateAndUploadDocument(
            docKey: docKey,
            fileNameOrPath: '$docKey.pdf',
            fileSizeBytes: FormValidationHelper.maxDocumentSizeBytes,
          ),
          contains('5 MB'),
        );
        expect(provider.uploadedDocuments.contains(docKey), isFalse);

        // Above 5 MB must be rejected
        expect(
          provider.validateAndUploadDocument(
            docKey: docKey,
            fileNameOrPath: '$docKey.jpg',
            fileSizeBytes: 6 * 1024 * 1024,
          ),
          contains('5 MB'),
        );
        expect(provider.uploadedDocuments.contains(docKey), isFalse);

        // Strictly below 5 MB (5 MB - 1 byte) must be accepted
        expect(
          provider.validateAndUploadDocument(
            docKey: docKey,
            fileNameOrPath: '$docKey.jpeg',
            fileSizeBytes: FormValidationHelper.maxDocumentSizeBytes - 1,
          ),
          isNull,
        );
        expect(provider.uploadedDocuments.contains(docKey), isTrue);
      }
      // Keep rc, insurance, and fitness uploaded while testing general backend errors;
      // optional permit/puc remain empty
      provider.removeUploadedDocument('permit');
      provider.removeUploadedDocument('puc');

      // Backend field-specific error mapping + non-arbitrary general error handling
      final fieldMapped = provider.applyBackendValidationErrors(
        {
          'error': true,
          'error_msg': 'Validation failed',
          'errors': {
            'reg_number': 'Registration number is invalid',
            'rc': 'RC certificate must be uploaded',
          },
        },
        vehicleName: 'Force Traveller',
        regNumber: 'TN 38 AB 4567',
      );
      expect(fieldMapped.invalidFields, {'reg_number', 'doc_rc'});
      expect(fieldMapped.message, 'Validation failed');

      provider.setVehicleType('Mini Bus');
      provider.setSeatingCapacity('17 Seats');
      provider.setMfgYear('2022');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      provider.setAcFacilityType('Single Chiller');
      provider.clearAllValidationState();
      final unmappedGeneral = provider.applyBackendValidationErrors(
        {
          'error': true,
          'error_msg': 'Service temporarily unavailable',
        },
        vehicleName: 'Force Traveller',
        regNumber: 'TN 38 AB 4567',
      );
      expect(unmappedGeneral.invalidFields, isEmpty);
      expect(unmappedGeneral.message, 'Service temporarily unavailable');
      provider.clearAllValidationState();

      // Step 1 mandatory fields (including Mfg. Year and Luggage Space) block when empty
      provider.setMfgYear('');
      provider.setLuggageSpace('');
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Force Traveller',
          regNumber: 'TN 38 AB 4567',
        ),
        isFalse,
      );
      expect(provider.step1InvalidFields, {'mfg_year', 'luggage_space'});
      expect(
        provider.buildSaveDetailsPayload(
          vehicleName: 'Force Traveller',
          regNumber: 'TN 38 AB 4567',
        ),
        isNull,
      );

      // Fill Mfg. Year & Luggage Space -> Step 1 passes cleanly
      provider.setMfgYear('2022');
      provider.setLuggageSpace('Yes');
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Force Traveller',
          regNumber: 'TN 38 AB 4567',
        ),
        isTrue,
      );
      expect(provider.step1InvalidFields, isEmpty);

      // Step 2: Replacing Exterior with an additional photo still fails (both Exterior & Interior required)
      provider.removePhotoAt(0);
      provider.addPhoto({
        'label': 'Side View',
        'path': 'Assets/traveller_module/home_assets/tembo_image_1.png',
      });
      provider.removeServiceDistrict('Coimbatore');
      provider.removeServiceDistrict('Ooty');
      provider.toggleTripType('One Way');
      provider.toggleTripType('Round Trip');
      provider.toggleTripType('Outstation');
      // Clear optional Amenities to prove amenities never block Step 2
      for (final amenity in provider.selectedAmenities.toList()) {
        provider.toggleAmenity(amenity);
      }
      provider.setCurrentStep(2);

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

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);
      expect(
        provider.step2InvalidFields,
        containsAll(['photos', 'service_area', 'trip_types']),
      );

      final photosCard = tester.widget<Container>(
        find.byKey(const ValueKey('vehicle_photos_card')),
      );
      expect(
        ((photosCard.decoration! as BoxDecoration).border! as Border).top.color,
        FormValidationHelper.errorBorderColor,
      );

      // Adding district back does not clear red border until Next is clicked again
      provider.addServiceDistrict('Chennai');
      await tester.pumpAndSettle();
      expect(provider.step2InvalidFields, contains('service_area'));

      // Restore Exterior photo & trip type (with empty Amenities still) -> Step 3 succeeds
      provider.addPhoto({
        'label': 'Exterior',
        'path': 'Assets/traveller_module/home_assets/tembo_image_1.png',
      });
      provider.toggleTripType('One Way');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Checkbox initially unchecked -> Submit for Review is disabled & payload null
      expect(provider.confirmedAccuracy, isFalse);
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const ValueKey('listing_submit_button')),
            )
            .onPressed,
        isNull,
      );
      expect(
        provider.buildSubmitReviewPayload(
          vehicleName: 'Force Traveller',
          regNumber: 'TN 38 AB 4567',
        ),
        isNull,
      );

      // Check checkbox -> enabled -> submit without Fitness highlights Fitness Certificate red
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_confirm_checkbox')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_confirm_checkbox')));
      await tester.pumpAndSettle();
      expect(provider.confirmedAccuracy, isTrue);
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const ValueKey('listing_submit_button')),
            )
            .onPressed,
        isNotNull,
      );

      // Remove Fitness while RC & Insurance uploaded and Permit/PUC empty -> highlights ONLY doc_fitness
      provider.removeUploadedDocument('fitness');
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_submit_button')));
      await tester.pumpAndSettle();
      expect(provider.step3InvalidFields, {'doc_fitness'});
      final fitnessTile = tester.widget<Container>(
        find.byKey(const ValueKey('doc_fitness_tile')),
      );
      expect(
        ((fitnessTile.decoration! as BoxDecoration).border! as Border).top.color,
        FormValidationHelper.errorBorderColor,
      );

      // Remove mandatory RC too -> highlights RC and Fitness while leaving optional Permit/PUC unmarked
      provider.removeUploadedDocument('rc');
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_submit_button')));
      await tester.pumpAndSettle();
      expect(provider.step3InvalidFields, {'doc_rc', 'doc_fitness'});
      expect(
        provider.step3InvalidFields,
        isNot(contains('doc_permit')),
      );
      expect(
        provider.step3InvalidFields,
        isNot(contains('doc_puc')),
      );

      // Uncheck disables button again
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_confirm_checkbox')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_confirm_checkbox')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const ValueKey('listing_submit_button')),
            )
            .onPressed,
        isNull,
      );

      // Re-upload RC & upload Fitness (leave optional Permit/PUC empty) + check checkbox -> is_confirmed: 1
      expect(
        provider.validateAndUploadDocument(
          docKey: 'rc',
          fileNameOrPath: 'rc.pdf',
          fileSizeBytes: 1024,
        ),
        isNull,
      );
      expect(
        provider.validateAndUploadDocument(
          docKey: 'fitness',
          fileNameOrPath: 'fitness.png',
          fileSizeBytes: 2 * 1024 * 1024,
        ),
        isNull,
      );
      await tester.tap(find.byKey(const ValueKey('listing_confirm_checkbox')));
      await tester.pumpAndSettle();
      final submitPayload = provider.buildSubmitReviewPayload(
        vehicleName: 'Force Traveller',
        regNumber: 'TN 38 AB 4567',
      );
      expect(submitPayload?['is_confirmed'], 1);
    },
  );

  testWidgets(
    'ListVehicleScreen Step 3 supports real document picking (camera/gallery/files), validation, state preservation, and in-app image/PDF preview',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      // Initially NO document is marked uploaded and NO checkmark appears
      expect(provider.uploadedDocuments, isEmpty);
      expect(provider.selectedDocuments, isEmpty);

      // Provider-level format, boundary (< 5 MB vs == 5 MB vs > 5 MB), empty, and unreadable checks
      expect(
        provider.applyPickedDocument(
          'rc',
          const PickedDocumentData.error(
            'Unable to read selected file. Please choose a valid PDF, JPG, or PNG file.',
          ),
        ),
        contains('Unable to read'),
      );
      expect(
        provider.applyPickedDocument(
          'rc',
          PickedDocumentData(
            fileName: 'empty.pdf',
            bytes: Uint8List(0),
            fileSizeBytes: 0,
          ),
        ),
        contains('empty'),
      );
      expect(
        provider.applyPickedDocument(
          'rc',
          PickedDocumentData(
            fileName: 'exact_5mb.pdf',
            bytes: Uint8List(FormValidationHelper.maxDocumentSizeBytes),
            fileSizeBytes: FormValidationHelper.maxDocumentSizeBytes,
          ),
        ),
        contains('5 MB'),
      );
      expect(
        provider.applyPickedDocument(
          'rc',
          PickedDocumentData(
            fileName: 'over_5mb.jpg',
            bytes: Uint8List(FormValidationHelper.maxDocumentSizeBytes + 1024),
            fileSizeBytes: FormValidationHelper.maxDocumentSizeBytes + 1024,
          ),
        ),
        contains('5 MB'),
      );
      expect(
        provider.applyPickedDocument(
          'rc',
          PickedDocumentData(
            fileName: 'notes.txt',
            bytes: Uint8List.fromList(utf8.encode('plain text')),
            fileSizeBytes: 10,
          ),
        ),
        contains('Invalid file format'),
      );
      // Valid JPG just below 5 MB (5 MB - 1 byte) accepted
      expect(
        provider.validateAndUploadDocument(
          docKey: 'permit',
          fileNameOrPath: 'permit_below_5mb.jpg',
          bytes: Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF]),
          fileSizeBytes: FormValidationHelper.maxDocumentSizeBytes - 1,
        ),
        isNull,
      );
      expect(provider.uploadedDocuments.contains('permit'), isTrue);
      provider.removeUploadedDocument('permit');

      final fakePicker = FakeDocumentPickerService();
      provider.setCurrentStep(3);

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              home: ListVehicleScreen(
                documentPickerService: fakePicker,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // All 5 tiles initially display Upload buttons and zero green checkmarks
      for (final docKey in ['rc', 'insurance', 'fitness', 'permit', 'puc']) {
        expect(
          find.byKey(ValueKey('doc_${docKey}_upload_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(ValueKey('doc_${docKey}_checkmark')),
          findsNothing,
        );
      }

      // 1. User cancellation from Camera leaves RC unuploaded without error
      fakePicker.nextCameraResult = null;
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_upload_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_upload_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_upload_options_sheet')),
        findsOneWidget,
      );
      expect(find.text('Take Photo'), findsOneWidget);
      expect(find.text('Choose from Gallery'), findsOneWidget);
      expect(find.text('Browse Files'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('upload_option_camera')));
      await tester.pumpAndSettle();
      expect(provider.uploadedDocuments.contains('rc'), isFalse);
      expect(find.byKey(const ValueKey('doc_rc_checkmark')), findsNothing);

      // 2. Take Photo (Camera) with valid PNG uploads RC & reveals checkmark + eye icon
      fakePicker.nextCameraResult = PickedDocumentData(
        fileName: 'rc_camera.png',
        bytes: kValidPngBytes,
        fileSizeBytes: kValidPngBytes.length,
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_upload_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_camera')));
      await tester.pumpAndSettle();
      expect(provider.uploadedDocuments.contains('rc'), isTrue);
      expect(provider.getSelectedDocument('rc')?.fileName, 'rc_camera.png');
      expect(find.byKey(const ValueKey('doc_rc_checkmark')), findsOneWidget);
      expect(find.byKey(const ValueKey('doc_rc_view_button')), findsOneWidget);

      // 3. Invalid replacement on RC does NOT overwrite previously valid RC document
      fakePicker.nextFileResult = PickedDocumentData(
        fileName: 'bad_rc.exe',
        bytes: Uint8List.fromList([1, 2, 3]),
        fileSizeBytes: 3,
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_checkmark')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_files')));
      await tester.pumpAndSettle();
      expect(provider.getSelectedDocument('rc')?.fileName, 'rc_camera.png');
      expect(find.textContaining('Invalid file format'), findsOneWidget);
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      // 4. Browse Files with valid PDF uploads Insurance Certificate
      final samplePdfBytes = Uint8List.fromList(
        utf8.encode('%PDF-1.4\n1 0 obj\n<<>>\nendobj\ntrailer\n<<>>\n%%EOF'),
      );
      fakePicker.nextFileResult = PickedDocumentData(
        fileName: 'insurance_policy.pdf',
        bytes: samplePdfBytes,
        fileSizeBytes: samplePdfBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_files')));
      await tester.pumpAndSettle();
      expect(provider.uploadedDocuments.contains('insurance'), isTrue);
      expect(
        provider.getSelectedDocument('insurance')?.fileName,
        'insurance_policy.pdf',
      );
      expect(
        find.byKey(const ValueKey('doc_insurance_checkmark')),
        findsOneWidget,
      );

      // 5. Choose from Gallery uploads Fitness Certificate
      fakePicker.nextGalleryResult = PickedDocumentData(
        fileName: 'fitness_gallery.png',
        bytes: kValidPngBytes,
        fileSizeBytes: kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_fitness_upload_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_fitness_upload_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_gallery')));
      await tester.pumpAndSettle();
      expect(provider.uploadedDocuments.contains('fitness'), isTrue);
      expect(
        provider.getSelectedDocument('fitness')?.fileName,
        'fitness_gallery.png',
      );

      // 6. Optional Permit & PUC remain optional -> mandatory check passes without them
      expect(provider.computeStep3InvalidFields(), isEmpty);

      // 7. Tap Eye icon on RC (PNG) -> opens in-app image preview with correct document & closes
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_view_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_view_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('document_image_interactive_viewer')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('document_preview_title')))
            .data,
        'Registration Certificate (RC)',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('document_preview_subtitle')),
            )
            .data,
        contains('rc_camera.png'),
      );
      await tester.tap(
        find.byKey(const ValueKey('document_preview_close_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsNothing,
      );

      // 8. Tap Eye icon on Insurance (PDF) -> opens in-app PDF viewer with correct document & closes
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_insurance_view_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_insurance_view_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        find.byKey(const ValueKey('document_pdf_preview_dialog')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('document_pdf_viewer')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('document_preview_title')))
            .data,
        'Insurance Certificate',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('document_preview_subtitle')),
            )
            .data,
        contains('insurance_policy.pdf'),
      );
      await tester.tap(
        find.byKey(const ValueKey('document_preview_close_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_pdf_preview_dialog')),
        findsNothing,
      );

      // 9. Each of the 5 document keys maintains its own independent selected file
      expect(
        provider.validateAndUploadDocument(
          docKey: 'permit',
          fileNameOrPath: 'permit.pdf',
          bytes: samplePdfBytes,
          fileSizeBytes: samplePdfBytes.length,
        ),
        isNull,
      );
      expect(
        provider.validateAndUploadDocument(
          docKey: 'puc',
          fileNameOrPath: 'puc.png',
          bytes: kValidPngBytes,
          fileSizeBytes: kValidPngBytes.length,
        ),
        isNull,
      );
      expect(provider.selectedDocuments.keys.toSet(), {
        'rc',
        'insurance',
        'fitness',
        'permit',
        'puc',
      });

      // 10. Empty/unreadable document preview handles missing bytes/path safely
      expect(provider.getSelectedDocument('nonexistent'), isNull);
      final dialogFuture = showInAppDocumentPreviewDialog(
        tester.element(find.byType(ListVehicleScreen)),
        docTitle: 'Unreadable Document',
        document: const VehicleDocumentFile(
          docKey: 'permit',
          fileName: 'missing.png',
          extension: 'png',
          fileSizeBytes: 128,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsOneWidget,
      );
      expect(
        find.textContaining('unavailable or unreadable'),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('document_preview_close_button')),
      );
      await tester.pumpAndSettle();
      await dialogFuture;
    },
  );

  testWidgets(
    'ListVehicleScreen supports backward navigation (2->1, 3->2, 3->1) via Back and tappable completed stepper steps while preserving all data, previews, and forward validation',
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
              home: ListVehicleScreen(
                documentPickerService: fakePicker,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // Future incomplete steps cannot be skipped from Step 1
      await tester.tap(find.byKey(const ValueKey('stepper_step_2')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      await tester.tap(find.byKey(const ValueKey('stepper_label_3')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // Populate custom Step 1 fields and advance to Step 2
      provider.setVehicleType('Mini Bus');
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'BharatBenz Glider',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 09 XY 9988',
      );
      provider.setSeatingCapacity('32 Seats');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('No');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      provider.confirmAcFacilitySelection(facilityType: 'Dual Chiller');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Future Step 3 cannot be skipped from Step 2
      await tester.tap(find.byKey(const ValueKey('stepper_step_3')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Modify Step 2 selections (photo, amenity, district, trip type)
      provider.addPhoto({
        'label': 'Side View',
        'path': 'Assets/traveller_module/home_assets/tembo_image_1.png',
      });
      provider.toggleAmenity('Wi-Fi');
      provider.addServiceDistrict('Madurai');
      provider.toggleTripType('Local Trip');
      await tester.pumpAndSettle();

      // Step 2 -> Step 1 via bottom < Back button (allowed even if Step 2 were incomplete)
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_back_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // Verify all Step 1 values remained populated
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('vehicle_name_input')))
            .controller
            ?.text,
        'BharatBenz Glider',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('reg_number_input')))
            .controller
            ?.text,
        'TN 09 XY 9988',
      );
      expect(provider.vehicleType, 'Mini Bus');
      expect(provider.seatingCapacity, '32 Seats');
      expect(provider.mfgYear, '2024');
      expect(provider.luggageSpace, 'No');

      // Advance forward Step 1 -> Step 2 -> Step 3
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Verify Step 2 data was preserved after returning to Step 1
      expect(provider.photos.length, 3);
      expect(provider.selectedAmenities, contains('Wi-Fi'));
      expect(provider.serviceDistricts, contains('Madurai'));
      expect(provider.selectedTripTypes, contains('Local Trip'));

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Upload real documents on Step 3 & toggle confirmation checkbox
      fakePicker.nextCameraResult = PickedDocumentData(
        fileName: 'rc_nav_test.png',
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

      fakePicker.nextGalleryResult = PickedDocumentData(
        fileName: 'ins_nav_test.png',
        bytes: kValidPngBytes,
        fileSizeBytes: kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_gallery')));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_confirm_checkbox')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_confirm_checkbox')));
      await tester.pumpAndSettle();
      expect(provider.confirmedAccuracy, isTrue);

      // Step 3 -> Step 2 via bottom < Back button (allowed even though Fitness is still missing)
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step3_back_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Step 2 -> Step 1 via tappable completed Step 1 label in progress indicator
      await tester.tap(find.byKey(const ValueKey('stepper_label_1')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // Return forward to Step 3 cleanly and test direct Step 3 -> Step 1 via completed Step 1 circle
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Step 3 -> Step 1 directly by tapping completed Step 1 circle
      await tester.tap(find.byKey(const ValueKey('stepper_step_1')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // Re-validate on forward navigation: clearing Vehicle Name blocks advancing
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        '',
      );
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(provider.step1InvalidFields, {'vehicle_name'});

      // Restore Vehicle Name & move forward to Step 2, then test Step 3 -> Step 2 via completed Step 2 circle
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'BharatBenz Glider',
      );
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      await tester.tap(find.byKey(const ValueKey('stepper_step_2')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Return to Step 3 and verify previously uploaded RC & Insurance & checkbox state are intact and previewable
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);
      expect(provider.uploadedDocuments, {'rc', 'insurance'});
      expect(provider.confirmedAccuracy, isTrue);

      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_view_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_view_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('document_preview_subtitle')),
            )
            .data,
        contains('rc_nav_test.png'),
      );
      await tester.tap(
        find.byKey(const ValueKey('document_preview_close_button')),
      );
      await tester.pumpAndSettle();

      // Submission validation still blocks while Fitness is missing
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_submit_button')));
      await tester.pumpAndSettle();
      expect(provider.step3InvalidFields, {'doc_fitness'});
    },
  );

  testWidgets(
    'ListVehicleScreen handles Android system Back and AppBar Back across modals, preview dialog, Steps 3->2->1, and exit to previous screen while preserving data',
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
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ListVehicleScreen(
                              documentPickerService: fakePicker,
                            ),
                          ),
                        );
                      },
                      child: const Text('Open Listing'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Listing'));
      await tester.pumpAndSettle();
      expect(find.text('List Vehicles'), findsOneWidget);
      expect(provider.currentStep, 1);

      // Fill Step 1 and advance to Step 2
      provider.setVehicleType('Mini Bus');
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Ashok Leyland Oyster',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 45 CD 1122',
      );
      provider.setSeatingCapacity('21 Seats');
      provider.setMfgYear('2023');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+1');
      provider.setAcFacilityType('Single Chiller');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Modify Step 2 state and advance to Step 3
      provider.addServiceDistrict('Trichy');
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Upload RC document on Step 3
      fakePicker.nextCameraResult = PickedDocumentData(
        fileName: 'rc_sys_back.png',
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

      // 1. Upload bottom sheet open -> System Back dismisses bottom sheet FIRST (stays on Step 3)
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_upload_options_sheet')),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_upload_options_sheet')),
        findsNothing,
      );
      expect(provider.currentStep, 3);
      expect(find.text('List Vehicles'), findsOneWidget);

      // 2. Document preview dialog open -> System Back closes preview FIRST (stays on Step 3)
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_view_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_view_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsNothing,
      );
      expect(provider.currentStep, 3);
      expect(find.text('List Vehicles'), findsOneWidget);

      // 3. System Back on Step 3 -> Step 2 (never exits screen)
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);
      expect(find.text('List Vehicles'), findsOneWidget);
      expect(provider.serviceDistricts, contains('Trichy'));

      // 4. System Back on Step 2 -> Step 1 (never exits screen)
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(find.text('List Vehicles'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('vehicle_name_input')))
            .controller
            ?.text,
        'Ashok Leyland Oyster',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('reg_number_input')))
            .controller
            ?.text,
        'TN 45 CD 1122',
      );
      expect(provider.uploadedDocuments, {'rc'});
      expect(provider.getSelectedDocument('rc')?.fileName, 'rc_sys_back.png');

      // 5. Verify AppBar Back arrow steps back 3->2->1 without duplicate navigation
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      await tester.tap(find.byKey(const ValueKey('listing_appbar_back_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      await tester.tap(find.byKey(const ValueKey('listing_appbar_back_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // 6. System Back on Step 1 -> exits back to previous screen ('Open Listing')
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('List Vehicles'), findsNothing);
      expect(find.text('Open Listing'), findsOneWidget);
    },
  );

  testWidgets(
    'ListVehicleScreen handles Android edge-swipe predictive Back gestures (3->2->1->previous), modal/preview dismissal, cancel, and preserves data',
    (WidgetTester tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const MethodCodec codec = StandardMethodCodec();
      Future<void> dispatchBackGesture(String method, [Object? args]) async {
        final ByteData data = codec.encodeMethodCall(MethodCall(method, args));
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.backGesture.name,
          data,
          (ByteData? reply) {},
        );
      }

      Future<void> performEdgeSwipeBack({bool commit = true}) async {
        await dispatchBackGesture('startBackGesture', <String, Object?>{
          'touchOffset': <double>[8.0, 400.0],
          'progress': 0.0,
          'swipeEdge': 0,
        });
        await tester.pump();
        await dispatchBackGesture(
          'updateBackGestureProgress',
          <String, Object?>{
            'touchOffset': <double>[140.0, 400.0],
            'progress': 0.5,
            'swipeEdge': 0,
          },
        );
        await tester.pump();
        await dispatchBackGesture(
          commit ? 'commitBackGesture' : 'cancelBackGesture',
        );
        await tester.pumpAndSettle();
      }

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      final fakePicker = FakeDocumentPickerService();

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ListVehicleScreen(
                              documentPickerService: fakePicker,
                            ),
                          ),
                        );
                      },
                      child: const Text('Open Listing'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Listing'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // Fill Step 1 and advance to Step 2
      provider.setVehicleType('Mini Bus');
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'BharatBenz Glider',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 09 XY 9876',
      );
      provider.setSeatingCapacity('32 Seats');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('CNG');
      provider.setSeatingConfiguration('Semi-Sleeper');
      provider.setSeatingLayout('3+2');
      provider.setAcFacilityType('Dual Chiller');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Modify Step 2 state and advance to Step 3
      provider.addServiceDistrict('Madurai');
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Upload RC document on Step 3
      fakePicker.nextCameraResult = PickedDocumentData(
        fileName: 'rc_edge_swipe.png',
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

      // 1. Upload bottom sheet open -> edge-swipe closes sheet first, stays on Step 3
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_upload_options_sheet')),
        findsOneWidget,
      );
      await performEdgeSwipeBack();
      expect(
        find.byKey(const ValueKey('document_upload_options_sheet')),
        findsNothing,
      );
      expect(provider.currentStep, 3);
      expect(find.text('List Vehicles'), findsOneWidget);

      // 2. Document preview dialog open -> edge-swipe closes preview first, stays on Step 3
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_view_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_view_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsOneWidget,
      );
      await performEdgeSwipeBack();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsNothing,
      );
      expect(provider.currentStep, 3);
      expect(find.text('List Vehicles'), findsOneWidget);

      // 3. Cancelled edge-swipe on Step 3 stays on Step 3
      await performEdgeSwipeBack(commit: false);
      expect(provider.currentStep, 3);
      expect(find.text('List Vehicles'), findsOneWidget);

      // 4. Committed edge-swipe on Step 3 -> Step 2 (does NOT exit to Home)
      await performEdgeSwipeBack();
      expect(provider.currentStep, 2);
      expect(find.text('List Vehicles'), findsOneWidget);
      expect(provider.serviceDistricts, contains('Madurai'));

      // 5. Committed edge-swipe on Step 2 -> Step 1 (does NOT exit to Home)
      await performEdgeSwipeBack();
      expect(provider.currentStep, 1);
      expect(find.text('List Vehicles'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('vehicle_name_input')))
            .controller
            ?.text,
        'BharatBenz Glider',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('reg_number_input')))
            .controller
            ?.text,
        'TN 09 XY 9876',
      );
      expect(provider.uploadedDocuments, {'rc'});
      expect(
        provider.getSelectedDocument('rc')?.fileName,
        'rc_edge_swipe.png',
      );

      // 6. Committed edge-swipe on Step 1 -> exits listing route to previous screen
      await performEdgeSwipeBack();
      expect(find.text('List Vehicles'), findsNothing);
      expect(find.text('Open Listing'), findsOneWidget);
    },
  );

  testWidgets(
    'Phase 3 regression: Step 3 Fitness * indicator, UI document delete/re-upload, Preview sync, zero-byte/5MB rejection, duplicate-submit guard, and honest local submission',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      final fakePicker = FakeDocumentPickerService();

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: ListVehicleScreen(
              documentPickerService: fakePicker,
              placesApiKeyLoader: () async => 'test-places-key',
              serviceAreaPlaceApiProvider: FakePlaceApiProvider(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final provider = Provider.of<OwnerVehicleListingProvider>(
        tester.element(find.byType(ListVehicleScreen)),
        listen: false,
      );

      // Complete Step 1 & navigate to Step 2 -> Step 3
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo B11R Phase 3',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 09 AB 4321',
      );
      provider.setVehicleType('Luxury Bus');
      provider.setSeatingCapacity('45');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Verify Fitness Certificate shows mandatory asterisk label
      expect(find.text('Registration Certificate (RC) *'), findsOneWidget);
      expect(find.text('Insurance Certificate *'), findsOneWidget);
      expect(find.text('Fitness Certificate *'), findsOneWidget);

      // Reject 0-byte / unreadable document without adding or overwriting existing files
      expect(
        provider.applyPickedDocument(
          'rc',
          PickedDocumentData(
            fileName: 'empty_rc.pdf',
            fileSizeBytes: 0,
            bytes: Uint8List(0),
          ),
        ),
        isNotNull,
      );
      expect(
        provider.applyPickedDocument(
          'rc',
          const PickedDocumentData.error('Corrupted PDF stream'),
        ),
        'Corrupted PDF stream',
      );
      expect(provider.uploadedDocuments.contains('rc'), isFalse);

      // Upload all 3 mandatory docs (RC, Insurance, Fitness) + optional Permit
      final samplePdfBytes = Uint8List.fromList(utf8.encode('%PDF-1.4\n%test\n'));
      expect(
        provider.validateAndUploadDocument(
          docKey: 'rc',
          fileNameOrPath: 'phase3_rc.pdf',
          bytes: samplePdfBytes,
          fileSizeBytes: samplePdfBytes.length,
        ),
        isNull,
      );
      expect(
        provider.validateAndUploadDocument(
          docKey: 'insurance',
          fileNameOrPath: 'phase3_ins.png',
          bytes: kValidPngBytes,
          fileSizeBytes: kValidPngBytes.length,
        ),
        isNull,
      );
      expect(
        provider.validateAndUploadDocument(
          docKey: 'fitness',
          fileNameOrPath: 'phase3_fit.jpg',
          bytes: kValidPngBytes,
          fileSizeBytes: kValidPngBytes.length,
        ),
        isNull,
      );
      expect(
        provider.validateAndUploadDocument(
          docKey: 'permit',
          fileNameOrPath: 'phase3_permit.pdf',
          bytes: samplePdfBytes,
          fileSizeBytes: samplePdfBytes.length,
        ),
        isNull,
      );
      await tester.pumpAndSettle();

      // Tapping UI Delete button on Fitness removes it immediately without affecting RC/Insurance/Permit
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_fitness_delete_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_fitness_delete_button')));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      expect(provider.uploadedDocuments.contains('fitness'), isFalse);
      expect(provider.getSelectedDocument('fitness'), isNull);
      expect(
        find.byKey(const ValueKey('doc_fitness_delete_button')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('doc_fitness_upload_button')),
        findsOneWidget,
      );
      expect(provider.uploadedDocuments, {'rc', 'insurance', 'permit'});

      // Preview reflects deleted Fitness ('Not uploaded') and uploaded RC/Insurance/Permit
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_preview_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_preview_button')));
      await tester.pumpAndSettle();
      expect(find.byType(OwnerListingPreviewScreen), findsOneWidget);
      expect(find.text('Uploaded'), findsNWidgets(3));
      expect(find.text('Not uploaded'), findsNWidgets(2));
      await tester.tap(find.byKey(const ValueKey('owner_preview_back_button')));
      await tester.pumpAndSettle();

      // Confirmation checkbox + Submit while Fitness missing blocks submission & highlights doc_fitness
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_confirm_checkbox')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_confirm_checkbox')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_submit_button')));
      await tester.pumpAndSettle();
      expect(provider.step3InvalidFields, {'doc_fitness'});
      expect(provider.isSubmitting, isFalse);

      // Re-upload Fitness via UI gallery picker -> Preview updates to 4 Uploaded / 1 Not uploaded
      fakePicker.nextGalleryResult = PickedDocumentData(
        fileName: 'fitness_reuploaded.jpg',
        bytes: kValidPngBytes,
        fileSizeBytes: kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_fitness_upload_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_fitness_upload_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_gallery')));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      expect(provider.uploadedDocuments.contains('fitness'), isTrue);

      // Submit passes Step 1+2+3 checks, locks duplicate taps during dialog, shows truthful copy, and routes cleanly
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_submit_button')));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Saved Locally – Review Pending'), findsOneWidget);
      expect(find.text('Listing Submitted!'), findsNothing);
      expect(provider.isSubmitting, isTrue);
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const ValueKey('listing_submit_button')),
            )
            .onPressed,
        isNull,
      );

      await tester.pump(const Duration(milliseconds: 2000));
      await tester.pumpAndSettle();
      expect(provider.isSubmitting, isFalse);
      expect(find.byType(OwnerHomeScreen), findsOneWidget);
    },
  );
}
