import 'package:true_travels/features/auth/providers/auth_provider.dart';

/// Single role/category entry returned by the TRUE BUS Category List API (`type: 2503`).
class CategoryItem {
  final String value;
  final String name;

  const CategoryItem({
    required this.value,
    required this.name,
  });

  factory CategoryItem.fromJson(Map<String, dynamic> json) {
    return CategoryItem(
      value: json['value']?.toString().trim() ?? '',
      name: json['name']?.toString().trim() ?? '',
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
        if (item is Map<String, dynamic>) {
          parsedData.add(CategoryItem.fromJson(item));
        } else if (item is Map) {
          parsedData.add(
            CategoryItem.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return CategoryListResponseModel(
      error: _parseBool(json['error']),
      errorMsg: json['error_msg']?.toString() ?? '',
      data: List<CategoryItem>.unmodifiable(parsedData),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}
