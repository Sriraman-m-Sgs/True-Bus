import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Custom Curved Painter for Owner Bottom Navigation Bar matching Figma Component 132
/// Features a smooth wave-like arch with continuous horizontal tangents and pixel-perfect stroke/fill alignment.
class OwnerCurvedNavPainter extends CustomPainter {
  final Color backgroundColor;
  final Color borderColor;

  const OwnerCurvedNavPainter({
    required this.backgroundColor,
    required this.borderColor,
  });

  Path _buildTopWavePath(double w, double cx, double halfW, double curveHeight) {
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(cx - halfW, 0);

    // Left half: smooth wave rising from flat line (cx - halfW, 0) up to peak (cx, -curveHeight)
    path.cubicTo(
      cx - (halfW * 0.50),
      0,
      cx - (halfW * 0.50),
      -curveHeight,
      cx,
      -curveHeight,
    );

    // Right half: smooth wave descending from peak (cx, -curveHeight) down to flat line (cx + halfW, 0)
    path.cubicTo(
      cx + (halfW * 0.50),
      -curveHeight,
      cx + (halfW * 0.50),
      0,
      cx + halfW,
      0,
    );

    path.lineTo(w, 0);
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final double w = size.width;
    final double h = size.height;
    final double cx = w / 2;
    const double curveWidth = 100.0;
    const double halfW = curveWidth / 2;
    const double curveHeight = 15.0;

    // Build the top wave boundary
    final wavePath = _buildTopWavePath(w, cx, halfW, curveHeight);

    // Fill path follows the top wave and closes around the bottom
    final fillPath = Path.from(wavePath);
    fillPath.lineTo(w, h);
    fillPath.lineTo(0, h);
    fillPath.close();

    canvas.drawPath(fillPath, paint);

    // Border path draws the exact same wave path along the top
    canvas.drawPath(wavePath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant OwnerCurvedNavPainter oldDelegate) =>
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.borderColor != borderColor;
}

/// Custom Bottom Navigation Bar for Owner Module
/// Matching uploaded UI: Home (with lime indicator) | Bookings | Center Elevated (+) | Manage Slots | Profile
class OwnerBottomNavigationBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onAddTap;

  static const Color navBgColor = Color(0xFFE8F9FD);
  static const Color navBorderColor = Color(0xFFC8F0F8);
  static const Color cyanIconColor = Color(0xFF00BDD6);
  static const Color limeIndicatorColor = Color(0xFFA5CF2B);
  static const Color darkTextColor = Color(0xFF1E2022);

  const OwnerBottomNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onAddTap,
  });

  @override
  State<OwnerBottomNavigationBar> createState() =>
      _OwnerBottomNavigationBarState();
}

class _OwnerBottomNavigationBarState extends State<OwnerBottomNavigationBar> {
  bool _isFabPressed = false;

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    final double bottomPadding = MediaQuery.paddingOf(context).bottom;
    final double barHeight = (60).h + bottomPadding;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveBg =
        isDark ? colorScheme.surface : OwnerBottomNavigationBar.navBgColor;
    final effectiveBorder =
        isDark ? colorScheme.outline : OwnerBottomNavigationBar.navBorderColor;

