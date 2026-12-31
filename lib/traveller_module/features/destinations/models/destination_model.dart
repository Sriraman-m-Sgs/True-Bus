/// Immutable model representing a Customer Popular Destination entry.
class DestinationModel {
  final String id;
  final String name;
  final String imageAsset;
  final String? description;
  final String? referencePincode;
  final int? demoDistanceKm;
  final List<String> topAttractions;

  const DestinationModel({
    required this.id,
    required this.name,
    required this.imageAsset,
    this.description,
    this.referencePincode,
    this.demoDistanceKm,
    this.topAttractions = const <String>[],
  });
}

