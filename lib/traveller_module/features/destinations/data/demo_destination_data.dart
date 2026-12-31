import 'package:true_travels/traveller_module/features/destinations/models/destination_model.dart';

/// Single source of truth for Customer Popular Destinations displayed across
/// Customer Home, Popular Destinations List, and Destination Details.
///
/// Demo distances (`demoDistanceKm`) are illustrative UI placeholders and are
/// stored separately from real `DestinationDistanceService` results.
class DemoDestinationData {
  DemoDestinationData._();

  static const DestinationModel kodaikanal = DestinationModel(
    id: 'kodaikanal',
    name: 'Kodaikanal',
    imageAsset:
        'Assets/traveller_module/home_assets/kodaikanal_example_image_1.png',
    description:
        'Kodaikanal is a beautiful hill station in Tamil Nadu, known for its cool climate, scenic lakes, lush forests and peaceful natural surroundings.',
    demoDistanceKm: 175,
    topAttractions: <String>[
      'Kodaikanal Lake',
      "Coaker's Walk",
      'Pillar Rocks',
      'Bryant Park',
    ],
  );

  static const DestinationModel ooty = DestinationModel(
    id: 'ooty',
    name: 'Ooty',
    imageAsset: 'Assets/traveller_module/home_assets/ooty_example_iamge_1.png',
    description:
        'Ooty is a popular hill station in the Nilgiri Hills, known for its beautiful tea gardens, pleasant climate and scenic mountain landscapes.',
    demoDistanceKm: 88,
    topAttractions: <String>[
      'Ooty Lake',
      'Botanical Garden',
      'Doddabetta Peak',
      'Rose Garden',
    ],
  );

  static const DestinationModel yercaud = DestinationModel(
    id: 'yercaud',
    name: 'Yercaud',
    imageAsset:
        'Assets/traveller_module/home_assets/yercaud_example_image_1.png',
    description:
        'A peaceful hill station in the Shevaroy Hills, known for its scenic lake, coffee plantations and green landscapes.',
    referencePincode: '636601',
    demoDistanceKm: 195,
    topAttractions: <String>[
      'Yercaud Lake',
      "Lady's Seat",
      'Pagoda Point',
      'Kiliyur Falls',
    ],
  );

  static const DestinationModel valparai = DestinationModel(
    id: 'valparai',
    name: 'Valparai',
    imageAsset:
        'Assets/traveller_module/home_assets/valparai_example_image_1.png',
    description:
        'A beautiful hill destination surrounded by tea estates, forests and the Anamalai hills.',
    referencePincode: '642127',
    demoDistanceKm: 105,
    topAttractions: <String>[
      'Nallamudi Viewpoint',
      'Aliyar Dam',
      'Balaji Temple',
      'Monkey Falls',
    ],
  );

  static const DestinationModel madurai = DestinationModel(
    id: 'madurai',
    name: 'Madurai',
    imageAsset:
        'Assets/traveller_module/home_assets/madurai_example_image_1.png',
    description:
        'A historic city famous for Meenakshi Amman Temple, traditional culture and heritage.',
    referencePincode: '625001',
    demoDistanceKm: 210,
    topAttractions: <String>[
      'Meenakshi Amman Temple',
      'Thirumalai Nayakkar Palace',
      'Gandhi Memorial Museum',
      'Vandiyur Mariamman Teppakulam',
    ],
  );

  static const DestinationModel rameswaram = DestinationModel(
    id: 'rameswaram',
    name: 'Rameswaram',
    imageAsset:
        'Assets/traveller_module/home_assets/rameswaram_example_image_1.png',
    description:
        'A coastal pilgrimage destination known for Ramanathaswamy Temple, Pamban Bridge and beautiful seascapes.',
    referencePincode: '623526',
    demoDistanceKm: 380,
    topAttractions: <String>[
      'Ramanathaswamy Temple',
      'Pamban Bridge',
      'Dhanushkodi',
      'APJ Abdul Kalam Memorial',
    ],
  );

  static const List<DestinationModel> popularDestinations = <DestinationModel>[
    kodaikanal,
    ooty,
    yercaud,
    valparai,
    madurai,
    rameswaram,
  ];
}

