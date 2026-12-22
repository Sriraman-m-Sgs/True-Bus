import 'package:flutter/foundation.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';

class WishlistItem {
  final String title;
  final String imageAsset;
  final String rating;
  final String subtitle;
  final String specs;
  final CustomerVehicleModel? vehicle;

  const WishlistItem({
    required this.title,
    required this.imageAsset,
    required this.rating,
    required this.subtitle,
    this.specs = 'Air Conditioned · Reclining · Luggage Space',
    this.vehicle,
  });
}

class WishlistService {
  static final ValueNotifier<Map<String, WishlistItem>> items =
      ValueNotifier<Map<String, WishlistItem>>({});

  static bool isWishlisted(String titleOrAsset) =>
      items.value.containsKey(titleOrAsset) ||
      items.value.values.any((e) => e.title == titleOrAsset || e.imageAsset == titleOrAsset);

  static void toggle(WishlistItem item) {
    final current = Map<String, WishlistItem>.from(items.value);
    String? foundKey;

    if (current.containsKey(item.imageAsset)) {
      foundKey = item.imageAsset;
    } else {
      for (final entry in current.entries) {
        if (entry.value.imageAsset == item.imageAsset) {
          foundKey = entry.key;
          break;
        }
      }
    }

    if (foundKey != null) {
      current.remove(foundKey);
    } else {
      final key = current.containsKey(item.title) ? item.imageAsset : item.title;
      current[key] = item;
    }
    items.value = current;
  }

  static void remove(String titleOrAsset) {
    final current = Map<String, WishlistItem>.from(items.value);
    current.remove(titleOrAsset);
    current.removeWhere((k, v) => v.title == titleOrAsset || v.imageAsset == titleOrAsset);
    items.value = current;
  }
}
