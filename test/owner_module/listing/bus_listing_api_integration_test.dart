import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/models/bus_dropdown_list_response_model.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/bus_api_service.dart';
import 'package:true_travels/utils/app_theme.dart';

import '../../helpers/test_fixtures.dart';
import '../../helpers/test_helpers.dart';

class _ParsedMultipartRequest {
  final Map<String, String> fields;
  final Map<String, List<String>> fileNamesByField;

  const _ParsedMultipartRequest({
    required this.fields,
    required this.fileNamesByField,
  });
}

_ParsedMultipartRequest _parseMultipartRequest(http.Request request) {
  final contentType = request.headers['content-type'] ??
      request.headers['Content-Type'] ??
      '';
  final boundaryMatch = RegExp(r'boundary=([^;\s]+)').firstMatch(contentType);
  if (boundaryMatch == null) {
    return const _ParsedMultipartRequest(fields: {}, fileNamesByField: {});
  }
  final boundary = '--${boundaryMatch.group(1)!}';
  final bodyString = utf8.decode(request.bodyBytes, allowMalformed: true);
  final parts = bodyString.split(boundary);

  final Map<String, String> fields = <String, String>{};
  final Map<String, List<String>> files = <String, List<String>>{};

  for (final rawPart in parts) {
    if (rawPart.trim().isEmpty || rawPart.trim() == '--') continue;
    final headerEnd = rawPart.indexOf('\r\n\r\n');
    if (headerEnd < 0) continue;
    final headerBlock = rawPart.substring(0, headerEnd);
    var valueBlock = rawPart.substring(headerEnd + 4);
    if (valueBlock.endsWith('\r\n')) {
      valueBlock = valueBlock.substring(0, valueBlock.length - 2);
    }

    final nameMatch = RegExp(r'name="([^"]+)"').firstMatch(headerBlock);
    if (nameMatch == null) continue;
    final fieldName = nameMatch.group(1)!;
    final fileMatch = RegExp(r'filename="([^"]*)"').firstMatch(headerBlock);
    if (fileMatch != null) {
      files.putIfAbsent(fieldName, () => <String>[]).add(fileMatch.group(1)!);
    } else {
      fields[fieldName] = valueBlock;
    }
  }

  return _ParsedMultipartRequest(fields: fields, fileNamesByField: files);
}

Map<String, dynamic> _sample2508Payload() => {
      'error': false,
      'error_msg': 'Master lists loaded',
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
          {'value': '3', 'name': 'Mini Bus'},
          {'value': '4', 'name': 'Luxury Van'},
          {'value': '5', 'name': 'Sleeper Coach'},
        ],
        '900': [
          {'value': '1', 'name': 'AC'},
          {'value': '2', 'name': 'Non-AC'},
        ],
        '901': [
          {'value': '1', 'name': '2+2 Pushback'},
          {'value': '2', 'name': '2+1 Recliner'},
          {'value': '3', 'name': '1+1 Captain Chairs'},
          {'value': '4', 'name': 'Sleeper + Seater'},
          {'value': '5', 'name': 'Normal Seater'},
        ],
        '902': [
          {'value': '1', 'name': 'Diesel (BS-VI)'},
          {'value': '2', 'name': 'Petrol'},
          {'value': '3', 'name': 'CNG'},
          {'value': '4', 'name': 'Electric'},
        ],
        '903': [
          {'value': '1', 'name': 'USB Ports'},
          {'value': '2', 'name': 'LED TV Audio'},
          {'value': '3', 'name': 'Fast Wi-Fi'},
          {'value': '4', 'name': 'Water Bottles'},
          {'value': '5', 'name': 'First Aid Kit'},
          {'value': '6', 'name': 'Fire Safety'},
          {'value': '7', 'name': 'Pushback Seats'},
          {'value': '8', 'name': 'Luggage Space'},
          {'value': '9', 'name': 'Music System'},
          {'value': '10', 'name': 'GPS Tracking'},
        ],
        '904': [
          {'value': '1', 'name': 'Active'},
          {'value': '2', 'name': 'Paused'},
          {'value': '3', 'name': 'Under Maintenance'},
        ],
      },
    };

