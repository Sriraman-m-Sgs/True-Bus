import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Displays honest Owner Subscription availability until backend plan/billing
/// APIs are provided.
class OwnerSubscriptionScreen extends StatelessWidget {
  const OwnerSubscriptionScreen({super.key});

  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color darkText = Color(0xFF1E2022);
  static const Color subText = Color(0xFF64748B);
  static const Color cardBorder = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final subscriptionProvider = context.watch<OwnerSubscriptionProvider>();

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
              padding: EdgeInsets.all((16).w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCurrentPlanBanner(subscriptionProvider),
                  SizedBox(height: (16).h),
                  Container(
                    key: const ValueKey('subscription_unavailable_card'),
                    width: double.infinity,
                    padding: EdgeInsets.all((18).w),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular((16).r),
                      border: Border.all(color: cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: (40).w,
                              height: (40).w,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE0F7FA),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.workspace_premium_outlined,
                                color: cyanBrand,
                                size: (22).sp,
                              ),
                            ),
                            SizedBox(width: (12).w),
                            Expanded(
                              child: Text(
                                'Subscription Plans Unavailable',
                                style: GoogleFonts.poppins(
                                  fontSize: (14.5).sp,
                                  fontWeight: FontWeight.w700,
                                  color: darkText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: (12).h),
                        Text(
                          'Official listing plans, pricing, vehicle slot limits, and payment activation are not configured yet on the backend.',
                          style: GoogleFonts.poppins(
                            fontSize: (12).sp,
                            color: subText,
                            height: 1.5,
                          ),
                        ),
                        SizedBox(height: (12).h),
                        Container(
                          key: const ValueKey('subscription_backend_pending_note'),
                          width: double.infinity,
                          padding: EdgeInsets.all((12).w),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular((10).r),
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
                                  subscriptionProvider.validitySummary,
                                  style: GoogleFonts.poppins(
                                    fontSize: (11).sp,
                                    color: subText,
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
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentPlanBanner(
    OwnerSubscriptionProvider subscriptionProvider,
  ) {
    return Container(
      constraints: BoxConstraints(minHeight: (116).h),
      padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (14).h),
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
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: (8).w,
                    vertical: (3).h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular((8).r),
                  ),
                  child: Text(
                    subscriptionProvider.statusLabel,
                    style: GoogleFonts.poppins(
                      fontSize: (9).sp,
                      fontWeight: FontWeight.w700,
                      color: darkText,
                    ),
                  ),
                ),
                SizedBox(height: (6).h),
                Text(
                  subscriptionProvider.currentPlan,
                  key: const ValueKey('subscription_current_plan_banner_title'),
                  style: GoogleFonts.poppins(
                    fontSize: (14.5).sp,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
                SizedBox(height: (4).h),
                Text(
                  subscriptionProvider.validitySummary,
                  style: GoogleFonts.poppins(
                    fontSize: (10.5).sp,
                    fontWeight: FontWeight.w500,
                    color: subText,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: (10).w),
          Image.asset(
            'Assets/owner_module/owner_homescreen_assets/owner_screen_banner_image_1.png',
            width: (96).w,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => Icon(
              Icons.directions_bus_rounded,
              size: (36).sp,
              color: cyanBrand,
            ),
          ),
        ],
      ),
    );
  }
}