    return SizedBox(
      height: barHeight + (22).h,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // 1. Curved Background Container
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: barHeight,
            child: CustomPaint(
              size: Size(double.infinity, barHeight),
              painter: OwnerCurvedNavPainter(
                backgroundColor: effectiveBg,
                borderColor: effectiveBorder,
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomPadding),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Tab 0: Home
                    Expanded(
                      child: _buildNavItem(
                        index: 0,
                        label: 'Home',
                        activeIcon: _buildHomeIcon(isActive: true),
                        inactiveIcon: _buildHomeIcon(isActive: false),
                        isActive: widget.currentIndex == 0,
                      ),
                    ),

                    // Tab 1: Bookings
                    Expanded(
                      child: _buildNavItem(
                        index: 1,
                        label: 'Bookings',
                        activeIcon: _buildBookingsIcon(isActive: true),
                        inactiveIcon: _buildBookingsIcon(isActive: false),
                        isActive: widget.currentIndex == 1,
                      ),
                    ),

                    // Center Gap for Elevated Floating Button (compact gap to give ample space for labels)
                    SizedBox(width: (48).w),

                    // Tab 2: Manage Slots (Fourth icon position)
                    Expanded(
                      child: _buildNavItem(
                        index: 2,
                        label: 'Manage Slots',
                        activeIcon: _buildManageSlotsIcon(isActive: true),
                        inactiveIcon: _buildManageSlotsIcon(isActive: false),
                        isActive: widget.currentIndex == 2,
                      ),
                    ),

                    // Tab 3: Profile
                    Expanded(
                      child: _buildNavItem(
                        index: 3,
                        label: 'Profile',
                        activeIcon: _buildProfileIcon(isActive: true),
                        inactiveIcon: _buildProfileIcon(isActive: false),
                        isActive: widget.currentIndex == 3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. Center Elevated Floating Round (+) Button with #A5CF2B, #C7D897 gradient and tactile animations
          Positioned(
            bottom: bottomPadding + (22).h,
            child: GestureDetector(
              key: const ValueKey('owner_home_fab'),
              onTapDown: (_) => setState(() => _isFabPressed = true),
              onTapUp: (_) => setState(() => _isFabPressed = false),
              onTapCancel: () => setState(() => _isFabPressed = false),
              onTap: widget.onAddTap,
              child: AnimatedScale(
                scale: _isFabPressed ? 0.88 : 1.0,
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeInOut,
                child: Container(
                  width: (46).w,
                  height: (46).w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFA5CF2B),
                        Color(0xFFC7D897),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFA5CF2B).withValues(alpha: 0.38),
                        blurRadius: (8).r,
                        offset: Offset(0, (3).h),
                      ),
                    ],
                  ),
                  child: Center(
                    child: AnimatedRotation(
                      turns: _isFabPressed ? 0.125 : 0.0,
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOut,
                      child: Icon(
                        Icons.add_rounded,
                        color: OwnerBottomNavigationBar.cyanIconColor,
                        size: (26).sp,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Home icon widget:
  /// When active: solid filled dark cyan house
  /// When inactive: cyan outline/border house
  Widget _buildHomeIcon({required bool isActive}) {
    final String assetPath = isActive
        ? 'Assets/traveller_module/home_assets/dark_home_icon.png'
        : 'Assets/traveller_module/home_assets/main_home_icon.png';
    return Image.asset(
      assetPath,
      width: (22).w,
      height: (22).w,
      fit: BoxFit.contain,
      color: OwnerBottomNavigationBar.cyanIconColor,
      errorBuilder: (context, error, stackTrace) => Icon(
        isActive ? Icons.home_rounded : Icons.home_outlined,
        size: (23).sp,
        color: OwnerBottomNavigationBar.cyanIconColor,
      ),
    );
  }

  /// Bookings icon widget:
  /// When active: solid filled bookmark ribbon
  /// When inactive: outline/border bookmark ribbon
  Widget _buildBookingsIcon({required bool isActive}) {
    return Icon(
      isActive ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
      size: (23).sp,
      color: OwnerBottomNavigationBar.cyanIconColor,
    );
  }

  /// Manage Slots icon widget:
  /// When active: solid filled calendar
  /// When inactive: outline/border calendar
  Widget _buildManageSlotsIcon({required bool isActive}) {
    final String assetPath = isActive
        ? 'Assets/traveller_module/home_assets/dark_calender_icon.png'
        : 'Assets/traveller_module/home_assets/main_calender_icon.png';
    return Image.asset(
      assetPath,
      width: (21).w,
      height: (21).w,
      fit: BoxFit.contain,
      color: OwnerBottomNavigationBar.cyanIconColor,
      errorBuilder: (context, error, stackTrace) => Icon(
        isActive ? Icons.calendar_month_rounded : Icons.calendar_today_outlined,
        size: (20).sp,
        color: OwnerBottomNavigationBar.cyanIconColor,
      ),
    );
  }

  /// Profile icon widget:
  /// When active: solid filled profile avatar
  /// When inactive: outline/border profile avatar
  Widget _buildProfileIcon({required bool isActive}) {
    final String assetPath = isActive
        ? 'Assets/traveller_module/home_assets/dark_profile_icon.png'
        : 'Assets/traveller_module/home_assets/main_profile_icon.png';
    return Image.asset(
      assetPath,
      width: (22).w,
      height: (22).w,
      fit: BoxFit.contain,
      color: OwnerBottomNavigationBar.cyanIconColor,
      errorBuilder: (context, error, stackTrace) => Icon(
        isActive ? Icons.account_circle_rounded : Icons.account_circle_outlined,
        size: (22).sp,
        color: OwnerBottomNavigationBar.cyanIconColor,
      ),
    );
  }

  /// Individual navigation item matching UI:
  /// When active: Shows the dark filled icon with spring elevation pop + lime green horizontal pill indicator blooming below
  /// When inactive: Shows the outline icon + text label underneath (fitted so it never cuts off)
  Widget _buildNavItem({
    required int index,
    required String label,
    required Widget activeIcon,
    required Widget inactiveIcon,
    required bool isActive,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => widget.onTap(index),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animated Icon with elevation slide, scale pop & smooth cross-fade between filled and outline states
          AnimatedSlide(
            offset: Offset(0, isActive ? -0.06 : 0.0),
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            child: AnimatedScale(
              scale: isActive ? 1.10 : 1.0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutBack,
              child: SizedBox(
                width: (26).w,
                height: (26).w,
                child: Center(
                  child: AnimatedCrossFade(
                    firstChild: activeIcon,
                    secondChild: inactiveIcon,
                    crossFadeState: isActive
                        ? CrossFadeState.showFirst
                        : CrossFadeState.showSecond,
                    duration: const Duration(milliseconds: 200),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: (3).h),

          // Bottom area: Animated transition between Lime Indicator Bar and Text Label
          SizedBox(
            height: (16).h,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Inactive Text Label with FittedBox and padding so text never gets truncated with ellipsis
                AnimatedOpacity(
                  opacity: isActive ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeInOut,
                  child: AnimatedScale(
                    scale: isActive ? 0.75 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: (2).w),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                          style: GoogleFonts.poppins(
                            fontSize: (10.5).sp,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.1,
                            color: OwnerBottomNavigationBar.darkTextColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Active Lime Indicator Bar with smooth spring expansion
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  width: isActive ? (28).w : 0.0,
                  height: (4.5).h,
                  decoration: BoxDecoration(
                    color: OwnerBottomNavigationBar.limeIndicatorColor,
                    borderRadius: BorderRadius.circular((2.5).r),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}
