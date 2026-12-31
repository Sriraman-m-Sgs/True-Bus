import 'dart:typed_data';
import 'package:true_travels/traveller_module/features/vehicles/data/demo_vehicle_data.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';

final Uint8List kValidPngBytes = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// Test-only home vehicle fixtures for search/filter unit and widget tests
/// now that [TravellerHomeProvider] initializes empty in production.
List<Map<String, dynamic>> sampleHomeVehiclesForTests() => [
      const {
        'vehicle_id': 'home_bus_01',
        'title': 'Luxury Tourist Bus',
        'ownerVehicleType': 'Luxury Bus',
        'category': TravellerHomeProvider.categoryBus,
        'rating': '4.5',
        'subtitle': 'Comfortable group travel for every journey...',
        'image': 'Assets/traveller_module/home_assets/bus_example_image_1.png',
        'exteriorPhoto':
            'Assets/traveller_module/home_assets/bus_example_image_1.png',
        'luggageSpace': 'Yes',
        'hasAc': true,
        'amenities': ['Air Conditioned', 'Reclining', 'Luggage Space', 'Charging'],
        'isDemo': true,
      },
      const {
        'vehicle_id': 'home_tempo_01',
        'title': 'Tempo Traveller',
        'ownerVehicleType': 'Traveler',
        'category': TravellerHomeProvider.categoryTempoTraveller,
        'rating': '4.5',
        'subtitle': 'Comfortable group travel for every journey...',
        'image':
            'Assets/traveller_module/home_assets/traveler_example_image_1.png',
        'exteriorPhoto':
            'Assets/traveller_module/home_assets/traveler_example_image_1.png',
        'luggageSpace': 'Yes',
        'hasAc': true,
        'amenities': ['Air Conditioned', 'Reclining', 'Luggage Space', 'Charging'],
        'isDemo': true,
      },
      const {
        'vehicle_id': 'home_bus_02',
        'title': 'Luxury Tourist Bus',
        'ownerVehicleType': 'Luxury Bus',
        'category': TravellerHomeProvider.categoryBus,
        'rating': '4.5',
        'subtitle': 'Comfortable group travel for every journey...',
        'image':
            'Assets/traveller_module/home_assets/vehicle_example_image_3.png',
        'exteriorPhoto':
            'Assets/traveller_module/home_assets/vehicle_example_image_3.png',
        'luggageSpace': 'Yes',
        'hasAc': true,
        'amenities': ['Air Conditioned', 'Reclining', 'Luggage Space', 'Charging'],
        'isDemo': true,
      },
      const {
        'vehicle_id': 'home_tempo_02',
        'title': 'Tempo Traveller',
        'ownerVehicleType': 'Traveler',
        'category': TravellerHomeProvider.categoryTempoTraveller,
        'rating': '4.5',
        'subtitle': 'Comfortable group travel for every journey...',
        'image': 'Assets/traveller_module/home_assets/homescreen_image_4.png',
        'exteriorPhoto':
            'Assets/traveller_module/home_assets/homescreen_image_4.png',
        'luggageSpace': 'Yes',
        'hasAc': true,
        'amenities': ['Air Conditioned', 'Reclining', 'Luggage Space', 'Charging'],
        'isDemo': true,
      },
      DemoVehicleData.verifiedApprovedDummyVehicle,
      ...DemoVehicleData.vanAndUrbaniaVehicles,
    ];

/// Test-only catalog vehicle fixtures for unit/filter tests.
List<Map<String, dynamic>> sampleCatalogVehiclesForTests() => [
      const {
        'vehicle_id': 'cat_bus_01',
        'title': 'Tourist Bus',
        'ownerVehicleType': 'Luxury Bus',
        'category': TravellerHomeProvider.categoryBus,
        'seatingCapacity': 44,
        'rating': '4.7',
        'reviews': '(210)',
        'image':
            'Assets/traveller_module/home_assets/vehicle_example_image_1 (1).png',
        'exteriorPhoto':
            'Assets/traveller_module/home_assets/vehicle_example_image_1 (1).png',
        'hasAc': true,
        'amenities': ['AC', 'Reclining', 'Music'],
        'isDemo': true,
      },
      const {
        'vehicle_id': 'cat_tempo_01',
        'title': 'Traveller Van',
        'ownerVehicleType': 'Traveler',
        'category': TravellerHomeProvider.categoryTempoTraveller,
        'seatingCapacity': 17,
        'rating': '4.6',
        'reviews': '(84)',
        'image':
            'Assets/traveller_module/home_assets/vehicle_example_image_2.png',
        'exteriorPhoto':
            'Assets/traveller_module/home_assets/vehicle_example_image_2.png',
        'hasAc': true,
        'amenities': ['AC', 'Reclining', 'Charging'],
        'isDemo': true,
      },
      const {
        'vehicle_id': 'cat_bus_02',
        'title': 'Tourist Bus',
        'ownerVehicleType': 'Luxury Bus',
        'category': TravellerHomeProvider.categoryBus,
        'seatingCapacity': 44,
        'rating': '4.7',
        'reviews': '(210)',
        'image':
            'Assets/traveller_module/home_assets/vehicle_example_image_3.png',
        'exteriorPhoto':
            'Assets/traveller_module/home_assets/vehicle_example_image_3.png',
        'hasAc': true,
        'amenities': ['AC', 'Reclining', 'Music'],
        'isDemo': true,
      },
      DemoVehicleData.verifiedApprovedDummyVehicle,
      ...DemoVehicleData.vanAndUrbaniaVehicles,
    ];

