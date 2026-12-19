/// Response model for the TRUE BUS Verify OTP API (`type: 2501`).
class VerifyOtpResponseModel {
  final bool error;
  final String errorMsg;
  final int? userId;
  final String cid;
  final String compName;
  final String mobile;
  final String name;
  final String profileImage;
  final String cusType;
  final String cusTypeName;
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
    required this.userId,
    required this.cid,
    required this.compName,
    required this.mobile,
    required this.name,
    required this.profileImage,
    required this.cusType,
    required this.cusTypeName,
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
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString().trim() ?? '');
  }

  factory VerifyOtpResponseModel.fromJson(Map<String, dynamic> json) {
    return VerifyOtpResponseModel(
      error: _parseBool(json['error']),
      errorMsg: json['error_msg']?.toString() ?? '',
      userId: _parseNullableInt(json['user_id']),
      cid: json['cid']?.toString() ?? '',
      compName: json['comp_name']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      profileImage: json['profile_image']?.toString() ?? '',
      cusType: json['cus_type']?.toString() ?? '',
      cusTypeName: json['cus_type_name']?.toString() ?? '',
      referralCode: json['referral_code']?.toString() ?? '',
      fToken: json['f_token']?.toString() ?? '',
      welcomeBonusGiven: _parseBool(json['welcome_bonus_given']),
      welcomeCoins: _parseNullableInt(json['welcome_coins']) ?? 0,
      validityDays: _parseNullableInt(json['validity_days']) ?? 0,
      coinsBalance: _parseNullableInt(json['coins_balance']) ?? 0,
      expiryDate: json['expiry_date']?.toString() ?? '',
      daysLeft: _parseNullableInt(json['days_left']) ?? 0,
      coinsExpired: _parseBool(json['coins_expired']),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

