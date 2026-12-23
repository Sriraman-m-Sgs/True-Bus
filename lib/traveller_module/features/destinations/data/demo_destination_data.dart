import 'package:true_travels/traveller_module/features/destinations/models/destination_model.dart';

/// Single source of truth for existing demo Popular Destinations displayed across
/// Customer Home, Popular Destinations List, and Destination Details.
class DemoDestinationData {
  DemoDestinationData._();

  static const DestinationModel kodaikanal = DestinationModel(
    id: 'kodaikanal',
    name: 'Kodaikanal',
    imageAsset:
        'Assets/traveller_module/home_assets/kodaikanal_example_image_1.png',
    description:
        'Kodaikanal is a beautiful hill station in Tamil Nadu, known for its cool climate, scenic lakes, lush forests and peaceful natural surroundings.',
  );

  static const DestinationModel ooty = DestinationModel(
    id: 'ooty',
    name: 'Ooty',
    imageAsset: 'Assets/traveller_module/home_assets/ooty_example_iamge_1.png',
    description:
        'Ooty is a popular hill station in the Nilgiri Hills, known for its beautiful tea gardens, pleasant climate and scenic mountain landscapes.',
  );

  static const List<DestinationModel> popularDestinations = <DestinationModel>[
    kodaikanal,
    ooty,
  ];
}

