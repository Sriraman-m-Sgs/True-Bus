import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';

/// Temporary frontend-only demo vehicle records for categories not yet
/// populated by backend inventory (Van and Urbania).
///
/// Replace this source with live API data when backend vehicle inventory is ready.
class DemoVehicleData {
  DemoVehicleData._();

  static const String _seatIcon =
      'Assets/traveller_module/home_assets/seat_icon_1.png';
  static const String _acIcon =
      'Assets/traveller_module/home_assets/ac_icone_1.png';
  static const String _luggageIcon =
      'Assets/traveller_module/home_assets/lagage_icon_1.png';
  static const String _chargingIcon =
      'Assets/traveller_module/home_assets/battery_icon.png';
  static const String _chargingCatalogIcon =
      'Assets/traveller_module/images/charging_icon_1.png';
  static const String _wifiIcon =
      'Assets/traveller_module/images/wifi_icon_1.png';
  static const String _musicIcon =
      'Assets/traveller_module/home_assets/music_icon_1.png';

  static const Map<String, String> _amenityIconMap = {
    'Air Conditioned': _acIcon,
    'Reclining': _seatIcon,
    'Luggage Space': _luggageIcon,
    'Charging': _chargingIcon,
    'Wi-Fi': _wifiIcon,
  };

  /// Unified temporary demo records shared by Traveller Home and Vehicle
  /// Catalogue so there is only one source of truth for Van and Urbania demos.
  ///
  /// Attributes not known without live owner data (such as fuelType and price)
  /// are intentionally omitted rather than fabricated.
  static final List<Map<String, dynamic>> vanAndUrbaniaVehicles =
      List<Map<String, dynamic>>.unmodifiable([
        _buildRecord(
          vehicleId: 'demo_van_01',
          title: 'Tourist Van',
          category: 'Van',
          ownerVehicleType: 'Coach Van',
          seatingCapacity: 12,
          image: 'Assets/traveller_module/home_assets/tembo_image_1.png',
          amenities: const [
            'Air Conditioned',
            'Luggage Space',
            'Charging',
          ],
          featureIcon: _chargingCatalogIcon,
          feature: 'Demo Preview · Compact Group Van',
          description:
              'Demo vehicle preview for local sightseeing and family van trips.',
        ),
        _buildRecord(
          vehicleId: 'demo_van_02',
          title: 'Premium Travel Van',
          category: 'Van',
          ownerVehicleType: 'Coach Van',
          seatingCapacity: 14,
          image:
              'Assets/traveller_module/home_assets/topexample_bus_image_4.png',
          amenities: const [
            'Air Conditioned',
            'Reclining',
            'Charging',
            'Luggage Space',
            'Wi-Fi',
          ],
          featureIcon: _musicIcon,
          feature: 'Demo Preview · Executive Cabin',
          description:
              'Demo vehicle preview featuring executive van seating and Wi-Fi.',
        ),
        _buildRecord(
          vehicleId: 'demo_urbania_01',
          title: 'Force Urbania 10 Seater',
          category: 'Urbania',
          ownerVehicleType: 'Urbania',
          seatingCapacity: 10,
          image: 'Assets/traveller_module/home_assets/tembo_image_3.png',
          amenities: const [
            'Air Conditioned',
            'Reclining',
            'Charging',
            'Wi-Fi',
          ],
          featureIcon: _wifiIcon,
          feature: 'Demo Preview · 10-Seater Lounger',
          description:
              'Demo vehicle preview for 10-seater Force Urbania small-group travel.',
        ),
        _buildRecord(
          vehicleId: 'demo_urbania_02',
          title: 'Force Urbania 17 Seater',
          category: 'Urbania',
          ownerVehicleType: 'Urbania',
          seatingCapacity: 17,
          image:
              'Assets/traveller_module/my_enqury_Assets/example_traveler_image_1.jpg',
          amenities: const [
            'Air Conditioned',
            'Reclining',
            'Charging',
            'Luggage Space',
          ],
          featureIcon: _chargingCatalogIcon,
          feature: 'Demo Preview · 17-Seater Coach',
          description:
              'Demo vehicle preview for 17-seater Force Urbania group highway travel.',
        ),
      ]);

