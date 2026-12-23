import 'package:flutter/foundation.dart';
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';

/// Shared wishlist state across Traveller Home, Vehicle Catalog, Vehicle Details, and Wishlist screens.
/// Synchronizes with [WishlistService.items] to preserve existing domain callers.
class WishlistProvider extends ChangeNotifier {
  WishlistProvider() {
    WishlistService.items.addListener(_onExternalWishlistChanged);
  }

  Map<String, WishlistItem> get items => WishlistService.items.value;
  List<WishlistItem> get itemList => items.values.toList();
  int get count => items.length;
  bool get isEmpty => items.isEmpty;

  bool isWishlisted(String titleOrAsset) {
    return WishlistService.isWishlisted(titleOrAsset);
  }

  bool isVehicleWishlisted({
    String? vehicleId,
    String? title,
    String? imageAsset,
  }) {
    return WishlistService.isVehicleWishlisted(
      vehicleId: vehicleId,
      title: title,
      imageAsset: imageAsset,
    );
  }

  void toggle(WishlistItem item) {
    WishlistService.toggle(item);
  }

  void removeItem(WishlistItem item) {
    WishlistService.removeItem(item);
  }

  void remove(String titleOrAsset) {
    WishlistService.remove(titleOrAsset);
  }

  void _onExternalWishlistChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    WishlistService.items.removeListener(_onExternalWishlistChanged);
    super.dispose();
  }
}

