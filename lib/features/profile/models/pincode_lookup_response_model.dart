/// Parsed location payload returned inside `data` by the Pincode Lookup API (`type: 2507`).
class PincodeData {
  final String pincode;
  final String city;
  final String district;
  final String state;
  final String cityRaw;
  final String stateRaw;
  final List<String> areas;

  const PincodeData({
    required this.pincode,
    required this.city,
    required this.district,
    required this.state,
    this.cityRaw = '',
    this.stateRaw = '',
    this.areas = const [],
  });

  static String _parseSafeString(dynamic value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  /// Combines [district] and [city] for the website's District / City field.
  String get formattedDistrictCity {
    if (district.isEmpty) return city;
    if (city.isEmpty) return district;
    if (district.toLowerCase() == city.toLowerCase()) return city;
    return '$district / $city';
  }

  factory PincodeData.fromJson(Map<String, dynamic> json) {
    final List<String> parsedAreas = <String>[];
    final dynamic rawAreas = json['areas'];
    if (rawAreas is List) {
      for (final item in rawAreas) {
        final area = _parseSafeString(item);
        if (area.isNotEmpty && !parsedAreas.contains(area)) {
          parsedAreas.add(area);
        }
      }
    }

    return PincodeData(
      pincode: _parseSafeString(json['pincode']),
      city: _parseSafeString(json['city']),
      district: _parseSafeString(json['district']),
      state: _parseSafeString(json['state']),
      cityRaw: _parseSafeString(json['city_raw']),
      stateRaw: _parseSafeString(json['state_raw']),
      areas: List<String>.unmodifiable(parsedAreas),
    );
  }
}

/// Response model for the TRUE BUS Pincode Lookup API (`type: 2507`).
class PincodeLookupResponseModel {
  final bool error;
  final String errorMsg;
  final PincodeData? data;
  final Map<String, dynamic> rawJson;

  const PincodeLookupResponseModel({
    required this.error,
    required this.errorMsg,
    this.data,
    required this.rawJson,
  });

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;
    final normalized = value?.toString().trim().toLowerCase() ?? '';
    return normalized == 'true' || normalized == '1';
  }

  factory PincodeLookupResponseModel.fromJson(Map<String, dynamic> json) {
    PincodeData? parsedData;
    final dynamic rawData = json['data'];
    if (rawData is Map<String, dynamic>) {
      parsedData = PincodeData.fromJson(rawData);
    } else if (rawData is Map) {
      parsedData = PincodeData.fromJson(Map<String, dynamic>.from(rawData));
    }

    return PincodeLookupResponseModel(
      error: _parseBool(json['error']),
      errorMsg: PincodeData._parseSafeString(json['error_msg']),
      data: parsedData,
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

