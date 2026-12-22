import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import '../../helpers/mock_services.dart';
import '../../helpers/test_fixtures.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'VehicleDetailsScreen renders up to 5 ordered asset and local-file gallery photos, switches thumbnails cleanly, and omits empty thumbnail strip',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      final tempDir = Directory.systemTemp.createTempSync('tb_gallery_test_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final extraZ = File('${tempDir.path}/z_side.png')
        ..writeAsBytesSync(kValidPngBytes);
      final extraA = File('${tempDir.path}/a_dash.png')
        ..writeAsBytesSync(kValidPngBytes);
      final extraM = File('${tempDir.path}/m_back.png')
        ..writeAsBytesSync(kValidPngBytes);

      final vehicle = CustomerVehicleModel(
        vehicleName: 'BharatBenz 45 Seater',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
        interiorPhoto: 'Assets/traveller_module/images/bus_example_2.png',
        additionalPhotos: [extraZ.path, extraA.path, extraM.path],
      );

      // Canonical order preserves selection order (not alphabetical)
      expect(
        vehicle.allPhotos,
        equals([
          'Assets/traveller_module/images/bus_example_1.png',
          'Assets/traveller_module/images/bus_example_2.png',
          extraZ.path,
          extraA.path,
          extraM.path,
        ]),
      );

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: vehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scrollable horizontal thumbnail bar supports 5 photos without overflow
      expect(find.byKey(const ValueKey('customer_details_thumbnail_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('customer_details_thumbnail_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('customer_details_thumbnail_2')), findsOneWidget);

      final horizontalThumbScroller = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
      );
      await tester.drag(horizontalThumbScroller, const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('customer_details_thumbnail_4')), findsOneWidget);

      // Tapping 5th thumbnail switches main hero to FileImage(extraM) & shows Main Image reset
      await tester.tap(find.byKey(const ValueKey('customer_details_thumbnail_4')));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is Image && w.image is FileImage && (w.image as FileImage).file.path == extraM.path,
        ),
        findsNWidgets(2),
      );

      // Tapping Main Image resets selection back to Exterior asset
      await tester.tap(find.text('Main Image'));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsNothing);

      // Zero photos renders clean empty message and hides thumbnails
      final noPhotoVehicle = CustomerVehicleModel(
        vehicleName: 'Unpictured Van',
        vehicleType: 'Coach Van',
        category: 'Van',
      );
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: noPhotoVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No vehicle photos available'), findsOneWidget);
      expect(find.byKey(const ValueKey('customer_details_thumbnail_0')), findsNothing);
    },
  );

  testWidgets(
    'VehicleDetailsScreen renders mocked network gallery images cleanly alongside assets, supports thumbnail selection, and recovers on HTTP error',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      const netExterior = 'https://cdn.truebus.in/vehicles/ext_01.png';
      const netInterior = 'https://cdn.truebus.in/vehicles/int_01.png';
      const assetExtra = 'Assets/traveller_module/images/bus_example_1.png';

      final mockClient = MockPngHttpClient(
        statusResolver: (uri) =>
            uri.path.contains('missing') ? HttpStatus.notFound : HttpStatus.ok,
      );

      await HttpOverrides.runZoned(() async {
        final netVehicle = CustomerVehicleModel(
          vehicleName: 'Network Stream Coach',
          vehicleType: 'Luxury Bus',
          category: 'Bus',
          exteriorPhoto: netExterior,
          interiorPhoto: netInterior,
          additionalPhotos: const [assetExtra],
        );

        expect(
          CustomerVehicleModel.photoSourceType(netExterior),
          CustomerVehiclePhotoSourceType.network,
        );
        expect(
          CustomerVehicleModel.photoSourceType(assetExtra),
          CustomerVehiclePhotoSourceType.asset,
        );

        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: VehicleDetailsScreen(vehicle: netVehicle),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(mockClient.requestedUris.length, greaterThanOrEqualTo(2));
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is NetworkImage &&
                (w.image as NetworkImage).url == netExterior,
          ),
          findsWidgets,
        );
        expect(
          find.byKey(const ValueKey('customer_details_thumbnail_0')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('customer_details_thumbnail_1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('customer_details_thumbnail_2')),
          findsOneWidget,
        );

        // Switch to second network thumbnail -> shows Main Image pill
        await tester.tap(
          find.byKey(const ValueKey('customer_details_thumbnail_1')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Main Image'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is NetworkImage &&
                (w.image as NetworkImage).url == netInterior,
          ),
          findsWidgets,
        );

        // Switch back via Main Image pill
        await tester.tap(find.text('Main Image'));
        await tester.pumpAndSettle();
        expect(find.text('Main Image'), findsNothing);

        // Verify failing HTTP 404 image handles error gracefully via errorBuilder without crash
        final brokenNetVehicle = CustomerVehicleModel(
          vehicleName: 'Fallback Network Coach',
          vehicleType: 'Luxury Bus',
          category: 'Bus',
          exteriorPhoto: 'https://cdn.truebus.in/vehicles/missing.png',
        );

        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: VehicleDetailsScreen(vehicle: brokenNetVehicle),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          mockClient.requestedUris.any((u) => u.path.contains('missing')),
          isTrue,
        );
        expect(find.byType(VehicleDetailsScreen), findsOneWidget);
        expect(find.byIcon(Icons.directions_bus_rounded), findsWidgets);
      }, createHttpClient: (_) => mockClient);
    },
  );

  testWidgets(
    'VehicleDetailsScreen handles single-photo galleries (exterior-only, interior-only, additional-only), resets thumbnail index when gallery shrinks, and guards malformed URLs & missing files',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      const extAsset = 'Assets/traveller_module/images/bus_example_1.png';
      const intAsset = 'Assets/traveller_module/images/bus_example_2.png';

      // 1. Single-photo cases: exterior-only, interior-only, 1 additional photo only
      for (final singleVehicle in [
        CustomerVehicleModel(
          vehicleName: 'Exterior Only Coach',
          vehicleType: 'Luxury Bus',
          category: 'Bus',
          exteriorPhoto: extAsset,
        ),
        CustomerVehicleModel(
          vehicleName: 'Interior Only Coach',
          vehicleType: 'Luxury Bus',
          category: 'Bus',
          interiorPhoto: intAsset,
        ),
        CustomerVehicleModel(
          vehicleName: 'Additional Only Coach',
          vehicleType: 'Luxury Bus',
          category: 'Bus',
          additionalPhotos: const [extAsset],
        ),
      ]) {
        expect(singleVehicle.allPhotos.length, 1);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          wrapWithProviders(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: VehicleDetailsScreen(vehicle: singleVehicle),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('customer_details_thumbnail_0')), findsNothing);
        expect(find.text('Main Image'), findsNothing);
        expect(tester.takeException(), isNull);
      }

      // 2. Selecting index 1 on a 2-photo gallery then rebuilding with 1 photo resets index safely
      final twoPhotoVehicle = CustomerVehicleModel(
        vehicleName: 'Dynamic Rebuild Coach',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        exteriorPhoto: extAsset,
        interiorPhoto: intAsset,
      );
      final onePhotoVehicle = CustomerVehicleModel(
        vehicleName: 'Dynamic Rebuild Coach',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        exteriorPhoto: extAsset,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: twoPhotoVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('customer_details_thumbnail_1')));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsOneWidget);

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: onePhotoVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('customer_details_thumbnail_0')), findsNothing);
      expect(find.text('Main Image'), findsNothing);
      expect(tester.takeException(), isNull);

      // 3. Malformed network URL & broken local file path fall back safely without throwing
      expect(
        CustomerVehicleModel.buildPhotoWidget('https://'),
        isNotNull,
      );
      final invalidPhotoVehicle = CustomerVehicleModel(
        vehicleName: 'Broken Path Coach',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        exteriorPhoto: 'https://',
        interiorPhoto: '/non_existent_path_tb/missing.png',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VehicleDetailsScreen(vehicle: invalidPhotoVehicle),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.directions_bus_rounded), findsWidgets);
      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

