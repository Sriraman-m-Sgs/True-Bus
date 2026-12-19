/// Response model for the TRUE BUS mobile login API (`type: 2500`).
class LoginResponseModel {
  final bool error;
  final String errorMsg;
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
    required this.cusType,
    required this.cusTypeName,
    required this.referralCode,
    required this.refbyCode,
    required this.sType,
    required this.waSent,
    required this.rawJson,
  });

  factory LoginResponseModel.fromJson(Map<String, dynamic> json) {
    final dynamic rawError = json['error'];
    final bool parsedError = rawError is bool
        ? rawError
        : rawError?.toString().toLowerCase() == 'true' || rawError == 1;

    final dynamic rawUserId = json['user_id'];
    final int? parsedUserId = rawUserId is int
        ? rawUserId
        : int.tryParse(rawUserId?.toString() ?? '');

    final dynamic rawIsNewUser = json['is_new_user'];
    final bool parsedIsNewUser = rawIsNewUser is bool
        ? rawIsNewUser
        : rawIsNewUser?.toString().toLowerCase() == 'true' ||
            rawIsNewUser == 1;

    return LoginResponseModel(
      error: parsedError,
      errorMsg: json['error_msg']?.toString() ?? '',
      userId: parsedUserId,
      cid: json['cid']?.toString() ?? '',
      compName: json['comp_name']?.toString() ?? '',
      otp: json['otp']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      deviceId: json['device_id']?.toString() ?? '',
      fToken: json['f_token']?.toString() ?? '',
      appSignature: json['app_signature']?.toString() ?? '',
      isNewUser: parsedIsNewUser,
      name: json['name']?.toString() ?? '',
      profileImage: json['profile_image']?.toString() ?? '',
      cusType: json['cus_type']?.toString() ?? '',
      cusTypeName: json['cus_type_name']?.toString() ?? '',
      referralCode: json['referral_code']?.toString() ?? '',
      refbyCode: json['refby_code']?.toString() ?? '',
      sType: json['s_type']?.toString() ?? '',
      waSent: json['wa_sent'],
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

