import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:true_travels/login_screen/login_screen.dart';
import 'package:true_travels/utils/screen_util.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingData> _pages = const [
    OnboardingData(
      image: 'Assets/loginscreen_Assets/onbording_image_1.png',
      blackTitle: 'True ',
      cyanTitle: 'Bus',
      subtitle: 'Discover Vehicles. Direct Booking.',
    ),
    OnboardingData(
      image: 'Assets/loginscreen_Assets/onbording_image_2.png',
      blackTitle: 'Explore ',
      cyanTitle: 'Travel Vehicles',
      subtitle: 'Find buses, vans and more for\nyour travel needs.',
    ),
    OnboardingData(
      image: 'Assets/loginscreen_Assets/onbording_image_3.png',
      blackTitle: 'Booking Directly ',
      cyanTitle: 'Easily',
      subtitle: 'View vehicle details, compare\noptions and booking directly to\nowners.',
    ),
  ];

  static const Color cyanColor = Color(0xFF00BDD6);

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _skipToLast() {
    _pageController.animateToPage(
      _pages.length - 1,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutCubic,
    );
  }

  void _onLoginPressed() {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const LoginScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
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
    // Responsive photo and bridge dimensions based on reference canvas
    final double photoHeight = screenHeight * 0.70;
    final double whiteBridgeBottom = screenHeight * 0.22;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Stack(
        children: [
          // 1. Travel Photography PageView with ShaderMask bottom fade
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: photoHeight,
            child: PageView.builder(
              controller: _pageController,
              physics: const ForwardOnlyScrollPhysics(),
              itemCount: _pages.length,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              itemBuilder: (context, index) {
                return ShaderMask(
                  shaderCallback: (Rect bounds) {
                    return const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.65, 0.88, 1.0],
                      colors: [
                        Colors.white,
                        Colors.white,
                        Colors.white,
                        Colors.transparent,
                      ],
                    ).createShader(bounds);
                  },
                  blendMode: BlendMode.dstIn,
                  child: Image.asset(
                    _pages[index].image,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.0, 0.16),
                    width: double.infinity,
                    height: double.infinity,
                  ),
                );
              },
            ),
          ),

          // 2. White Gradient Bridge (onbording_image_white.png) for soft cloud diffusion
          Positioned(
            left: 0,
            right: 0,
            bottom: whiteBridgeBottom - (10).h,
            height: (120).h,
            child: IgnorePointer(
              child: Image.asset(
                'Assets/loginscreen_Assets/onbording_image_white.png',
                fit: BoxFit.fill,
                width: double.infinity,
              ),
            ),
          ),

          // 3. Cyan Wavy Curves Background Pattern (onbording_image_way.png)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: (240).h,
            child: IgnorePointer(
              child: Image.asset(
                'Assets/loginscreen_Assets/onbording_image_way.png',
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
              ),
            ),
          ),

          // 4. Animated Typing Text (aligned with Figma Android Large)
          Positioned(
            left: (24).w,
            right: (24).w,
            bottom: MediaQuery.of(context).padding.bottom + (98).h,
            child: TypewriterText(
              key: ValueKey<int>(_currentPage),
              blackTitle: _pages[_currentPage].blackTitle,
              cyanTitle: _pages[_currentPage].cyanTitle,
              subtitle: _pages[_currentPage].subtitle,
            ),
          ),

          // 5. Bottom Navigation Controls
          Positioned(
            left: (24).w,
            right: (24).w,
            bottom: MediaQuery.of(context).padding.bottom + (24).h,
            child: _buildBottomControls(),
          ),

          // 6. Top-Right Skip Button (Only on the first onboarding screen)
          if (_currentPage == 0)
            Positioned(
              top: MediaQuery.of(context).padding.top + (12).h,
              right: (20).w,
              child: GestureDetector(
                onTap: _skipToLast,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: (14).w,
                    vertical: (6).h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular((18).r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: (8).r,
                        offset: Offset(0, (2).h),
                      ),
                    ],
                  ),
                  child: Text(
                    'Skip',
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF1E2022),
                      fontSize: (13).sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomControls() {
    final bool isLastPage = _currentPage == _pages.length - 1;

    if (isLastPage) {
      // Last page has animated "Get Start" pill button with icon and chevrons
      return Center(
        child: AnimatedGetStartButton(
          onTap: _onLoginPressed,
        ),
      );
    }

    // Pages 1 & 2: centered segmented pill, circular arrow button on right
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Left spacer to keep indicator perfectly centered
        SizedBox(width: (42).w),

        // Segmented Progress Pill
        _buildSegmentedIndicator(),

        // Next Circular Arrow Button with soft cyan background
        GestureDetector(
          onTap: _nextPage,
          child: Container(
            width: (42).w,
            height: (42).w,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFD6F6F9),
            ),
            child: Center(
              child: Icon(
                Icons.chevron_right_rounded,
                color: cyanColor,
                size: (24).sp,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSegmentedIndicator() {
    final double barWidth = (64.0).w;
    final double barHeight = (5.0).h;
    final double fillPercentage = (_currentPage + 1) / _pages.length;

    return Container(
      width: barWidth,
      height: barHeight,
      decoration: BoxDecoration(
        color: cyanColor.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(barHeight / 2),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          width: barWidth * fillPercentage,
          height: barHeight,
          decoration: BoxDecoration(
            color: cyanColor,
            borderRadius: BorderRadius.circular(barHeight / 2),
          ),
        ),
      ),
    );
  }
}

class OnboardingData {
  final String image;
  final String blackTitle;
  final String cyanTitle;
  final String subtitle;

  const OnboardingData({
    required this.image,
    required this.blackTitle,
    required this.cyanTitle,
    required this.subtitle,
  });
}

/// Typewriter text animation widget that types characters progressively
class TypewriterText extends StatefulWidget {
  final String blackTitle;
  final String cyanTitle;
  final String subtitle;

  const TypewriterText({
    super.key,
    required this.blackTitle,
    required this.cyanTitle,
    required this.subtitle,
  });

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String fullTitle = '${widget.blackTitle}${widget.cyanTitle}';
    final int blackLen = widget.blackTitle.length;
    final int totalTitleLen = fullTitle.length;
    final int subLen = widget.subtitle.length;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double progress = _controller.value;

        // Title typing (0.0 -> 0.45)
        final double titleProgress = (progress / 0.45).clamp(0.0, 1.0);
        final int currentTitleChars = (totalTitleLen * titleProgress).round();

        String currentBlack = '';
        String currentCyan = '';
        if (currentTitleChars <= blackLen) {
          currentBlack = widget.blackTitle.substring(0, currentTitleChars);
        } else {
          currentBlack = widget.blackTitle;
          currentCyan = widget.cyanTitle.substring(
            0,
            (currentTitleChars - blackLen).clamp(0, widget.cyanTitle.length),
          );
        }

        // Subtitle typing (0.35 -> 1.0)
        final double subProgress = ((progress - 0.35) / 0.65).clamp(0.0, 1.0);
        final int currentSubChars = (subLen * subProgress).round();
        final String currentSub = widget.subtitle.substring(
          0,
          currentSubChars.clamp(0, subLen),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Rich Title (Black bold + Cyan bold)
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
                    text: currentBlack,
                    style: GoogleFonts.poppins(color: const Color(0xFF1E2022)),
                  ),
                  TextSpan(
                    text: currentCyan,
                    style: GoogleFonts.poppins(color: const Color(0xFF00BDD6)),
                  ),
                ],
              ),
            ),
            SizedBox(height: (8).h),
            // Subtitle: sized to fully display up to 3 lines with no clipping
            SizedBox(
              height: (62).h,
              child: Text(
                currentSub,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF5A5F63),
                  height: 1.45,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class AnimatedGetStartButton extends StatefulWidget {
  final VoidCallback onTap;

  const AnimatedGetStartButton({
    super.key,
    required this.onTap,
  });

  @override
  State<AnimatedGetStartButton> createState() => _AnimatedGetStartButtonState();
}

class _AnimatedGetStartButtonState extends State<AnimatedGetStartButton>
    with TickerProviderStateMixin {
  late final AnimationController _chevronController;
  late final AnimationController _slideController;
  Animation<double>? _slideAnimation;

  double _dragOffset = 0.0;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _chevronController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
  }

  @override
  void dispose() {
    _chevronController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  void _onSlideComplete() {
    if (!_navigated) {
      _navigated = true;
      widget.onTap();
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) {
          setState(() {
            _dragOffset = 0.0;
            _navigated = false;
          });
        }
      });
    }
  }

  void _animateTo(double target, {bool completeOnEnd = false}) {
    _slideAnimation = Tween<double>(
      begin: _dragOffset,
      end: target,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ))..addListener(() {
        setState(() {
          _dragOffset = _slideAnimation!.value;
        });
      })..addStatusListener((status) {
        if (status == AnimationStatus.completed && completeOnEnd) {
          _onSlideComplete();
        }
      });

    _slideController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    const Color buttonBg = Color(0xFF00A7C4);
    final double buttonWidth = (235).w;
    final double buttonHeight = (46).h;
    final double iconSize = (36).w;
    final double leftPadding = (5).w;
    final double rightPadding = (5).w;
    final double maxDrag = buttonWidth - iconSize - leftPadding - rightPadding;

    return GestureDetector(
      onTap: () {
        if (!_navigated && !_slideController.isAnimating) {
          _animateTo(maxDrag, completeOnEnd: true);
        }
      },
      onHorizontalDragUpdate: (details) {
        if (_navigated) return;
        setState(() {
          _dragOffset = (_dragOffset + details.delta.dx).clamp(0.0, maxDrag);
        });
      },
      onHorizontalDragEnd: (details) {
        if (_navigated) return;
        if (_dragOffset >= maxDrag * 0.55) {
          _animateTo(maxDrag, completeOnEnd: true);
        } else {
          _animateTo(0.0);
        }
      },
      child: Container(
        width: buttonWidth,
        height: buttonHeight,
        decoration: BoxDecoration(
          color: buttonBg,
          borderRadius: BorderRadius.circular((23).r),
          boxShadow: [
            BoxShadow(
              color: buttonBg.withValues(alpha: 0.35),
              blurRadius: (10).r,
              offset: Offset(0, (4).h),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            // Center content: Text + Animated Chevrons (fades out as icon slides over)
            Opacity(
              opacity: (1.0 - (_dragOffset / maxDrag) * 1.5).clamp(0.0, 1.0),
              child: Padding(
                padding: EdgeInsets.only(left: iconSize + (10).w, right: (12).w),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Center text: Get Start
                    Text(
                      'Get Start',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: (16).sp,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),

                    // Right animated chevrons: 4 arrows (color wave between white and gray, stationary)
                    AnimatedBuilder(
                      animation: _chevronController,
                      builder: (context, child) {
                        final double progress = _chevronController.value;

                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildChevron(0, progress),
                            _buildChevron(1, progress),
                            SizedBox(width: (4).w),
                            _buildChevron(2, progress),
                            _buildChevron(3, progress),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Left circular icon: slides left to right with drag or tap
            Positioned(
              left: leftPadding + _dragOffset,
              child: Container(
                width: iconSize,
                height: iconSize,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                child: ClipOval(
                  child: Image.asset(
                    'Assets/loginscreen_Assets/onboarding_3_icon.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChevron(int index, double progress) {
    // Wave moves from right to left: index 3 -> 2 -> 1 -> 0
    final double offsetProgress = (progress + (3 - index) * 0.22) % 1.0;
    final double wave = (math.sin(offsetProgress * 2 * math.pi) + 1.0) / 2.0;

    // Transition between muted gray and bright white
    final Color color = Color.lerp(
      const Color(0xFFB0BEC5), // Muted gray
      Colors.white,            // Pure white
      wave,
    )!;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (0.5).w),
      child: Icon(
        Icons.arrow_forward_ios_rounded,
        size: (17).sp, // Increased size as requested
        color: color,
      ),
    );
  }
}

/// Allows scrolling forward (front) only, preventing moving backward.
class ForwardOnlyScrollPhysics extends ScrollPhysics {
  const ForwardOnlyScrollPhysics({super.parent});

  @override
  ForwardOnlyScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return ForwardOnlyScrollPhysics(parent: buildParent(ancestor));
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    // In PageView, dragging from right to left (next page) produces offset < 0.
    // Dragging from left to right (previous page) produces offset > 0.
    // Returning 0.0 blocks moving backward.
    if (offset > 0) {
      return 0.0;
    }
    return super.applyPhysicsToUserOffset(position, offset);
  }
}
