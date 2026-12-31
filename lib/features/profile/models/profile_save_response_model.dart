/// Parsed profile payload returned inside `data` by the Profile Insert/Update API (`type: 2510`).
class ProfileSaveData {
  final int? ledId;
  final int? userId;
  final String cid;
  final String mobile;
  final String name;
  final String email;
  final String city;
  final String district;
  final String location;
  final String address;
  final String state;
  final String pincode;
  final String image;
  final String profileImage;
  final String imageUrl;
  final String cat;
  final String catName;
  final String cusType;
  final String cusTypeName;
  final String role;
  final int coinsBalance;
  final String expiryDate;
  final int daysLeft;
  final bool coinsExpired;
  final int? profilePercent;
  final bool profileDone;

  const ProfileSaveData({
    this.ledId,
    this.userId,
    this.cid = '',
    this.mobile = '',
    this.name = '',
    this.email = '',
    this.city = '',
    this.district = '',
    this.location = '',
    this.address = '',
    this.state = '',
    this.pincode = '',
    this.image = '',
    this.profileImage = '',
    this.imageUrl = '',
    this.cat = '',
    this.catName = '',
    this.cusType = '',
    this.cusTypeName = '',
    this.role = '',
    this.coinsBalance = 0,
    this.expiryDate = '',
    this.daysLeft = 0,
    this.coinsExpired = false,
    this.profilePercent,
    this.profileDone = false,
  });

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;
    final normalized = value?.toString().trim().toLowerCase() ?? '';
    return normalized == 'true' || normalized == '1';
  }

  static int? _parseNullableInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    final trimmed = value.toString().trim();
    if (trimmed.isEmpty) return null;
    return int.tryParse(trimmed);
  }

  static String _parseSafeString(dynamic value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  /// Resolves the best available remote image reference returned by the backend.
  String get resolvedImageUrl {
    if (imageUrl.isNotEmpty) return imageUrl;
    if (profileImage.isNotEmpty) return profileImage;
    return image;
  }

  factory ProfileSaveData.fromJson(Map<String, dynamic> json) {
    return ProfileSaveData(
      ledId: _parseNullableInt(json['led_id']),
      userId: _parseNullableInt(json['user_id']),
      cid: _parseSafeString(json['cid']),
      mobile: _parseSafeString(json['mobile']),
      name: _parseSafeString(json['name']),
      email: _parseSafeString(json['email']),
      city: _parseSafeString(json['city']),
      district: _parseSafeString(json['district']),
      location: _parseSafeString(json['location']),
      address: _parseSafeString(json['address']),
      state: _parseSafeString(json['state']),
      pincode: _parseSafeString(json['pincode']),
      image: _parseSafeString(json['image']),
      profileImage: _parseSafeString(json['profile_image']),
      imageUrl: _parseSafeString(json['image_url']),
      cat: _parseSafeString(json['cat']),
      catName: _parseSafeString(json['cat_name']),
      cusType: _parseSafeString(json['cus_type']),
      cusTypeName: _parseSafeString(json['cus_type_name']),
      role: _parseSafeString(json['role']),
      coinsBalance: _parseNullableInt(json['coins_balance']) ?? 0,
      expiryDate: _parseSafeString(json['expiry_date']),
      daysLeft: _parseNullableInt(json['days_left']) ?? 0,
      coinsExpired: _parseBool(json['coins_expired']),
      profilePercent: _parseNullableInt(json['profile_percent']),
      profileDone: _parseBool(json['profile_done']),
    );
  }
}

/// Response model for the TRUE BUS Profile Insert/Update API (`type: 2510`).
class ProfileSaveResponseModel {
  final bool error;
  final String errorMsg;
  final ProfileSaveData? data;
  final Map<String, dynamic> rawJson;

  const ProfileSaveResponseModel({
    required this.error,
    required this.errorMsg,
    this.data,
    required this.rawJson,
  });

  factory ProfileSaveResponseModel.fromJson(Map<String, dynamic> json) {
    ProfileSaveData? parsedData;
    final dynamic rawData = json['data'];
    if (rawData is Map<String, dynamic>) {
      parsedData = ProfileSaveData.fromJson(rawData);
    } else if (rawData is Map) {
      parsedData = ProfileSaveData.fromJson(Map<String, dynamic>.from(rawData));
    }

    return ProfileSaveResponseModel(
      error: ProfileSaveData._parseBool(json['error']),
      errorMsg: ProfileSaveData._parseSafeString(json['error_msg']),
      data: parsedData,
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

