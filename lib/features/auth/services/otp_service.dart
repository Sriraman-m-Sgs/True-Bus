class OtpResult {
  final bool success;
  final String otp;
  final String message;
  final bool isGatewayError;

  const OtpResult({
    required this.success,
    required this.otp,
    required this.message,
    this.isGatewayError = false,
  });
}

/// Legacy OTP helper kept only as a non-functional stub after migrating
/// authentication to backend APIs `2500` and `2501` in `AuthApiService`.
class OtpAuthService {
  static Future<OtpResult> sendOtp(String rawPhone) async {
    return const OtpResult(
      success: false,
      otp: '',
      message:
          'Legacy client-side OTP gateway has been disabled. Use backend OTP APIs 2500 and 2501.',
      isGatewayError: true,
    );
  }

  static Future<bool> verifyOtp(String rawPhone, String enteredOtp) async {
    return false;
  }
}
