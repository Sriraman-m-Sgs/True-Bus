import 'package:true_travels/features/auth/providers/auth_provider.dart';

/// Single role/category entry returned by the TRUE BUS Category List API (`type: 2503`).
class CategoryItem {
  final String value;
  final String name;

  const CategoryItem({
    required this.value,
    required this.name,
  });

  static String _parseSafeString(dynamic value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  factory CategoryItem.fromJson(Map<String, dynamic> json) {
    return CategoryItem(
      value: _parseSafeString(json['value']),
      name: _parseSafeString(json['name']),
    );
  }

  /// Maps backend category value/name to the app's [UserRole] enum.
  UserRole get toUserRole {
    final normalizedName = name.toLowerCase();
    if (value == '1' || normalizedName.contains('owner')) {
      return UserRole.owner;
    }
    return UserRole.traveller;
  }
}

/// Response model for the TRUE BUS Category List API (`type: 2503`, `action: list`).
class CategoryListResponseModel {
  final bool error;
  final String errorMsg;
  final List<CategoryItem> data;
  final Map<String, dynamic> rawJson;

  const CategoryListResponseModel({
    required this.error,
    required this.errorMsg,
    required this.data,
    required this.rawJson,
  });

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;
    final normalized = value?.toString().trim().toLowerCase() ?? '';
    return normalized == 'true' || normalized == '1';
  }

  factory CategoryListResponseModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final List<CategoryItem> parsedData = <CategoryItem>[];
    if (rawData is List) {
      for (final item in rawData) {
        Map<String, dynamic>? mapItem;
        if (item is Map<String, dynamic>) {
          mapItem = item;
        } else if (item is Map) {
          mapItem = Map<String, dynamic>.from(item);
        }
        if (mapItem != null) {
          final parsed = CategoryItem.fromJson(mapItem);
          if (parsed.value.isNotEmpty && parsed.name.isNotEmpty) {
            parsedData.add(parsed);
          }
        }
      }
    }

    return CategoryListResponseModel(
      error: _parseBool(json['error']),
      errorMsg: CategoryItem._parseSafeString(json['error_msg']),
      data: List<CategoryItem>.unmodifiable(parsedData),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}
