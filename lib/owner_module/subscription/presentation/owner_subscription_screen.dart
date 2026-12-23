import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Screen: Owner Subscription Plans matching Figma "Android Large - 34"
class OwnerSubscriptionScreen extends StatefulWidget {
  const OwnerSubscriptionScreen({super.key});

  @override
  State<OwnerSubscriptionScreen> createState() =>
      _OwnerSubscriptionScreenState();
}

class _OwnerSubscriptionScreenState extends State<OwnerSubscriptionScreen> {
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color limeBrand = Color(0xFF84CC16);
  static const Color darkText = Color(0xFF1E2022);
  static const Color subText = Color(0xFF64748B);
  static const Color cardBorder = Color(0xFFE2E8F0);

  void _onPlanAction(String planName) {
    final subscriptionProvider = context.read<OwnerSubscriptionProvider>();
    final switched = subscriptionProvider.switchPlan(planName);
    if (!switched) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'You are currently on the $planName plan.',
            style: GoogleFonts.poppins(fontSize: (12).sp),
          ),
          backgroundColor: const Color(0xFF0F766E),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Successfully switched to $planName!',
            style: GoogleFonts.poppins(fontSize: (12).sp),
          ),
          backgroundColor: const Color(0xFF15803D),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: Theme.of(context).colorScheme.onSurface,
            size: (22).sp,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Subscription',
          style: GoogleFonts.poppins(
            fontSize: (16).sp,
            fontWeight: FontWeight.w700,
            color: darkText,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: ScreenUtil.maxContentWidth),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: (4).h),

              // 1. Current Plan Banner Card
              _buildCurrentPlanBanner(),

              SizedBox(height: (12).h),

              // 2. Section Title: "Choose a Listing Plan" + "Upgrade anytime"
              Padding(
                padding: EdgeInsets.symmetric(horizontal: (16).w),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        'Choose a Listing Plan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (14).sp,
                          fontWeight: FontWeight.w700,
                          color: darkText,
                        ),
                      ),
                    ),
                    SizedBox(width: (8).w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: (8).w,
                        vertical: (4).h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular((12).r),
                        border: Border.all(
                          color: const Color(0xFFDCFCE7),
                          width: 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            size: (12).sp,
                            color: const Color(0xFF16A34A),
                          ),
                          SizedBox(width: (3).w),
                          Text(
                            'Upgrade anytime',
                            style: GoogleFonts.poppins(
                              fontSize: (9.5).sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF16A34A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: (10).h),

              // 3. Plan 1: Starter Plan
              _buildStarterPlanCard(),

              SizedBox(height: (12).h),

              // 4. Plan 2: Growing Fleet (Recommended / Current)
              _buildGrowingFleetCard(),

              SizedBox(height: (12).h),

              // 5. Plan 3: Operator Plus
              _buildOperatorPlusCard(),

              SizedBox(height: (14).h),

              Padding(
                padding: EdgeInsets.symmetric(horizontal: (16).w),
                child: Container(
                  key: const ValueKey('subscription_backend_pending_note'),
                  width: double.infinity,
                  padding: EdgeInsets.all((12).w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular((12).r),
                    border: Border.all(color: cardBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: (16).sp,
                        color: subText,
                      ),
                      SizedBox(width: (8).w),
                      Expanded(
                        child: Text(
                          'Frontend plan preview only — billing, vehicle limits, and server activation await backend confirmation.',
                          style: GoogleFonts.poppins(
                            fontSize: (10.5).sp,
                            color: subText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: (32).h),
            ],
          ),
        ),
          ),
        ),
      ),
    );
  }

  /// Top Card: "Your Current Plan" banner with True Bus landscape background
  Widget _buildCurrentPlanBanner() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: (16).w),
      constraints: BoxConstraints(minHeight: (128).h),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE0F7FA),
            Color(0xFFE6FFFA),
            Color(0xFFF0FDF4),
          ],
        ),
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: const Color(0xFFBAE6FD), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: cyanBrand.withValues(alpha: 0.08),
            blurRadius: (8).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((16).r),
        child: Stack(
          children: [
            // Right-side bus banner illustration
            Positioned(
              right: (-12).w,
              top: (2).h,
              bottom: (2).h,
              child: Image.asset(
                'Assets/owner_module/owner_homescreen_assets/owner_screen_banner_image_1.png',
                width: (170).w,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),

            // Left details
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: (14).w,
                vertical: (12).h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // "Your Current Plan" pill
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: (8).w,
                      vertical: (3).h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9F99D),
                      borderRadius: BorderRadius.circular((8).r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'Assets/owner_module/owner_homescreen_assets/crown_icon_1.png',
                          width: (11).w,
                          height: (11).w,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.bookmark_rounded,
                            size: (11).sp,
                            color: const Color(0xFF3F6212),
                          ),
                        ),
                        SizedBox(width: (4).w),
                        Text(
                          'Your Current Plan',
                          style: GoogleFonts.poppins(
                            fontSize: (9).sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF3F6212),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Title: active plan from OwnerSubscriptionProvider
                  Text(
                    context.watch<OwnerSubscriptionProvider>().currentPlan,
                    key: const ValueKey('subscription_current_plan_banner_title'),
                    style: GoogleFonts.poppins(
                      fontSize: (14).sp,
                      fontWeight: FontWeight.w700,
                      color: darkText,
                    ),
                  ),

                  // Valid till row
                  Row(
                    children: [
                      Image.asset(
                        'Assets/owner_module/owner_homescreen_assets/date_icon_2.png',
                        width: (12).w,
                        height: (12).w,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.calendar_today_rounded,
                          size: (11).sp,
                          color: cyanBrand,
                        ),
                      ),
                      SizedBox(width: (5).w),
                      Flexible(
                        child: Text(
                          'Valid till: 31 Dec 2026',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (9.5).sp,
                            fontWeight: FontWeight.w500,
                            color: subText,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Vehicles listed row
                  Row(
                    children: [
                      Icon(
                        Icons.directions_bus_rounded,
                        size: (12).sp,
                        color: cyanBrand,
                      ),
                      SizedBox(width: (5).w),
                      Flexible(
                        child: Text(
                          '3 / 5 Vehicles Listed',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (9.5).sp,
                            fontWeight: FontWeight.w500,
                            color: subText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Card 1: Starter Plan
  Widget _buildStarterPlanCard() {
    final bool isCurrent =
        context.watch<OwnerSubscriptionProvider>().currentPlan == 'Starter Plan';
    return Container(
      margin: EdgeInsets.symmetric(horizontal: (16).w),
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: isCurrent ? const Color(0xFFF7FEE7) : Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(
          color: isCurrent ? const Color(0xFFD9F99D) : cardBorder,
          width: isCurrent ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: (8).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              // Vehicle Image Thumbnail
              Container(
                width: (90).w,
                height: (58).h,
                padding: EdgeInsets.all((4).w),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDFA),
                  borderRadius: BorderRadius.circular((10).r),
                  border: Border.all(color: const Color(0xFFCCFBF1)),
                ),
                child: Center(
                  child: Image.asset(
                    'Assets/owner_module/owner_homescreen_assets/subcription_vechile_image_1.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.directions_bus_rounded,
                      color: cyanBrand,
                      size: (28).sp,
                    ),
                  ),
                ),
              ),

              SizedBox(width: (12).w),

              // Title, Price & Pill
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Starter Plan',
                      style: GoogleFonts.poppins(
                        fontSize: (14).sp,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    SizedBox(height: (1).h),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '₹299 ',
                            style: GoogleFonts.poppins(
                              fontSize: (16).sp,
                              fontWeight: FontWeight.w800,
                              color: cyanBrand,
                            ),
                          ),
                          TextSpan(
                            text: '/ month',
                            style: GoogleFonts.poppins(
                              fontSize: (11).sp,
                              fontWeight: FontWeight.w500,
                              color: subText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: (4).h),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: (6).w,
                        vertical: (2).h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCCFBF1),
                        borderRadius: BorderRadius.circular((6).r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.directions_bus_rounded,
                            size: (10).sp,
                            color: const Color(0xFF0F766E),
                          ),
                          SizedBox(width: (3).w),
                          Flexible(
                            child: Text(
                              'List up to 2 vehicle',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: (9).sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF0F766E),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: (12).h),

          // Features List (4 items)
          _buildBulletItem('Manage 2 active listing'),
          _buildBulletItem('Booking requests'),
          _buildBulletItem('Slot management'),
          _buildBulletItem('Basic support'),

          SizedBox(height: (14).h),

          // Action Button: "Choose Plan ->" / "Current Plan ->"
          GestureDetector(
            onTap: () => _onPlanAction('Starter Plan'),
            child: Container(
              height: (40).h,
              width: double.infinity,
              decoration: BoxDecoration(
                color: isCurrent
                    ? const Color(0xFFCCFF00)
                    : const Color(0xFFCCFBF1),
                borderRadius: BorderRadius.circular((20).r),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isCurrent ? 'Current Plan' : 'Choose Plan',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w700,
                      color: isCurrent
                          ? const Color(0xFF1E293B)
                          : const Color(0xFF007A8A),
                    ),
                  ),
                  SizedBox(width: (5).w),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: (13).sp,
                    color: isCurrent
                        ? const Color(0xFF1E293B)
                        : const Color(0xFF007A8A),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Card 2: Growing Fleet (Recommended / Current Plan)
  Widget _buildGrowingFleetCard() {
    final bool isCurrent =
        context.watch<OwnerSubscriptionProvider>().currentPlan ==
            'Growing Fleet';
    return Container(
      margin: EdgeInsets.symmetric(horizontal: (16).w),
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: isCurrent ? const Color(0xFFF7FEE7) : Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(
          color: isCurrent ? const Color(0xFFD9F99D) : cardBorder,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: limeBrand.withValues(alpha: 0.1),
            blurRadius: (10).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top "Recommended" badge
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: (8).w,
              vertical: (2.5).h,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFBEF264),
              borderRadius: BorderRadius.circular((8).r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.star_rounded,
                  size: (11).sp,
                  color: const Color(0xFF3F6212),
                ),
                SizedBox(width: (3).w),
                Text(
                  'Recommended',
                  style: GoogleFonts.poppins(
                    fontSize: (9).sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF3F6212),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: (8).h),

          // Header Row
          Row(
            children: [
              // Vehicle Image Thumbnail
              Container(
                width: (90).w,
                height: (58).h,
                padding: EdgeInsets.all((4).w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular((10).r),
                  border: Border.all(color: const Color(0xFFD9F99D)),
                ),
                child: Center(
                  child: Image.asset(
                    'Assets/owner_module/owner_homescreen_assets/subcription_vechile_image_2.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.directions_bus_rounded,
                      color: limeBrand,
                      size: (28).sp,
                    ),
                  ),
                ),
              ),

              SizedBox(width: (12).w),

              // Title, Price & Pill
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Growing Fleet',
                      style: GoogleFonts.poppins(
                        fontSize: (14).sp,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    SizedBox(height: (1).h),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '₹299 ',
                            style: GoogleFonts.poppins(
                              fontSize: (16).sp,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF65A30D),
                            ),
                          ),
                          TextSpan(
                            text: '/ month',
                            style: GoogleFonts.poppins(
                              fontSize: (11).sp,
                              fontWeight: FontWeight.w500,
                              color: subText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: (4).h),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: (6).w,
                        vertical: (2).h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9F99D),
                        borderRadius: BorderRadius.circular((6).r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.directions_bus_rounded,
                            size: (10).sp,
                            color: const Color(0xFF3F6212),
                          ),
                          SizedBox(width: (3).w),
                          Flexible(
                            child: Text(
                              'List up to 5 vehicle',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: (9).sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF3F6212),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: (12).h),

          // Features List (5 items)
          _buildBulletItem('Manage 5 active listing'),
          _buildBulletItem('Booking requests'),
          _buildBulletItem('Slot management'),
          _buildBulletItem('Edit listings'),
          _buildBulletItem('Priority support'),

          SizedBox(height: (14).h),

          // Action Button: "Current Plan ->" / "Select Plan ->"
          GestureDetector(
            onTap: () => _onPlanAction('Growing Fleet'),
            child: Container(
              height: (40).h,
              width: double.infinity,
              decoration: BoxDecoration(
                color: isCurrent
                    ? const Color(0xFFCCFF00)
                    : const Color(0xFFCCFBF1),
                borderRadius: BorderRadius.circular((20).r),
                boxShadow: isCurrent
                    ? [
                        BoxShadow(
                          color: const Color(0xFF84CC16).withValues(alpha: 0.25),
                          blurRadius: (6).r,
                          offset: Offset(0, (2).h),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isCurrent ? 'Current Plan' : 'Select Plan',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w700,
                      color: isCurrent
                          ? const Color(0xFF1E293B)
                          : const Color(0xFF007A8A),
                    ),
                  ),
                  SizedBox(width: (5).w),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: (13).sp,
                    color: isCurrent
                        ? const Color(0xFF1E293B)
                        : const Color(0xFF007A8A),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Card 3: Operator Plus
  Widget _buildOperatorPlusCard() {
    final bool isCurrent =
        context.watch<OwnerSubscriptionProvider>().currentPlan ==
            'Operator Plus';
    return Container(
      margin: EdgeInsets.symmetric(horizontal: (16).w),
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: isCurrent ? const Color(0xFFF7FEE7) : Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(
          color: isCurrent ? const Color(0xFFD9F99D) : cardBorder,
          width: isCurrent ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: (8).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              // Vehicle Image Thumbnail (102 x 44)
              Container(
                width: (102).w,
                height: (44).h,
                padding: EdgeInsets.all((2).w),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular((8).r),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Center(
                  child: Image.asset(
                    'Assets/owner_module/owner_homescreen_assets/subcription_vechile_image_3.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.directions_bus_rounded,
                      color: cyanBrand,
                      size: (26).sp,
                    ),
                  ),
                ),
              ),

              SizedBox(width: (12).w),

              // Title, Price & Pill
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Operator Plus',
                      style: GoogleFonts.poppins(
                        fontSize: (14).sp,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    SizedBox(height: (1).h),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '₹299 ',
                            style: GoogleFonts.poppins(
                              fontSize: (16).sp,
                              fontWeight: FontWeight.w800,
                              color: cyanBrand,
                            ),
                          ),
                          TextSpan(
                            text: '/ month',
                            style: GoogleFonts.poppins(
                              fontSize: (11).sp,
                              fontWeight: FontWeight.w500,
                              color: subText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: (4).h),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: (6).w,
                        vertical: (2).h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCCFBF1),
                        borderRadius: BorderRadius.circular((6).r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.directions_bus_rounded,
                            size: (10).sp,
                            color: const Color(0xFF0F766E),
                          ),
                          SizedBox(width: (3).w),
                          Flexible(
                            child: Text(
                              'List up to 15 vehicle',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: (9).sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF0F766E),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: (12).h),

          // Features List (6 items)
          _buildBulletItem('Manage 15 active listing'),
          _buildBulletItem('Booking requests'),
          _buildBulletItem('Slot management'),
          _buildBulletItem('Edit listings'),
          _buildBulletItem('Trip management'),
          _buildBulletItem('Priority support'),

          SizedBox(height: (14).h),

          // Action Button: "Upgrade Plan ->" / "Current Plan ->"
          GestureDetector(
            onTap: () => _onPlanAction('Operator Plus'),
            child: Container(
              height: (40).h,
              width: double.infinity,
              decoration: BoxDecoration(
                color: isCurrent ? const Color(0xFFCCFF00) : cyanBrand,
                borderRadius: BorderRadius.circular((20).r),
                boxShadow: [
                  BoxShadow(
                    color: (isCurrent
                            ? const Color(0xFF84CC16)
                            : cyanBrand)
                        .withValues(alpha: 0.3),
                    blurRadius: (6).r,
                    offset: Offset(0, (2).h),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isCurrent ? 'Current Plan' : 'Upgrade Plan',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w700,
                      color: isCurrent ? const Color(0xFF1E293B) : Colors.white,
                    ),
                  ),
                  SizedBox(width: (5).w),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: (13).sp,
                    color: isCurrent ? const Color(0xFF1E293B) : Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Single bullet item with lime-green checkmark icon
  Widget _buildBulletItem(String title) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: (3.5).h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset(
            'Assets/owner_module/owner_homescreen_assets/tick_icon_owner_1.png',
            width: (14).w,
            height: (14).w,
            errorBuilder: (context, error, stackTrace) => Container(
              width: (14).w,
              height: (14).w,
              decoration: const BoxDecoration(
                color: Color(0xFFD9F99D),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_rounded,
                size: (10).sp,
                color: const Color(0xFF15803D),
              ),
            ),
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF334155),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