  static Map<String, dynamic> _buildRecord({
    required String vehicleId,
    required String title,
    required String category,
    required String ownerVehicleType,
    required int seatingCapacity,
    required String image,
    required List<String> amenities,
    required String featureIcon,
    required String feature,
    required String description,
  }) {
    final List<Map<String, String>> tags = [
      {'icon': _seatIcon, 'label': '$seatingCapacity Seater'},
      if (amenities.contains('Air Conditioned')) {'icon': _acIcon, 'label': 'AC'},
      if (amenities.contains('Reclining'))
        {'icon': _seatIcon, 'label': 'Reclining'},
      if (amenities.contains('Luggage Space'))
        {'icon': _luggageIcon, 'label': 'Luggage Space'},
      if (amenities.contains('Wi-Fi')) {'icon': _wifiIcon, 'label': 'Wi-Fi'},
    ];

    final List<Map<String, String>> homeFeatures = amenities
        .take(4)
        .map(
          (amenity) => <String, String>{
            'icon': _amenityIconMap[amenity] ?? _acIcon,
            'name': amenity,
          },
        )
        .toList(growable: false);

    return Map<String, dynamic>.unmodifiable({
      'vehicle_id': vehicleId,
      'title': title,
      'category': category,
      'ownerVehicleType': ownerVehicleType,
      'seatingCapacity': seatingCapacity,
      'luggageSpace': amenities.contains('Luggage Space') ? 'Yes' : null,
      'hasAc': amenities.contains('Air Conditioned'),
      'tags': List<Map<String, String>>.unmodifiable(tags),
      'amenities': List<String>.unmodifiable(amenities),
      'features': List<Map<String, String>>.unmodifiable(homeFeatures),
      'featureIcon': featureIcon,
      'feature': feature,
      'description': description,
      'subtitle': description,
      'image': image,
      'exteriorPhoto': image,
      'interiorPhoto': null,
      'additionalPhotos': const <String>[],
      'serviceAreas': const <String>[],
      'tripTypes': const <String>[],
      'rating': 'Demo',
      'reviews': '(Demo)',
      'isDemo': true,
    });
  }

  /// One standalone verified dummy vehicle simulating a listing already
  /// reviewed and approved by the Customer Support team in the database.
  /// Contains only public vehicle presentation data and verified status
  /// (never private RC, Insurance, or Fitness filenames/paths).
  static final Map<String, dynamic> verifiedApprovedDummyVehicle =
      Map<String, dynamic>.unmodifiable({
        'vehicle_id': 'verified_bus_scania_01',
        'title': 'Scania Metrolink Executive',
        'vehicleName': 'Scania Metrolink Executive',
        'category': 'Bus',
        'ownerVehicleType': 'Luxury Bus',
        'regNumber': 'TN 38 TB 4590',
        'seatingCapacity': 45,
        'mfgYear': 2025,
        'seatingConfiguration': 'Seater',
        'seatingLayout': '2+2',
        'fuelType': 'Diesel',
        'luggageSpace': 'Yes',
        'hasAc': true,
        'acFacilityType': 'Dual Chiller',
        'exteriorPhoto': 'Assets/traveller_module/images/bus_example_1.png',
        'interiorPhoto': 'Assets/traveller_module/images/bus_example_2.png',
        'additionalPhotos': const <String>[
          'Assets/traveller_module/images/bus_example_3.png',
          'Assets/traveller_module/images/bus_example_4.png',
        ],
        'image': 'Assets/traveller_module/images/bus_example_1.png',
        'amenities': const <String>[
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
        'serviceAreas': const <String>[
          'Coimbatore',
          'Ooty',
          'Madurai',
          'Chennai',
          'Bangalore',
          'Salem',
          'Erode',
          'Tiruppur',
        ],
        'tripTypes': const <String>[
          'One Way',
          'Round Trip',
          'Local Trip',
          'Outstation',
        ],
        'status': 'approved',
        'approvalStatus': 'approved',
        'verification_status': 'verified',
        'verification_badge': 'Verified Documents',
        'isDocumentsVerified': true,
        'rcVerified': true,
        'insuranceVerified': true,
        'fitnessVerified': true,
        'isDemo': false,
        'rating': '4.8',
        'reviews': '(128 reviews)',
        'featureIcon': _wifiIcon,
        'feature': 'Dual Chiller · 45 Seater Executive Coach',
        'description':
            'Executive Scania coach with verified compliance documents, Dual Chiller AC, spacious luggage bay, and statewide highway service.',
        'subtitle':
            'Approved Scania coach with Dual Chiller AC and verified compliance...',
        'tags': List<Map<String, String>>.unmodifiable([
          {'icon': _seatIcon, 'label': '45 Seater'},
          {'icon': _acIcon, 'label': 'AC'},
          {'icon': _seatIcon, 'label': 'Reclining'},
          {'icon': _wifiIcon, 'label': 'Wi-Fi'},
        ]),
        'features': List<Map<String, String>>.unmodifiable([
          {'icon': _acIcon, 'name': 'AC'},
          {'icon': _seatIcon, 'name': 'Reclining'},
          {'icon': _luggageIcon, 'name': 'Luggage Space'},
          {'icon': _chargingIcon, 'name': 'Charging'},
        ]),
      });

  /// Typed [CustomerVehicleModel] view of [verifiedApprovedDummyVehicle].
  static CustomerVehicleModel get verifiedApprovedDummyVehicleModel =>
      CustomerVehicleModel.fromMap(verifiedApprovedDummyVehicle);

  /// Typed [CustomerVehicleModel] view of [vanAndUrbaniaVehicles].
  static List<CustomerVehicleModel> get vanAndUrbaniaModels =>
      List<CustomerVehicleModel>.unmodifiable(
        vanAndUrbaniaVehicles.map(CustomerVehicleModel.fromMap),
      );
}

