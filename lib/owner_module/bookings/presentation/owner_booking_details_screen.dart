import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/bookings/presentation/widgets/booking_cancellation_widgets.dart';
import 'package:true_travels/features/bookings/services/booking_api_service.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/widgets/booking_flow_chrome.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Owner Booking Details screen displaying backend booking data from APIs
/// `2522` / `2520` and integrating API `2523` (Accept / Decline) for Pending
/// requests.
class OwnerBookingDetailsScreen extends StatefulWidget {
  final String? tripPurpose;
  final String? bookingId;
  final OwnerBookingItem? initialBooking;
  final bool useRemoteApiDetail;

  const OwnerBookingDetailsScreen({
    super.key,
    this.tripPurpose,
    this.bookingId,
    this.initialBooking,
    this.useRemoteApiDetail = false,
  });

  @override
  State<OwnerBookingDetailsScreen> createState() =>
      _OwnerBookingDetailsScreenState();
}

class _OwnerBookingDetailsScreenState extends State<OwnerBookingDetailsScreen> {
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

  BookingDetailModel? _remoteBookingDetail;
  bool _isDetailLoading = false;
  String? _detailError;
  String? _decisionStatusOverride;
  String? _decisionStatusNameOverride;
  BookingCancellation? _decisionCancellationOverride;
  String? _decisionErrorMessage;

