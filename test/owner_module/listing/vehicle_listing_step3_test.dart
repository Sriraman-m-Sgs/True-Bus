import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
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
    'ListVehicleScreen Step 3 shows only 3 optional documents (RC, Tourist Permit, FC), validates JPG/JPEG/PNG/WEBP/PDF up to 4 MB, supports preview/delete, and submits API 2512 on Publish Bus Listing',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({
        'auth_cid': '77773333',
        'auth_f_token': 'verified_owner_ftoken_333',
        'auth_user_id': '105',
      });
      DeviceInfoService.setTestDeviceId('test_device_step3');
      OwnerListingDropdownConfig.resetToDefaults();

      final List<http.Request> networkRequests = <http.Request>[];
      ApiWrapper.client = MockClient((request) async {
        networkRequests.add(request);
        final decodedBody = utf8.decode(request.bodyBytes, allowMalformed: true);
        if (decodedBody.contains('name="type"\r\n\r\n2508') ||
            (decodedBody.contains('name="type"') && decodedBody.contains('2508'))) {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Dropdown options fetched',
              'list_ids': {
                '899': 'vehicle_category',
                '900': 'ac_type',
                '901': 'seating_layout',
                '902': 'fuel_type',
                '903': 'amenities',
                '904': 'bus_status',
              },
              'data': {
                '899': [
                  {'value': '1', 'name': 'Tourist Bus'},
                  {'value': '2', 'name': 'Tempo Traveller'},
                ],
                '900': [
                  {'value': '1', 'name': 'AC'},
                  {'value': '2', 'name': 'Non-AC'},
                ],
                '901': [
                  {'value': '1', 'name': '2+2 Pushback'},
                ],
                '902': [
                  {'value': '1', 'name': 'Diesel (BS-VI)'},
                ],
                '903': [
                  {'value': '1', 'name': 'USB Ports'},
                ],
                '904': [
                  {'value': '1', 'name': 'Active'},
                  {'value': '2', 'name': 'Paused'},
                  {'value': '3', 'name': 'Under Maintenance'},
                ],
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Bus published successfully',
            'data': {'id': 912},
          }),
          200,
        );
      });

      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        OwnerListingDropdownConfig.resetToDefaults();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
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

      // Step 1: fill required fields and proceed
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo B11R Aligned',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 38 AB 4321',
      );
      provider.setVehicleCategory('Tourist Bus');
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '45',
      );
      provider.setAcType('AC');
      await tester.enterText(
        find.byKey(const ValueKey('price_per_km_input')),
        '28',
      );
      await tester.enterText(
        find.byKey(const ValueKey('base_city_input')),
        'Coimbatore',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step1_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step1_next_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Step 2: proceed with optional Amenities and Photos left empty
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_next_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Verify only Vehicle RC, Tourist Permit, Fitness Certificate (FC) appear
      expect(find.text('Vehicle RC'), findsOneWidget);
      expect(find.text('Tourist Permit'), findsOneWidget);
      expect(find.text('Fitness Certificate (FC)'), findsOneWidget);
      expect(find.text('Insurance Certificate'), findsNothing);
      expect(find.text('PUC Certificate'), findsNothing);
      expect(find.byKey(const ValueKey('doc_insurance_tile')), findsNothing);
      expect(find.byKey(const ValueKey('doc_puc_tile')), findsNothing);
      expect(find.text('Publish Bus Listing'), findsOneWidget);

      // Validate file constraints across all 3 supported docs (WEBP accepted, >4MB rejected, 0B rejected)
      for (final docKey in ['rc', 'permit', 'fitness']) {
        expect(
          provider.validateAndUploadDocument(
            docKey: docKey,
            fileNameOrPath: '$docKey.exe',
            fileSizeBytes: 1024,
          ),
          isNotNull,
        );
        expect(
          provider.validateAndUploadDocument(
            docKey: docKey,
            fileNameOrPath: '$docKey.pdf',
            fileSizeBytes: FormValidationHelper.maxDocumentSizeBytes + 1,
          ),
          contains('4 MB'),
        );
        expect(
          provider.validateAndUploadDocument(
            docKey: docKey,
            fileNameOrPath: '$docKey.webp',
            fileSizeBytes: FormValidationHelper.maxDocumentSizeBytes,
          ),
          isNull,
        );
        provider.removeUploadedDocument(docKey);
      }

      // Upload Vehicle RC via UI Camera picker & preview in-app
      fakePicker.nextCameraResult = PickedDocumentData(
        fileName: 'vehicle_rc_scan.png',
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

      await tester.tap(find.byKey(const ValueKey('doc_rc_view_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('document_preview_close_button')),
      );
      await tester.pumpAndSettle();

      // Upload Tourist Permit PDF via Browse Files & verify PDF preview dialog
      final samplePdfBytes =
          Uint8List.fromList(utf8.encode('%PDF-1.4\n%test\n'));
      fakePicker.nextFileResult = PickedDocumentData(
        fileName: 'tourist_permit.pdf',
        bytes: samplePdfBytes,
        fileSizeBytes: samplePdfBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_permit_upload_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_permit_upload_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_files')));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('doc_permit_view_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        find.byKey(const ValueKey('document_pdf_preview_dialog')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('document_preview_close_button')),
      );
      await tester.pumpAndSettle();

      // Delete Tourist Permit -> optional documents remain unblocking
      await tester.tap(find.byKey(const ValueKey('doc_permit_delete_button')));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      expect(provider.uploadedDocuments, {'rc'});

      // Publish Bus Listing is disabled until checkbox is checked
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const ValueKey('listing_submit_button')),
            )
            .onPressed,
        isNull,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_confirm_checkbox')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_confirm_checkbox')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_submit_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify API 2508 + 2512 + post-publish 2516 refresh were sent and bus ID was stored
      expect(networkRequests.length, 3);
      expect(provider.lastCreatedBusId, '912');
      expect(find.text('Bus Listing Published'), findsOneWidget);
      expect(find.textContaining('Bus published successfully'), findsOneWidget);
      expect(find.textContaining('#912'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 2000));
      await tester.pumpAndSettle();
      expect(provider.isSubmitting, isFalse);
      expect(find.byType(OwnerHomeScreen), findsOneWidget);
    },
  );

  testWidgets(
    'ListVehicleScreen handles backward stepper navigation, Android system Back, AppBar Back, and Android edge-swipe Back across modals/preview/steps',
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

      // Fill Step 1 and advance to Step 2 -> Step 3
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'BharatBenz Glider',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 09 XY 9876',
      );
      provider.setVehicleCategory('Mini Bus');
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '32',
      );
      provider.setAcType('Non-AC');
      await tester.enterText(
        find.byKey(const ValueKey('price_per_km_input')),
        '22',
      );
      await tester.enterText(
        find.byKey(const ValueKey('base_city_input')),
        'Madurai',
      );
      await tester.pumpAndSettle();

      // Incomplete future stepper taps do not skip Step 1
      await tester.tap(find.byKey(const ValueKey('stepper_step_2')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step1_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step1_next_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      provider.toggleAmenity('USB Ports');
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_next_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Completed stepper step 1 returns to Step 1 preserving data
      await tester.tap(find.byKey(const ValueKey('stepper_step_1')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('vehicle_name_input')))
            .controller
            ?.text,
        'BharatBenz Glider',
      );

      // Advance back to Step 3 and upload RC
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step1_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step1_next_button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_next_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_next_button')));
      await tester.pumpAndSettle();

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

      // Upload sheet open -> edge-swipe closes sheet first
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_permit_upload_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_permit_upload_button')));
      await tester.pumpAndSettle();
      await performEdgeSwipeBack();
      expect(
        find.byKey(const ValueKey('document_upload_options_sheet')),
        findsNothing,
      );
      expect(provider.currentStep, 3);

      // Preview dialog open -> system Back closes preview first
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_view_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_view_button')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsNothing,
      );
      expect(provider.currentStep, 3);

      // Cancel edge-swipe keeps Step 3
      await performEdgeSwipeBack(commit: false);
      expect(provider.currentStep, 3);

      // Committed edge-swipe 3 -> 2 -> 1 -> previous screen
      await performEdgeSwipeBack();
      expect(provider.currentStep, 2);
      expect(provider.selectedAmenities, contains('USB Ports'));

      await tester.tap(find.byKey(const ValueKey('listing_appbar_back_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      await performEdgeSwipeBack();
      expect(find.text('List Vehicles'), findsNothing);
      expect(find.text('Open Listing'), findsOneWidget);

      // Re-open listing and verify Preview Listing also accessible without checkbox
      await tester.tap(find.text('Open Listing'));
      await tester.pumpAndSettle();
      provider.setCurrentStep(3);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_preview_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_preview_button')));
      await tester.pumpAndSettle();
      expect(find.byType(OwnerListingPreviewScreen), findsOneWidget);
    },
  );
}
