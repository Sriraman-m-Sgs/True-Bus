/// Response model shared by TRUE BUS Bus Insert (`type: 2512`) and
/// Bus Update (`type: 2513`) APIs.
class BusMutationResponseModel {
  final bool error;
  final String errorMsg;
  final String? busId;
  final Map<String, dynamic> rawJson;

  const BusMutationResponseModel({
    required this.error,
    required this.errorMsg,
    required this.busId,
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
    return value.toString().trim();
  }

  static String? _normalizeValidBusId(dynamic raw) {
    final trimmed = _parseSafeString(raw);
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    if (lower == 'null' || lower == 'undefined' || trimmed == '0') {
      return null;
    }
    final numeric = int.tryParse(trimmed);
    if (numeric != null && numeric <= 0) {
      return null;
    }
    return trimmed;
  }

  static String? _extractBusId(Map<String, dynamic> json) {
    final rawData = json['data'];
    if (rawData is Map) {
      final dataMap = rawData.map((k, v) => MapEntry(k.toString(), v));
      final fromData = _normalizeValidBusId(
        dataMap['id'] ?? dataMap['bus_id'],
      );
      if (fromData != null) return fromData;
    }
    return _normalizeValidBusId(json['id'] ?? json['bus_id']);
  }

  factory BusMutationResponseModel.fromJson(Map<String, dynamic> json) {
    return BusMutationResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _parseSafeString(
        json['error_msg'] ?? json['message'] ?? json['msg'],
      ),
      busId: _extractBusId(json),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

