import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/bookings/services/booking_api_service.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_booking_details_screen.dart';
import 'package:true_travels/owner_module/home/presentation/widgets/owner_bottom_navigation_bar.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/widgets/booking_flow_chrome.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Owner Booking Requests screen powered by API `2522` with status filter tabs
/// and responsive website-inspired request cards.
class OwnerBookingsScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final bool showBottomNav;
  final ValueChanged<int>? onTabTap;
  final VoidCallback? onAddTap;

  const OwnerBookingsScreen({
    super.key,
    this.onBack,
    this.showBottomNav = false,
    this.onTabTap,
    this.onAddTap,
  });

  @override
  State<OwnerBookingsScreen> createState() => _OwnerBookingsScreenState();
}

class _OwnerBookingsScreenState extends State<OwnerBookingsScreen> {
  static const Color _darkTealEnd = Color(0xFF0B5A62);
  static const Color _amberText = Color(0xFFB45309);
  static const Color _amberBg = Color(0xFFFEF3C7);
  static const Color _amberBorder = Color(0xFFFDE68A);
  static const Color _blueText = Color(0xFF0369A1);
  static const Color _blueBg = Color(0xFFE0F2FE);
  static const Color _blueBorder = Color(0xFFBAE6FD);
  static const Color _dangerText = Color(0xFFB91C1C);
  static const Color _dangerBg = Color(0xFFFEF2F2);
  static const Color _dangerBorder = Color(0xFFFECACA);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await context.read<OwnerDashboardProvider>().loadOwnerBookings();
      if (!mounted) return;
      if (!OwnerListingDropdownConfig.hasBookingStatusOptions) {
        final loaded =
            await BookingApiService.ensureBookingDropdownOptionsLoaded();
        if (mounted && loaded) {
          setState(() {});
        }
      }
    });
  }

  Future<void> _openBookingDetail(OwnerBookingItem booking) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => OwnerBookingDetailsScreen(
          bookingId: booking.id,
          initialBooking: booking,
          useRemoteApiDetail: true,
        ),
      ),
    );
    if (!mounted) return;
    await context.read<OwnerDashboardProvider>().loadOwnerBookings(
          forceRefresh: true,
        );
  }

  Color _headingColor(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.colorScheme.onSurface
        : BookingWebsiteTheme.darkTeal;
  }

  Color _tileColor(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)
        : BookingWebsiteTheme.tealSummaryTile;
  }

  BoxDecoration _cardDecoration(BuildContext context) {
    final theme = Theme.of(context);
    if (theme.brightness == Brightness.dark) {
      return BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.25),
        ),
      );
    }
    return BookingWebsiteTheme.cardDecoration();
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final provider = context.watch<OwnerDashboardProvider>();
    final bookings = provider.ownerBookings;
    final Color canvasBg = BookingWebsiteTheme.scaffoldBg(context);

    final Widget content = Material(
      color: canvasBg,
      child: Column(
        children: [
          _buildTopBar(context, provider),
          _buildFilterTabsBar(context, provider),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: ScreenUtil.maxContentWidth),
                child: RefreshIndicator(
                  key: const ValueKey('owner_bookings_refresh_indicator'),
                  color: BookingWebsiteTheme.tealAccent,
                  onRefresh: () =>
                      provider.loadOwnerBookings(forceRefresh: true),
                  child: _buildBodyContent(context, provider, bookings),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.showBottomNav) {
      return Scaffold(
        backgroundColor: canvasBg,
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: content,
        ),
        bottomNavigationBar: OwnerBottomNavigationBar(
          currentIndex: 1,
          onTap: (index) {
            if (index == 0) {
              if (widget.onBack != null) {
                widget.onBack!();
              } else if (Navigator.canPop(context)) {
                Navigator.of(context).pop();
              }
            } else if (widget.onTabTap != null) {
              widget.onTabTap!(index);
            }
          },
          onAddTap: widget.onAddTap ?? () {},
        ),
      );
    }

    return SafeArea(
      bottom: false,
      child: content,
    );
  }

  Widget _buildTopBar(BuildContext context, OwnerDashboardProvider provider) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color headingColor = _headingColor(context);

    return Container(
      padding: EdgeInsets.fromLTRB((6).w, (6).h, (12).w, (8).h),
      decoration: BoxDecoration(
        color: isDark ? Theme.of(context).colorScheme.surface : Colors.white,
        border: const Border(
          bottom: BorderSide(color: BookingWebsiteTheme.cardBorder, width: 1),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back_rounded,
              color: headingColor,
              size: (22).sp,
            ),
            onPressed: () {
              if (widget.onBack != null) {
                widget.onBack!();
              } else if (Navigator.canPop(context)) {
                Navigator.of(context).pop();
              }
            },
          ),
          SizedBox(width: (2).w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Booking Requests',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (17).sp,
                    fontWeight: FontWeight.w700,
                    color: headingColor,
                  ),
                ),
                Text(
                  '${provider.ownerBookingCounts.all} total · ${provider.ownerBookingCounts.pending} pending review',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (11).sp,
                    color: BookingWebsiteTheme.mutedText,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('owner_bookings_refresh_button'),
            tooltip: 'Refresh',
            onPressed: provider.isOwnerBookingsLoading
                ? null
                : () => provider.loadOwnerBookings(forceRefresh: true),
            icon: provider.isOwnerBookingsRefreshing
                ? SizedBox(
                    width: (18).w,
                    height: (18).w,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: BookingWebsiteTheme.tealAccent,
                    ),
                  )
                : Icon(
                    Icons.refresh_rounded,
                    color: BookingWebsiteTheme.tealAccent,
                    size: (22).sp,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabsBar(
    BuildContext context,
    OwnerDashboardProvider provider,
  ) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final filters = OwnerDashboardProvider.resolvedBookingStatusFilters;

    return Container(
      width: double.infinity,
      color: isDark ? Theme.of(context).colorScheme.surface : Colors.white,
      padding: EdgeInsets.only(top: (8).h, bottom: (10).h),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: (16).w),
        child: Row(
          children: [
            for (int index = 0; index < filters.length; index++) ...[
              if (index > 0) SizedBox(width: (8).w),
              Builder(
                builder: (context) {
                  final filter = filters[index];
                  final bool isSelected =
                      provider.selectedBookingStatusFilter == filter.code;
                  final int count = provider.countForStatusFilter(filter.code);

                  return GestureDetector(
                    key: ValueKey('owner_booking_filter_${filter.code}'),
                    onTap: () {
                      provider.loadOwnerBookings(
                        statusFilter: filter.code,
                        forceRefresh: true,
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: EdgeInsets.symmetric(
                        horizontal: (12).w,
                        vertical: (6).h,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? BookingWebsiteTheme.darkTeal
                            : _tileColor(context),
                        borderRadius: BorderRadius.circular((20).r),
                        border: Border.all(
                          color: isSelected
                              ? BookingWebsiteTheme.darkTeal
                              : BookingWebsiteTheme.cardBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            filter.label,
                            style: GoogleFonts.poppins(
                              fontSize: (12).sp,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : _headingColor(context),
                            ),
                          ),
                          SizedBox(width: (6).w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: (6).w,
                              vertical: (1).h,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? BookingWebsiteTheme.limeCta
                                  : Colors.white,
                              borderRadius: BorderRadius.circular((10).r),
                            ),
                            child: Text(
                              '$count',
                              style: GoogleFonts.poppins(
                                fontSize: (10.5).sp,
                                fontWeight: FontWeight.w700,
                                color: BookingWebsiteTheme.darkTeal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBodyContent(
    BuildContext context,
    OwnerDashboardProvider provider,
    List<OwnerBookingItem> bookings,
  ) {
    final double bottomSpacer = widget.showBottomNav ? (100).h : (24).h;

    if (provider.isOwnerBookingsLoading && bookings.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all((24).w),
        children: [
          SizedBox(height: (110).h),
          const Center(
            key: ValueKey('owner_bookings_loading'),
            child: CircularProgressIndicator(
              color: BookingWebsiteTheme.tealAccent,
            ),
          ),
        ],
      );
    }

    if (provider.ownerBookingsError != null && bookings.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB((16).w, (32).h, (16).w, bottomSpacer),
        children: [
          Container(
            key: const ValueKey('owner_bookings_error'),
            padding: EdgeInsets.all((20).w),
            decoration: _cardDecoration(context),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: (40).sp,
                  color: _dangerText,
                ),
                SizedBox(height: (10).h),
                Text(
                  provider.ownerBookingsError!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (13.5).sp,
                    fontWeight: FontWeight.w600,
                    color: _headingColor(context),
                  ),
                ),
                SizedBox(height: (14).h),
                ElevatedButton(
                  key: const ValueKey('owner_bookings_retry_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BookingWebsiteTheme.limeCta,
                    foregroundColor: BookingWebsiteTheme.darkTeal,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular((12).r),
                    ),
                  ),
                  onPressed: () =>
                      provider.loadOwnerBookings(forceRefresh: true),
                  child: Text(
                    'Retry',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (bookings.isEmpty) {
      final selectedLabel = OwnerDashboardProvider.bookingStatusFilters
          .firstWhere(
            (e) => e.code == provider.selectedBookingStatusFilter,
            orElse: () => (code: '0', label: 'All'),
          )
          .label;
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB((16).w, (32).h, (16).w, bottomSpacer),
        children: [
          Container(
            key: const ValueKey('owner_bookings_empty'),
            padding: EdgeInsets.all((24).w),
            decoration: _cardDecoration(context),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: (56).w,
                  height: (56).w,
                  decoration: BoxDecoration(
                    color: _tileColor(context),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.event_note_outlined,
                    size: (28).sp,
                    color: BookingWebsiteTheme.tealAccent,
                  ),
                ),
                SizedBox(height: (12).h),
                Text(
                  provider.selectedBookingStatusFilter == '0'
                      ? 'No booking requests yet'
                      : 'No $selectedLabel booking requests',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (15).sp,
                    fontWeight: FontWeight.w700,
                    color: _headingColor(context),
                  ),
                ),
                SizedBox(height: (6).h),
                Text(
                  'New customer booking requests for your listed fleet will appear here.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    color: BookingWebsiteTheme.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB((16).w, (14).h, (16).w, bottomSpacer),
      itemCount: bookings.length +
          (provider.ownerBookingsError != null ? 1 : 0),
      separatorBuilder: (_, _) => SizedBox(height: (12).h),
      itemBuilder: (context, index) {
        if (provider.ownerBookingsError != null && index == 0) {
          return Container(
            padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
            decoration: BoxDecoration(
              color: _dangerBg,
              borderRadius: BorderRadius.circular((12).r),
              border: Border.all(color: _dangerBorder),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline_rounded, size: (16).sp, color: _dangerText),
                SizedBox(width: (8).w),
                Expanded(
                  child: Text(
                    provider.ownerBookingsError!,
                    style: GoogleFonts.poppins(
                      fontSize: (11.5).sp,
                      color: _dangerText,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        final itemIndex =
            provider.ownerBookingsError != null ? index - 1 : index;
        return _buildBookingRequestCard(context, bookings[itemIndex]);
      },
    );
  }

  Widget _buildBookingRequestCard(
    BuildContext context,
    OwnerBookingItem item,
  ) {
    final Color headingColor = _headingColor(context);
    final String totalText = formatCurrencyAmount(item.totalAmount);
    final String advanceText = formatCurrencyAmount(item.advanceAmount);
    final String passengerText = (item.passengers != null && item.passengers! > 0)
        ? '${item.passengers} passengers'
        : '';
    final String kmText = item.approxKm.trim().isNotEmpty
        ? (item.approxKm.toLowerCase().contains('km')
            ? item.approxKm.trim()
            : '${item.approxKm.trim()} km')
        : '';
    final String paxKmLine = [
      if (passengerText.isNotEmpty) passengerText,
      if (kmText.isNotEmpty) kmText,
    ].join(' · ');

    return InkWell(
      key: ValueKey('owner_booking_card_${item.id}'),
      borderRadius: BorderRadius.circular(16),
      onTap: () => _openBookingDetail(item),
      child: Container(
        padding: EdgeInsets.all((14).w),
        decoration: _cardDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Booking Reference & Status Badge
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: (8).w,
              runSpacing: (6).h,
              children: [
                if (item.displayBookingRef.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: (8).w,
                      vertical: (3).h,
                    ),
                    decoration: BoxDecoration(
                      color: _tileColor(context),
                      borderRadius: BorderRadius.circular((8).r),
                      border: Border.all(color: BookingWebsiteTheme.cardBorder),
                    ),
                    child: Text(
                      item.displayBookingRef,
                      style: GoogleFonts.poppins(
                        fontSize: (11.5).sp,
                        fontWeight: FontWeight.w700,
                        color: BookingWebsiteTheme.tealAccent,
                      ),
                    ),
                  ),
                _buildStatusBadge(item),
              ],
            ),

            if (item.formattedRoute.isNotEmpty) ...[
              SizedBox(height: (10).h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: (2).h),
                    child: Icon(
                      Icons.route_rounded,
                      size: (16).sp,
                      color: BookingWebsiteTheme.tealAccent,
                    ),
                  ),
                  SizedBox(width: (6).w),
                  Expanded(
                    child: Text(
                      item.formattedRoute,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (14.5).sp,
                        fontWeight: FontWeight.w700,
                        color: headingColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            SizedBox(height: (10).h),

            // Vehicle Thumbnail + Vehicle Name & Registration
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: (54).w,
                  height: (46).h,
                  decoration: BoxDecoration(
                    color: _tileColor(context),
                    borderRadius: BorderRadius.circular((10).r),
                    border: Border.all(color: BookingWebsiteTheme.cardBorder),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular((9).r),
                    child: item.busPhotoUrl.isNotEmpty
                        ? CustomerVehicleModel.buildPhotoWidget(
                            item.busPhotoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: () => Icon(
                              Icons.directions_bus_rounded,
                              color: BookingWebsiteTheme.tealAccent,
                              size: (24).sp,
                            ),
                          )
                        : Icon(
                            Icons.directions_bus_rounded,
                            color: BookingWebsiteTheme.tealAccent,
                            size: (24).sp,
                          ),
                  ),
                ),
                SizedBox(width: (10).w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.busName.isNotEmpty ? item.busName : 'Listed Vehicle',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (13).sp,
                          fontWeight: FontWeight.w700,
                          color: headingColor,
                        ),
                      ),
                      if (item.busNumber.isNotEmpty)
                        Text(
                          item.busNumber,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (11).sp,
                            fontWeight: FontWeight.w600,
                            color: BookingWebsiteTheme.tealAccent,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),

            SizedBox(height: (10).h),

            // Customer & Trip Info Box
            Container(
              width: double.infinity,
              padding: EdgeInsets.all((10).w),
              decoration: BoxDecoration(
                color: _tileColor(context),
                borderRadius: BorderRadius.circular((12).r),
                border: Border.all(color: BookingWebsiteTheme.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.customerName.isNotEmpty ||
                      item.customerMobile.isNotEmpty)
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: (14).sp,
                          color: BookingWebsiteTheme.tealAccent,
                        ),
                        SizedBox(width: (6).w),
                        Expanded(
                          child: Text(
                            [
                              if (item.customerName.isNotEmpty)
                                item.customerName,
                              if (item.customerMobile.isNotEmpty)
                                item.customerMobile,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (11.5).sp,
                              fontWeight: FontWeight.w600,
                              color: headingColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (item.formattedDateRange.isNotEmpty) ...[
                    if (item.customerName.isNotEmpty ||
                        item.customerMobile.isNotEmpty)
                      SizedBox(height: (5).h),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: (13).sp,
                          color: BookingWebsiteTheme.tealAccent,
                        ),
                        SizedBox(width: (6).w),
                        Expanded(
                          child: Text(
                            item.formattedDateRange,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (11.5).sp,
                              color: BookingWebsiteTheme.mutedText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (paxKmLine.isNotEmpty) ...[
                    SizedBox(height: (5).h),
                    Row(
                      children: [
                        Icon(
                          Icons.groups_outlined,
                          size: (14).sp,
                          color: BookingWebsiteTheme.tealAccent,
                        ),
                        SizedBox(width: (6).w),
                        Expanded(
                          child: Text(
                            paxKmLine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (11.5).sp,
                              color: BookingWebsiteTheme.mutedText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            if (totalText.isNotEmpty || advanceText.isNotEmpty) ...[
              SizedBox(height: (10).h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: (12).w,
                  vertical: (10).h,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [BookingWebsiteTheme.darkTeal, _darkTealEnd],
                  ),
                  borderRadius: BorderRadius.circular((12).r),
                ),
                child: Row(
                  children: [
                    if (totalText.isNotEmpty)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Fare',
                              style: GoogleFonts.poppins(
                                fontSize: (10).sp,
                                color: Colors.white.withValues(alpha: 0.78),
                              ),
                            ),
                            Text(
                              totalText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: (14).sp,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (advanceText.isNotEmpty)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '20% Advance',
                              style: GoogleFonts.poppins(
                                fontSize: (10).sp,
                                color: Colors.white.withValues(alpha: 0.78),
                              ),
                            ),
                            Text(
                              advanceText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: (14).sp,
                                fontWeight: FontWeight.w700,
                                color: BookingWebsiteTheme.limeCta,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: (14).sp,
                      color: BookingWebsiteTheme.limeCta,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(OwnerBookingItem item) {
    final code = item.resolvedStatusCode;
    late final Color bgColor;
    late final Color borderColor;
    late final Color textColor;

    switch (code) {
      case '1':
        bgColor = _amberBg;
        borderColor = _amberBorder;
        textColor = _amberText;
        break;
      case '2':
        bgColor = _blueBg;
        borderColor = _blueBorder;
        textColor = _blueText;
        break;
      case '3':
      case '6':
        bgColor = BookingWebsiteTheme.completedPillBg;
        borderColor = BookingWebsiteTheme.completedPillBorder;
        textColor = BookingWebsiteTheme.completedText;
        break;
      case '4':
      case '5':
        bgColor = _dangerBg;
        borderColor = _dangerBorder;
        textColor = _dangerText;
        break;
      default:
        bgColor = BookingWebsiteTheme.tealSummaryTile;
        borderColor = BookingWebsiteTheme.cardBorder;
        textColor = BookingWebsiteTheme.tealAccent;
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (3).h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular((20).r),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        item.resolvedStatusLabel.isNotEmpty
            ? item.resolvedStatusLabel
            : 'Pending',
        style: GoogleFonts.poppins(
          fontSize: (10.5).sp,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
