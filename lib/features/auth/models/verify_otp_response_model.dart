/// Response model for the TRUE BUS Verify OTP API (`type: 2501`).
class VerifyOtpResponseModel {
  final bool error;
  final String errorMsg;
  final int? ledId;
  final int? userId;
  final String cid;
  final String compName;
  final String mobile;
  final String name;
  final String profileImage;
  final String email;
  final String city;
  final String location;
  final String cusType;
  final String cusTypeName;
  final String cat;
  final String catName;
  final String role;
  final String referralCode;
  final String fToken;
  final bool welcomeBonusGiven;
  final int welcomeCoins;
  final int validityDays;
  final int coinsBalance;
  final String expiryDate;
  final int daysLeft;
  final bool coinsExpired;
  final Map<String, dynamic> rawJson;

  const VerifyOtpResponseModel({
    required this.error,
    required this.errorMsg,
    this.ledId,
    required this.userId,
    required this.cid,
    required this.compName,
    required this.mobile,
    required this.name,
    required this.profileImage,
    this.email = '',
    this.city = '',
    this.location = '',
    required this.cusType,
    required this.cusTypeName,
    this.cat = '',
    this.catName = '',
    this.role = '',
    required this.referralCode,
    required this.fToken,
    required this.welcomeBonusGiven,
    required this.welcomeCoins,
    required this.validityDays,
    required this.coinsBalance,
    required this.expiryDate,
    required this.daysLeft,
    required this.coinsExpired,
    required this.rawJson,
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

  factory VerifyOtpResponseModel.fromJson(Map<String, dynamic> json) {
    return VerifyOtpResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _parseSafeString(json['error_msg']),
      ledId: _parseNullableInt(json['led_id']),
      userId: _parseNullableInt(json['user_id']),
      cid: _parseSafeString(json['cid']),
      compName: _parseSafeString(json['comp_name']),
      mobile: _parseSafeString(json['mobile']),
      name: _parseSafeString(json['name']),
      profileImage: _parseSafeString(json['profile_image']),
      email: _parseSafeString(json['email']),
      city: _parseSafeString(json['city']),
      location: _parseSafeString(json['location']),
      cusType: _parseSafeString(json['cus_type']),
      cusTypeName: _parseSafeString(json['cus_type_name']),
      cat: _parseSafeString(json['cat']),
      catName: _parseSafeString(json['cat_name']),
      role: _parseSafeString(json['role']),
      referralCode: _parseSafeString(json['referral_code']),
      fToken: _parseSafeString(json['f_token']),
      welcomeBonusGiven: _parseBool(json['welcome_bonus_given']),
      welcomeCoins: _parseNullableInt(json['welcome_coins']) ?? 0,
      validityDays: _parseNullableInt(json['validity_days']) ?? 0,
      coinsBalance: _parseNullableInt(json['coins_balance']) ?? 0,
      expiryDate: _parseSafeString(json['expiry_date']),
      daysLeft: _parseNullableInt(json['days_left']) ?? 0,
      coinsExpired: _parseBool(json['coins_expired']),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