  @override
  void initState() {
    super.initState();
    final bid = _resolvedBookingId;
    if (widget.useRemoteApiDetail && bid.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadOwnerDetail());
    }
  }

  String get _resolvedBookingId {
    final direct = widget.bookingId?.trim() ?? '';
    if (direct.isNotEmpty) return direct;
    return widget.initialBooking?.id.trim() ?? '';
  }

  BookingDetailModel? get _activeDetail =>
      _remoteBookingDetail ?? widget.initialBooking?.toBookingDetailModel();

  BookingCancellation? get _effectiveCancellation =>
      _remoteBookingDetail?.cancellation ??
      _decisionCancellationOverride ??
      widget.initialBooking?.cancellation;

  Future<void> _loadOwnerDetail({bool silent = false}) async {
    final bid = _resolvedBookingId;
    if (!mounted || bid.isEmpty) return;
    if (!silent) {
      setState(() {
        _isDetailLoading = true;
        _detailError = null;
      });
    }
    try {
      final resp = await BookingApiService.fetchBookingDetails(bookingId: bid);
      if (!mounted) return;
      setState(() {
        _isDetailLoading = false;
        if (resp.isSuccess && resp.detail != null) {
          _remoteBookingDetail = resp.detail;
          _detailError = null;
        } else if (!silent && widget.initialBooking == null) {
          _detailError = resp.errorMsg.isNotEmpty
              ? resp.errorMsg
              : 'Booking not found';
        }
      });
    } on UnauthorizedApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isDetailLoading = false;
        if (!silent && widget.initialBooking == null) {
          _detailError = e.message;
        }
      });
    } on BookingApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isDetailLoading = false;
        if (!silent && widget.initialBooking == null) {
          _detailError = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDetailLoading = false;
        if (!silent && widget.initialBooking == null) {
          _detailError = 'Unable to load booking details right now.';
        }
      });
    }
  }

  String? _nonEmpty(String? raw) {
    final trimmed = raw?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  String? _readRawString(List<String> keys) {
    final raw = _activeDetail?.rawJson;
    if (raw == null) return null;
    final rawBus = raw['bus'];
    final busMap = rawBus is Map
        ? rawBus.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    for (final key in keys) {
      final top = _nonEmpty(raw[key]?.toString());
      if (top != null && top.toLowerCase() != 'null') return top;
      final busVal = _nonEmpty(busMap[key]?.toString());
      if (busVal != null && busVal.toLowerCase() != 'null') return busVal;
    }
    return null;
  }

  bool? _readTrustedVerificationFlag() {
    if (widget.initialBooking?.isBusVerified != null &&
        _remoteBookingDetail == null) {
      return widget.initialBooking!.isBusVerified;
    }
    final raw = _activeDetail?.rawJson;
    if (raw == null) return null;
    final rawBus = raw['bus'];
    final busMap = rawBus is Map
        ? rawBus.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};
    final dynamic flag = raw['is_verified'] ??
        raw['verified'] ??
        raw['doc_verified'] ??
        busMap['is_verified'] ??
        busMap['verified'] ??
        busMap['doc_verified'];
    if (flag == null) return null;
    if (flag is bool) return flag;
    if (flag is num) return flag == 1;
    final normalized = flag.toString().trim().toLowerCase();
    if (normalized == '1' || normalized == 'true' || normalized == 'verified') {
      return true;
    }
    if (normalized == '0' || normalized == 'false') {
      return false;
    }
    return null;
  }

  String get _effectiveStatusCode {
    final overrideCode = _decisionStatusOverride?.trim() ?? '';
    if (overrideCode.isNotEmpty) return overrideCode;
    final detail = _activeDetail;
    if (detail == null) return '';
    final rawCode = detail.bookingStatus.trim();
    if (rawCode.isNotEmpty &&
        const ['1', '2', '3', '4', '5', '6'].contains(rawCode)) {
      return rawCode;
    }
    switch (detail.resolvedBookingStatus.trim().toLowerCase()) {
      case 'pending':
      case 'requested':
        return '1';
      case 'accepted':
      case 'approved':
        return '2';
      case 'confirmed':
        return '3';
      case 'rejected':
      case 'declined':
        return '4';
      case 'cancelled':
      case 'canceled':
        return '5';
      case 'completed':
        return '6';
      default:
        return rawCode;
    }
  }

  String get _effectiveStatusLabel {
    if (_decisionStatusNameOverride != null &&
        _decisionStatusNameOverride!.trim().isNotEmpty) {
      return _decisionStatusNameOverride!.trim();
    }
    if (_decisionStatusOverride != null &&
        _decisionStatusOverride!.trim().isNotEmpty) {
      return normalizeBookingStatusLabel(
        statusCode: _decisionStatusOverride!,
        statusName: '',
      );
    }
    final detail = _activeDetail;
    if (detail == null) return '';
    final resolved = detail.resolvedBookingStatus.trim();
    return resolved.isNotEmpty ? resolved : 'Pending';
  }

  bool get _isPendingStatus {
    final detail = _activeDetail;
    if (detail == null) return false;
    return _effectiveStatusCode == '1';
  }

  String? get _effectiveVehicleSeats {
    final rawSeats = _readRawString([
      'seats',
      'total_seats',
      'seating_capacity',
      'seat_capacity',
    ]);
    if (rawSeats != null) {
      return rawSeats.toLowerCase().contains('seat')
          ? rawSeats
          : '$rawSeats Seats';
    }
    final initSeats = widget.initialBooking?.vehicleSeats;
    if (initSeats != null && initSeats > 0) {
      return '$initSeats Seats';
    }
    return null;
  }

  String? get _effectiveVehicleCategory =>
      _readRawString([
        'category_name',
        'bus_category_name',
        'vehicle_category',
        'category',
      ]) ??
      _nonEmpty(widget.initialBooking?.busCategory);

  String? get _effectiveAcType =>
      _readRawString(['ac_type_name', 'ac_type']) ??
      _nonEmpty(widget.initialBooking?.acTypeName);

  String? get _effectivePaymentMethod =>
      _readRawString(['payment_method', 'payment_mode', 'payment_type']) ??
      _nonEmpty(widget.initialBooking?.paymentMethod);

  String? get _effectiveApproxKm {
    final rawKm = _nonEmpty(_activeDetail?.approxKm);
    if (rawKm == null) return null;
    return rawKm.toLowerCase().contains('km') ? rawKm : '$rawKm km';
  }

  String? get _effectiveTripPurpose {
    final explicit = _nonEmpty(widget.tripPurpose);
    if (explicit != null) return explicit;
    final fromDetail = _nonEmpty(_activeDetail?.resolvedPurposeLabel);
    if (fromDetail != null) return fromDetail;
    if (_activeDetail == null) {
      try {
        return _nonEmpty(context.watch<BookingProvider>().selectedTripPurpose);
      } on ProviderNotFoundException {
        return null;
      }
    }
    return null;
  }

  Future<void> _submitDecision(
    String decision, {
    String? reason,
  }) async {
    final bid = _resolvedBookingId;
    if (bid.isEmpty) return;

    final provider = context.read<OwnerDashboardProvider>();
    if (provider.isSubmittingBookingDecision) return;

    setState(() {
      _decisionErrorMessage = null;
    });

    final outcome = await provider.submitOwnerBookingDecision(
      bookingId: bid,
      decision: decision,
      reason: reason,
    );

    if (!mounted) return;

    if (!outcome.success) {
      setState(() {
        _decisionErrorMessage = outcome.message;
      });
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            outcome.message,
            style: GoogleFonts.poppins(fontSize: (12).sp),
          ),
          backgroundColor: _dangerText,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final fallbackCode = decision == 'accept' ? '2' : '4';
    final fallbackLabel = decision == 'accept' ? 'Accepted' : 'Rejected';
    final respStatus = outcome.response?.status.trim() ?? '';
    final respName = outcome.response?.statusName.trim() ?? '';

    setState(() {
      _decisionErrorMessage = null;
      _decisionStatusOverride =
          respStatus.isNotEmpty ? respStatus : fallbackCode;
      _decisionStatusNameOverride = respName.isNotEmpty
          ? respName
          : normalizeBookingStatusLabel(
              statusCode: _decisionStatusOverride!,
              statusName: fallbackLabel,
            );
      if (outcome.response?.cancellation != null) {
        _decisionCancellationOverride = outcome.response!.cancellation;
      }
    });

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          outcome.message,
          style: GoogleFonts.poppins(fontSize: (12).sp),
        ),
        backgroundColor: BookingWebsiteTheme.completedText,
        behavior: SnackBarBehavior.floating,
      ),
    );

    await _loadOwnerDetail(silent: true);
  }

  Future<void> _handleDeclinePressed() async {
    final provider = context.read<OwnerDashboardProvider>();
    if (provider.isSubmittingBookingDecision) return;

    final detail = _activeDetail;
    final ref = detail?.displayBookingRef ?? _resolvedBookingId;
    final route = detail?.formattedRoute ?? '';
    final String referenceText = [
      if (ref.isNotEmpty) ref,
      if (route.isNotEmpty) route,
    ].join(' · ');

    final String? selectedReason = await showBookingReasonSelectionDialog(
      context: context,
      title: 'Decline Booking Request?',
      subtitle:
          'Please select a reason for declining this request before confirming.',
      reasons: BookingCancellationReasons.ownerDeclineReasons,
      submitButtonLabel: 'Confirm Decline',
      dismissButtonLabel: 'Keep Request',
      bookingReferenceText: referenceText.isEmpty ? null : referenceText,
      dialogKey: const ValueKey('owner_decline_confirm_dialog'),
      submitButtonKey: const ValueKey('owner_decline_confirm_button'),
      dismissButtonKey: const ValueKey('owner_decline_cancel_button'),
    );

    if (selectedReason != null &&
        selectedReason.trim().isNotEmpty &&
        mounted) {
      await _submitDecision('reject', reason: selectedReason);
    }
  }

  void _copyMobile(String mobile) {
    Clipboard.setData(ClipboardData(text: mobile));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Customer mobile copied to clipboard',
          style: GoogleFonts.poppins(fontSize: (12).sp),
        ),
        backgroundColor: BookingWebsiteTheme.darkTeal,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1400),
      ),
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
    final detail = _activeDetail;
    final Color canvasBg = BookingWebsiteTheme.scaffoldBg(context);
    final Color headingColor = _headingColor(context);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final isSubmitting =
        context.watch<OwnerDashboardProvider>().isSubmittingBookingDecision;

    return Scaffold(
      backgroundColor: canvasBg,
      appBar: AppBar(
        backgroundColor:
            isDark ? Theme.of(context).colorScheme.surface : Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: headingColor,
            size: (22).sp,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Booking Details',
          style: GoogleFonts.poppins(
            fontSize: (17).sp,
            fontWeight: FontWeight.w700,
            color: headingColor,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: _isDetailLoading && detail == null
            ? const Center(
                key: ValueKey('owner_booking_detail_loading'),
                child: CircularProgressIndicator(
                  color: BookingWebsiteTheme.tealAccent,
                ),
              )
            : (_detailError != null && detail == null)
                ? Center(
                    key: const ValueKey('owner_booking_detail_error'),
                    child: Padding(
                      padding: EdgeInsets.all((20).w),
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.all((20).w),
                        decoration: _cardDecoration(context),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: (40).sp,
                              color: _dangerText,
                            ),
                            SizedBox(height: (10).h),
                            Text(
                              _detailError!,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                fontSize: (13.5).sp,
                                fontWeight: FontWeight.w600,
                                color: headingColor,
                              ),
                            ),
                            if (_resolvedBookingId.isNotEmpty) ...[
                              SizedBox(height: (14).h),
                              ElevatedButton(
                                key: const ValueKey(
                                  'owner_booking_detail_retry_button',
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: BookingWebsiteTheme.limeCta,
                                  foregroundColor:
                                      BookingWebsiteTheme.darkTeal,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular((12).r),
                                  ),
                                ),
                                onPressed: _loadOwnerDetail,
                                child: Text(
                                  'Retry',
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  )
                : Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.symmetric(
                            horizontal: (16).w,
                            vertical: (14).h,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (detail == null)
                                _buildStandaloneFallbackBody(context)
                              else ...[
                                _buildHeaderBanner(context, detail),
                                if (_effectiveCancellation != null &&
                                    _effectiveCancellation!.hasAnyField) ...[
                                  SizedBox(height: (14).h),
                                  BookingCancellationInfoCard(
                                    key: const ValueKey(
                                      'owner_section_cancellation_info',
                                    ),
                                    bookingStatusLabel: _effectiveStatusLabel,
                                    cancellation: _effectiveCancellation!,
                                  ),
                                ],
                                if (_decisionErrorMessage != null &&
                                    _decisionErrorMessage!.isNotEmpty) ...[
                                  SizedBox(height: (12).h),
                                  _buildDecisionErrorBanner(
                                    _decisionErrorMessage!,
                                  ),
                                ],
                                SizedBox(height: (14).h),
                                _buildVehicleSummaryCard(context, detail),
                                if (detail.pickup.isNotEmpty ||
                                    detail.destination.isNotEmpty ||
                                    _effectiveApproxKm != null ||
                                    detail.pickupTime.isNotEmpty) ...[
                                  SizedBox(height: (14).h),
                                  _buildRouteBlueprintCard(context, detail),
                                ],
                                SizedBox(height: (14).h),
                                _buildTripInformationCard(context, detail),
                                if (detail.customerName.isNotEmpty ||
                                    detail.customerMobile.isNotEmpty ||
                                    detail.customerEmail.isNotEmpty ||
                                    detail.altName.isNotEmpty ||
                                    detail.altMobile.isNotEmpty ||
                                    detail.address.isNotEmpty) ...[
                                  SizedBox(height: (14).h),
                                  _buildTravellerDetailsCard(context, detail),
                                ],
                                if (detail.totalAmount.isNotEmpty ||
                                    detail.advanceAmount.isNotEmpty ||
                                    detail.balanceAmount.isNotEmpty ||
                                    detail.paymentStatus.isNotEmpty ||
                                    _effectivePaymentMethod != null) ...[
                                  SizedBox(height: (14).h),
                                  _buildPaymentSummaryCard(context, detail),
                                ],
                              ],
                              SizedBox(height: (16).h),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
      bottomNavigationBar: (detail != null && _isPendingStatus)
          ? _buildStickyBottomActionBar(context, isSubmitting)
          : null,
    );
  }

  /// Minimal fallback when navigated without a booking ID/model (for example,
  /// direct standalone inspection of [tripPurpose] context).
  Widget _buildStandaloneFallbackBody(BuildContext context) {
    final purpose = _effectiveTripPurpose ?? 'Not specified';
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((16).w),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            context,
            icon: Icons.event_note_rounded,
            title: 'Trip Information',
          ),
          SizedBox(height: (10).h),
          _buildInfoBox(context, 'Trip Purpose', purpose),
          SizedBox(height: (10).h),
          Text(
            'Open any request from Booking Requests to view full customer, route, vehicle, and payment details.',
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              color: BookingWebsiteTheme.mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDecisionErrorBanner(String message) {
    return Container(
      key: const ValueKey('owner_booking_decision_error'),
      width: double.infinity,
      padding: EdgeInsets.all((12).w),
      decoration: BoxDecoration(
        color: _dangerBg,
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(color: _dangerBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: _dangerText,
            size: (18).sp,
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                fontWeight: FontWeight.w600,
                color: _dangerText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderBanner(BuildContext context, BookingDetailModel detail) {
    final String ref = detail.displayBookingRef.isNotEmpty
        ? detail.displayBookingRef
        : _resolvedBookingId;

    return Container(
      key: const ValueKey('owner_booking_detail_live_card'),
      width: double.infinity,
      padding: EdgeInsets.all((16).w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [BookingWebsiteTheme.darkTeal, _darkTealEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular((18).r),
        boxShadow: [
          BoxShadow(
            color: BookingWebsiteTheme.darkTeal.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: (8).w,
              runSpacing: (6).h,
              children: [
                if (ref.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: (9).w,
                      vertical: (4).h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular((8).r),
                    ),
                    child: Text(
                      ref,
                      style: GoogleFonts.poppins(
                        fontSize: (12).sp,
                        fontWeight: FontWeight.w700,
                        color: BookingWebsiteTheme.limeCta,
                      ),
                    ),
                  ),
                _buildStatusBadge(_effectiveStatusCode, _effectiveStatusLabel),
              ],
            ),
          ),
          if (detail.formattedRoute.isNotEmpty) ...[
            SizedBox(height: (12).h),
            Text(
              detail.formattedRoute,
              style: GoogleFonts.poppins(
                fontSize: (16).sp,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
          if (detail.formattedTravelDates.isNotEmpty) ...[
            SizedBox(height: (4).h),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: (13).sp,
                  color: BookingWebsiteTheme.limeCta,
                ),
                SizedBox(width: (6).w),
                Expanded(
                  child: Text(
                    detail.formattedTravelDates,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Section A – Vehicle Summary
  Widget _buildVehicleSummaryCard(
    BuildContext context,
    BookingDetailModel detail,
  ) {
    final Color headingColor = _headingColor(context);
    final String? seatsText = _effectiveVehicleSeats;
    final String? category = _effectiveVehicleCategory;
    final String? acType = _effectiveAcType;
    final bool? isVerified = _readTrustedVerificationFlag();

    return Container(
      key: const ValueKey('owner_section_vehicle_summary'),
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            context,
            icon: Icons.directions_bus_rounded,
            title: 'Vehicle Summary',
          ),
          SizedBox(height: (12).h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: (96).w,
                height: (82).h,
                decoration: BoxDecoration(
                  color: _tileColor(context),
                  borderRadius: BorderRadius.circular((12).r),
                  border: Border.all(color: BookingWebsiteTheme.cardBorder),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular((11).r),
                  child: detail.busImage.isNotEmpty
                      ? CustomerVehicleModel.buildPhotoWidget(
                          detail.busImage,
                          fit: BoxFit.cover,
                          errorBuilder: () => Icon(
                            Icons.directions_bus_rounded,
                            color: BookingWebsiteTheme.tealAccent,
                            size: (32).sp,
                          ),
                        )
                      : Icon(
                          Icons.directions_bus_rounded,
                          color: BookingWebsiteTheme.tealAccent,
                          size: (32).sp,
                        ),
                ),
              ),
              SizedBox(width: (12).w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      detail.busName.isNotEmpty
                          ? detail.busName
                          : 'Vehicle Details',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (14.5).sp,
                        fontWeight: FontWeight.w700,
                        color: headingColor,
                      ),
                    ),
                    if (category != null || acType != null) ...[
                      SizedBox(height: (2).h),
                      Text(
                        [?category, ?acType].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (11.5).sp,
                          color: BookingWebsiteTheme.mutedText,
                        ),
                      ),
                    ],
                    if (detail.busNumber.isNotEmpty) ...[
                      SizedBox(height: (6).h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (8).w,
                          vertical: (3).h,
                        ),
                        decoration: BoxDecoration(
                          color: _tileColor(context),
                          borderRadius: BorderRadius.circular((6).r),
                          border:
                              Border.all(color: BookingWebsiteTheme.cardBorder),
                        ),
                        child: Text(
                          detail.busNumber,
                          style: GoogleFonts.poppins(
                            fontSize: (11).sp,
                            fontWeight: FontWeight.w700,
                            color: BookingWebsiteTheme.tealAccent,
                          ),
                        ),
                      ),
                    ],
                    if (seatsText != null) ...[
                      SizedBox(height: (5).h),
                      Row(
                        children: [
                          Icon(
                            Icons.airline_seat_recline_normal_rounded,
                            size: (14).sp,
                            color: BookingWebsiteTheme.tealAccent,
                          ),
                          SizedBox(width: (4).w),
                          Expanded(
                            child: Text(
                              seatsText,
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
                    if (isVerified == true) ...[
                      SizedBox(height: (5).h),
                      Row(
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            size: (14).sp,
                            color: BookingWebsiteTheme.completedText,
                          ),
                          SizedBox(width: (4).w),
                          Flexible(
                            child: Text(
                              'Verified Vehicle',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: (11).sp,
                                fontWeight: FontWeight.w700,
                                color: BookingWebsiteTheme.completedText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Section B – Route Blueprint
  Widget _buildRouteBlueprintCard(
    BuildContext context,
    BookingDetailModel detail,
  ) {
    final Color headingColor = _headingColor(context);
    final String? kmText = _effectiveApproxKm;

    return Container(
      key: const ValueKey('owner_section_route_blueprint'),
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildSectionHeader(
                  context,
                  icon: Icons.route_rounded,
                  title: 'Route Blueprint',
                ),
              ),
              if (detail.pickupTime.isNotEmpty)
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
                    detail.pickupTime,
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      fontWeight: FontWeight.w700,
                      color: BookingWebsiteTheme.tealAccent,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: (14).h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PICKUP',
                      style: GoogleFonts.poppins(
                        fontSize: (9.5).sp,
                        fontWeight: FontWeight.w700,
                        color: BookingWebsiteTheme.mutedText,
                        letterSpacing: 0.4,
                      ),
                    ),
                    SizedBox(height: (3).h),
                    Text(
                      detail.pickup.isNotEmpty ? detail.pickup : '-',
                      style: GoogleFonts.poppins(
                        fontSize: (13.5).sp,
                        fontWeight: FontWeight.w700,
                        color: headingColor,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    Container(
                      width: (32).w,
                      height: (32).w,
                      decoration: const BoxDecoration(
                        color: BookingWebsiteTheme.darkTeal,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: (16).sp,
                        color: BookingWebsiteTheme.limeCta,
                      ),
                    ),
                    if (kmText != null) ...[
                      SizedBox(height: (5).h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (8).w,
                          vertical: (2).h,
                        ),
                        decoration: BoxDecoration(
                          color: _tileColor(context),
                          borderRadius: BorderRadius.circular((8).r),
                          border:
                              Border.all(color: BookingWebsiteTheme.cardBorder),
                        ),
                        child: Text(
                          kmText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (10).sp,
                            fontWeight: FontWeight.w700,
                            color: BookingWebsiteTheme.tealAccent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'DESTINATION',
                      style: GoogleFonts.poppins(
                        fontSize: (9.5).sp,
                        fontWeight: FontWeight.w700,
                        color: BookingWebsiteTheme.mutedText,
                        letterSpacing: 0.4,
                      ),
                    ),
                    SizedBox(height: (3).h),
                    Text(
                      detail.destination.isNotEmpty ? detail.destination : '-',
                      textAlign: TextAlign.end,
                      style: GoogleFonts.poppins(
                        fontSize: (13.5).sp,
                        fontWeight: FontWeight.w700,
                        color: headingColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Section C – Trip Information
  Widget _buildTripInformationCard(
    BuildContext context,
    BookingDetailModel detail,
  ) {
    final String? seatsText = _effectiveVehicleSeats;
    final String? tripType = _nonEmpty(detail.resolvedTripTypeLabel);
    final String? purpose = _effectiveTripPurpose;
    final bool hasReturn =
        detail.returnDate.isNotEmpty && detail.returnDate != detail.departDate;

    final List<({String label, String value})> items = [
      if (detail.departDate.isNotEmpty)
        (label: 'Travel Date', value: detail.departDate),
      if (hasReturn) (label: 'Return Date', value: detail.returnDate),
      if (detail.pickupTime.isNotEmpty)
        (label: 'Pickup Time', value: detail.pickupTime),
      if (detail.passengers != null && detail.passengers! > 0)
        (label: 'Passenger Count', value: '${detail.passengers} Passengers'),
      if (seatsText != null) (label: 'Vehicle Capacity', value: seatsText),
      if (tripType != null) (label: 'Trip Type', value: tripType),
      if (purpose != null) (label: 'Trip Purpose', value: purpose),
    ];

    return Container(
      key: const ValueKey('owner_section_trip_information'),
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            context,
            icon: Icons.calendar_month_rounded,
            title: 'Trip Information',
          ),
          if (items.isNotEmpty) ...[
            SizedBox(height: (12).h),
            LayoutBuilder(
              builder: (context, constraints) {
                final bool singleColumn = constraints.maxWidth < 280;
                final double tileWidth = singleColumn
                    ? constraints.maxWidth
                    : (constraints.maxWidth - (10).w) / 2;
                return Wrap(
                  spacing: (10).w,
                  runSpacing: (10).h,
                  children: items
                      .map(
                        (entry) => SizedBox(
                          width: tileWidth,
                          child: _buildInfoBox(
                            context,
                            entry.label,
                            entry.value,
                          ),
                        ),
                      )
                      .toList(growable: false),
                );
              },
            ),
          ],
          if (detail.notes.isNotEmpty) ...[
            SizedBox(height: (10).h),
            _buildInfoBox(context, 'Customer Notes', detail.notes),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoBox(BuildContext context, String label, String value) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (8).h),
      decoration: BoxDecoration(
        color: _tileColor(context),
        borderRadius: BorderRadius.circular((10).r),
        border: Border.all(color: BookingWebsiteTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: (10).sp,
              fontWeight: FontWeight.w500,
              color: BookingWebsiteTheme.mutedText,
            ),
          ),
          SizedBox(height: (2).h),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              fontWeight: FontWeight.w700,
              color: _headingColor(context),
            ),
          ),
        ],
      ),
    );
  }

  /// Section D – Traveller Details
  Widget _buildTravellerDetailsCard(
    BuildContext context,
    BookingDetailModel detail,
  ) {
    final Color headingColor = _headingColor(context);
    final String cityPin = [
      if (detail.city.isNotEmpty) detail.city,
      if (detail.pincode.isNotEmpty) detail.pincode,
    ].join(' - ');
    final String altDetails = [
      if (detail.altName.isNotEmpty) detail.altName,
      if (detail.relationName.isNotEmpty) '(${detail.relationName})',
      if (detail.altMobile.isNotEmpty) detail.altMobile,
    ].join(' ');

    return Container(
      key: const ValueKey('owner_section_traveller_details'),
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            context,
            icon: Icons.person_outline_rounded,
            title: 'Traveller Details',
          ),
          SizedBox(height: (12).h),
          if (detail.customerName.isNotEmpty ||
              detail.customerMobile.isNotEmpty)
            Container(
              width: double.infinity,
              padding: EdgeInsets.all((12).w),
              decoration: BoxDecoration(
                color: _tileColor(context),
                borderRadius: BorderRadius.circular((12).r),
                border: Border.all(color: BookingWebsiteTheme.cardBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (detail.customerName.isNotEmpty)
                          Text(
                            detail.customerName,
                            style: GoogleFonts.poppins(
                              fontSize: (13.5).sp,
                              fontWeight: FontWeight.w700,
                              color: headingColor,
                            ),
                          ),
                        if (detail.customerMobile.isNotEmpty) ...[
                          SizedBox(height: (2).h),
                          Text(
                            detail.customerMobile,
                            style: GoogleFonts.poppins(
                              fontSize: (12).sp,
                              fontWeight: FontWeight.w600,
                              color: BookingWebsiteTheme.tealAccent,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (detail.customerMobile.isNotEmpty)
                    IconButton(
                      key: const ValueKey('owner_copy_customer_mobile'),
                      tooltip: 'Copy mobile',
                      onPressed: () => _copyMobile(detail.customerMobile),
                      icon: Icon(
                        Icons.copy_rounded,
                        size: (18).sp,
                        color: BookingWebsiteTheme.tealAccent,
                      ),
                    ),
                ],
              ),
            ),
          if (detail.customerEmail.isNotEmpty) ...[
            SizedBox(height: (8).h),
            _buildDetailLine(context, 'Email', detail.customerEmail),
          ],
          if (detail.address.isNotEmpty) ...[
            SizedBox(height: (8).h),
            _buildDetailLine(context, 'Boarding Address', detail.address),
          ],
          if (cityPin.isNotEmpty) ...[
            SizedBox(height: (8).h),
            _buildDetailLine(context, 'City & Pincode', cityPin),
          ],
          if (altDetails.isNotEmpty) ...[
            SizedBox(height: (8).h),
            _buildDetailLine(context, 'Alternate Contact', altDetails),
          ],
        ],
      ),
    );
  }

  /// Section E – Payment Summary (Backend Values Only)
  Widget _buildPaymentSummaryCard(
    BuildContext context,
    BookingDetailModel detail,
  ) {
    final String totalText = formatCurrencyAmount(detail.totalAmount);
    final String advanceText = formatCurrencyAmount(detail.advanceAmount);
    final String balanceText = formatCurrencyAmount(detail.balanceAmount);
    final String payStatus = detail.resolvedPaymentStatus;
    final String? payMethod = _effectivePaymentMethod;

    return Container(
      key: const ValueKey('owner_section_payment_summary'),
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildSectionHeader(
                  context,
                  icon: Icons.payments_outlined,
                  title: 'Payment Summary',
                ),
              ),
              if (payStatus.isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: (8).w,
                    vertical: (3).h,
                  ),
                  decoration: BoxDecoration(
                    color: payStatus.toLowerCase().contains('paid') &&
                            !payStatus.toLowerCase().contains('unpaid')
                        ? BookingWebsiteTheme.completedPillBg
                        : _amberBg,
                    borderRadius: BorderRadius.circular((10).r),
                    border: Border.all(
                      color: payStatus.toLowerCase().contains('paid') &&
                              !payStatus.toLowerCase().contains('unpaid')
                          ? BookingWebsiteTheme.completedPillBorder
                          : _amberBorder,
                    ),
                  ),
                  child: Text(
                    payStatus,
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      fontWeight: FontWeight.w700,
                      color: payStatus.toLowerCase().contains('paid') &&
                              !payStatus.toLowerCase().contains('unpaid')
                          ? BookingWebsiteTheme.completedText
                          : _amberText,
                    ),
                  ),
                ),
            ],
          ),
          if (totalText.isNotEmpty ||
              advanceText.isNotEmpty ||
              balanceText.isNotEmpty) ...[
            SizedBox(height: (12).h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all((14).w),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [BookingWebsiteTheme.darkTeal, _darkTealEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular((14).r),
              ),
              child: Column(
                children: [
                  if (totalText.isNotEmpty)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Total Booking Amount',
                            style: GoogleFonts.poppins(
                              fontSize: (12.5).sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                        SizedBox(width: (8).w),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              totalText,
                              style: GoogleFonts.poppins(
                                fontSize: (16).sp,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (advanceText.isNotEmpty || balanceText.isNotEmpty) ...[
                    SizedBox(height: (8).h),
                    Divider(
                      color: Colors.white.withValues(alpha: 0.16),
                      height: 1,
                    ),
                    SizedBox(height: (8).h),
                  ],
                  if (advanceText.isNotEmpty)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Advance Amount (20%)',
                            style: GoogleFonts.poppins(
                              fontSize: (12).sp,
                              fontWeight: FontWeight.w600,
                              color: BookingWebsiteTheme.limeCta,
                            ),
                          ),
                        ),
                        SizedBox(width: (8).w),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              advanceText,
                              style: GoogleFonts.poppins(
                                fontSize: (13.5).sp,
                                fontWeight: FontWeight.w700,
                                color: BookingWebsiteTheme.limeCta,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (balanceText.isNotEmpty) ...[
                    SizedBox(height: (6).h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Balance Amount (80%)',
                            style: GoogleFonts.poppins(
                              fontSize: (11.5).sp,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ),
                        SizedBox(width: (8).w),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              balanceText,
                              style: GoogleFonts.poppins(
                                fontSize: (12.5).sp,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (payMethod != null) ...[
            SizedBox(height: (10).h),
            _buildDetailLine(context, 'Payment Method', payMethod),
          ],
        ],
      ),
    );
  }

  /// Sticky Bottom Action Bar shown ONLY for Pending (1) bookings.
  Widget _buildStickyBottomActionBar(BuildContext context, bool isSubmitting) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      key: const ValueKey('owner_booking_sticky_actions'),
      decoration: BoxDecoration(
        color: isDark ? Theme.of(context).colorScheme.surface : Colors.white,
        border: const Border(
          top: BorderSide(color: BookingWebsiteTheme.cardBorder, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB((16).w, (10).h, (16).w, (12).h),
          child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              key: const ValueKey('owner_booking_decline_button'),
              style: OutlinedButton.styleFrom(
                backgroundColor: _dangerBg,
                foregroundColor: _dangerText,
                side: const BorderSide(color: _dangerBorder),
                padding: EdgeInsets.symmetric(vertical: (12).h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular((12).r),
                ),
              ),
              onPressed: isSubmitting ? null : _handleDeclinePressed,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Decline',
                  style: GoogleFonts.poppins(
                    fontSize: (13.5).sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: (12).w),
          Expanded(
            child: ElevatedButton(
              key: const ValueKey('owner_booking_accept_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: BookingWebsiteTheme.limeCta,
                foregroundColor: BookingWebsiteTheme.darkTeal,
                elevation: 0,
                padding: EdgeInsets.symmetric(vertical: (12).h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular((12).r),
                ),
              ),
              onPressed: isSubmitting ? null : () => _submitDecision('accept'),
              child: isSubmitting
                  ? SizedBox(
                      width: (18).w,
                      height: (18).w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: BookingWebsiteTheme.darkTeal,
                      ),
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Accept',
                        style: GoogleFonts.poppins(
                          fontSize: (13.5).sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    ),
    ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required IconData icon,
    required String title,
  }) {
    return Row(
      children: [
        Container(
          width: (30).w,
          height: (30).w,
          decoration: BoxDecoration(
            color: _tileColor(context),
            borderRadius: BorderRadius.circular((8).r),
            border: Border.all(color: BookingWebsiteTheme.cardBorder),
          ),
          child: Icon(
            icon,
            size: (16).sp,
            color: BookingWebsiteTheme.tealAccent,
          ),
        ),
        SizedBox(width: (8).w),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: (14).sp,
              fontWeight: FontWeight.w700,
              color: _headingColor(context),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailLine(BuildContext context, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          flex: 2,
          fit: FlexFit.tight,
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              color: BookingWebsiteTheme.mutedText,
            ),
          ),
        ),
        SizedBox(width: (10).w),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              fontWeight: FontWeight.w600,
              color: _headingColor(context),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String statusCode, String label) {
    late final Color bgColor;
    late final Color borderColor;
    late final Color textColor;

    switch (statusCode) {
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
      padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (4).h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular((20).r),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: (11).sp,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
