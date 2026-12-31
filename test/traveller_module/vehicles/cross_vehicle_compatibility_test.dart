import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/traveller_module/features/vehicles/data/demo_vehicle_data.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import '../../helpers/test_helpers.dart';

void main() {
  const List<String> topEligibleLabels = <String>['AC', 'TV', 'Wi-Fi', 'Reclining'];

  CustomerVehicleModel buildSampleVehicle({
    String vehicleName = 'Sample Executive Coach',
    List<String> amenities = const [],
    bool? hasAc,
    String? acFacilityType,
    String luggageSpace = 'Yes',
    bool isVerified = false,
  }) {
    return CustomerVehicleModel(
      vehicleId: 'compat_sample_01',
      vehicleName: vehicleName,
      vehicleType: 'Luxury Bus',
      category: 'Bus',
      regNumber: 'TN 38 CM 1234',
      seatingCapacity: 40,
      mfgYear: 2025,
      luggageSpace: luggageSpace,
      fuelType: 'Diesel',
      seatingConfiguration: 'Seater',
      seatingLayout: '2+2',
      hasAc: hasAc,
      acFacilityType: acFacilityType,
      amenities: amenities,
      exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
      interiorPhoto: 'Assets/traveller_module/images/bus_example_2.png',
      serviceAreas: const ['Coimbatore', 'Madurai'],
      tripTypes: const ['One Way', 'Round Trip'],
      isDemo: false,
      isDocumentsVerified: isVerified,
      rcVerified: isVerified,
      insuranceVerified: isVerified,
      fitnessVerified: isVerified,
    );
  }

  Future<void> pumpDetails(
    WidgetTester tester,
    CustomerVehicleModel vehicle,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      wrapWithProviders(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: VehicleDetailsScreen(vehicle: vehicle),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Step 2 – Top Container Eligible Amenity Chips Matrix', () {
    testWidgets(
      'Renders exact subset of [AC, TV, Wi-Fi, Reclining] across all 10 combinations without false matches or empty wrap',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({});
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          FlutterSecureStorage.setMockInitialValues({});
        });

        final topWrap = find.byKey(const ValueKey('customer_top_amenities_wrap'));
        final fullGrid = find.byKey(
          const ValueKey('customer_full_amenities_grid'),
        );

        final List<({String name, List<String> amenities, bool? hasAc, List<String> expectedTop})>
            scenarios = [
          (
            name: '1. All four selected',
            amenities: const ['AC', 'TV', 'Wi-Fi', 'Reclining'],
            hasAc: true,
            expectedTop: const ['AC', 'TV', 'Wi-Fi', 'Reclining'],
          ),
          (
            name: '2. Only AC selected',
            amenities: const ['AC'],
            hasAc: true,
            expectedTop: const ['AC'],
          ),
          (
            name: '3. Only TV selected',
            amenities: const ['TV'],
            hasAc: false,
            expectedTop: const ['TV'],
          ),
          (
            name: '4. Only Wi-Fi selected',
            amenities: const ['Wi-Fi'],
            hasAc: false,
            expectedTop: const ['Wi-Fi'],
          ),
          (
            name: '5. Only Reclining selected',
            amenities: const ['Reclining'],
            hasAc: false,
            expectedTop: const ['Reclining'],
          ),
          (
            name: '6. AC and TV selected',
            amenities: const ['AC', 'TV'],
            hasAc: true,
            expectedTop: const ['AC', 'TV'],
          ),
          (
            name: '7. Wi-Fi and Reclining selected',
            amenities: const ['Wi-Fi', 'Reclining'],
            hasAc: false,
            expectedTop: const ['Wi-Fi', 'Reclining'],
          ),
          (
            name: '8. None of the four selected (empty)',
            amenities: const [],
            hasAc: false,
            expectedTop: const [],
          ),
          (
            name: '9. Other amenities only (including near-match labels)',
            amenities: const [
              'Music',
              'Charging',
              'GPS Tracker',
              'First Aid Box',
              'Water Bottle Holder',
              'Reading Light',
              'Fire Extinguisher',
              'LED TV Audio', // must NOT falsely match TV
              'Track Package', // must NOT falsely match AC
            ],
            hasAc: false,
            expectedTop: const [],
          ),
          (
            name: '10. All 11 canonical Customer amenities selected',
            amenities: const [
              'AC',
              'Reclining',
              'Music',
              'TV',
              'Wi-Fi',
              'Charging',
              'GPS Tracker',
              'First Aid Box',
              'Water Bottle Holder',
              'Reading Light',
              'Fire Extinguisher',
            ],
            hasAc: true,
            expectedTop: const ['AC', 'TV', 'Wi-Fi', 'Reclining'],
          ),
        ];

        for (final s in scenarios) {
          final vehicle = buildSampleVehicle(
            amenities: s.amenities,
            hasAc: s.hasAc,
            acFacilityType: s.hasAc == true ? 'Dual Chiller' : null,
          );
          await pumpDetails(tester, vehicle);

          if (s.expectedTop.isEmpty) {
            expect(
              topWrap,
              findsNothing,
              reason: '${s.name}: empty top amenity wrap must be hidden',
            );
          } else {
            expect(
              topWrap,
              findsOneWidget,
              reason: '${s.name}: top amenity wrap should render',
            );
            for (final label in topEligibleLabels) {
              final matcher = find.descendant(
                of: topWrap,
                matching: find.text(label),
              );
              if (s.expectedTop.contains(label)) {
                expect(
                  matcher,
                  findsOneWidget,
                  reason: '${s.name}: expected $label chip in top container',
                );
              } else {
                expect(
                  matcher,
                  findsNothing,
                  reason: '${s.name}: did not expect $label in top container',
                );
              }
            }
          }

          // Non-eligible amenities must never appear in topWrap while remaining in fullGrid
          for (final extra in const ['Music', 'Charging', 'GPS Tracker']) {
            if (s.expectedTop.isNotEmpty) {
              expect(
                find.descendant(of: topWrap, matching: find.text(extra)),
                findsNothing,
                reason: '${s.name}: $extra must not appear in top container',
              );
            }
            if (s.amenities.contains(extra)) {
              expect(
                find.descendant(of: fullGrid, matching: find.text(extra)),
                findsOneWidget,
                reason: '${s.name}: $extra should remain in full Amenities grid',
              );
            }
          }
        }

        // Extra spacing / casing normalization check ('air conditioned', 'wi fi', 'led tv', 'pushback seats')
        await pumpDetails(
          tester,
          buildSampleVehicle(
            amenities: const [
              '  Air   Conditioned ',
              ' Wi Fi ',
              'LED  TV',
              'Pushback   Seats',
            ],
            hasAc: null,
            acFacilityType: 'Single Chiller',
          ),
        );
        expect(topWrap, findsOneWidget);
        for (final label in topEligibleLabels) {
          expect(
            find.descendant(of: topWrap, matching: find.text(label)),
            findsOneWidget,
          );
        }
        expect(find.text('Single Chiller'), findsOneWidget);
      },
    );
  });

  group('Step 3 – Conditional AC Facility Type & No Duplicate AC Row', () {
    testWidgets(
      'Covers Single Chiller, Dual Chiller, Other custom value, stale AC suppression, and missing facility types',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({});
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          FlutterSecureStorage.setMockInitialValues({});
        });

        // 1. AC selected + Single Chiller
        await pumpDetails(
          tester,
          buildSampleVehicle(
            amenities: const ['AC', 'Music'],
            hasAc: true,
            acFacilityType: 'Single Chiller',
          ),
        );
        expect(find.text('AC Facility'), findsNothing);
        expect(find.text('AC Facility Type'), findsOneWidget);
        expect(find.text('Single Chiller'), findsOneWidget);
        expect(find.text('Luggage Space'), findsOneWidget);
        expect(find.text('Yes'), findsOneWidget);

        // 2. AC selected + Dual Chiller
        await pumpDetails(
          tester,
          buildSampleVehicle(
            amenities: const ['AC', 'TV'],
            hasAc: true,
            acFacilityType: 'Dual Chiller',
          ),
        );
        expect(find.text('AC Facility'), findsNothing);
        expect(find.text('AC Facility Type'), findsOneWidget);
        expect(find.text('Dual Chiller'), findsOneWidget);

        // 3. AC selected + Other custom value
        await pumpDetails(
          tester,
          buildSampleVehicle(
            amenities: const ['AC', 'Wi-Fi'],
            hasAc: true,
            acFacilityType: 'Rear Vent + Roof Unit',
          ),
        );
        expect(find.text('AC Facility'), findsNothing);
        expect(find.text('AC Facility Type'), findsOneWidget);
        expect(find.text('Rear Vent + Roof Unit'), findsOneWidget);

        // 4. AC not selected + old AC Facility Type value still present in model -> hidden
        await pumpDetails(
          tester,
          buildSampleVehicle(
            amenities: const ['Music', 'TV'],
            hasAc: false,
            acFacilityType: 'Dual Chiller',
          ),
        );
        expect(find.text('AC Facility'), findsNothing);
        expect(find.text('AC Facility Type'), findsNothing);
        expect(find.text('Dual Chiller'), findsNothing);

        // 5. AC not selected + empty AC Facility Type -> hidden
        await pumpDetails(
          tester,
          buildSampleVehicle(
            amenities: const ['Reclining'],
            hasAc: false,
            acFacilityType: '   ',
          ),
        );
        expect(find.text('AC Facility'), findsNothing);
        expect(find.text('AC Facility Type'), findsNothing);

        // 6. AC selected + missing AC Facility Type -> hidden without 'Not specified'
        await pumpDetails(
          tester,
          buildSampleVehicle(
            amenities: const ['AC', 'Reclining'],
            hasAc: true,
            acFacilityType: null,
          ),
        );
        expect(find.text('AC Facility'), findsNothing);
        expect(find.text('AC Facility Type'), findsNothing);
        expect(find.text('Not specified'), findsNothing);
      },
    );
  });

  group('Step 4 – Cross-Source Consistency Verification', () {
    testWidgets(
      'Renders consistently across Scania demo, another complete verified coach, Owner Preview mapping, and backend map round-trip',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({});
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          FlutterSecureStorage.setMockInitialValues({});
        });

        final topWrap = find.byKey(const ValueKey('customer_top_amenities_wrap'));
        final fullGrid = find.byKey(
          const ValueKey('customer_full_amenities_grid'),
        );

        // Source 1: Scania Metrolink Executive verified demo vehicle
        final scania = DemoVehicleData.verifiedApprovedDummyVehicleModel;
        await pumpDetails(tester, scania);
        expect(find.text('Scania Metrolink Executive'), findsOneWidget);
        expect(find.text('AC Facility'), findsNothing);
        expect(find.text('AC Facility Type'), findsOneWidget);
        expect(find.text('Dual Chiller'), findsOneWidget);
        expect(find.text('Luggage Space'), findsOneWidget);
        expect(find.text('Yes'), findsOneWidget);
        for (final label in topEligibleLabels) {
          expect(
            find.descendant(of: topWrap, matching: find.text(label)),
            findsOneWidget,
          );
        }
        for (final amenity in const [
          'AC',
          'Reclining',
          'Music',
          'TV',
          'Wi-Fi',
          'Charging',
          'GPS Tracker',
          'First Aid Box',
          'Water Bottle Holder',
          'Reading Light',
          'Fire Extinguisher',
        ]) {
          expect(
            find.descendant(of: fullGrid, matching: find.text(amenity)),
            findsOneWidget,
          );
        }

        // Source 2: Another complete verified coach (subset of top amenities + Single Chiller)
        final secondVerified = buildSampleVehicle(
          vehicleName: 'Volvo B9R Multi-Axle',
          amenities: const ['AC', 'Wi-Fi', 'Charging', 'GPS Tracker'],
          hasAc: true,
          acFacilityType: 'Single Chiller',
          luggageSpace: 'Yes',
          isVerified: true,
        );
        expect(secondVerified.isVerifiedListing, isTrue);
        await pumpDetails(tester, secondVerified);
        expect(find.text('Volvo B9R Multi-Axle'), findsOneWidget);
        expect(find.text('Verified'), findsNWidgets(4));
        expect(find.text('AC Facility Type'), findsOneWidget);
        expect(find.text('Single Chiller'), findsOneWidget);
        expect(
          find.descendant(of: topWrap, matching: find.text('AC')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: topWrap, matching: find.text('Wi-Fi')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: topWrap, matching: find.text('TV')),
          findsNothing,
        );
        expect(
          find.descendant(of: topWrap, matching: find.text('Reclining')),
          findsNothing,
        );
        expect(
          find.descendant(of: fullGrid, matching: find.text('Charging')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: fullGrid, matching: find.text('GPS Tracker')),
          findsOneWidget,
        );

        // Source 3: Owner Preview mapped vehicle with Other custom AC facility type -> remains pending
        const previewData = OwnerListingPreviewData(
          vehicleType: 'Urbania',
          vehicleName: 'Force Urbania Royal',
          regNumber: 'TN 38 UR 5566',
          seatingCapacity: 17,
          seatingCapacityText: '17 Seats',
          mfgYear: 2025,
          mfgYearText: '2025',
          luggageSpace: 'No',
          fuelType: 'Diesel',
          sleeperType: 'Seater',
          seatingLayout: '2+1',
          acFacilityType: 'Twin Compressor Roof AC',
          selectedAmenities: ['AC', 'TV'],
          otherAmenities: ['Reading Light'],
          exteriorPhoto: OwnerListingPhoto(
            label: 'Exterior',
            pathOrUrl: 'Assets/traveller_module/images/bus_example_1.png',
          ),
          interiorPhoto: OwnerListingPhoto(
            label: 'Interior',
            pathOrUrl: 'Assets/traveller_module/images/bus_example_2.png',
          ),
          serviceAreas: ['Coimbatore'],
          selectedTripTypes: ['Round Trip'],
          verificationStatus: 'Verification Pending',
        );
        final ownerMapped = CustomerVehicleModel.fromOwnerPreview(previewData);
        await pumpDetails(tester, ownerMapped);

        expect(find.text('Force Urbania Royal'), findsOneWidget);
        expect(find.text('Verification Pending'), findsOneWidget);
        expect(find.text('Verified'), findsNothing);
        expect(find.text('AC Facility'), findsNothing);
        expect(find.text('AC Facility Type'), findsOneWidget);
        expect(find.text('Twin Compressor Roof AC'), findsOneWidget);
        expect(find.text('Luggage Space'), findsOneWidget);
        expect(find.text('No'), findsOneWidget);
        expect(
          find.descendant(of: topWrap, matching: find.text('AC')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: topWrap, matching: find.text('TV')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: topWrap, matching: find.text('Wi-Fi')),
          findsNothing,
        );
        expect(
          find.descendant(of: fullGrid, matching: find.text('Reading Light')),
          findsOneWidget,
        );

        // Source 4: Backend-style map via fromMap() -> toMap() -> fromMap()
        final backendVehicle = CustomerVehicleModel.fromMap({
          'vehicle_id': 'api_bus_88',
          'title': 'Mercedes Touring Elite',
          'ownerVehicleType': 'Luxury Bus',
          'category': 'Bus',
          'reg_number': 'tn 09 ab 8888',
          'seating_capacity': 45,
          'mfg_year': 2025,
          'luggage_space': 'yes',
          'fuel_type': 'Diesel',
          'seating_configuration': 'Seater',
          'seating_layout': '2+2',
          'has_ac': true,
          'ac_facility_type': 'Other',
          'custom_ac_facility_type': 'Zone Controlled Climate AC',
          'amenities': ['AC', 'Wi-Fi', 'Reclining', 'First Aid Box'],
          'exterior_photo': 'Assets/traveller_module/images/bus_example_1.png',
          'interior_photo': 'Assets/traveller_module/images/bus_example_2.png',
          'service_areas': ['Chennai', 'Bangalore'],
          'trip_types': ['Outstation'],
          'status': 'approved',
          'is_documents_verified': true,
          'rc_verified': true,
          'insurance_verified': true,
          'fitness_verified': true,
        });
        final roundTripped = CustomerVehicleModel.fromMap(backendVehicle.toMap());
        await pumpDetails(tester, roundTripped);

        expect(find.text('Mercedes Touring Elite'), findsOneWidget);
        expect(find.text('Verified'), findsNWidgets(4));
        expect(find.text('AC Facility'), findsNothing);
        expect(find.text('AC Facility Type'), findsOneWidget);
        expect(find.text('Zone Controlled Climate AC'), findsOneWidget);
        expect(find.text('Luggage Space'), findsOneWidget);
        expect(find.text('Yes'), findsOneWidget);
        expect(
          find.descendant(of: topWrap, matching: find.text('AC')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: topWrap, matching: find.text('Wi-Fi')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: topWrap, matching: find.text('Reclining')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: topWrap, matching: find.text('TV')),
          findsNothing,
        );
        expect(
          find.descendant(of: fullGrid, matching: find.text('First Aid Box')),
          findsOneWidget,
        );
      },
    );
  });
}

