import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/login_screen/otp_verification_screen.dart';
import 'package:true_travels/login_screen/role_selection_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/utils/screen_util.dart';

export 'package:true_travels/features/auth/providers/auth_provider.dart'
    show UserRole, OtpChannel;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _referralController = TextEditingController();

  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color limeBrand = Color(0xFFBDD675);

  @override
  void dispose() {
    _phoneController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  Future<void> _navigateToOtp() async {
    final authProvider = context.read<AuthProvider>();
    final outcome = await authProvider.submitMobileNumber(_phoneController.text);
    if (!mounted || outcome == null) return;

    final phone = authProvider.mobileNumber;

    // Developer test condition: 8888888888 navigates directly to role selection screen
    if (outcome == 'bypass') {
      FocusScope.of(context).unfocus();
      await Navigator.of(context).push(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 350),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (context, animation, secAnimation) => RoleSelectionScreen(
            phoneNumber: '+91 $phone',
          ),
          transitionsBuilder: (context, animation, secAnimation, child) {
            final tween = Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).chain(CurveTween(curve: Curves.easeInOutCubic));
            return SlideTransition(
              position: animation.drive(tween),
              child: child,
            );
          },
        ),
      );
      return;
    }

    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secAnimation) => OtpVerificationScreen(
          phoneNumber: '+91 $phone',
        ),
        transitionsBuilder: (context, animation, secAnimation, child) {
          final tween = Tween<Offset>(
            begin: const Offset(1.0, 0.0),
            end: Offset.zero,
          ).chain(CurveTween(curve: Curves.easeInOutCubic));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final authProvider = context.watch<AuthProvider>();
    final errorMessage = authProvider.errorMessage;
    final isLoading = authProvider.isLoading;
    final selectedChannel = authProvider.selectedChannel;
    final hasReferralCode = authProvider.hasReferralCode;

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    final double screenHeight = ScreenUtil.screenHeight;
    final double keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    final bool isKeyboardOpen = keyboardInset > 0;
    // When keyboard is open, smoothly slide card up from 31% to 14% to prevent any keyboard overflow
    final double cardTop =
        isKeyboardOpen ? (screenHeight * 0.14) : (screenHeight * 0.31);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Stack(
          children: [
            // 1. Top banner image with vehicles and scenic mountains
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: (screenHeight * 0.31) + (36).h,
              child: Image.asset(
                'Assets/loginscreen_Assets/login_screen_banner.png',
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),

            // 2. Rounded card with smooth keyboard transition & overflow protection
            Positioned(
              top: cardTop,
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular((36).r),
                  topRight: Radius.circular((36).r),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: (18).w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                SizedBox(height: (26).h),

                                // Title: Welcome to True Bus (All Poppins Font)
                                RichText(
                                  textAlign: TextAlign.center,
                                  text: TextSpan(
                                    style: GoogleFonts.poppins(
                                      fontSize: (19).sp,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.2,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: 'Welcome to ',
                                        style: GoogleFonts.poppins(
                                          color: Theme.of(context).colorScheme.onSurface,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      TextSpan(
                                        text: 'True ',
                                        style: GoogleFonts.poppins(
                                          color: const Color(0xFF00BDD6),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      TextSpan(
                                        text: 'Bus',
                                        style: GoogleFonts.poppins(
                                          color: const Color(0xFF92C61F),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              SizedBox(height: (8).h),

                              // Subtitle: Enter your mobile number to get started
                              Text(
                                'Enter your mobile number to get started',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  fontSize: (12.5).sp,
                                  fontWeight: FontWeight.w400,
                                  color: const Color(0xFF757575),
                                ),
                              ),

                              SizedBox(height: (20).h),

                              // Mobile Number Input Field (pill shaped with light lime border)
                              Container(
                                height: (48).h,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular((24).r),
                                  border: Border.all(
                                    color: errorMessage != null
                                        ? Colors.redAccent
                                        : limeBrand,
                                    width: 1.4,
                                  ),
                                ),
                                padding: EdgeInsets.symmetric(horizontal: (16).w),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      '+91',
                                      style: GoogleFonts.poppins(
                                        fontSize: (14).sp,
                                        color: const Color(0xFF757575),
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                    SizedBox(width: (10).w),
                                    // Vertical light grey separator
                                    Container(
                                      height: (22).h,
                                      width: 1.0,
                                      color: const Color(0xFFE2E2E2),
                                    ),
                                    SizedBox(width: (12).w),
                                    Expanded(
                                      child: TextField(
                                        controller: _phoneController,
                                        keyboardType: TextInputType.phone,
                                        inputFormatters: [
                                          FilteringTextInputFormatter.digitsOnly,
                                          LengthLimitingTextInputFormatter(10),
                                        ],
                                        style: GoogleFonts.poppins(
                                          fontSize: (14).sp,
                                          color: const Color(0xFF1E2022),
                                          fontWeight: FontWeight.w500,
                                        ),
                                        cursorColor: cyanBrand,
                                        decoration: AppTheme.borderlessDecoration(
                                          contentPadding: EdgeInsets.zero,
                                          hintText: '8012312321',
                                          hintStyle: GoogleFonts.poppins(
                                            fontSize: (14).sp,
                                            color: const Color(0xFF9E9E9E),
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                        onChanged: (val) {
                                          final auth = context.read<AuthProvider>();
                                          auth.setMobileNumber(val);
                                          if (AuthProvider.isDeveloperBypassNumber(
                                              auth.mobileNumber)) {
                                            _navigateToOtp();
                                            return;
                                          }
                                        },
                                        onSubmitted: (_) => _navigateToOtp(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: (12).h),

                              // Optional Referral Code Checkbox
                              Align(
                                alignment: Alignment.centerLeft,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    final nextValue = !hasReferralCode;
                                    context
                                        .read<AuthProvider>()
                                        .setHasReferralCode(nextValue);
                                    if (!nextValue) {
                                      _referralController.clear();
                                    }
                                  },
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: (4).w,
                                      vertical: (2).h,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 180),
                                          width: (18).w,
                                          height: (18).w,
                                          decoration: BoxDecoration(
                                            color: hasReferralCode
                                                ? cyanBrand
                                                : Colors.white,
                                            borderRadius:
                                                BorderRadius.circular((4).r),
                                            border: Border.all(
                                              color: hasReferralCode
                                                  ? cyanBrand
                                                  : const Color(0xFF9E9E9E),
                                              width: 1.5,
                                            ),
                                          ),
                                          child: hasReferralCode
                                              ? Icon(
                                                  Icons.check_rounded,
                                                  size: (13).sp,
                                                  color: Colors.white,
                                                )
                                              : null,
                                        ),
                                        SizedBox(width: (10).w),
                                        Flexible(
                                          child: Text(
                                            'I have a referral code',
                                            style: GoogleFonts.poppins(
                                              fontSize: (13).sp,
                                              fontWeight: FontWeight.w500,
                                              color: const Color(0xFF1E2022),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              if (hasReferralCode) ...[
                                SizedBox(height: (10).h),
                                Container(
                                  height: (48).h,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular((24).r),
                                    border: Border.all(
                                      color: limeBrand,
                                      width: 1.4,
                                    ),
                                  ),
                                  padding: EdgeInsets.symmetric(
                                      horizontal: (16).w),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.card_giftcard_rounded,
                                        size: (20).sp,
                                        color: cyanBrand,
                                      ),
                                      SizedBox(width: (12).w),
                                      Expanded(
                                        child: TextField(
                                          controller: _referralController,
                                          textCapitalization:
                                              TextCapitalization.characters,
                                          style: GoogleFonts.poppins(
                                            fontSize: (14).sp,
                                            color: Theme.of(context).colorScheme.onSurface,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          cursorColor: cyanBrand,
                                          decoration:
                                              AppTheme.borderlessDecoration(
                                            contentPadding: EdgeInsets.zero,
                                            hintText: 'Enter referral code',
                                            hintStyle: GoogleFonts.poppins(
                                              fontSize: (14).sp,
                                              color: const Color(0xFF9E9E9E),
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                          onChanged: (val) {
                                            context
                                                .read<AuthProvider>()
                                                .setReferralCode(val);
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              SizedBox(height: (14).h),

                              // WhatsApp and SMS OTP selection pills
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => context
                                          .read<AuthProvider>()
                                          .setSelectedChannel(OtpChannel.whatsapp),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 200),
                                        height: (42).h,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular((21).r),
                                          border: Border.all(
                                            color: selectedChannel == OtpChannel.whatsapp
                                                ? cyanBrand
                                                : const Color(0xFFCBD5E1),
                                            width: selectedChannel == OtpChannel.whatsapp ? 1.5 : 1.0,
                                          ),
                                          boxShadow: selectedChannel == OtpChannel.whatsapp
                                              ? [
                                                  BoxShadow(
                                                    color: cyanBrand.withValues(alpha: 0.15),
                                                    blurRadius: (6).r,
                                                    offset: Offset(0, (2).h),
                                                  ),
                                                ]
                                              : [
                                                  BoxShadow(
                                                    color: Colors.black.withValues(alpha: 0.02),
                                                    blurRadius: (4).r,
                                                    offset: Offset(0, (1).h),
                                                  ),
                                                ],
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Image.asset(
                                              'Assets/loginscreen_Assets/otp_whatsapp_icon2.png',
                                              width: (18).w,
                                              height: (18).w,
                                              fit: BoxFit.contain,
                                              errorBuilder: (context, error, stackTrace) => Icon(
                                                Icons.chat_bubble_rounded,
                                                color: const Color(0xFF25D366),
                                                size: (18).sp,
                                              ),
                                            ),
                                            SizedBox(width: (8).w),
                                            Text(
                                              'WhatsApp',
                                              style: GoogleFonts.poppins(
                                                fontSize: (12.5).sp,
                                                fontWeight: selectedChannel == OtpChannel.whatsapp
                                                    ? FontWeight.w600
                                                    : FontWeight.w500,
                                                color: const Color(0xFF1E2022),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: (12).w),
                                  Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => context
                                          .read<AuthProvider>()
                                          .setSelectedChannel(OtpChannel.sms),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 200),
                                        height: (42).h,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular((21).r),
                                          border: Border.all(
                                            color: selectedChannel == OtpChannel.sms
                                                ? cyanBrand
                                                : const Color(0xFFCBD5E1),
                                            width: selectedChannel == OtpChannel.sms ? 1.5 : 1.0,
                                          ),
                                          boxShadow: selectedChannel == OtpChannel.sms
                                              ? [
                                                  BoxShadow(
                                                    color: cyanBrand.withValues(alpha: 0.15),
                                                    blurRadius: (6).r,
                                                    offset: Offset(0, (2).h),
                                                  ),
                                                ]
                                              : [
                                                  BoxShadow(
                                                    color: Colors.black.withValues(alpha: 0.02),
                                                    blurRadius: (4).r,
                                                    offset: Offset(0, (1).h),
                                                  ),
                                                ],
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Image.asset(
                                              'Assets/loginscreen_Assets/otp_message_icon1.png',
                                              width: (18).w,
                                              height: (18).w,
                                              fit: BoxFit.contain,
                                              errorBuilder: (context, error, stackTrace) => Icon(
                                                Icons.sms_rounded,
                                                color: cyanBrand,
                                                size: (18).sp,
                                              ),
                                            ),
                                            SizedBox(width: (8).w),
                                            Text(
                                              'SMS',
                                              style: GoogleFonts.poppins(
                                                fontSize: (12.5).sp,
                                                fontWeight: selectedChannel == OtpChannel.sms
                                                    ? FontWeight.w600
                                                    : FontWeight.w500,
                                                color: const Color(0xFF1E2022),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              if (errorMessage != null) ...[
                                SizedBox(height: (6).h),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Padding(
                                    padding: EdgeInsets.only(left: (16).w),
                                    child: Text(
                                      errorMessage,
                                      style: GoogleFonts.poppins(
                                        fontSize: (12).sp,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.redAccent,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: (16).h),
                              ] else
                                SizedBox(height: (24).h),

                              // Continue / Send OTP Button (Centered pill button matching mockup)
                              Center(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: _navigateToOtp,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 250),
                                    height: (46).h,
                                    width: (220).w,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF02B7C7),
                                      borderRadius: BorderRadius.circular((23).r),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF02B7C7)
                                              .withValues(alpha: 0.35),
                                          blurRadius: (10).r,
                                          offset: Offset(0, (3).h),
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: isLoading
                                          ? SizedBox(
                                              width: (20).w,
                                              height: (20).w,
                                              child: const CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : Text(
                                              'Send OTP',
                                              style: GoogleFonts.poppins(
                                                color: Colors.white,
                                                fontSize: (14.5).sp,
                                                fontWeight: FontWeight.w600,
                                                letterSpacing: 0.2,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Terms & Conditions and Privacy Policy (All Poppins Font)
                          Padding(
                            padding: EdgeInsets.only(
                              top: (16).h,
                              bottom: (20).h,
                            ),
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: GoogleFonts.poppins(
                                  fontSize: (11.5).sp,
                                  color: const Color(0xFF2E3236),
                                  height: 1.45,
                                ),
                                children: [
                                  TextSpan(
                                    text:
                                        'By continuing, you agree to our Terms &\nConditions and ',
                                    style: GoogleFonts.poppins(
                                      fontSize: (11.5).sp,
                                      color: const Color(0xFF2E3236),
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'Privacy Policy.',
                                    style: GoogleFonts.poppins(
                                      fontSize: (11.5).sp,
                                      color: const Color(0xFF02B7C7),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }
}
