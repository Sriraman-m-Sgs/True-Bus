/// Response model for the TRUE BUS Category Save API (`type: 2503`, `action: save`).
class CategorySaveResponseModel {
  final bool error;
  final String errorMsg;
  final String cat;
  final String catName;
  final String cusType;
  final String cusTypeName;
  final Map<String, dynamic> rawJson;

  const CategorySaveResponseModel({
    required this.error,
    required this.errorMsg,
    this.cat = '',
    this.catName = '',
    this.cusType = '',
    this.cusTypeName = '',
    required this.rawJson,
  });

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;
    final normalized = value?.toString().trim().toLowerCase() ?? '';
    return normalized == 'true' || normalized == '1';
  }

  static String _parseSafeString(dynamic value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  factory CategorySaveResponseModel.fromJson(Map<String, dynamic> json) {
    return CategorySaveResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _parseSafeString(json['error_msg']),
      cat: _parseSafeString(json['cat']),
      catName: _parseSafeString(json['cat_name']),
      cusType: _parseSafeString(json['cus_type']),
      cusTypeName: _parseSafeString(json['cus_type_name']),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}
