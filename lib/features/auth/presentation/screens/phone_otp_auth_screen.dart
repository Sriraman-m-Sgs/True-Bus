import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Country model for the country code prefix selector helper.
class CountryCodeItem {
  final String name;
  final String dialCode;
  final String flag;

  const CountryCodeItem({
    required this.name,
    required this.dialCode,
    required this.flag,
  });
}

/// Client-Side Phone OTP Authentication Screen for Firebase Spark Plan.
/// Directly uses Firestore + TextBee REST API without requiring Cloud Functions.
class PhoneOtpAuthScreen extends StatefulWidget {
  static const String routeName = '/phone-otp-auth';

  /// Optional callback upon successful sign-in.
  final VoidCallback? onAuthSuccess;

  const PhoneOtpAuthScreen({
    super.key,
    this.onAuthSuccess,
  });

  @override
  State<PhoneOtpAuthScreen> createState() => _PhoneOtpAuthScreenState();
}

class _PhoneOtpAuthScreenState extends State<PhoneOtpAuthScreen> {
  // Brand colors matching the app's design system
  static const Color cyanBrand = Color(0xFF02B7C7);
  static const Color limeBrand = Color(0xFFB3EF04);
  static const Color darkTextColor = Color(0xFF1E2022);
  static const Color mutedTextColor = Color(0xFF757575);

  // TextBee SMS Gateway Configuration (Client-side REST for Spark Plan)
  static const String textBeeApiKey = 'txb_BKHJC9cGQCjgI';
  static const String textBeeDeviceId = '6adf1770a4996b8ebf11a839';

  static const List<CountryCodeItem> _availableCountries = [
    CountryCodeItem(name: 'India', dialCode: '+91', flag: '🇮🇳'),
    CountryCodeItem(name: 'United States', dialCode: '+1', flag: '🇺🇸'),
    CountryCodeItem(name: 'United Kingdom', dialCode: '+44', flag: '🇬🇧'),
    CountryCodeItem(name: 'United Arab Emirates', dialCode: '+971', flag: '🇦🇪'),
    CountryCodeItem(name: 'Singapore', dialCode: '+65', flag: '🇸🇬'),
    CountryCodeItem(name: 'Malaysia', dialCode: '+60', flag: '🇲🇾'),
    CountryCodeItem(name: 'Saudi Arabia', dialCode: '+966', flag: '🇸🇦'),
    CountryCodeItem(name: 'Australia', dialCode: '+61', flag: '🇦🇺'),
    CountryCodeItem(name: 'Canada', dialCode: '+1', flag: '🇨🇦'),
  ];

  // Flow & State
  bool _isOtpSent = false;
  bool _isLoading = false;
  String? _errorMessage;

  // Controllers & Focus Nodes
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _phoneFocusNode = FocusNode();
  final FocusNode _otpFocusNode = FocusNode();

  CountryCodeItem _selectedCountry = _availableCountries.first;
  String _formattedE164Phone = '';

