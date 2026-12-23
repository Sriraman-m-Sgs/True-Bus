import 'package:flutter/foundation.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';

class WishlistItem {
  final String? vehicleId;
  final String title;
  final String imageAsset;
  final String rating;
  final String subtitle;
  final String specs;
  final CustomerVehicleModel? vehicle;

  const WishlistItem({
    this.vehicleId,
    required this.title,
    required this.imageAsset,
    required this.rating,
    required this.subtitle,
    this.specs = 'Air Conditioned · Reclining · Luggage Space',
    this.vehicle,
  });

  String? get resolvedVehicleId {
    final direct = vehicleId?.trim() ?? '';
    if (direct.isNotEmpty) return direct;
    final fromVehicle = vehicle?.vehicleId?.trim() ?? '';
    return fromVehicle.isEmpty ? null : fromVehicle;
  }
}

class WishlistService {
  static final ValueNotifier<Map<String, WishlistItem>> items =
      ValueNotifier<Map<String, WishlistItem>>({});

  static bool isWishlisted(String titleOrAsset) =>
      items.value.containsKey(titleOrAsset) ||
      items.value.values.any(
        (e) =>
            e.resolvedVehicleId == titleOrAsset ||
            e.title == titleOrAsset ||
            e.imageAsset == titleOrAsset,
      );

  static bool isVehicleWishlisted({
    String? vehicleId,
    String? title,
    String? imageAsset,
  }) {
    final id = vehicleId?.trim() ?? '';
    if (id.isNotEmpty) {
      return items.value.containsKey(id) ||
          items.value.values.any((e) => e.resolvedVehicleId == id);
    }
    final img = imageAsset?.trim() ?? '';
    if (img.isNotEmpty &&
        items.value.values.any((e) => e.imageAsset.trim() == img)) {
      return true;
    }
    final name = title?.trim() ?? '';
    if (name.isEmpty) return false;
    return items.value.containsKey(name) ||
        items.value.values.any((e) => e.title.trim() == name);
  }

  static void toggle(WishlistItem item) {
    final current = Map<String, WishlistItem>.from(items.value);
    final String? resolvedId = item.resolvedVehicleId;
    String? foundKey;

    if (resolvedId != null) {
      if (current.containsKey(resolvedId)) {
        foundKey = resolvedId;
      } else {
        for (final entry in current.entries) {
          if (entry.value.resolvedVehicleId == resolvedId) {
            foundKey = entry.key;
            break;
          }
        }
      }
    } else if (item.imageAsset.trim().isNotEmpty &&
        current.containsKey(item.imageAsset)) {
      foundKey = item.imageAsset;
    } else {
      for (final entry in current.entries) {
        if (entry.value.resolvedVehicleId == null &&
            entry.value.imageAsset == item.imageAsset &&
            entry.value.title == item.title) {
          foundKey = entry.key;
          break;
        }
      }
    }

    if (foundKey != null) {
      current.remove(foundKey);
    } else {
      final key = !current.containsKey(item.title)
          ? item.title
          : (resolvedId ?? item.imageAsset);
      current[key] = item;
    }
    items.value = current;
  }

  static void removeItem(WishlistItem item) {
    final current = Map<String, WishlistItem>.from(items.value);
    final String? resolvedId = item.resolvedVehicleId;
    if (resolvedId != null) {
      current.remove(resolvedId);
      current.removeWhere((_, v) => v.resolvedVehicleId == resolvedId);
    } else {
      current.removeWhere(
        (_, v) =>
            v.resolvedVehicleId == null &&
            v.imageAsset == item.imageAsset &&
            v.title == item.title,
      );
    }
    items.value = current;
  }

  static void remove(String titleOrAsset) {
    final current = Map<String, WishlistItem>.from(items.value);
    current.remove(titleOrAsset);
    current.removeWhere(
      (k, v) =>
          v.resolvedVehicleId == titleOrAsset ||
          v.title == titleOrAsset ||
          v.imageAsset == titleOrAsset,
    );
    items.value = current;
  }
}
