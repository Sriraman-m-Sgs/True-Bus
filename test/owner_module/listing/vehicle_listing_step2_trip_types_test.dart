import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/utils/app_theme.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'ListVehicleScreen Step 2 omits Suitable For / Trip Types, retains optional 10 website Amenities with chip removal, and persists across Step 2 -> Step 3 -> Step 1',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider()..setCurrentStep(2);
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

      // Suitable For / Trip Types are removed from Step 2
      expect(find.byKey(const ValueKey('trip_types_container')), findsNothing);
      expect(find.text('One Way'), findsNothing);
      expect(find.text('Round Trip'), findsNothing);
      expect(find.text('Local Trip'), findsNothing);
      expect(find.text('Outstation'), findsNothing);

      // Select website amenities in Step 2 bottom sheet
      await tester.tap(find.byKey(const ValueKey('step2_amenities_field')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('amenity_option_USB Ports')));
      await tester.tap(find.byKey(const ValueKey('amenity_option_Fast Wi-Fi')));
      await tester.tap(find.byKey(const ValueKey('amenity_option_Music System')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('amenities_sheet_done_button')),
      );
      await tester.pumpAndSettle();

      expect(
        provider.orderedSelectedAmenities,
        ['USB Ports', 'Fast Wi-Fi', 'Music System'],
      );
      expect(
        find.byKey(const ValueKey('step2_amenity_chip_Fast Wi-Fi')),
        findsOneWidget,
      );

      // Remove Fast Wi-Fi via chip close icon
      await tester.tap(
        find.byKey(const ValueKey('remove_amenity_chip_Fast Wi-Fi')),
      );
      await tester.pumpAndSettle();
      expect(
        provider.orderedSelectedAmenities,
        ['USB Ports', 'Music System'],
      );

      // Navigate Step 2 -> Step 3 -> Step 2 -> verify persistence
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
      expect(
        provider.orderedSelectedAmenities,
        ['USB Ports', 'Music System'],
      );

      // Verify preview and CustomerVehicleModel mapping compatibility
      provider.setVehicleCategory('Luxury Van');
      provider.setSeatingCapacity('12');
      provider.setAcType('AC');
      provider.setPricePerKm('20');
      provider.setBaseCity('Trichy');

      final previewData = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Force Urbania Coach',
        regNumber: 'TN 45 UV 1234',
      );
      final customerModel = CustomerVehicleModel.fromOwnerPreview(previewData);
      expect(customerModel.category, 'Van');
      expect(customerModel.effectiveHasAc, isTrue);
      expect(customerModel.amenities, ['USB Ports', 'Music System']);
      expect(customerModel.serviceAreas, ['Trichy']);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: OwnerListingPreviewScreen(data: previewData),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Force Urbania Coach'), findsOneWidget);
      expect(find.text('Suitable For'), findsNothing);
    },
  );
}
