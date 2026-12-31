/// Response model for the TRUE BUS Bus Status Toggle API (`type: 2517`).
class BusStatusToggleResponseModel {
  final bool error;
  final String errorMsg;
  final String status;
  final String statusName;
  final Map<String, dynamic> rawJson;

  const BusStatusToggleResponseModel({
    required this.error,
    required this.errorMsg,
    required this.status,
    required this.statusName,
    required this.rawJson,
  });

  bool get isSuccess => !error;

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;
    final normalized = value?.toString().trim().toLowerCase() ?? '';
    return normalized == 'true' || normalized == '1';
  }

  static String _parseSafeString(dynamic value) {
    if (value == null) return '';
    final trimmed = value.toString().trim();
    if (trimmed.toLowerCase() == 'null') return '';
    return trimmed;
  }

  factory BusStatusToggleResponseModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final Map<String, dynamic>? dataMap = rawData is Map
        ? rawData.map((k, v) => MapEntry(k.toString(), v))
        : null;
    return BusStatusToggleResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _parseSafeString(
        json['error_msg'] ?? json['message'] ?? json['msg'],
      ),
      status: _parseSafeString(json['status'] ?? dataMap?['status']),
      statusName: _parseSafeString(
        json['status_name'] ?? dataMap?['status_name'],
      ),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

