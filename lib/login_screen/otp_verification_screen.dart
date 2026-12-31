import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/login_screen/role_selection_screen.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/utils/screen_util.dart';

export 'package:true_travels/features/auth/providers/auth_provider.dart'
    show VerificationPhase;

class OtpVerificationScreen extends StatefulWidget {
  final String phoneNumber;

  const OtpVerificationScreen({
    super.key,
    this.phoneNumber = '',
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen>
    with TickerProviderStateMixin {
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  AuthProvider? _authProvider;

  // Exact Brand Colors from True Bus Figma design
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color tealButton = Color(0xFF42BAC9);
  static const Color tealButtonActive = Color(0xFF02B7C7);
  static const Color limeBrand = Color(0xFFBDD675);
  static const Color verifiedGreen = Color(0xFF1B8A3A);
  static const Color darkText = Color(0xFF1E2022);
  static const Color subText = Color(0xFF5A5F63);

  // Animation Controllers for motion sequence
  late final AnimationController _pulseController;
  late final AnimationController _dispersalController;
  late final AnimationController _wobbleController;
  late final AnimationController _convergeController;
  late final AnimationController _successController;
  late final AnimationController _checkmarkDrawController;

  late final Animation<double> _pulseAnim;
  late final Animation<double> _dispersalAnim;
  late final Animation<double> _convergeAnim;
  late final Animation<double> _successScaleAnim;
  late final Animation<double> _successFadeAnim;
  late final Animation<double> _checkmarkDrawAnim;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthProvider>().startOtpSession();
    });

    // Active cursor & focus pulse
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.25, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Phase 2: Dispersal to 6-point circular orbit
    _dispersalController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _dispersalAnim = CurvedAnimation(
      parent: _dispersalController,
      curve: Curves.easeOutBack,
    );

    // Phase 3: Continuous Floating/Wobble loop
    _wobbleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    // Phase 4: Convergence to (0,0) & scale down
    _convergeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _convergeAnim = CurvedAnimation(
      parent: _convergeController,
      curve: Curves.easeInOutCubic,
    );

    // Phase 5: Success expanding checkmark badge
    _successController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _successScaleAnim = Tween<double>(begin: 0.2, end: 1.0).animate(
      CurvedAnimation(parent: _successController, curve: Curves.elasticOut),
    );
    _successFadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _successController, curve: Curves.easeIn),
    );

    // Checkmark draw animation (smooth vector stroke)
    _checkmarkDrawController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _checkmarkDrawAnim = CurvedAnimation(
      parent: _checkmarkDrawController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _authProvider = context.read<AuthProvider>();
  }

  @override
  void dispose() {
    _authProvider?.stopCountdown();
    _pulseController.dispose();
    _dispersalController.dispose();
    _wobbleController.dispose();
    _convergeController.dispose();
    _successController.dispose();
    _checkmarkDrawController.dispose();
    _otpController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _openDialPad() {
    if (context.read<AuthProvider>().verificationPhase ==
        VerificationPhase.idle) {
      _focusNode.requestFocus();
      SystemChannels.textInput.invokeMethod('TextInput.show');
    }
  }

  Future<void> _resendOtp() async {
    final authProvider = context.read<AuthProvider>();
    if (!authProvider.isResendEnabled ||
        authProvider.isResendingOtp ||
        authProvider.isLoading) {
      return;
    }

    final sent = await authProvider.resendOtp(widget.phoneNumber);
    if (!mounted) return;

    if (!sent) {
      final errMsg = authProvider.errorMessage ??
          'Unable to resend OTP. Please try again.';
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errMsg),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _otpController.clear();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('New 6-digit verification code sent!'),
        backgroundColor: tealButtonActive,
        behavior: SnackBarBehavior.floating,
      ),
    );
    _openDialPad();
  }

  void _onOtpChanged(String value) {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.verificationPhase != VerificationPhase.idle) return;

    final sanitized = value.replaceAll(RegExp(r'\D'), '');
    final clamped =
        sanitized.length > 6 ? sanitized.substring(0, 6) : sanitized;
    authProvider.setOtp(clamped);

    if (clamped.length == 6) {
      _triggerVerification();
    }
  }

  /// Triggers verification with 6-point orbit & smooth vector checkmark
  Future<void> _triggerVerification() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.verificationPhase != VerificationPhase.idle ||
        authProvider.otp.length < 6 ||
        authProvider.isLoading ||
        authProvider.isResendingOtp) {
      return;
    }

    _focusNode.unfocus();

    authProvider.beginVerification();

    // 1. Enter Phase 2: Dispersal into 6-point Orbit
    await _dispersalController.forward(from: 0.0);

    if (!mounted) return;

    // 2. Enter Phase 3: Continuous Floating/Wobble
    authProvider.startFloatingPhase();
    _wobbleController.repeat();

    // 1.1-second window to display smooth animation (total sequence stays within 2 seconds)
    final minDelay = Future.delayed(const Duration(milliseconds: 1100));
    final verifyFuture = authProvider.verifyOtp(widget.phoneNumber);

    final results = await Future.wait([verifyFuture, minDelay]);
    final bool isValid = results[0] as bool;

    if (!mounted) return;

    _wobbleController.stop();

    if (isValid) {
      // 3. Enter Phase 4: Convergence
      authProvider.startConvergingPhase();

      await _convergeController.forward(from: 0.0);

      if (!mounted) return;

      // 4. Enter Phase 5: Success Checkmark Animation
      authProvider.completeVerificationSuccess();
      _successController.forward(from: 0.0);
      Future.delayed(const Duration(milliseconds: 180), () {
        if (mounted) {
          _checkmarkDrawController.forward(from: 0.0);
        }
      });
      HapticFeedback.heavyImpact();

      // Smooth auto-navigation after OTP verification & category resolution
      Future.delayed(const Duration(milliseconds: 1400), () {
        if (!mounted) return;
        _navigateAfterVerification();
      });
    } else {
      // Return to Idle on error
      await _dispersalController.reverse();
      if (!mounted) return;
      _otpController.clear();
      final errorMessage = authProvider.errorMessage ??
          'Invalid verification code. Please check and try again.';
      authProvider.failVerification(errorMessage);
      _openDialPad();
    }
  }

  void _navigateAfterVerification() {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.hasSavedCategory) {
      try {
        final wishlistProvider = context.read<WishlistProvider>();
        if (authProvider.selectedRole == UserRole.owner) {
          wishlistProvider.clearSessionState();
        } else {
          unawaited(wishlistProvider.fetchWishlistIds(forceRefresh: true));
        }
      } catch (_) {}
      final Widget destination = authProvider.selectedRole == UserRole.owner
          ? const OwnerHomeScreen()
          : const HomeScreen();
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (context, anim, secAnim) => destination,
          transitionsBuilder: (context, anim, secAnim, child) {
            return FadeTransition(opacity: anim, child: child);
          },
        ),
        (route) => false,
      );
      return;
    }

    showRoleSelectionPopup(
      context,
      phoneNumber: widget.phoneNumber,
    );
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    final double screenHeight = ScreenUtil.screenHeight;
    final double keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    final bool isKeyboardOpen = keyboardInset > 0;
    final double cardTop =
        isKeyboardOpen ? (screenHeight * 0.12) : (screenHeight * 0.31);
    final authProvider = context.watch<AuthProvider>();
    final bool isSuccess =
        authProvider.verificationPhase == VerificationPhase.success;
    final bool isButtonActive = authProvider.otp.length == 6;
    final String? errorMessage = authProvider.errorMessage;
    final bool isLoading = authProvider.isLoading;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          // 1. Top Banner Image with Vehicles and Scenic Mountains
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: (screenHeight * 0.31) + (36).h,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => FocusScope.of(context).unfocus(),
              child: Image.asset(
                'Assets/loginscreen_Assets/login_screen_banner.png',
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
          ),

          // 2. Rounded Card with smooth keyboard transition & overflow protection
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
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
                    physics: const ClampingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: (24).w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SizedBox(height: (28).h),

                              // Title: OTP Verification (No key icon above, matches Figma)
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: Text(
                                  isSuccess
                                      ? 'Verified Successfully'
                                      : 'OTP Verification',
                                  key: ValueKey(isSuccess),
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    fontSize: (20).sp,
                                    fontWeight: FontWeight.w700,
                                    color: isSuccess ? tealButtonActive : darkText,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),

                              SizedBox(height: (12).h),

                              // Subtitle Section
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: isSuccess
                                    ? Text(
                                        'Your security verification code has been confirmed.',
                                        key: const ValueKey('sub_success'),
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.poppins(
                                          fontSize: (13).sp,
                                          color: subText,
                                          height: 1.4,
                                        ),
                                      )
                                    : Column(
                                        key: const ValueKey('sub_idle'),
                                        children: [
                                          Text(
                                            'Enter the 6-digit code sent to',
                                            textAlign: TextAlign.center,
                                            style: GoogleFonts.poppins(
                                              fontSize: (13).sp,
                                              fontWeight: FontWeight.w400,
                                              color: subText,
                                            ),
                                          ),
                                          SizedBox(height: (4).h),
                                          Text(
                                            widget.phoneNumber,
                                            textAlign: TextAlign.center,
                                            style: GoogleFonts.poppins(
                                              fontSize: (14).sp,
                                              fontWeight: FontWeight.w700,
                                              color: darkText,
                                            ),
                                          ),
                                          SizedBox(height: (4).h),
                                          GestureDetector(
                                            onTap: () =>
                                                Navigator.of(context).maybePop(),
                                            child: Text(
                                              'Change number',
                                              textAlign: TextAlign.center,
                                              style: GoogleFonts.poppins(
                                                fontSize: (13).sp,
                                                fontWeight: FontWeight.w600,
                                                color: cyanBrand,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                              ),

                              SizedBox(height: (24).h),

                              // "Enter OTP" Label (tapping focuses OTP field)
                              if (!isSuccess)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Padding(
                                    padding: EdgeInsets.only(left: (2).w),
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: _openDialPad,
                                      child: Text(
                                        'Enter OTP',
                                        style: GoogleFonts.poppins(
                                          fontSize: (13).sp,
                                          fontWeight: FontWeight.w400,
                                          color: subText,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                              if (!isSuccess) SizedBox(height: (8).h),

                              // 6-Digit OTP Motion Area (or Animated Success Checkmark)
                              _buildMotionArea(),

                              if (errorMessage != null) ...[
                                SizedBox(height: (8).h),
                                Text(
                                  errorMessage,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    fontSize: (12).sp,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.redAccent,
                                  ),
                                ),
                              ],

                              SizedBox(height: (16).h),

                              // "Didn't receive the code? Resend OTP"
                              if (!isSuccess) _buildResendSection(),

                              SizedBox(height: (24).h),

                              // Verify OTP Button (or plain "Verified" text on success)
                              if (isSuccess)
                                Container(
                                  height: (48).h,
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Verified',
                                    style: GoogleFonts.poppins(
                                      color: verifiedGreen,
                                      fontSize: (18).sp,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                )
                              else
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: _triggerVerification,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 250),
                                    height: (48).h,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: isButtonActive
                                          ? tealButtonActive
                                          : tealButton.withValues(alpha: 0.42),
                                      borderRadius:
                                          BorderRadius.circular((24).r),
                                      boxShadow: isButtonActive
                                          ? [
                                              BoxShadow(
                                                color: tealButtonActive
                                                    .withValues(alpha: 0.32),
                                                blurRadius: (12).r,
                                                offset: Offset(0, (4).h),
                                              ),
                                            ]
                                          : [],
                                    ),
                                    child: Center(
                                      child: (isLoading ||
                                              authProvider.verificationPhase !=
                                                  VerificationPhase.idle)
                                          ? SizedBox(
                                              width: (20).w,
                                              height: (20).w,
                                              child:
                                                  const CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : Text(
                                              'Verify OTP',
                                              style: GoogleFonts.poppins(
                                                color: Colors.white,
                                                fontSize: (15).sp,
                                                fontWeight: FontWeight.w600,
                                                letterSpacing: 0.2,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),

                              if (isKeyboardOpen)
                                SizedBox(height: (16).h)
                              else
                                const Spacer(),

                              // Terms & Conditions and Privacy Policy
                              Padding(
                                padding: EdgeInsets.only(
                                  top: (20).h,
                                  bottom: (24).h +
                                      MediaQuery.of(context).padding.bottom,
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
                                      const TextSpan(
                                        text:
                                            'By continuing, you agree to our Terms &\nConditions and ',
                                      ),
                                      TextSpan(
                                        text: 'Privacy Policy.',
                                        style: GoogleFonts.poppins(
                                          color: cyanBrand,
                                          fontWeight: FontWeight.w500,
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
                    ),
                  );
                },
              ),
            ),
          ),

          // Hidden Native TextField capturing keyboard entries
          Positioned(
            top: 0,
            left: 0,
            width: 1,
            height: 1,
            child: Opacity(
              opacity: 0.0,
              child: TextField(
                controller: _otpController,
                focusNode: _focusNode,
                keyboardType: TextInputType.number,
                enableSuggestions: false,
                autocorrect: false,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: _onOtpChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Motion Area: 6 Spaced OTP Boxes during input / orbit / convergence, OR animated checkmark on success
  Widget _buildMotionArea() {
    final phase = context.watch<AuthProvider>().verificationPhase;
    final bool isSuccess = phase == VerificationPhase.success;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _openDialPad,
      child: SizedBox(
        height: (100).h,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 6 OTP Boxes
            if (!isSuccess)
              AnimatedBuilder(
                animation: Listenable.merge([
                  _dispersalAnim,
                  _wobbleController,
                  _convergeAnim,
                ]),
                builder: (context, child) {
                  return Stack(
                    alignment: Alignment.center,
                    children: List.generate(6, (index) {
                      return _buildSingleBox(index);
                    }),
                  );
                },
              ),

            // Smooth Animated Vector Checkmark
            if (isSuccess) _buildSuccessCheckmark(),
          ],
        ),
      ),
    );
  }

  /// Individual OTP Box with Spacing & Circular Orbit
  Widget _buildSingleBox(int index) {
    final authProvider = context.read<AuthProvider>();
    final otp = authProvider.otp;
    final phase = authProvider.verificationPhase;
    final double boxWidth = (43).w;
    final double boxHeight = (48).h;
    final bool isFilled = otp.length > index;
    final bool isActive = otp.length == index && phase == VerificationPhase.idle;
    final String digit = isFilled ? otp[index] : '';

    // 1. Spaced Inline Positions for 6 boxes
    // Total width across 6 boxes = 6 * 43 + 5 * 10 = 308.w
    // Centers relative to (0, 0):
    // -129, -76.5, -24, +28.5, +81, +133.5
    const List<double> inlineX = [
      -128.0,
      -77.0,
      -26.0,
      26.0,
      77.0,
      128.0,
    ];
    const double inlineY = 0.0;
    const double inlineAngle = 0.0;

    // 2. 6-Point Circular Orbit Target Coordinates:
    // Radius R = 44.w
    // theta = i * 2*pi / 6
    final double angle = index * (2 * math.pi / 6);
    final double targetX = math.cos(angle) * (44).w;
    final double targetY = math.sin(angle) * (34).h;
    final double targetAngle = (index % 2 == 0 ? -1 : 1) * (0.14); // ~ 8 deg

    double currentX = inlineX[index];
    double currentY = inlineY;
    double currentAngle = inlineAngle;
    double currentScale = 1.0;

    switch (phase) {
      case VerificationPhase.idle:
        currentX = inlineX[index];
        currentY = inlineY;
        currentAngle = inlineAngle;
        currentScale = 1.0;
        break;

      case VerificationPhase.dispersal:
        final double d = _dispersalAnim.value;
        currentX = lerpDouble(inlineX[index], targetX, d)!;
        currentY = lerpDouble(inlineY, targetY, d)!;
        currentAngle = lerpDouble(inlineAngle, targetAngle, d)!;
        currentScale = 1.0;
        break;

      case VerificationPhase.floating:
        final double t = _wobbleController.value * 2 * math.pi;
        final double wobbleX = math.sin(t + index) * 2.5;
        final double wobbleY = math.cos(t + index) * 2.5;
        currentX = targetX + wobbleX;
        currentY = targetY + wobbleY;
        currentAngle = targetAngle + math.sin(t) * 0.03;
        currentScale = 1.0;
        break;

      case VerificationPhase.converging:
        final double c = _convergeAnim.value;
        currentX = lerpDouble(targetX, 0.0, c)!;
        currentY = lerpDouble(targetY, 0.0, c)!;
        currentAngle = lerpDouble(targetAngle, 0.0, c)!;
        currentScale = lerpDouble(1.0, 0.0, c)!;
        break;

      case VerificationPhase.success:
        currentScale = 0.0;
        break;
    }

    return Transform.translate(
      offset: Offset(currentX, currentY),
      child: Transform.rotate(
        angle: currentAngle,
        child: Transform.scale(
          scale: currentScale.clamp(0.0, 1.2),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _openDialPad,
            child: Container(
              width: boxWidth,
              height: boxHeight,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular((12).r),
                border: Border.all(
                  color: isActive
                      ? cyanBrand
                      : isFilled
                          ? cyanBrand
                          : limeBrand,
                  width: isActive ? 1.8 : 1.4,
                ),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: cyanBrand.withValues(
                            alpha: 0.20 + 0.20 * _pulseAnim.value,
                          ),
                          blurRadius: (8).r,
                          spreadRadius: (1).r,
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: (4).r,
                          offset: Offset(0, (2).h),
                        ),
                      ],
              ),
              child: Center(
                child: isActive && digit.isEmpty
                    ? AnimatedBuilder(
                        animation: _pulseAnim,
                        builder: (context, child) {
                          return Opacity(
                            opacity: _pulseAnim.value,
                            child: Container(
                              width: 2.0,
                              height: (22).h,
                              color: cyanBrand,
                            ),
                          );
                        },
                      )
                    : Text(
                        digit,
                        style: GoogleFonts.poppins(
                          fontSize: (20).sp,
                          fontWeight: FontWeight.w700,
                          color: darkText,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Custom Smooth Vector Checkmark Animation
  Widget _buildSuccessCheckmark() {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _successController,
        _checkmarkDrawController,
      ]),
      builder: (context, child) {
        return Transform.scale(
          scale: _successScaleAnim.value,
          child: Opacity(
            opacity: _successFadeAnim.value,
            child: SizedBox(
              width: (96).w,
              height: (96).w,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer glowing pulsing aura
                  Container(
                    width: (88).w,
                    height: (88).w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: verifiedGreen.withValues(alpha: 0.18),
                      boxShadow: [
                        BoxShadow(
                          color: verifiedGreen.withValues(alpha: 0.35),
                          blurRadius: (22).r,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),

                  // Solid circular check badge
                  Container(
                    width: (72).w,
                    height: (72).w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: verifiedGreen,
                      boxShadow: [
                        BoxShadow(
                          color: verifiedGreen.withValues(alpha: 0.40),
                          blurRadius: (14).r,
                          offset: Offset(0, (4).h),
                        ),
                      ],
                    ),
                    child: Center(
                      child: CustomPaint(
                        size: Size((40).w, (40).w),
                        painter: _AnimatedCheckmarkPainter(
                          progress: _checkmarkDrawAnim.value,
                          color: Colors.white,
                          strokeWidth: 4.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// "Didn't receive the code? Resend OTP" Section
  Widget _buildResendSection() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final secondsRemaining = authProvider.secondsRemaining;
        final isResending = authProvider.isResendingOtp;
        final String timerText =
            '00:${secondsRemaining.toString().padLeft(2, '0')}';

        return Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              "Didn't receive the code? ",
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                color: subText,
              ),
            ),
            if (isResending)
              Row(
                key: const ValueKey('otp_resend_loading_indicator'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: (13).w,
                    height: (13).w,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2.0,
                      color: cyanBrand,
                    ),
                  ),
                  SizedBox(width: (6).w),
                  Text(
                    'Sending...',
                    style: GoogleFonts.poppins(
                      fontSize: (12.5).sp,
                      fontWeight: FontWeight.w600,
                      color: cyanBrand,
                    ),
                  ),
                ],
              )
            else if (secondsRemaining > 0)
              Text(
                'Resend in $timerText',
                key: const ValueKey('otp_resend_countdown_text'),
                style: GoogleFonts.poppins(
                  fontSize: (12.5).sp,
                  fontWeight: FontWeight.w600,
                  color: cyanBrand,
                ),
              )
            else
              GestureDetector(
                key: const ValueKey('otp_resend_button'),
                onTap: _resendOtp,
                child: Text(
                  'Resend OTP',
                  style: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    fontWeight: FontWeight.w600,
                    color: cyanBrand,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Custom Vector Checkmark Painter drawing smoothly across the path
class _AnimatedCheckmarkPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _AnimatedCheckmarkPainter({
    required this.progress,
    required this.color,
    this.strokeWidth = 4.2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    final p1 = Offset(size.width * 0.26, size.height * 0.52);
    final p2 = Offset(size.width * 0.44, size.height * 0.70);
    final p3 = Offset(size.width * 0.74, size.height * 0.34);

    path.moveTo(p1.dx, p1.dy);
    path.lineTo(p2.dx, p2.dy);
    path.lineTo(p3.dx, p3.dy);

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;

    final totalLength = metrics.first.length;
    final currentLength = totalLength * progress.clamp(0.0, 1.0);
    final extractPath = metrics.first.extractPath(0.0, currentLength);

    canvas.drawPath(extractPath, paint);
  }

  @override
  bool shouldRepaint(_AnimatedCheckmarkPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