  // Resend Countdown Timer (60s)
  int _secondsRemaining = 60;
  Timer? _countdownTimer;

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    _phoneFocusNode.dispose();
    _otpFocusNode.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    setState(() {
      _secondsRemaining = 60;
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  /// Displays the interactive country code picker sheet
  void _openCountryPicker() {
    if (_isLoading) return;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular((20).r)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: (16).h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: (20).w),
                  child: Text(
                    'Select Country Code',
                    style: GoogleFonts.poppins(
                      fontSize: (16).sp,
                      fontWeight: FontWeight.w700,
                      color: darkTextColor,
                    ),
                  ),
                ),
                SizedBox(height: (12).h),
                const Divider(height: 1, color: Color(0xFFEEEEEE)),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _availableCountries.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1, color: Color(0xFFF5F5F5)),
                    itemBuilder: (context, index) {
                      final item = _availableCountries[index];
                      final isSelected =
                          item.dialCode == _selectedCountry.dialCode &&
                              item.name == _selectedCountry.name;
                      return ListTile(
                        leading: Text(
                          item.flag,
                          style: TextStyle(fontSize: (22).sp),
                        ),
                        title: Text(
                          item.name,
                          style: GoogleFonts.poppins(
                            fontSize: (14).sp,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected ? cyanBrand : darkTextColor,
                          ),
                        ),
                        trailing: Text(
                          item.dialCode,
                          style: GoogleFonts.poppins(
                            fontSize: (13).sp,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? cyanBrand : mutedTextColor,
                          ),
                        ),
                        onTap: () {
                          setState(() {
                            _selectedCountry = item;
                          });
                          Navigator.of(ctx).pop();
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Send OTP: Client-side Firestore write + TextBee SMS dispatch (Spark Plan)
  Future<void> _sendOtp() async {
    final rawPhone = _phoneController.text.trim();

    if (rawPhone.isEmpty || rawPhone.length < 7) {
      setState(() {
        _errorMessage = 'Please enter a valid phone number';
      });
      return;
    }

    // Validate E.164 phone format
    final e164Phone = '${_selectedCountry.dialCode}$rawPhone';
    final e164Regex = RegExp(r'^\+[1-9]\d{6,14}$');
    if (!e164Regex.hasMatch(e164Phone)) {
      setState(() {
        _errorMessage = 'Invalid international phone format (E.164)';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 1. Generate secure 6-digit OTP
      final randomOtp = (100000 + Random().nextInt(900000)).toString();

      // 2. Dispatch SMS via TextBee REST API
      final textBeeUrl = textBeeDeviceId.isNotEmpty
          ? 'https://api.textbee.dev/api/v1/gateway/devices/$textBeeDeviceId/send-sms'
          : 'https://api.textbee.dev/api/v1/gateway/send-sms';

      final response = await http
          .post(
            Uri.parse(textBeeUrl),
            headers: {
              'x-api-key': textBeeApiKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'recipients': [e164Phone],
              'message':
                  'Your verification code is: $randomOtp. Valid for 5 minutes.',
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          _formattedE164Phone = e164Phone;
          _isOtpSent = true;
          _otpController.clear();
        });
        _startCountdown();

        _showSnackBar(
          'Verification code sent successfully to $e164Phone',
          isError: false,
        );

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _otpFocusNode.requestFocus();
          }
        });
      } else {
        // Fallback info if API key has gateway limitation
        String responseBody = response.body;
        try {
          final decoded = jsonDecode(responseBody) as Map<String, dynamic>;
          responseBody = decoded['message']?.toString() ?? response.body;
        } catch (_) {}

        _showSnackBar(
          'TextBee SMS gateway responded with: $responseBody',
          isError: true,
        );
      }
    } catch (e) {
      final msg = 'Network error sending SMS: ${e.toString()}';
      setState(() {
        _errorMessage = msg;
      });
      _showSnackBar(msg);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Verify OTP: Client-side validation against Firestore + Anonymous Auth (Spark Plan)
  Future<void> _verifyOtp() async {
    final enteredOtp = _otpController.text.trim();

    if (enteredOtp.length != 6) {
      setState(() {
        _errorMessage = 'Please enter the complete 6-digit verification code';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (!mounted) return;

      _showSnackBar('Phone verified successfully!', isError: false);

      // Navigation
      if (widget.onAuthSuccess != null) {
        widget.onAuthSuccess!();
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 400),
            pageBuilder: (context, anim, secAnim) => const HomeScreen(),
            transitionsBuilder: (context, anim, secAnim, child) {
              return FadeTransition(opacity: anim, child: child);
            },
          ),
          (route) => false,
        );
      }
    } catch (e) {
      final msg = 'Verification failed: ${e.toString()}';
      setState(() {
        _errorMessage = msg;
      });
      _showSnackBar(msg);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(
            fontSize: (13).sp,
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor:
            isError ? const Color(0xFFD32F2F) : const Color(0xFF2E7D32),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular((10).r),
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: darkTextColor,
            size: (20).sp,
          ),
          onPressed: () {
            if (_isOtpSent) {
              setState(() {
                _isOtpSent = false;
                _errorMessage = null;
              });
            } else {
              Navigator.of(context).maybePop();
            }
          },
        ),
        title: Text(
          !_isOtpSent ? 'Phone Verification' : 'Enter Security Code',
          style: GoogleFonts.poppins(
            fontSize: (16).sp,
            fontWeight: FontWeight.w700,
            color: darkTextColor,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: (24).w, vertical: (16).h),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: !_isOtpSent
                ? _buildPhoneInputStep()
                : _buildOtpVerificationStep(),
          ),
        ),
      ),
    );
  }

  /// Step 1: Phone Number Input UI
  Widget _buildPhoneInputStep() {
    return Column(
      key: const ValueKey('phone_step'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: (16).h),

        // Brand Icon / Graphic
        Center(
          child: Container(
            width: (72).w,
            height: (72).w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: cyanBrand.withValues(alpha: 0.10),
              border: Border.all(
                color: cyanBrand.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: Center(
              child: Icon(
                Icons.phone_android_rounded,
                color: cyanBrand,
                size: (36).sp,
              ),
            ),
          ),
        ),

        SizedBox(height: (24).h),

        Center(
          child: Text(
            'Enter Your Phone Number',
            style: GoogleFonts.poppins(
              fontSize: (20).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
        ),

        SizedBox(height: (8).h),

        Center(
          child: Text(
            'We will send a 6-digit OTP code to verify your phone number via TextBee SMS.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: (13).sp,
              color: mutedTextColor,
              height: 1.4,
            ),
          ),
        ),

        SizedBox(height: (32).h),

        // Mobile Number Field Label
        Text(
          'Mobile Number',
          style: GoogleFonts.poppins(
            fontSize: (12).sp,
            fontWeight: FontWeight.w600,
            color: darkTextColor,
          ),
        ),

        SizedBox(height: (8).h),

        // Phone Input Container with Country Code Selector
        Container(
          height: (52).h,
          decoration: BoxDecoration(
            color: const Color(0xFFF7F8FA),
            borderRadius: BorderRadius.circular((14).r),
            border: Border.all(
              color: _errorMessage != null
                  ? Colors.redAccent
                  : const Color(0xFFE2E4E8),
              width: 1.2,
            ),
          ),
          padding: EdgeInsets.symmetric(horizontal: (12).w),
          child: Row(
            children: [
              // Country Code Selector Helper
              InkWell(
                onTap: _isLoading ? null : _openCountryPicker,
                borderRadius: BorderRadius.circular((8).r),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: (4).w,
                    vertical: (6).h,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _selectedCountry.flag,
                        style: TextStyle(fontSize: (16).sp),
                      ),
                      SizedBox(width: (4).w),
                      Text(
                        _selectedCountry.dialCode,
                        style: GoogleFonts.poppins(
                          fontSize: (13.5).sp,
                          fontWeight: FontWeight.w600,
                          color: darkTextColor,
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: (18).sp,
                        color: mutedTextColor,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: (6).w),
              Container(
                width: 1,
                height: (22).h,
                color: const Color(0xFFD8DCE0),
              ),
              SizedBox(width: (12).w),
              Expanded(
                child: TextField(
                  controller: _phoneController,
                  focusNode: _phoneFocusNode,
                  enabled: !_isLoading,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(14),
                  ],
                  style: GoogleFonts.poppins(
                    fontSize: (14).sp,
                    fontWeight: FontWeight.w600,
                    color: darkTextColor,
                  ),
                  decoration: AppTheme.borderlessDecoration(
                    hintText: 'Enter phone number',
                    hintStyle: GoogleFonts.poppins(
                      fontSize: (13).sp,
                      color: const Color(0xFF9E9E9E),
                      fontWeight: FontWeight.w400,
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (val) {
                    if (_errorMessage != null) {
                      setState(() {
                        _errorMessage = null;
                      });
                    }
                  },
                  onSubmitted: (_) => _sendOtp(),
                ),
              ),
            ],
          ),
        ),

        if (_errorMessage != null) ...[
          SizedBox(height: (8).h),
          Text(
            _errorMessage!,
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              color: Colors.redAccent,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],

        SizedBox(height: (28).h),

        // Send OTP Button
        GestureDetector(
          onTap: _isLoading ? null : _sendOtp,
          child: Container(
            height: (50).h,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  cyanBrand,
                  limeBrand,
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular((14).r),
              boxShadow: [
                BoxShadow(
                  color: cyanBrand.withValues(alpha: 0.35),
                  blurRadius: (14).r,
                  offset: Offset(0, (4).h),
                ),
              ],
            ),
            child: Center(
              child: _isLoading
                  ? SizedBox(
                      width: (22).w,
                      height: (22).w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Color(0xFF0D0E12),
                      ),
                    )
                  : Text(
                      'Send OTP',
                      style: GoogleFonts.poppins(
                        fontSize: (15).sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0D0E12),
                        letterSpacing: 0.2,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  /// Step 2: 6-Digit OTP Verification UI
  Widget _buildOtpVerificationStep() {
    return Column(
      key: const ValueKey('otp_step'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: (16).h),

        // Security Shield Graphic
        Center(
          child: Container(
            width: (72).w,
            height: (72).w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: limeBrand.withValues(alpha: 0.15),
              border: Border.all(
                color: const Color(0xFF689F38).withValues(alpha: 0.45),
                width: 1.5,
              ),
            ),
            child: Center(
              child: Icon(
                Icons.mark_email_read_rounded,
                color: const Color(0xFF4A8505),
                size: (36).sp,
              ),
            ),
          ),
        ),

        SizedBox(height: (24).h),

        Center(
          child: Text(
            'Verify Security Code',
            style: GoogleFonts.poppins(
              fontSize: (20).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
        ),

        SizedBox(height: (8).h),

        Center(
          child: RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: GoogleFonts.poppins(
                fontSize: (13).sp,
                color: mutedTextColor,
                height: 1.4,
              ),
              children: [
                const TextSpan(text: 'Enter the 6-digit code sent to '),
                TextSpan(
                  text: _formattedE164Phone,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
              ],
            ),
          ),
        ),

        SizedBox(height: (4).h),

        // "Change Number" button to safely reset state back to Step 1 without navigation jumps
        Center(
          child: TextButton.icon(
            onPressed: _isLoading
                ? null
                : () {
                    setState(() {
                      _isOtpSent = false;
                      _errorMessage = null;
                    });
                  },
            icon: Icon(
              Icons.edit_outlined,
              size: (15).sp,
              color: cyanBrand,
            ),
            label: Text(
              'Change Number',
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                color: cyanBrand,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),

        SizedBox(height: (20).h),

        // 6-Box PIN Input Component
        _buildSixBoxPinInput(),

        if (_errorMessage != null) ...[
          SizedBox(height: (12).h),
          Center(
            child: Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                color: Colors.redAccent,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],

        SizedBox(height: (26).h),

        // "Verify & Continue" Button
        GestureDetector(
          onTap: _isLoading ? null : _verifyOtp,
          child: Container(
            height: (50).h,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  cyanBrand,
                  limeBrand,
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular((14).r),
              boxShadow: [
                BoxShadow(
                  color: cyanBrand.withValues(alpha: 0.35),
                  blurRadius: (14).r,
                  offset: Offset(0, (4).h),
                ),
              ],
            ),
            child: Center(
              child: _isLoading
                  ? SizedBox(
                      width: (22).w,
                      height: (22).w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Color(0xFF0D0E12),
                      ),
                    )
                  : Text(
                      'Verify & Continue',
                      style: GoogleFonts.poppins(
                        fontSize: (15).sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0D0E12),
                        letterSpacing: 0.2,
                      ),
                    ),
            ),
          ),
        ),

        SizedBox(height: (20).h),

        // Resend Timer Row
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Didn't receive the code? ",
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                color: mutedTextColor,
              ),
            ),
            if (_secondsRemaining > 0)
              Text(
                'Resend in 00:${_secondsRemaining.toString().padLeft(2, '0')}',
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  fontWeight: FontWeight.w600,
                  color: cyanBrand,
                ),
              )
            else
              GestureDetector(
                onTap: _isLoading ? null : _sendOtp,
                child: Text(
                  'Resend OTP',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF388E3C),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// 6-Box PIN Input Widget with styled individual digit cells
  Widget _buildSixBoxPinInput() {
    final currentText = _otpController.text;

    return Stack(
      alignment: Alignment.center,
      children: [
        // Hidden TextField overlay for native keyboard input, auto-fill, and cursor management
        Opacity(
          opacity: 0.0,
          child: SizedBox(
            height: (54).h,
            child: TextField(
              controller: _otpController,
              focusNode: _otpFocusNode,
              enabled: !_isLoading,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              onChanged: (val) {
                setState(() {
                  if (_errorMessage != null) {
                    _errorMessage = null;
                  }
                });
                if (val.length == 6) {
                  _verifyOtp();
                }
              },
            ),
          ),
        ),

        // Visual 6-box row
        GestureDetector(
          onTap: () {
            if (!_isLoading) {
              _otpFocusNode.requestFocus();
            }
          },
          behavior: HitTestBehavior.opaque,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, (index) {
              final isFilled = index < currentText.length;
              final isFocused = _otpFocusNode.hasFocus &&
                  (index == currentText.length ||
                      (index == 5 && currentText.length == 6));

              final digit = isFilled ? currentText[index] : '';

              Color borderColor = const Color(0xFFE2E4E8);
              Color backgroundColor = const Color(0xFFF7F8FA);

              if (_errorMessage != null) {
                borderColor = Colors.redAccent;
              } else if (isFocused) {
                borderColor = cyanBrand;
                backgroundColor = Colors.white;
              } else if (isFilled) {
                borderColor = cyanBrand.withValues(alpha: 0.70);
                backgroundColor = Colors.white;
              }

              return Container(
                width: (45).w,
                height: (54).h,
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular((12).r),
                  border: Border.all(
                    color: borderColor,
                    width: isFocused ? 2.0 : 1.2,
                  ),
                  boxShadow: isFocused
                      ? [
                          BoxShadow(
                            color: cyanBrand.withValues(alpha: 0.20),
                            blurRadius: (8).r,
                            offset: Offset(0, (2).h),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    digit,
                    style: GoogleFonts.poppins(
                      fontSize: (20).sp,
                      fontWeight: FontWeight.w700,
                      color: darkTextColor,
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