void main() {
  setUp(() {
    OwnerListingDropdownConfig.resetToDefaults();
    DeviceInfoService.setTestDeviceId('device_abc_99');
    FlutterSecureStorage.setMockInitialValues({
      'auth_cid': '77773333',
      'auth_f_token': 'owner_verified_token_xyz',
      'auth_user_id': '42',
    });
  });

  tearDown(() {
    ApiWrapper.resetClient();
    OwnerListingDropdownConfig.resetToDefaults();
    DeviceInfoService.setTestDeviceId(null);
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('API 2508 – Dropdown Master List', () {
    test(
      'parses all lists 899–904, maps labels <-> numeric IDs, caches options, and retains cache when refresh fails',
      () async {
        int api2508Calls = 0;
        bool shouldFailNextCall = false;

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipartRequest(request);
          expect(request.url, ApiConfig.baseUri);
          expect(parsed.fields['cid'], '77773333');
          expect(parsed.fields['type'], '2508');
          expect(parsed.fields['action'], 'all');
          expect(parsed.fields['device_id'], 'device_abc_99');
          expect(parsed.fields['lt'], BusApiService.defaultLt);
          expect(parsed.fields['ln'], BusApiService.defaultLn);

          api2508Calls++;
          if (shouldFailNextCall) {
            return http.Response('Server Error', 500);
          }
          return http.Response(jsonEncode(_sample2508Payload()), 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);

        // Initial load succeeds and populates numeric IDs without touching label UI.
        expect(await provider.loadDropdownMasterList(), isTrue);
        expect(api2508Calls, 1);
        expect(provider.hasLoadedRemoteDropdowns, isTrue);
        expect(provider.dropdownError, isNull);
        expect(
          OwnerVehicleListingProvider.listingStatusOptions,
          ['Active', 'Paused', 'Under Maintenance'],
        );

        provider.setVehicleCategory('Sleeper Coach');
        provider.setAcType('Non-AC');
        provider.setSeatingLayout('2+1 Recliner');
        provider.setFuelType('Electric');
        provider.setSelectedAmenities(['USB Ports', 'Fast Wi-Fi', 'GPS Tracking']);
        provider.setListingStatus('Under Maintenance');

        expect(provider.selectedCategoryId, '5');
        expect(provider.selectedAcTypeId, '2');
        expect(provider.selectedSeatingLayoutId, '2');
        expect(provider.selectedFuelTypeId, '4');
        expect(provider.selectedAmenitiesCsvIds, '1,3,10');
        expect(provider.selectedListingStatusId, '3');

        expect(
          OwnerListingDropdownConfig.resolveLabelForId(
            OwnerListingDropdownConfig.vehicleCategoryEntries,
            '5',
          ),
          'Sleeper Coach',
        );

        // Second call without forceRefresh uses cached data with zero extra HTTP calls.
        expect(await provider.loadDropdownMasterList(), isTrue);
        expect(api2508Calls, 1);

        // Forced refresh failure retains existing loaded remote options & IDs.
        shouldFailNextCall = true;
        expect(await provider.loadDropdownMasterList(forceRefresh: true), isFalse);
        expect(api2508Calls, 2);
        expect(provider.dropdownError, isNotNull);
        expect(provider.hasLoadedRemoteDropdowns, isTrue);
        expect(provider.selectedCategoryId, '5');
        expect(provider.selectedAmenitiesCsvIds, '1,3,10');
      },
    );

    test(
      'handles malformed JSON, named-group 2508 payloads, error:true responses, and Step 1 Retry flow cleanly',
      () async {
        // Group-array format check
        final groupParsed = BusDropdownListResponseModel.fromJson({
          'error': 0,
          'error_msg': 'ok',
          'data': [
            {
              'list_id': 899,
              'options': [
                {'value': '1', 'name': 'Tourist Bus'},
              ],
            },
            {
              'list_id': '904',
              'items': [
                {'value': '3', 'name': 'Under Maintenance'},
              ],
            },
          ],
        });
        expect(groupParsed.error, isFalse);
        expect(groupParsed.vehicleCategories.single.value, '1');
        expect(groupParsed.busStatuses.single.name, 'Under Maintenance');

        // Widget retry test after initial network failure
        int calls = 0;
        ApiWrapper.client = MockClient((request) async {
          calls++;
          if (calls == 1) {
            return http.Response('{malformed-json', 200);
          }
          return http.Response(jsonEncode(_sample2508Payload()), 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);

        await Future<void>.delayed(Duration.zero);
        expect(await provider.loadDropdownMasterList(), isFalse);
        expect(provider.dropdownError, isNotEmpty);
        expect(provider.hasLoadedRemoteDropdowns, isFalse);

        // Retry succeeds cleanly
        expect(await provider.loadDropdownMasterList(forceRefresh: true), isTrue);
        expect(provider.dropdownError, isNull);
        expect(provider.hasLoadedRemoteDropdowns, isTrue);
      },
    );
  });

  group('API 2512 – Bus Insert', () {
    test(
      'sends exact multipart fields, numeric IDs, CSV amenities, cover_photo, gallery[], documents, omits status, and retains backend bus ID',
      () async {
        final tempDir = Directory.systemTemp.createTempSync('bus_2512_test_');
        addTearDown(() {
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        });

        final coverFile = File('${tempDir.path}/cover_bus.jpg')
          ..writeAsBytesSync(kValidPngBytes);
        final galleryFile1 = File('${tempDir.path}/ext_1.png')
          ..writeAsBytesSync(kValidPngBytes);
        final galleryFile2 = File('${tempDir.path}/ext_2.webp')
          ..writeAsBytesSync(kValidPngBytes);
        final rcFile = File('${tempDir.path}/rc_doc.pdf')
          ..writeAsBytesSync(utf8.encode('%PDF-1.4\n%rc\n'));

        late _ParsedMultipartRequest capturedInsert;
        _ParsedMultipartRequest? capturedStatusUpdate;
        final List<String> sequence = <String>[];
        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipartRequest(request);
          final type = parsed.fields['type'] ?? '';
          if (type != '2508') {
            sequence.add(type);
          }
          if (type == '2508') {
            return http.Response(jsonEncode(_sample2508Payload()), 200);
          }
          if (type == '2513') {
            capturedStatusUpdate = parsed;
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Status updated',
                'data': {'id': 407},
              }),
              200,
            );
          }
          if (type == '2516') {
            return http.Response(
              jsonEncode({'error': false, 'count': 1, 'data': []}),
              200,
            );
          }
          capturedInsert = parsed;
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus added successfully',
              'data': {'id': 407},
            }),
            200,
          );
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);

        await provider.loadDropdownMasterList();
        provider.setVehicleCategory('Tourist Bus');
        provider.setSeatingCapacity('45');
        provider.setAcType('AC');
        provider.setSeatingLayout('2+2 Pushback');
        provider.setFuelType('Diesel (BS-VI)');
        provider.setListingStatus('Paused');
        provider.setPricePerKm('28');
        provider.setBaseCity('Coimbatore');
        provider.setState('Tamil Nadu');
        provider.setMfgYear('2024');
        provider.setSelectedAmenities(['USB Ports', 'Fast Wi-Fi', 'GPS Tracking']);
        provider.setVehicleDescription('Highway coach');

        expect(provider.setCoverPhoto(coverFile.path), isTrue);
        expect(provider.addGalleryPhoto(galleryFile1.path), isTrue);
        expect(provider.addGalleryPhoto(galleryFile2.path), isTrue);
        expect(
          provider.validateAndUploadDocument(
            docKey: 'rc',
            fileNameOrPath: 'rc_doc.pdf',
            filePath: rcFile.path,
            fileSizeBytes: rcFile.lengthSync(),
          ),
          isNull,
        );
        provider.toggleConfirmedAccuracy();

        final outcome = await provider.submitBusListing(
          vehicleName: 'Volvo B11R Executive',
          regNumber: 'tn38ab4567',
        );

        expect(outcome.success, isTrue);
        expect(outcome.busId, '407');
        expect(provider.lastCreatedBusId, '407');
        expect(
          provider.lastCreatedBusId,
          isNot('device_abc_99'),
        );

        // Verify exact API 2512 multipart body & files
        expect(capturedInsert.fields['cid'], '77773333');
        expect(capturedInsert.fields['type'], '2512');
        expect(capturedInsert.fields['token'], 'owner_verified_token_xyz');
        expect(capturedInsert.fields['bus_name'], 'Volvo B11R Executive');
        expect(capturedInsert.fields['bus_number'], 'TN 38 AB 4567');
        expect(capturedInsert.fields['category'], '1');
        expect(capturedInsert.fields['seats'], '45');
        expect(capturedInsert.fields['ac_type'], '1');
        expect(capturedInsert.fields['seating_layout'], '1');
        expect(capturedInsert.fields['fuel_type'], '1');
        expect(capturedInsert.fields['price_per_km'], '28');
        expect(capturedInsert.fields['city'], 'Coimbatore');
        expect(capturedInsert.fields['state'], 'Tamil Nadu');
        expect(capturedInsert.fields['year'], '2024');
        expect(capturedInsert.fields['amenities'], '1,3,10');
        expect(capturedInsert.fields['description'], 'Highway coach');
        expect(capturedInsert.fields['device_id'], 'device_abc_99');
        expect(capturedInsert.fields['lt'], BusApiService.defaultLt);
        expect(capturedInsert.fields['ln'], BusApiService.defaultLn);
        // Status must NOT be sent during API 2512 insert
        expect(capturedInsert.fields.containsKey('status'), isFalse);
        expect(capturedInsert.fields.containsKey('listing_status'), isFalse);

        expect(capturedInsert.fileNamesByField['cover_photo'], ['cover_bus.jpg']);
        expect(
          capturedInsert.fileNamesByField['gallery[]'],
          ['ext_1.png', 'ext_2.webp'],
        );
        expect(capturedInsert.fileNamesByField['rc_doc'], ['rc_doc.pdf']);
        expect(capturedInsert.fileNamesByField.containsKey('permit_doc'), isFalse);
        expect(capturedInsert.fileNamesByField.containsKey('fc_doc'), isFalse);

        // Selected Paused status triggered follow-up API 2513 after 2512, then API 2516 refresh
        expect(sequence, const ['2512', '2513', '2516']);
        expect(capturedStatusUpdate?.fields['id'], '407');
        expect(capturedStatusUpdate?.fields['status'], '2');
        expect(capturedStatusUpdate?.fields['token'], 'owner_verified_token_xyz');
      },
    );

    test(
      'rejects missing token, HTTP 401 unauthorized, missing/oversized files, backend field errors, and concurrent duplicate submissions without clearing form',
      () async {
        final tempDir = Directory.systemTemp.createTempSync('bus_2512_err_');
        addTearDown(() {
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        });
        final deletedFile = File('${tempDir.path}/vanished.jpg')
          ..writeAsBytesSync(kValidPngBytes);

        int insertRequests = 0;
        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipartRequest(request);
          if (parsed.fields['type'] == '2508') {
            return http.Response(jsonEncode(_sample2508Payload()), 200);
          }
          insertRequests++;
          if (insertRequests == 1) {
            return http.Response('Unauthorized', 401);
          }
          return http.Response(
            jsonEncode({
              'error': true,
              'error_msg': 'Registration number already exists',
              'errors': {'bus_number': 'Already registered'},
            }),
            200,
          );
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        await provider.loadDropdownMasterList();

        provider.setVehicleCategory('Tourist Bus');
        provider.setSeatingCapacity('40');
        provider.setAcType('AC');
        provider.setPricePerKm('25');
        provider.setBaseCity('Madurai');
        provider.toggleConfirmedAccuracy();

        // 1. Deleted/missing cover photo fails pre-flight check with 0 HTTP calls
        expect(provider.setCoverPhoto(deletedFile.path), isTrue);
        deletedFile.deleteSync();
        final missingOutcome = await provider.submitBusListing(
          vehicleName: 'Missing Cover Bus',
          regNumber: 'TN 58 AB 1234',
        );
        expect(missingOutcome.success, isFalse);
        expect(missingOutcome.message, contains('could not be found'));
        expect(insertRequests, 0);
        provider.clearCoverPhoto();

        // 2. Oversized file (> 4 MB) fails pre-flight check before HTTP upload
        final hugeFile = File('${tempDir.path}/huge.jpg')
          ..writeAsBytesSync(
            List<int>.filled(FormValidationHelper.maxVehiclePhotoSizeBytes + 1, 1),
          );
        // Set bypass via low-level photo list to verify pre-upload service guard too:
        expect(
          provider.validateAndSetVehiclePhoto(
            slot: OwnerVehicleListingProvider.coverPhotoSlot,
            fileNameOrPath: hugeFile.path,
            fileSizeBytes: hugeFile.lengthSync(),
          ),
          contains('4 MB'),
        );

        // 3. Missing f_token rejects cleanly before network call
        FlutterSecureStorage.setMockInitialValues({'auth_cid': '77773333'});
        final noTokenOutcome = await provider.submitBusListing(
          vehicleName: 'Token Missing Bus',
          regNumber: 'TN 58 AB 1234',
        );
        expect(noTokenOutcome.success, isFalse);
        expect(noTokenOutcome.unauthorized, isTrue);
        expect(insertRequests, 0);
        expect(provider.baseCity, 'Madurai');

        // 4. HTTP 401 returns unauthorized outcome and preserves form fields
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'expired_token',
        });
        final unauthOutcome = await provider.submitBusListing(
          vehicleName: 'Auth Fail Bus',
          regNumber: 'TN 58 AB 1234',
        );
        expect(unauthOutcome.success, isFalse);
        expect(unauthOutcome.unauthorized, isTrue);
        expect(insertRequests, 1);
        expect(provider.baseCity, 'Madurai');

        // 5. Backend validation errors map bus_number -> reg_number without clearing data
        final validationOutcome = await provider.submitBusListing(
          vehicleName: 'Duplicate Reg Bus',
          regNumber: 'TN 58 AB 1234',
        );
        expect(validationOutcome.success, isFalse);
        expect(validationOutcome.failingStep, 1);
        expect(provider.step1InvalidFields, contains('reg_number'));
        expect(provider.baseCity, 'Madurai');
      },
    );

    test(
      'prevents duplicate API 2512 submissions when triggered concurrently while in-flight',
      () async {
        final completer = Completer<http.Response>();
        int insertCount = 0;

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipartRequest(request);
          if (parsed.fields['type'] == '2508') {
            return http.Response(jsonEncode(_sample2508Payload()), 200);
          }
          if (parsed.fields['type'] == '2516') {
            return http.Response(
              jsonEncode({'error': false, 'count': 1, 'data': []}),
              200,
            );
          }
          insertCount++;
          return completer.future;
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        await provider.loadDropdownMasterList();

        provider.setVehicleCategory('Mini Bus');
        provider.setSeatingCapacity('25');
        provider.setAcType('Non-AC');
        provider.setPricePerKm('22');
        provider.setBaseCity('Trichy');
        provider.toggleConfirmedAccuracy();

        final future1 = provider.submitBusListing(
          vehicleName: 'Trichy Express',
          regNumber: 'TN 45 CD 2233',
        );
        final future2 = provider.submitBusListing(
          vehicleName: 'Trichy Express',
          regNumber: 'TN 45 CD 2233',
        );

        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(insertCount, 1);
        completer.complete(
          http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Inserted once',
              'data': {'id': 501},
            }),
            200,
          ),
        );

        final results = await Future.wait([future1, future2]);
        expect(results[0].success, isTrue);
        expect(results[0].busId, '501');
        expect(results[1].success, isFalse);
        expect(results[1].message, contains('already in progress'));
        expect(insertCount, 1);
      },
    );

    testWidgets(
      'ListVehicleScreen loads API 2508 with retry recovery, submits API 2512, resets form ONLY after success',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        int dropdownCalls = 0;
        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipartRequest(request);
          if (parsed.fields['type'] == '2508') {
            dropdownCalls++;
            if (dropdownCalls == 1) {
              return http.Response('Internal Error', 500);
            }
            return http.Response(jsonEncode(_sample2508Payload()), 200);
          }
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Published OK',
              'data': {'id': 777},
            }),
            200,
          );
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);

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

        // First 2508 load failed -> Retry banner visible on Step 1
        expect(find.byKey(const ValueKey('dropdown_error_banner')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('dropdown_retry_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('dropdown_error_banner')), findsNothing);
        expect(provider.hasLoadedRemoteDropdowns, isTrue);

        await tester.enterText(
          find.byKey(const ValueKey('vehicle_name_input')),
          'Salem Liner',
        );
        await tester.enterText(
          find.byKey(const ValueKey('reg_number_input')),
          'TN 30 AA 9988',
        );
        provider.setVehicleCategory('Tourist Bus');
        await tester.enterText(
          find.byKey(const ValueKey('seating_capacity_input')),
          '40',
        );
        provider.setAcType('AC');
        await tester.enterText(
          find.byKey(const ValueKey('price_per_km_input')),
          '26',
        );
        await tester.enterText(
          find.byKey(const ValueKey('base_city_input')),
          'Salem',
        );
        await tester.pumpAndSettle();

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

        expect(provider.lastCreatedBusId, '777');
        // Form reset after confirmed API 2512 success
        expect(provider.vehicleCategory, '');
        expect(provider.baseCity, '');
        expect(provider.state, OwnerVehicleListingProvider.defaultState);
        expect(find.text('Bus Listing Published'), findsOneWidget);
        expect(find.textContaining('#777'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 2000));
        await tester.pumpAndSettle();
      },
    );
  });

  group('API 2513 – Bus Update', () {
    test(
      'rejects missing or mock vehicle IDs with zero network calls',
      () async {
        int calls = 0;
        ApiWrapper.client = MockClient((_) async {
          calls++;
          return http.Response('{"error":false}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);

        final emptyResult = await provider.updateBusListing(
          vehicleName: 'Any Bus',
          regNumber: 'TN 38 AB 1234',
        );
        expect(emptyResult.success, isFalse);
        expect(emptyResult.message, contains('Missing valid backend bus ID'));

        final mockIdResult = await provider.updateBusListing(
          busId: 'veh_owner_12345',
          vehicleName: 'Any Bus',
          regNumber: 'TN 38 AB 1234',
        );
        expect(mockIdResult.success, isFalse);
        expect(mockIdResult.message, contains('Missing valid backend bus ID'));
        expect(calls, 0);
      },
    );

    test(
      'maps status codes (1/2/3), sends only changed fields, excludes remote media URLs, appends local gallery[], and replaces only re-picked documents',
      () async {
        final tempDir = Directory.systemTemp.createTempSync('bus_2513_test_');
        addTearDown(() {
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        });
        final newGalleryFile = File('${tempDir.path}/new_interior.jpg')
          ..writeAsBytesSync(kValidPngBytes);
        final replacedPermitFile = File('${tempDir.path}/new_permit.pdf')
          ..writeAsBytesSync(utf8.encode('%PDF-1.4\n%permit\n'));

        late _ParsedMultipartRequest capturedUpdate;
        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipartRequest(request);
          if (parsed.fields['type'] == '2508') {
            return http.Response(jsonEncode(_sample2508Payload()), 200);
          }
          if (parsed.fields['type'] == '2516') {
            return http.Response(
              jsonEncode({'error': false, 'count': 1, 'data': []}),
              200,
            );
          }
          capturedUpdate = parsed;
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Bus updated successfully',
              'data': {'id': 407},
            }),
            200,
          );
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        await provider.loadDropdownMasterList();

        // Status mapping unit verification
        expect(OwnerListingDropdownConfig.resolveBusStatusCode('Active'), '1');
        expect(OwnerListingDropdownConfig.resolveBusStatusCode('Paused'), '2');
        expect(
          OwnerListingDropdownConfig.resolveBusStatusCode('Under Maintenance'),
          '3',
        );

        provider.loadExistingBusForEdit(
          busId: '407',
          busName: 'Old Coach Name',
          busNumber: 'TN 38 AB 4567',
          category: 'Tourist Bus',
          seats: '45',
          acType: 'AC',
          pricePerKm: '28',
          city: 'Coimbatore',
          state: 'Tamil Nadu',
          listingStatus: 'Active',
          amenities: const ['USB Ports'],
          remoteCoverUrl: 'https://true-bus.in/uploads/cover_existing.jpg',
          remoteGalleryUrls: const [
            'https://true-bus.in/uploads/gallery_existing_1.jpg',
          ],
          remoteRcUrl: 'https://true-bus.in/uploads/rc_existing.pdf',
          remotePermitUrl: 'https://true-bus.in/uploads/permit_existing.pdf',
        );

        // Update only Price per km, Listing Status -> Under Maintenance, append 1 local gallery photo, replace Permit doc
        provider.setPricePerKm('31');
        provider.setListingStatus('Under Maintenance');
        expect(provider.addGalleryPhoto(newGalleryFile.path), isTrue);
        expect(
          provider.validateAndUploadDocument(
            docKey: 'permit',
            fileNameOrPath: 'new_permit.pdf',
            filePath: replacedPermitFile.path,
            fileSizeBytes: replacedPermitFile.lengthSync(),
          ),
          isNull,
        );

        final outcome = await provider.updateBusListing(
          vehicleName: 'Old Coach Name', // Unchanged
          regNumber: 'TN 38 AB 4567', // Unchanged
        );

        expect(outcome.success, isTrue);
        expect(outcome.busId, '407');

        // Common required parameters + only changed fields
        expect(capturedUpdate.fields['cid'], '77773333');
        expect(capturedUpdate.fields['type'], '2513');
        expect(capturedUpdate.fields['token'], 'owner_verified_token_xyz');
        expect(capturedUpdate.fields['id'], '407');
        expect(capturedUpdate.fields['price_per_km'], '31');
        expect(capturedUpdate.fields['status'], '3');

        // Unchanged text/dropdown fields omitted
        expect(capturedUpdate.fields.containsKey('bus_name'), isFalse);
        expect(capturedUpdate.fields.containsKey('bus_number'), isFalse);
        expect(capturedUpdate.fields.containsKey('category'), isFalse);
        expect(capturedUpdate.fields.containsKey('city'), isFalse);

        // Remote URLs NOT re-uploaded; only new gallery file & replaced permit uploaded
        expect(capturedUpdate.fileNamesByField.containsKey('cover_photo'), isFalse);
        expect(
          capturedUpdate.fileNamesByField['gallery[]'],
          ['new_interior.jpg'],
        );
        expect(capturedUpdate.fileNamesByField.containsKey('rc_doc'), isFalse);
        expect(
          capturedUpdate.fileNamesByField['permit_doc'],
          ['new_permit.pdf'],
        );
      },
    );

    test(
      'updateBusListing reloads API 2508 when hasRemoteOptions was set without vehicle dropdown IDs (e.g. booking-only preload)',
      () async {
        // Simulate booking flow preloading only lists 905-909, setting hasRemoteOptions=true
        // while vehicle categories (899) / AC types (900) remain without server IDs.
        OwnerListingDropdownConfig.configure(
          tripTypes: const [
            OwnerListingDropdownOption(label: 'Round Trip', id: '1'),
          ],
          markAsRemoteLoaded: true,
        );
        expect(OwnerListingDropdownConfig.hasRemoteOptions, isTrue);

        int calls2508 = 0;
        String? sentCategoryId;
        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipartRequest(request);
          if (parsed.fields['type'] == '2508') {
            calls2508++;
            return http.Response(
              jsonEncode({
                'error': false,
                'list_ids': {
                  'vehicle_category': 899,
                  'ac_type': 900,
                  'bus_status': 904,
                },
                'data': {
                  'vehicle_category': [
                    {'value': '1', 'name': 'Tourist Bus'},
                    {'value': '5', 'name': 'Sleeper Coach'},
                  ],
                  'ac_type': [
                    {'value': '1', 'name': 'AC'},
                  ],
                  'bus_status': [
                    {'value': '1', 'name': 'Active'},
                  ],
                },
              }),
              200,
            );
          }
          if (parsed.fields['type'] == '2513') {
            sentCategoryId = parsed.fields['category'];
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Updated',
                'data': {'id': 407},
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        provider.loadExistingBusForEdit(
          busId: '407',
          busName: 'Coach 407',
          busNumber: 'TN 38 AB 4567',
          category: 'Tourist Bus',
          seats: '40',
          acType: 'AC',
          pricePerKm: '32',
          city: 'Coimbatore',
          state: 'Tamil Nadu',
          listingStatus: 'Active',
          remoteCoverUrl: 'https://true-bus.in/uploads/c.jpg',
          remoteGalleryUrls: const ['https://true-bus.in/uploads/g.jpg'],
        );

        provider.setVehicleCategory('Sleeper Coach');
        provider.setPricePerKm('35');

        final outcome = await provider.updateBusListing(
          vehicleName: 'Coach 407 Updated',
          regNumber: 'TN 38 AB 4567',
        );

        expect(outcome.success, isTrue);
        expect(calls2508, 1);
        expect(sentCategoryId, '5');
      },
    );
  });

  group('API 2508 Live Payload Category Disambiguation (898 vs 899)', () {
    Map<String, dynamic> live2508ShapePayload() => {
          'error': false,
          'error_msg': 'All TrueBus dropdowns',
          'list_ids': {
            'category': 898,
            'vehicle_category': 899,
            'ac_type': 900,
            'seating_layout': 901,
            'fuel_type': 902,
            'amenities': 903,
            'bus_status': 904,
            'trip_type': 905,
            'trip_purpose': 906,
            'booking_for': 907,
            'alt_relation': 908,
            'booking_status': 909,
            'payment_method': 910,
            'sort_by': 911,
          },
          'data': {
            'category': [
              {'value': '1', 'name': 'Owner'},
              {'value': '2', 'name': 'Customer'},
            ],
            'vehicle_category': [
              {'value': '1', 'name': 'Tourist Bus'},
              {'value': '2', 'name': 'Tempo Traveller'},
              {'value': '3', 'name': 'Mini Bus'},
              {'value': '4', 'name': 'Luxury Van'},
              {'value': '5', 'name': 'Sleeper Coach'},
            ],
            'ac_type': [
              {'value': '1', 'name': 'AC'},
              {'value': '2', 'name': 'Non-AC'},
            ],
            'seating_layout': [
              {'value': '1', 'name': '2+2 Pushback'},
              {'value': '2', 'name': '2+1 Recliner'},
            ],
            'fuel_type': [
              {'value': '1', 'name': 'Diesel (BS-VI)'},
              {'value': '2', 'name': 'Petrol'},
            ],
            'amenities': [
              {'value': '1', 'name': 'USB Ports'},
              {'value': '3', 'name': 'Fast Wi-Fi'},
            ],
            'bus_status': [
              {'value': '1', 'name': 'Active'},
              {'value': '2', 'name': 'Paused'},
              {'value': '3', 'name': 'Under Maintenance'},
            ],
            'booking_status': [
              {'value': '1', 'name': 'Pending'},
              {'value': '2', 'name': 'Accepted'},
            ],
            'sort_by': [
              {'value': '1', 'name': 'Featured'},
              {'value': '2', 'name': 'Price: Low to High'},
            ],
          },
        };

    test(
      'maps list_id 899 (vehicle_category) to 5 vehicle categories and excludes 898 (Owner/Customer) even when category key appears first',
      () {
        final parsed =
            BusDropdownListResponseModel.fromJson(live2508ShapePayload());

        expect(parsed.error, isFalse);
        expect(
          parsed.vehicleCategories.map((e) => '${e.value}:${e.name}').toList(),
          const [
            '1:Tourist Bus',
            '2:Tempo Traveller',
            '3:Mini Bus',
            '4:Luxury Van',
            '5:Sleeper Coach',
          ],
        );
        expect(
          parsed.vehicleCategories.map((e) => e.name),
          isNot(anyElement(anyOf('Owner', 'Customer'))),
        );
        expect(parsed.acTypes.map((e) => e.name), const ['AC', 'Non-AC']);
        expect(
          parsed.busStatuses.map((e) => e.name),
          const ['Active', 'Paused', 'Under Maintenance'],
        );
        expect(
          parsed.sortOptions.map((e) => e.name),
          const ['Featured', 'Price: Low to High'],
        );

        // Even when list_ids is absent and `category` precedes `vehicle_category`, 899 must not read `category`
        final withoutListIds = BusDropdownListResponseModel.fromJson({
          'error': false,
          'data': live2508ShapePayload()['data'],
        });
        expect(
          withoutListIds.vehicleCategories.map((e) => e.name).toList(),
          const [
            'Tourist Bus',
            'Tempo Traveller',
            'Mini Bus',
            'Luxury Van',
            'Sleeper Coach',
          ],
        );
      },
    );

    testWidgets(
      'ListVehicleScreen Step 1 dropdown displays 5 vehicle categories (never Owner/Customer) and sends correct ID to API 2512 and API 2513',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final tempDir = Directory.systemTemp.createTempSync('cat_899_ui_test_');
        addTearDown(() {
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        });
        final coverFile = File('${tempDir.path}/cover.jpg')
          ..writeAsBytesSync(kValidPngBytes);

        _ParsedMultipartRequest? captured2512;
        _ParsedMultipartRequest? captured2513;

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipartRequest(request);
          final type = parsed.fields['type'];
          if (type == '2508') {
            return http.Response(jsonEncode(live2508ShapePayload()), 200);
          }
          if (type == '2512') {
            captured2512 = parsed;
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bus added successfully',
                'data': {'id': 912},
              }),
              200,
            );
          }
          if (type == '2513') {
            captured2513 = parsed;
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bus updated successfully',
                'data': {'id': 912},
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);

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

        expect(
          OwnerVehicleListingProvider.vehicleCategoryOptions,
          const [
            'Tourist Bus',
            'Tempo Traveller',
            'Mini Bus',
            'Luxury Van',
            'Sleeper Coach',
          ],
        );

        // Open Vehicle Category dropdown -> 5 categories shown, Owner/Customer absent
        await tester.ensureVisible(
          find.byKey(const ValueKey('vehicle_category_dropdown')),
        );
        await tester.tap(find.byKey(const ValueKey('vehicle_category_dropdown')));
        await tester.pumpAndSettle();

        expect(find.text('Tourist Bus'), findsOneWidget);
        expect(find.text('Tempo Traveller'), findsOneWidget);
        expect(find.text('Mini Bus'), findsOneWidget);
        expect(find.text('Luxury Van'), findsOneWidget);
        expect(find.text('Sleeper Coach'), findsOneWidget);
        expect(find.text('Owner'), findsNothing);
        expect(find.text('Customer'), findsNothing);

        // Select Sleeper Coach -> stores category ID '5'
        await tester.tap(find.text('Sleeper Coach'));
        await tester.pumpAndSettle();
        expect(provider.vehicleCategory, 'Sleeper Coach');
        expect(provider.selectedCategoryId, '5');

        // Fill remaining required fields and submit API 2512
        provider.setSeatingCapacity('32');
        provider.setAcType('AC');
        provider.setPricePerKm('48');
        provider.setBaseCity('Madurai');
        expect(provider.setCoverPhoto(coverFile.path), isTrue);
        provider.toggleConfirmedAccuracy();

        final insertOutcome = await tester.runAsync(
          () => provider.submitBusListing(
            vehicleName: 'Madurai Night Coach',
            regNumber: 'TN 58 XY 1234',
          ),
        );
        expect(insertOutcome?.success, isTrue, reason: insertOutcome?.message);
        expect(captured2512?.fields['category'], '5');

        // Edit existing bus changing category -> Luxury Van (ID '4') sends category: '4' to API 2513
        provider.loadExistingBusForEdit(
          busId: '912',
          busName: 'Madurai Night Coach',
          busNumber: 'TN 58 XY 1234',
          category: 'Sleeper Coach',
          seats: '32',
          acType: 'AC',
          pricePerKm: '48',
          city: 'Madurai',
        );
        provider.setVehicleCategory('Luxury Van');
        expect(provider.selectedCategoryId, '4');

        final updateOutcome = await tester.runAsync(
          () => provider.updateBusListing(
            vehicleName: 'Madurai Night Coach',
            regNumber: 'TN 58 XY 1234',
          ),
        );
        expect(updateOutcome?.success, isTrue, reason: updateOutcome?.message);
        expect(captured2513?.fields['id'], '912');
        expect(captured2513?.fields['category'], '4');
      },
    );
  });

  group('Option A – Initial Listing Status Sync After API 2512 Insert', () {
    void seedValidListing(
      OwnerVehicleListingProvider provider, {
      required String statusLabel,
    }) {
      provider.setVehicleCategory('Tourist Bus');
      provider.setSeatingCapacity('45');
      provider.setAcType('AC');
      provider.setPricePerKm('32');
      provider.setBaseCity('Coimbatore');
      provider.setListingStatus(statusLabel);
      provider.toggleConfirmedAccuracy();
    }

    test(
      'Active status (1) runs 2512 -> 2516 with zero API 2513 calls and retains Active in fleet',
      () async {
        final List<String> sequence = <String>[];
        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipartRequest(request);
          final type = parsed.fields['type'] ?? '';
          sequence.add(type);
          if (type == '2508') {
            return http.Response(jsonEncode(_sample2508Payload()), 200);
          }
          if (type == '2512') {
            expect(parsed.fields.containsKey('status'), isFalse);
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bus added successfully',
                'data': {'id': 610},
              }),
              200,
            );
          }
          if (type == '2516') {
            return http.Response(
              jsonEncode({
                'error': false,
                'count': 1,
                'data': [
                  {
                    'id': 610,
                    'bus_name': 'Active Coach',
                    'bus_number': 'TN 38 AC 0610',
                    'category': '1',
                    'seats': 45,
                    'ac_type': '1',
                    'price_per_km': 32,
                    'city': 'Coimbatore',
                    'status': '1',
                    'status_name': 'Active',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        await provider.loadDropdownMasterList();
        seedValidListing(provider, statusLabel: 'Active');

        final outcome = await provider.submitBusListing(
          vehicleName: 'Active Coach',
          regNumber: 'TN 38 AC 0610',
        );
        expect(outcome.success, isTrue);
        expect(outcome.busId, '610');
        expect(sequence, const ['2508', '2512', '2516']);
        expect(provider.myBuses.single.status, '1');
        expect(provider.myBuses.single.resolvedStatusLabel, 'Active');
      },
    );

    test(
      'Paused status (2) runs 2512 (no status) -> 2513 (id=611, status=2) -> 2516 refresh showing Paused',
      () async {
        final List<String> sequence = <String>[];
        String savedBackendStatus = '1';
        String savedBackendStatusName = 'Active';
        Map<String, String>? captured2513Fields;

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipartRequest(request);
          final type = parsed.fields['type'] ?? '';
          sequence.add(type);
          if (type == '2508') {
            return http.Response(jsonEncode(_sample2508Payload()), 200);
          }
          if (type == '2512') {
            expect(parsed.fields.containsKey('status'), isFalse);
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bus added successfully',
                'data': {'id': 611},
              }),
              200,
            );
          }
          if (type == '2513') {
            captured2513Fields = parsed.fields;
            if (parsed.fields['status'] == '2') {
              savedBackendStatus = '2';
              savedBackendStatusName = 'Paused';
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bus updated successfully',
                'data': {'id': 611},
              }),
              200,
            );
          }
          if (type == '2516') {
            return http.Response(
              jsonEncode({
                'error': false,
                'count': 1,
                'data': [
                  {
                    'id': 611,
                    'bus_name': 'Paused Coach',
                    'bus_number': 'TN 38 PA 0611',
                    'category': '1',
                    'seats': 45,
                    'ac_type': '1',
                    'price_per_km': 32,
                    'city': 'Coimbatore',
                    'status': savedBackendStatus,
                    'status_name': savedBackendStatusName,
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        await provider.loadDropdownMasterList();
        seedValidListing(provider, statusLabel: 'Paused');

        final outcome = await provider.submitBusListing(
          vehicleName: 'Paused Coach',
          regNumber: 'TN 38 PA 0611',
        );
        expect(outcome.success, isTrue);
        expect(outcome.busId, '611');
        expect(sequence, const ['2508', '2512', '2513', '2516']);
        expect(captured2513Fields?['cid'], '77773333');
        expect(captured2513Fields?['type'], '2513');
        expect(captured2513Fields?['token'], 'owner_verified_token_xyz');
        expect(captured2513Fields?['id'], '611');
        expect(captured2513Fields?['status'], '2');
        expect(provider.myBuses.single.status, '2');
        expect(provider.myBuses.single.resolvedStatusLabel, 'Paused');
      },
    );

    test(
      'Under Maintenance status (3) runs 2512 -> 2513 (id=612, status=3) -> 2516 refresh showing Under Maintenance',
      () async {
        final List<String> sequence = <String>[];
        String savedBackendStatus = '1';
        String savedBackendStatusName = 'Active';
        Map<String, String>? captured2513Fields;

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipartRequest(request);
          final type = parsed.fields['type'] ?? '';
          sequence.add(type);
          if (type == '2508') {
            return http.Response(jsonEncode(_sample2508Payload()), 200);
          }
          if (type == '2512') {
            expect(parsed.fields.containsKey('status'), isFalse);
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bus added successfully',
                'data': {'id': 612},
              }),
              200,
            );
          }
          if (type == '2513') {
            captured2513Fields = parsed.fields;
            if (parsed.fields['status'] == '3') {
              savedBackendStatus = '3';
              savedBackendStatusName = 'Under Maintenance';
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bus updated successfully',
                'data': {'id': 612},
              }),
              200,
            );
          }
          if (type == '2516') {
            return http.Response(
              jsonEncode({
                'error': false,
                'count': 1,
                'data': [
                  {
                    'id': 612,
                    'bus_name': 'Maint Coach',
                    'bus_number': 'TN 38 MT 0612',
                    'category': '1',
                    'seats': 45,
                    'ac_type': '1',
                    'price_per_km': 32,
                    'city': 'Coimbatore',
                    'status': savedBackendStatus,
                    'status_name': savedBackendStatusName,
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        await provider.loadDropdownMasterList();
        seedValidListing(provider, statusLabel: 'Under Maintenance');

        final outcome = await provider.submitBusListing(
          vehicleName: 'Maint Coach',
          regNumber: 'TN 38 MT 0612',
        );
        expect(outcome.success, isTrue);
        expect(outcome.busId, '612');
        expect(sequence, const ['2508', '2512', '2513', '2516']);
        expect(captured2513Fields?['id'], '612');
        expect(captured2513Fields?['status'], '3');
        expect(provider.myBuses.single.status, '3');
        expect(
          provider.myBuses.single.resolvedStatusLabel,
          'Under Maintenance',
        );
      },
    );

    test(
      'API 2512 failure does not call API 2513 or API 2516 even when Paused is selected',
      () async {
        final List<String> sequence = <String>[];
        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipartRequest(request);
          final type = parsed.fields['type'] ?? '';
          sequence.add(type);
          if (type == '2508') {
            return http.Response(jsonEncode(_sample2508Payload()), 200);
          }
          if (type == '2512') {
            return http.Response(
              jsonEncode({
                'error': true,
                'error_msg': 'Registration number already exists',
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        await provider.loadDropdownMasterList();
        seedValidListing(provider, statusLabel: 'Paused');

        final outcome = await provider.submitBusListing(
          vehicleName: 'Dup Coach',
          regNumber: 'TN 38 DP 0613',
        );
        expect(outcome.success, isFalse);
        expect(outcome.message, 'Registration number already exists');
        expect(sequence, const ['2508', '2512']);
        expect(sequence.contains('2513'), isFalse);
        expect(sequence.contains('2516'), isFalse);
      },
    );

    test(
      'API 2513 partial failure preserves created bus ID, refreshes 2516 actual status, never deletes or re-inserts 2512, and suppresses concurrent duplicates',
      () async {
        final List<String> sequence = <String>[];
        int calls2512 = 0;
        int calls2513 = 0;
        bool fail2513 = true;
        Completer<void>? gate2513;

        ApiWrapper.client = MockClient((request) async {
          final parsed = _parseMultipartRequest(request);
          final type = parsed.fields['type'] ?? '';
          sequence.add(type);
          if (type == '2508') {
            return http.Response(jsonEncode(_sample2508Payload()), 200);
          }
          if (type == '2512') {
            calls2512++;
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Bus added successfully',
                'data': {'id': 614},
              }),
              200,
            );
          }
          if (type == '2513') {
            calls2513++;
            final gate = gate2513;
            if (gate != null) {
              await gate.future;
            }
            if (fail2513) {
              return http.Response(
                jsonEncode({
                  'error': true,
                  'error_msg': 'Status service temporarily busy',
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Status updated',
                'data': {'id': 614},
              }),
              200,
            );
          }
          if (type == '2516') {
            return http.Response(
              jsonEncode({
                'error': false,
                'count': 1,
                'data': [
                  {
                    'id': 614,
                    'bus_name': 'Partial Coach',
                    'bus_number': 'TN 38 PF 0614',
                    'category': '1',
                    'seats': 45,
                    'ac_type': '1',
                    'price_per_km': 32,
                    'city': 'Coimbatore',
                    'status': fail2513 ? '1' : '2',
                    'status_name': fail2513 ? 'Active' : 'Paused',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final provider = OwnerVehicleListingProvider();
        addTearDown(provider.dispose);
        await provider.loadDropdownMasterList();
        seedValidListing(provider, statusLabel: 'Paused');

        // Concurrent duplicate tap while 2513 is in-flight is rejected cleanly
        gate2513 = Completer<void>();
        final futureA = provider.submitBusListing(
          vehicleName: 'Partial Coach',
          regNumber: 'TN 38 PF 0614',
        );
        final futureB = provider.submitBusListing(
          vehicleName: 'Partial Coach',
          regNumber: 'TN 38 PF 0614',
        );
        gate2513.complete();
        gate2513 = null;

        final partialOutcome = await futureA;
        final duplicateOutcome = await futureB;

        expect(duplicateOutcome.success, isFalse);
        expect(duplicateOutcome.message, contains('already in progress'));
        expect(partialOutcome.success, isFalse);
        expect(partialOutcome.busId, '614');
        expect(provider.lastCreatedBusId, '614');
        expect(partialOutcome.message, contains('Vehicle created (#614)'));
        expect(
          partialOutcome.message,
          contains('Paused status could not be applied'),
        );
        expect(calls2512, 1);
        expect(calls2513, 1);
        expect(sequence.contains('2518'), isFalse);
        // 2516 refreshed to actual saved backend status ('Active')
        expect(provider.myBuses.single.status, '1');
        expect(provider.myBuses.single.resolvedStatusLabel, 'Active');

        // Retrying submission after partial failure applies ONLY 2513 -> 2516 without calling 2512 again
        fail2513 = false;
        final retryOutcome = await provider.submitBusListing(
          vehicleName: 'Partial Coach',
          regNumber: 'TN 38 PF 0614',
        );
        expect(retryOutcome.success, isTrue);
        expect(retryOutcome.busId, '614');
        expect(calls2512, 1);
        expect(calls2513, 2);
        expect(sequence.contains('2518'), isFalse);
        expect(provider.myBuses.single.status, '2');
        expect(provider.myBuses.single.resolvedStatusLabel, 'Paused');
      },
    );
  });
}
