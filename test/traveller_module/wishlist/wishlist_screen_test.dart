import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/traveller_module/features/vehicles/data/demo_vehicle_data.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';
import 'package:true_travels/traveller_module/features/wishlist/presentation/wishlist_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/utils/screen_util.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets('WishlistScreen renders header, items and details action', (
    WidgetTester tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    WishlistService.toggle(
      const WishlistItem(
        title: 'Luxury Tourist Bus',
        imageAsset:
            'Assets/traveller_module/home_assets/bus_example_image_1.png',
        rating: '4.5',
        subtitle: 'Comfortable group travel for every journey...',
        specs: '49 Seater · 2 + 2 Pushback · AC',
      ),
    );
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      FlutterSecureStorage.setMockInitialValues({});
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      wrapWithProviders(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return const WishlistScreen();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Wishlist'), findsOneWidget);
    expect(find.text('Luxury Tourist Bus'), findsOneWidget);
    expect(find.text('View Details →'), findsOneWidget);
  });

  testWidgets(
    'Wishlist forwards full CustomerVehicleModel to VehicleDetailsScreen when attached',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      const fullVehicle = CustomerVehicleModel; // reference check
      final model = CustomerVehicleModel(
        vehicleId: 'wish_dyn_01',
        vehicleName: 'Scania Wish Coach',
        vehicleType: 'Luxury Bus',
        category: 'Bus',
        regNumber: 'TN 38 WL 4455',
        seatingCapacity: 40,
        mfgYear: 2024,
        luggageSpace: 'Yes',
        fuelType: 'Diesel',
        seatingConfiguration: 'Seater',
        seatingLayout: '2+2',
        hasAc: true,
        acFacilityType: 'Dual Chiller',
        amenities: const ['AC', 'Reclining', 'GPS Tracker'],
        exteriorPhoto: 'Assets/traveller_module/images/bus_example_1.png',
        interiorPhoto: 'Assets/traveller_module/images/bus_example_2.png',
        additionalPhotos: const [
          'Assets/traveller_module/images/bus_example_3.png',
        ],
        serviceAreas: const ['Coimbatore', 'Ooty'],
        tripTypes: const ['One Way', 'Outstation'],
        rating: '4.9',
        description: 'Wishlisted Scania coach.',
      );
      WishlistService.toggle(
        WishlistItem(
          title: model.vehicleName,
          imageAsset: model.primaryPhoto!,
          rating: model.rating!,
          subtitle: model.description!,
          specs: '40 Seater · Dual Chiller',
          vehicle: model,
        ),
      );
      addTearDown(() {
        WishlistService.remove('Scania Wish Coach');
        WishlistService.remove('Luxury Tourist Bus');
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const WishlistScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Scania Wish Coach'), findsOneWidget);
      final wishCardViewDetails = find.descendant(
        of: find.ancestor(
          of: find.text('Scania Wish Coach'),
          matching: find.byType(Container),
        ).first,
        matching: find.text('View Details →'),
      );
      await tester.tap(wishCardViewDetails.first);
      await tester.pumpAndSettle();

      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('40 Seater'), findsOneWidget);
      expect(find.text('2024 Model'), findsOneWidget);
      expect(find.text('TN 38 WL 4455'), findsWidgets);
      expect(find.text('Dual Chiller'), findsOneWidget);
      expect(find.text('Coimbatore'), findsOneWidget);
      expect(find.text('Ooty'), findsOneWidget);
      expect(find.text('Outstation'), findsOneWidget);
      expect(find.text('GPS Tracker'), findsWidgets);
      expect(
        find.byKey(const ValueKey('customer_details_thumbnail_2')),
        findsOneWidget,
      );
      expect(fullVehicle, CustomerVehicleModel);
    },
  );

  testWidgets(
    'Wishlist preserves legacy fallback when item has no attached CustomerVehicleModel',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      WishlistService.remove('Luxury Tourist Bus');
      WishlistService.toggle(
        const WishlistItem(
          title: 'Tempo Traveller',
          imageAsset:
              'Assets/traveller_module/home_assets/traveler_example_image_1.png',
          rating: '4.6',
          subtitle: 'Legacy wishlist record',
          specs: '30 Seater · AC',
        ),
      );
      addTearDown(() {
        WishlistService.remove('Tempo Traveller');
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const WishlistScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('View Details →'));
      await tester.pumpAndSettle();

      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Tempo Traveller'), findsOneWidget);
      expect(find.text('Tempo Information'), findsOneWidget);
      expect(find.text('30 Seater'), findsOneWidget);
    },
  );

  testWidgets(
    'Wishlist uses stable vehicleId identity across same-titled Catalog/Home cards, resolves findVehicleById, and renders Demo/Pending/Verified labels',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('wishlist_identity_dev');
      OwnerListingDropdownConfig.resetToDefaults();
      WishlistService.items.value = {};
      ApiWrapper.client = MockClient((request) async {
        final body = utf8.decode(request.bodyBytes, allowMalformed: true);
        if (body.contains('name="type"\r\n\r\n2508')) {
          return http.Response(
            jsonEncode({'error': false, 'list_ids': {}, 'data': {}}),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Bus list',
            'count': 3,
            'data': [
              {
                'id': 'cat_bus_01',
                'bus_name': 'Tourist Bus',
                'category_name': 'Tourist Bus',
                'seats': 45,
                'ac_type_name': 'AC',
                'price_per_km': 45,
                'city': 'Coimbatore',
                'status': '1',
              },
              {
                'id': 202,
                'bus_name': 'Traveller Van',
                'category_name': 'Tempo Traveller',
                'seats': 17,
                'ac_type_name': 'AC',
                'price_per_km': 28,
                'city': 'Coimbatore',
                'status': '1',
              },
              {
                'id': 'cat_bus_02',
                'bus_name': 'Tourist Bus',
                'category_name': 'Tourist Bus',
                'seats': 40,
                'ac_type_name': 'AC',
                'price_per_km': 42,
                'city': 'Madurai',
                'status': '1',
              },
            ],
          }),
          200,
        );
      });
      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        OwnerListingDropdownConfig.resetToDefaults();
        WishlistService.items.value = {};
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      // Two Catalog vehicles sharing title 'Tourist Bus' (cat_bus_01 and cat_bus_02)
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const VehicleCatalogScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap heart on FIRST 'Tourist Bus' (cat_bus_01)
      final firstBusHeart = find.byKey(
        const ValueKey('catalog_vehicle_heart_cat_bus_01'),
      );
      await tester.scrollUntilVisible(
        firstBusHeart,
        200,
        scrollable: find.descendant(
          of: find.byType(VehicleCatalogScreen),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(firstBusHeart);
      await tester.pumpAndSettle();

      // Tap heart on THIRD card ('Tourist Bus', cat_bus_02) — must stay distinct!
      final thirdBusHeart = find.byKey(
        const ValueKey('catalog_vehicle_heart_cat_bus_02'),
      );
      await tester.scrollUntilVisible(
        thirdBusHeart,
        200,
        scrollable: find.descendant(
          of: find.byType(VehicleCatalogScreen),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(thirdBusHeart);
      await tester.pumpAndSettle();

      expect(WishlistService.items.value.length, 2);
      expect(
        WishlistService.isVehicleWishlisted(
          vehicleId: 'cat_bus_01',
          title: 'Tourist Bus',
        ),
        isTrue,
      );
      expect(
        WishlistService.isVehicleWishlisted(
          vehicleId: 'cat_bus_02',
          title: 'Tourist Bus',
        ),
        isTrue,
      );

      // Add a Demo vehicle and an unverified Owner-derived item (via vehicleId lookup only)
      WishlistService.toggle(
        WishlistItem(
          vehicleId: 'demo_van_01',
          title: 'Tourist Van',
          imageAsset: 'Assets/traveller_module/home_assets/tembo_image_1.png',
          rating: '4.5',
          subtitle: 'Demo Van item',
          vehicle: CustomerVehicleModel(
            vehicleId: 'demo_van_01',
            vehicleName: 'Tourist Van',
            category: 'Van',
            isDemo: true,
          ),
        ),
      );

      WishlistService.toggle(
        WishlistItem(
          vehicleId: 'pending_owner_preview_01',
          title: 'Pending Owner Bus',
          imageAsset: 'Assets/traveller_module/images/bus_example_1.png',
          rating: '4.4',
          subtitle: 'Owner preview awaiting admin approval',
          vehicle: CustomerVehicleModel(
            vehicleId: 'pending_owner_preview_01',
            vehicleName: 'Pending Owner Bus',
            category: 'Bus',
            isDemo: false,
            isDocumentsVerified: false,
          ),
        ),
      );

      // Add the complete verified Scania dummy vehicle + an incomplete fake-verified listing
      final verifiedDummy = DemoVehicleData.verifiedApprovedDummyVehicleModel;
      WishlistService.toggle(
        WishlistItem(
          vehicleId: verifiedDummy.vehicleId,
          title: verifiedDummy.vehicleName,
          imageAsset: verifiedDummy.primaryPhoto!,
          rating: verifiedDummy.rating!,
          subtitle: verifiedDummy.description!,
          vehicle: verifiedDummy,
        ),
      );

      WishlistService.toggle(
        WishlistItem(
          vehicleId: 'incomplete_verified_wish_01',
          title: 'Incomplete Claimed Bus',
          imageAsset: 'Assets/traveller_module/images/bus_example_1.png',
          rating: '4.3',
          subtitle: 'Missing mandatory fields',
          vehicle: CustomerVehicleModel(
            vehicleId: 'incomplete_verified_wish_01',
            vehicleName: 'Incomplete Claimed Bus',
            category: 'Bus',
            isDemo: false,
            isDocumentsVerified: true,
          ),
        ),
      );

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const WishlistScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // demo_van_01 is Demo; only complete Scania is Verified; API 2515 unverified buses, pending & incomplete stay Pending
      expect(find.text('Demo'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);
      expect(find.text('Pending'), findsNWidgets(4));

      // Remove ONLY first 'Tourist Bus' (cat_bus_01) via UI heart button -> sibling cat_bus_02 remains!
      await tester.tap(find.byIcon(Icons.favorite_rounded).first);
      await tester.pumpAndSettle();
      expect(
        WishlistService.isVehicleWishlisted(vehicleId: 'cat_bus_01'),
        isFalse,
      );
      expect(
        WishlistService.isVehicleWishlisted(vehicleId: 'cat_bus_02'),
        isTrue,
      );
    },
  );
}
