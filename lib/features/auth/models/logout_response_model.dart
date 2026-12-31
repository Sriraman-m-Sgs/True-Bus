/// Response model for the TRUE BUS Logout API (`type: 2502`).
class LogoutResponseModel {
  final bool error;
  final String errorMsg;
  final String userId;
  final String cid;
  final Map<String, dynamic> rawJson;

  const LogoutResponseModel({
    required this.error,
    required this.errorMsg,
    required this.userId,
    required this.cid,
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
    final trimmed = value.toString().trim();
    if (trimmed.toLowerCase() == 'null') return '';
    return trimmed;
  }

  factory LogoutResponseModel.fromJson(Map<String, dynamic> json) {
    return LogoutResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _parseSafeString(json['error_msg']),
      userId: _parseSafeString(json['user_id']),
      cid: _parseSafeString(json['cid']),
      rawJson: Map<String, dynamic>.from(json),
    );
  }
}

