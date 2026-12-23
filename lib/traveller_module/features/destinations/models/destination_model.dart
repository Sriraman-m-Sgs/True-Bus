/// Immutable model representing a Customer Popular Destination entry.
class DestinationModel {
  final String id;
  final String name;
  final String imageAsset;
  final String? description;

  const DestinationModel({
    required this.id,
    required this.name,
    required this.imageAsset,
    this.description,
  });
}

