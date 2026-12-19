/// Response model for the TRUE BUS Category Save API (`type: 2503`, `action: save`).
class CategorySaveResponseModel {
  final bool error;
  final String errorMsg;
  final String cat;
  final String catName;
  final Map<String, dynamic> rawJson;

  const CategorySaveResponseModel({
    required this.error,
    required this.errorMsg,
    this.cat = '',
    this.catName = '',
    required this.rawJson,
  });

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;
    final normalized = value?.toString().trim().toLowerCase() ?? '';
    return normalized == 'true' || normalized == '1';
  }

  factory CategorySaveResponseModel.fromJson(Map<String, dynamic> json) {
    return CategorySaveResponseModel(
      error: _parseBool(json['error']),
      errorMsg: json['error_msg']?.toString() ?? '',
      cat: json['cat']?.toString().trim() ?? '',
      catName: json['cat_name']?.toString().trim() ?? '',
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}
