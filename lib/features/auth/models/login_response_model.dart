/// Response model for the TRUE BUS mobile login API (`type: 2500`).
class LoginResponseModel {
  final bool error;
  final String errorMsg;
  final int? ledId;
  final int? userId;
  final String cid;
  final String compName;
  final String otp;
  final String mobile;
  final String deviceId;
  final String fToken;
  final String appSignature;
  final bool isNewUser;
  final String name;
  final String profileImage;
  final String cat;
  final String catName;
  final String cusType;
  final String cusTypeName;
  final String referralCode;
  final String refbyCode;
  final String sType;
  final dynamic waSent;
  final Map<String, dynamic> rawJson;

  const LoginResponseModel({
    required this.error,
    required this.errorMsg,
    this.ledId,
    required this.userId,
    required this.cid,
    required this.compName,
    required this.otp,
    required this.mobile,
    required this.deviceId,
    required this.fToken,
    required this.appSignature,
    required this.isNewUser,
    required this.name,
    required this.profileImage,
    this.cat = '',
    this.catName = '',
    required this.cusType,
    required this.cusTypeName,
    required this.referralCode,
    required this.refbyCode,
    required this.sType,
    required this.waSent,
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

  factory LoginResponseModel.fromJson(Map<String, dynamic> json) {
    return LoginResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _parseSafeString(json['error_msg']),
      ledId: _parseNullableInt(json['led_id']),
      userId: _parseNullableInt(json['user_id']),
      cid: _parseSafeString(json['cid']),
      compName: _parseSafeString(json['comp_name']),
      otp: _parseSafeString(json['otp']),
      mobile: _parseSafeString(json['mobile']),
      deviceId: _parseSafeString(json['device_id']),
      fToken: _parseSafeString(json['f_token']),
      appSignature: _parseSafeString(json['app_signature']),
      isNewUser: _parseBool(json['is_new_user']),
      name: _parseSafeString(json['name']),
      profileImage: _parseSafeString(json['profile_image']),
      cat: _parseSafeString(json['cat']),
      catName: _parseSafeString(json['cat_name']),
      cusType: _parseSafeString(json['cus_type']),
      cusTypeName: _parseSafeString(json['cus_type_name']),
      referralCode: _parseSafeString(json['referral_code']),
      refbyCode: _parseSafeString(json['refby_code']),
      sType: _parseSafeString(json['s_type']),
      waSent: json['wa_sent'],
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

