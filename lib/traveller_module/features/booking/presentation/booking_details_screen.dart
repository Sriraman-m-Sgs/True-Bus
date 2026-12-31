import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/bookings/presentation/widgets/booking_cancellation_widgets.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/widgets/booking_flow_chrome.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/presentation/my_enquiry_screen.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

class BookingDetailsScreen extends StatefulWidget {
  final String? bookingId;
  final String? bookingCode;
  final String? title;
  final String? busNumber;
  final String? imageAsset;
  final String? travelDate;
  final String? route;
  final String? seatCapacity;
  final String? seatsBooked;
  final String? bookingStatus;
  final String? vehicleFare;
  final String? taxesAndCharges;
  final String? totalPaid;
  final String? advanceAmount;
  final String? balanceAmount;
  final String? paymentStatus;
  final String? paymentMode;
  final String? transactionId;
  final String? tripPurpose;
  final String? tripType;
  final String? pickupTime;
  final String? customerName;
  final String? customerMobile;
  final String? customerEmail;
  final String? ownerName;
  final String? ownerMobile;
  final CustomerVehicleModel? vehicle;
  final BookingCancellation? cancellation;
  final double? rating;
  final bool showDefaultBillingFallback;
  final bool useRemoteApiDetail;
  final bool returnToMyBookingsOnBack;

  const BookingDetailsScreen({
    super.key,
    this.bookingId,
    this.bookingCode,
    this.title,
    this.busNumber,
    this.imageAsset,
    this.travelDate,
    this.route,
    this.seatCapacity,
    this.seatsBooked,
    this.bookingStatus,
    this.vehicleFare,
    this.taxesAndCharges,
    this.totalPaid,
    this.advanceAmount,
    this.balanceAmount,
    this.paymentStatus,
    this.paymentMode,
    this.transactionId,
    this.tripPurpose,
    this.tripType,
    this.pickupTime,
    this.customerName,
    this.customerMobile,
    this.customerEmail,
    this.ownerName,
    this.ownerMobile,
    this.vehicle,
    this.cancellation,
    this.rating,
    this.showDefaultBillingFallback = false,
    this.useRemoteApiDetail = false,
    this.returnToMyBookingsOnBack = false,
  });

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

enum _BookingStage {
  requested,
  accepted,
  confirmed,
  completed,
  cancelled,
  rejected,
}

class _BookingProgressInfo {
  final _BookingStage stage;
  final bool isAdvancePaid;
  final String statusLabel;

  const _BookingProgressInfo({
    required this.stage,
    required this.isAdvancePaid,
    required this.statusLabel,
  });

  bool get isPending => stage == _BookingStage.requested;
  bool get isAcceptedOnly => stage == _BookingStage.accepted;
  bool get isCancelled => stage == _BookingStage.cancelled;
  bool get isRejected => stage == _BookingStage.rejected;
  bool get isConfirmed => stage == _BookingStage.confirmed;
  bool get isCompleted => stage == _BookingStage.completed;

  bool get step1Done => true;
  bool get step2Done =>
      stage == _BookingStage.accepted ||
      stage == _BookingStage.confirmed ||
      stage == _BookingStage.completed;
  bool get step3Done =>
      stage == _BookingStage.confirmed ||
      stage == _BookingStage.completed ||
      (isAcceptedOnly && isAdvancePaid);

  bool get canCancel => isPending || isAcceptedOnly || isConfirmed;
  bool get canPayAdvance => isAcceptedOnly && !isAdvancePaid;
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  static const Color _darkTealEnd = Color(0xFF0B5A62);
  static const Color _dangerColor = Color(0xFFB91C1C);
  static const Color _dangerBg = Color(0xFFFEF2F2);
  static const Color _dangerBorder = Color(0xFFFECACA);
  static const Color _warningColor = Color(0xFFB45309);
  static const Color _warningBg = Color(0xFFFEF3C7);
  static const Color _warningBorder = Color(0xFFFDE68A);

  final GlobalKey _invoiceRepaintKey = GlobalKey();
  BookingDetailModel? _remoteDetail;
  bool _isRemoteLoading = false;
  String? _remoteError;
  String? _statusCodeOverride;
  String? _statusNameOverride;
  BookingCancellation? _cancellationOverride;
  String? _actionErrorMessage;
  bool _isNavigatingBack = false;

  @override
  void initState() {
    super.initState();
    if (widget.useRemoteApiDetail && _nonEmpty(widget.bookingId) != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fetchRemoteDetail());
    }
  }

  @override
  void didUpdateWidget(covariant BookingDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bookingId != widget.bookingId) {
      _remoteDetail = null;
      _remoteError = null;
      _statusCodeOverride = null;
      _statusNameOverride = null;
      _cancellationOverride = null;
      _actionErrorMessage = null;
      if (widget.useRemoteApiDetail && _nonEmpty(widget.bookingId) != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _fetchRemoteDetail());
      }
    }
  }

  Future<void> _fetchRemoteDetail() async {
    final id = _nonEmpty(widget.bookingId);
    if (!mounted || id == null) return;
    setState(() {
      _isRemoteLoading = true;
      _remoteError = null;
    });
    final provider = context.read<BookingProvider>();
    final BookingDetailModel? detail = await provider.loadBookingDetail(
      bookingId: id,
    );
    if (!mounted) return;
    setState(() {
      _isRemoteLoading = false;
      if (detail != null) {
        _remoteDetail = detail;
        _remoteError = null;
      } else {
        _remoteError = provider.bookingDetailError ?? 'Booking not found';
      }
    });
  }

  void _navigateBackToMyBookings() {
    if (_isNavigatingBack || !mounted) return;
    _isNavigatingBack = true;

    EnquiryProvider? enquiryProvider;
    try {
      enquiryProvider = context.read<EnquiryProvider>();
    } catch (_) {}

    TravellerHomeProvider? homeProvider;
    try {
      homeProvider = context.read<TravellerHomeProvider>();
    } catch (_) {}

    unawaited(enquiryProvider?.fetchMyBookings(forceRefresh: true));

    final navigator = Navigator.of(context);
    if (homeProvider != null && homeProvider.hasHomeHostMounted) {
      homeProvider.setNavIndex(1);
      navigator.popUntil((route) => route.isFirst);
      return;
    }

    if (enquiryProvider != null &&
        enquiryProvider.hasStandaloneMyBookingsMounted) {
      navigator.popUntil(
        (route) =>
            route.settings.name == MyEnquiryScreen.routeName || route.isFirst,
      );
      return;
    }

    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: MyEnquiryScreen.routeName),
        builder: (_) => const MyEnquiryScreen(),
      ),
      (route) => false,
    );
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$label copied to clipboard',
                style: GoogleFonts.poppins(fontSize: (12.5).sp),
              ),
            ),
          ],
        ),
        backgroundColor: BookingWebsiteTheme.darkTeal,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1400),
      ),
    );
  }

  Future<void> _handleDownloadInvoice() async {
    final bookingProvider = context.read<BookingProvider>();
    if (bookingProvider.isDownloadingInvoice) return;

    bookingProvider.setDownloadingInvoice(true);
    HapticFeedback.lightImpact();

    try {
      await Future<void>.delayed(const Duration(milliseconds: 120));

      final boundary = _invoiceRepaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;

      if (boundary == null) {
        throw Exception('Invoice view is not available');
      }

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);

      if (byteData == null) {
        throw Exception('Failed to encode invoice image');
      }

      final Uint8List pngBytes = byteData.buffer.asUint8List();
      final String safeRef = (_effectiveBookingRef ?? 'Summary')
          .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final String filename = 'TrueBus_Invoice_$safeRef.png';

      final List<String> savedLocations = [];

      // 1. Save to Photo Gallery (Pictures/TrueBus folder)
      try {
        final picturesDir = Directory('/storage/emulated/0/Pictures/TrueBus');
        if (!await picturesDir.exists()) {
          await picturesDir.create(recursive: true);
        }
        final file = File('${picturesDir.path}/$filename');
        await file.writeAsBytes(pngBytes);
        savedLocations.add(file.path);
      } catch (_) {}

      // 2. Save to DCIM / Camera gallery directory
      try {
        final dcimDir = Directory('/storage/emulated/0/DCIM/TrueBus');
        if (!await dcimDir.exists()) {
          await dcimDir.create(recursive: true);
        }
        final file = File('${dcimDir.path}/$filename');
        await file.writeAsBytes(pngBytes);
        savedLocations.add(file.path);
      } catch (_) {}

      // 3. Save to public Download directory
      try {
        final downloadDir = Directory('/storage/emulated/0/Download');
        if (await downloadDir.exists()) {
          final file = File('${downloadDir.path}/$filename');
          await file.writeAsBytes(pngBytes);
          savedLocations.add(file.path);
        }
      } catch (_) {}

      // 4. Fallback to system temp / local directory
      if (savedLocations.isEmpty) {
        try {
          final tempDir = Directory.systemTemp;
          final file = File('${tempDir.path}/$filename');
          await file.writeAsBytes(pngBytes);
          savedLocations.add(file.path);
        } catch (_) {}
      }

      final String primarySavedPath =
          savedLocations.isNotEmpty ? savedLocations.first : filename;

      if (!mounted) return;

      bookingProvider.setDownloadingInvoice(false);
      HapticFeedback.mediumImpact();

      _showDownloadSuccessSheet(pngBytes, primarySavedPath, filename);
    } catch (e) {
      if (!mounted) return;
      bookingProvider.setDownloadingInvoice(false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to download invoice: $e',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showDownloadSuccessSheet(
    Uint8List pngBytes,
    String filePath,
    String fileName,
  ) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color headingColor = isDark
        ? Theme.of(context).colorScheme.onSurface
        : BookingWebsiteTheme.darkTeal;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor:
          isDark ? Theme.of(context).colorScheme.surface : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular((24).r)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB((20).w, (20).h, (20).w, (16).h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: (50).w,
                  height: (50).w,
                  decoration: const BoxDecoration(
                    color: BookingWebsiteTheme.completedPillBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: BookingWebsiteTheme.completedText,
                      size: 32,
                    ),
                  ),
                ),
                SizedBox(height: (12).h),
                Text(
                  'Saved to Gallery & Downloads!',
                  style: GoogleFonts.poppins(
                    fontSize: (17).sp,
                    fontWeight: FontWeight.w700,
                    color: headingColor,
                  ),
                ),
                SizedBox(height: (4).h),
                Text(
                  'Invoice saved to your Photo Gallery (Pictures/TrueBus) and Downloads folder ($fileName).',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    color: BookingWebsiteTheme.mutedText,
                  ),
                ),
                SizedBox(height: (14).h),
                Container(
                  height: (180).h,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: BookingWebsiteTheme.tealSummaryTile,
                    borderRadius: BorderRadius.circular((12).r),
                    border:
                        Border.all(color: BookingWebsiteTheme.cardBorder),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular((12).r),
                    child: Image.memory(
                      pngBytes,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                SizedBox(height: (16).h),
                SizedBox(
                  width: double.infinity,
                  height: (46).h,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BookingWebsiteTheme.limeCta,
                      foregroundColor: BookingWebsiteTheme.darkTeal,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular((12).r),
                      ),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(
                      'Done',
                      style: GoogleFonts.poppins(
                        fontSize: (14).sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String? _nonEmpty(String? raw) {
    final trimmed = raw?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  String? _readRawString(List<String> keys) {
    final raw = _remoteDetail?.rawJson;
    if (raw == null) return null;
    final rawBus = raw['bus'];
    final busMap = rawBus is Map
        ? rawBus.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    for (final key in keys) {
      final topVal = _nonEmpty(raw[key]?.toString());
      if (topVal != null && topVal != 'null') return topVal;
      final busVal = _nonEmpty(busMap[key]?.toString());
      if (busVal != null && busVal != 'null') return busVal;
    }
    return null;
  }

  String? get _effectiveBookingId =>
      _nonEmpty(_remoteDetail?.bookingId) ?? _nonEmpty(widget.bookingId);

  String? get _effectiveBookingRef =>
      _nonEmpty(_remoteDetail?.displayBookingRef) ??
      _nonEmpty(widget.bookingCode) ??
      _nonEmpty(widget.bookingId);

  String get _effectiveTitle =>
      _nonEmpty(_remoteDetail?.busName) ??
      _nonEmpty(widget.title) ??
      'Booking Vehicle';

  String? get _effectiveBusNumber =>
      _nonEmpty(_remoteDetail?.busNumber) ??
      _nonEmpty(widget.busNumber) ??
      _nonEmpty(widget.vehicle?.regNumber);

  String? get _effectiveVehicleCategory =>
      _readRawString([
        'category_name',
        'bus_category_name',
        'vehicle_category',
        'category',
      ]) ??
      _nonEmpty(widget.vehicle?.category) ??
      _nonEmpty(widget.vehicle?.vehicleType);

  String? get _effectiveSeatCapacity =>
      (() {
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
        final vehicleSeats = widget.vehicle?.seatingCapacity;
        if (vehicleSeats != null && vehicleSeats > 0) {
          return '$vehicleSeats Seats';
        }
        return _nonEmpty(widget.seatCapacity);
      })();

  String? get _effectiveAcType =>
      _readRawString(['ac_type_name', 'ac_type']) ??
      _nonEmpty(widget.vehicle?.acFacilityType);

  String get _effectiveTravelDate =>
      _nonEmpty(_remoteDetail?.formattedTravelDates) ??
      _nonEmpty(widget.travelDate) ??
      'Not specified';

  String? get _effectiveDepartDate => _nonEmpty(_remoteDetail?.departDate);

  String? get _effectiveReturnDate => _nonEmpty(_remoteDetail?.returnDate);

  String? get _effectivePickup => _nonEmpty(_remoteDetail?.pickup);

  String? get _effectiveDestination => _nonEmpty(_remoteDetail?.destination);

  String get _effectiveRoute =>
      _nonEmpty(_remoteDetail?.formattedRoute) ??
      _nonEmpty(widget.route) ??
      'Route unavailable';

  String? get _effectivePickupTime =>
      _nonEmpty(_remoteDetail?.pickupTime) ?? _nonEmpty(widget.pickupTime);

  String? get _effectiveTripType =>
      _nonEmpty(_remoteDetail?.resolvedTripTypeLabel) ??
      _nonEmpty(widget.tripType);

  String? get _effectiveSeatsBooked =>
      (_remoteDetail?.passengers != null && _remoteDetail!.passengers! > 0)
          ? '${_remoteDetail!.passengers} Passengers'
          : _nonEmpty(widget.seatsBooked);

  String? get _effectiveApproxKm {
    final km = _nonEmpty(_remoteDetail?.approxKm);
    if (km == null) return null;
    return km.toLowerCase().contains('km') ? km : '$km km';
  }

  String? get _effectivePurpose =>
      _nonEmpty(_remoteDetail?.resolvedPurposeLabel) ??
      _nonEmpty(widget.tripPurpose);

  String? get _effectiveNotes => _nonEmpty(_remoteDetail?.notes);

  String get _effectiveBookingStatus =>
      _nonEmpty(_statusNameOverride) ??
      _nonEmpty(_remoteDetail?.resolvedBookingStatus) ??
      _nonEmpty(widget.bookingStatus) ??
      'Pending';

  String? get _effectiveTotalAmount =>
      _nonEmpty(formatCurrencyAmount(_remoteDetail?.totalAmount)) ??
      _nonEmpty(widget.totalPaid);

  String? get _effectiveAdvanceAmount =>
      _nonEmpty(formatCurrencyAmount(_remoteDetail?.advanceAmount)) ??
      _nonEmpty(widget.advanceAmount);

  String? get _effectiveBalanceAmount =>
      _nonEmpty(formatCurrencyAmount(_remoteDetail?.balanceAmount)) ??
      _nonEmpty(widget.balanceAmount);

  String? get _effectivePaymentStatus =>
      _nonEmpty(_remoteDetail?.resolvedPaymentStatus) ??
      _nonEmpty(widget.paymentStatus);

  String? get _effectivePaymentMode {
    final rawMethod = _readRawString([
          'payment_method_name',
          'payment_mode_name',
          'payment_method',
          'payment_mode',
          'payment_type',
        ]) ??
        _nonEmpty(widget.paymentMode);
    if (rawMethod == null) return null;
    return OwnerListingDropdownConfig.resolvePaymentMethodLabel(rawMethod) ??
        rawMethod;
  }

  String? get _effectiveTransactionId =>
      _readRawString(['transaction_id', 'txn_id', 'payment_ref']) ??
      _nonEmpty(widget.transactionId);

  BookingCancellation? get _effectiveCancellation =>
      _remoteDetail?.cancellation ??
      _cancellationOverride ??
      widget.cancellation;

  String? get _effectiveCustomerName =>
      _nonEmpty(_remoteDetail?.customerName) ?? _nonEmpty(widget.customerName);

  String? get _effectiveCustomerMobile =>
      _nonEmpty(_remoteDetail?.customerMobile) ??
      _nonEmpty(widget.customerMobile);

  String? get _effectiveCustomerEmail =>
      _nonEmpty(_remoteDetail?.customerEmail) ?? _nonEmpty(widget.customerEmail);

  String? get _effectiveAddress => _nonEmpty(_remoteDetail?.address);

  String? get _effectiveCityPincode {
    final city = _nonEmpty(_remoteDetail?.city);
    final pincode = _nonEmpty(_remoteDetail?.pincode);
    if (city != null && pincode != null) return '$city - $pincode';
    return city ?? pincode;
  }

  String? get _effectiveAltContact {
    final name = _nonEmpty(_remoteDetail?.altName);
    final mobile = _nonEmpty(_remoteDetail?.altMobile);
    final relation =
        _nonEmpty(_remoteDetail?.relationName) ?? _nonEmpty(_remoteDetail?.relation);
    final parts = <String>[
      ?name,
      if (relation != null) '($relation)',
      ?mobile,
    ];
    return parts.isEmpty ? null : parts.join(' ');
  }

  String? get _effectiveCompany => _nonEmpty(_remoteDetail?.company);

  String? get _effectiveGstin => _nonEmpty(_remoteDetail?.gstin);

  String? get _effectiveOwnerName =>
      _nonEmpty(_remoteDetail?.ownerName) ?? _nonEmpty(widget.ownerName);

  String? get _effectiveOwnerMobile =>
      _nonEmpty(_remoteDetail?.ownerMobile) ?? _nonEmpty(widget.ownerMobile);

  _BookingProgressInfo get _progressInfo {
    final statusCode =
        _nonEmpty(_statusCodeOverride) ??
        (_remoteDetail?.bookingStatus.trim() ?? '');
    final statusLabel = _effectiveBookingStatus;
    final statusLower = statusLabel.trim().toLowerCase();
    final payLower =
        (_remoteDetail?.paymentStatus ?? widget.paymentStatus ?? '')
            .trim()
            .toLowerCase();

    final bool isPaid = payLower == 'paid' ||
        payLower == 'advance_paid' ||
        payLower == 'advance paid' ||
        payLower == '20% paid' ||
        payLower == 'partial' ||
        payLower == 'completed' ||
        payLower == '1' ||
        payLower == '2';

    late final _BookingStage stage;
    if (statusLower.contains('cancel') ||
        (statusCode == '5' && !statusLower.contains('reject'))) {
      stage = _BookingStage.cancelled;
    } else if (statusLower.contains('reject') ||
        statusLower.contains('declin') ||
        statusCode == '4') {
      stage = _BookingStage.rejected;
    } else if (statusCode == '6' || statusLower == 'completed') {
      stage = _BookingStage.completed;
    } else if (statusCode == '3' || statusLower == 'confirmed') {
      stage = _BookingStage.confirmed;
    } else if (statusCode == '2' ||
        statusLower == 'accepted' ||
        statusLower == 'approved') {
      stage = isPaid ? _BookingStage.confirmed : _BookingStage.accepted;
    } else {
      stage = _BookingStage.requested;
    }

    return _BookingProgressInfo(
      stage: stage,
      isAdvancePaid: isPaid,
      statusLabel: statusLabel,
    );
  }

  bool get _hasFareDetails =>
      _nonEmpty(widget.vehicleFare) != null ||
      _nonEmpty(widget.taxesAndCharges) != null ||
      _effectiveTotalAmount != null ||
      _effectiveAdvanceAmount != null ||
      _effectiveBalanceAmount != null ||
      widget.showDefaultBillingFallback;

  bool get _hasPaymentDetails =>
      _effectivePaymentStatus != null ||
      _effectivePaymentMode != null ||
      _effectiveTransactionId != null ||
      widget.showDefaultBillingFallback;

  bool get _hasCustomerOrOperatorDetails =>
      _effectiveCustomerName != null ||
      _effectiveCustomerMobile != null ||
      _effectiveCustomerEmail != null ||
      _effectiveAddress != null ||
      _effectiveCityPincode != null ||
      _effectiveAltContact != null ||
      _effectiveCompany != null ||
      _effectiveGstin != null ||
      _effectiveOwnerName != null ||
      _effectiveOwnerMobile != null;

  BoxDecoration _surfaceCardDecoration(BuildContext context) {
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

  Color _headingColor(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.colorScheme.onSurface
        : BookingWebsiteTheme.darkTeal;
  }

  Color _tileBgColor(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5)
        : BookingWebsiteTheme.tealSummaryTile;
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final progress = _progressInfo;
    final Color canvasBg = BookingWebsiteTheme.scaffoldBg(context);
    final Color headingColor = _headingColor(context);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: !widget.returnToMyBookingsOnBack,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _navigateBackToMyBookings();
      },
      child: Scaffold(
      backgroundColor: canvasBg,
      appBar: AppBar(
        backgroundColor:
            isDark ? Theme.of(context).colorScheme.surface : Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leadingWidth: (46).w,
        titleSpacing: 0,
        leading: IconButton(
          key: const ValueKey('booking_details_back_button'),
          onPressed: () {
            if (widget.returnToMyBookingsOnBack) {
              _navigateBackToMyBookings();
            } else {
              Navigator.of(context).maybePop();
            }
          },
          icon: Icon(
            Icons.arrow_back,
            color: headingColor,
            size: (22).sp,
          ),
        ),
        title: Text(
          'Booking Details',
          style: GoogleFonts.poppins(
            color: headingColor,
            fontSize: (17).sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: _isRemoteLoading && _remoteDetail == null
            ? const Center(
                key: ValueKey('booking_detail_loading_indicator'),
                child: CircularProgressIndicator(
                  color: BookingWebsiteTheme.tealAccent,
                ),
              )
            : (_remoteError != null && _remoteDetail == null)
                ? Center(
                    key: const ValueKey('booking_detail_error_state'),
                    child: Padding(
                      padding: EdgeInsets.all((24).w),
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.all((20).w),
                        decoration: _surfaceCardDecoration(context),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: (44).sp,
                              color: _dangerColor,
                            ),
                            SizedBox(height: (10).h),
                            Text(
                              _remoteError!,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                fontSize: (14).sp,
                                fontWeight: FontWeight.w600,
                                color: headingColor,
                              ),
                            ),
                            SizedBox(height: (14).h),
                            ElevatedButton(
                              key: const ValueKey('booking_detail_retry_button'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: BookingWebsiteTheme.limeCta,
                                foregroundColor: BookingWebsiteTheme.darkTeal,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular((12).r),
                                ),
                              ),
                              onPressed: _fetchRemoteDetail,
                              child: Text(
                                'Retry',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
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
                            children: [
                              RepaintBoundary(
                                key: _invoiceRepaintKey,
                                child: Container(
                                  color: canvasBg,
                                  child: Column(
                                    children: [
                                      // A. Dark Teal Booking Header Card
                                      _buildBookingHeaderCard(
                                        context,
                                        progress,
                                      ),

                                      SizedBox(height: (14).h),

                                      // 4. Booking Progress Card
                                      _buildBookingProgressCard(
                                        context,
                                        progress,
                                      ),

                                      if (_effectiveCancellation != null &&
                                          _effectiveCancellation!.hasAnyField) ...[
                                        SizedBox(height: (14).h),
                                        BookingCancellationInfoCard(
                                          key: const ValueKey(
                                            'customer_section_cancellation_info',
                                          ),
                                          bookingStatusLabel:
                                              progress.statusLabel,
                                          cancellation: _effectiveCancellation!,
                                        ),
                                      ],

                                      SizedBox(height: (14).h),

                                      // B. Booking Information / Trip Details Card
                                      _buildTripDetailsCard(context, progress),

                                      SizedBox(height: (14).h),

                                      // C. Vehicle Details Card (clickable to VehicleDetailsScreen)
                                      _buildVehicleDetailsCard(context),

                                      if (_hasCustomerOrOperatorDetails) ...[
                                        SizedBox(height: (14).h),
                                        // D. Customer & Operator Details Card
                                        _buildCustomerAndOperatorCard(context),
                                      ],

                                      if (_hasFareDetails ||
                                          _hasPaymentDetails) ...[
                                        SizedBox(height: (14).h),
                                        // E. Fare & Payment Details Card
                                        _buildFareAndPaymentCard(
                                          context,
                                          progress,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              if (progress.canPayAdvance ||
                                  progress.canCancel) ...[
                                SizedBox(height: (14).h),
                                _buildCustomerActionsCard(context, progress),
                              ],
                              SizedBox(height: (16).h),
                            ],
                          ),
                        ),
                      ),
                      _buildDownloadInvoiceBar(context),
                    ],
                  ),
      ),
    ),
    );
  }

  /// A. Dark Teal Gradient Booking Header Card
  Widget _buildBookingHeaderCard(
    BuildContext context,
    _BookingProgressInfo progress,
  ) {
    final String resolvedImage = _nonEmpty(_remoteDetail?.busImage) ??
        widget.vehicle?.primaryPhoto ??
        widget.imageAsset ??
        'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg';
    final String refText = _effectiveBookingRef ?? 'Reference Pending';

    return Container(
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
          // Top bar: Booking reference + Copy | Status badge
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: (8).w,
              runSpacing: (6).h,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _copyToClipboard(refText, 'Booking ID'),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: (8).w,
                      vertical: (4).h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular((8).r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            refText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (12).sp,
                              fontWeight: FontWeight.w700,
                              color: BookingWebsiteTheme.limeCta,
                            ),
                          ),
                        ),
                        SizedBox(width: (5).w),
                        Icon(
                          Icons.copy_rounded,
                          size: (13).sp,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ],
                    ),
                  ),
                ),
                _buildStatusBadge(progress),
              ],
            ),
          ),
          SizedBox(height: (14).h),
          // Vehicle thumbnail + Vehicle name + Route + Dates
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: (68).w,
                height: (68).w,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular((12).r),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular((11).r),
                  child: CustomerVehicleModel.buildPhotoWidget(
                    resolvedImage,
                    fit: BoxFit.cover,
                    errorBuilder: () => Container(
                      color: Colors.white.withValues(alpha: 0.12),
                      child: Icon(
                        Icons.directions_bus_rounded,
                        color: Colors.white,
                        size: (28).sp,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: (12).w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _effectiveTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (16).sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.25,
                      ),
                    ),
                    SizedBox(height: (5).h),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: (2).h),
                          child: Icon(
                            Icons.route_rounded,
                            size: (14).sp,
                            color: BookingWebsiteTheme.limeCta,
                          ),
                        ),
                        SizedBox(width: (5).w),
                        Expanded(
                          child: Text(
                            _effectiveRoute,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (12.5).sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.94),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: (4).h),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: (13).sp,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                        SizedBox(width: (5).w),
                        Expanded(
                          child: Text(
                            _effectiveTravelDate,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (11.5).sp,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.85),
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
        ],
      ),
    );
  }

  Widget _buildStatusBadge(_BookingProgressInfo progress) {
    late final Color bgColor;
    late final Color borderColor;
    late final Color textColor;

    switch (progress.stage) {
      case _BookingStage.cancelled:
      case _BookingStage.rejected:
        bgColor = _dangerBg;
        borderColor = _dangerBorder;
        textColor = _dangerColor;
        break;
      case _BookingStage.confirmed:
      case _BookingStage.completed:
        bgColor = BookingWebsiteTheme.completedPillBg;
        borderColor = BookingWebsiteTheme.completedPillBorder;
        textColor = BookingWebsiteTheme.completedText;
        break;
      case _BookingStage.accepted:
        bgColor = const Color(0xFFE0F2FE);
        borderColor = const Color(0xFFBAE6FD);
        textColor = BookingWebsiteTheme.tealAccent;
        break;
      case _BookingStage.requested:
        bgColor = _warningBg;
        borderColor = _warningBorder;
        textColor = _warningColor;
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (4).h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular((20).r),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Text(
        progress.statusLabel,
        style: GoogleFonts.poppins(
          fontSize: (11).sp,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  /// 4. Booking Progress Section Card
  Widget _buildBookingProgressCard(
    BuildContext context,
    _BookingProgressInfo progress,
  ) {
    final Color headingColor = _headingColor(context);

    return Container(
      key: const ValueKey('booking_progress_card'),
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: _surfaceCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            context,
            icon: Icons.timeline_rounded,
            title: 'Booking Progress',
          ),
          SizedBox(height: (12).h),
          if (progress.isCancelled || progress.isRejected) ...[
            Container(
              key: const ValueKey('booking_progress_terminal_banner'),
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
                    progress.isCancelled
                        ? Icons.cancel_outlined
                        : Icons.block_rounded,
                    size: (18).sp,
                    color: _dangerColor,
                  ),
                  SizedBox(width: (8).w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          progress.isCancelled
                              ? 'Booking Cancelled'
                              : 'Booking Rejected',
                          style: GoogleFonts.poppins(
                            fontSize: (12.5).sp,
                            fontWeight: FontWeight.w700,
                            color: _dangerColor,
                          ),
                        ),
                        SizedBox(height: (2).h),
                        Text(
                          progress.isCancelled
                              ? 'This booking has been cancelled. Advance payment is not required.'
                              : 'The operator could not accept this trip request.',
                          style: GoogleFonts.poppins(
                            fontSize: (11).sp,
                            color: headingColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: (10).h),
          ],
          Row(
            children: [
              Expanded(
                child: _buildProgressPill(
                  context: context,
                  label: '1. Requested',
                  isActive: progress.isPending,
                  isCompleted: !progress.isPending &&
                      !progress.isCancelled &&
                      !progress.isRejected,
                  isMuted: progress.isCancelled || progress.isRejected,
                ),
              ),
              SizedBox(width: (6).w),
              Expanded(
                child: _buildProgressPill(
                  context: context,
                  label: '2. Accepted',
                  isActive: progress.isAcceptedOnly,
                  isCompleted: progress.isConfirmed || progress.isCompleted,
                  isMuted: progress.isPending ||
                      progress.isCancelled ||
                      progress.isRejected,
                ),
              ),
              SizedBox(width: (6).w),
              Expanded(
                child: _buildProgressPill(
                  context: context,
                  label: progress.isConfirmed || progress.isCompleted
                      ? '3. Confirmed'
                      : '3. 20% Paid',
                  isActive: false,
                  isCompleted: progress.step3Done,
                  isMuted: !progress.step3Done,
                ),
              ),
            ],
          ),
          if (progress.canPayAdvance) ...[
            SizedBox(height: (10).h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: (10).w,
                vertical: (8).h,
              ),
              decoration: BoxDecoration(
                color: BookingWebsiteTheme.tealSummaryTile,
                borderRadius: BorderRadius.circular((10).r),
                border: Border.all(color: BookingWebsiteTheme.cardBorder),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.payments_outlined,
                    size: (16).sp,
                    color: BookingWebsiteTheme.tealAccent,
                  ),
                  SizedBox(width: (8).w),
                  Expanded(
                    child: Text(
                      'Owner accepted your trip. Pay the 20% advance to confirm your booking.',
                      style: GoogleFonts.poppins(
                        fontSize: (11).sp,
                        fontWeight: FontWeight.w500,
                        color: headingColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressPill({
    required BuildContext context,
    required String label,
    required bool isActive,
    required bool isCompleted,
    required bool isMuted,
  }) {
    late final Color bgColor;
    late final Color borderColor;
    late final Color textColor;
    IconData? icon;

    if (isCompleted) {
      bgColor = BookingWebsiteTheme.completedPillBg;
      borderColor = BookingWebsiteTheme.completedPillBorder;
      textColor = BookingWebsiteTheme.completedText;
      icon = Icons.check_circle_rounded;
    } else if (isActive) {
      bgColor = BookingWebsiteTheme.limeCta;
      borderColor = BookingWebsiteTheme.limeCta;
      textColor = BookingWebsiteTheme.darkTeal;
      icon = Icons.radio_button_checked_rounded;
    } else {
      bgColor = isMuted ? _tileBgColor(context) : _tileBgColor(context);
      borderColor = BookingWebsiteTheme.cardBorder;
      textColor = BookingWebsiteTheme.mutedText;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: (6).w, vertical: (8).h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular((10).r),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: (12).sp, color: textColor),
              SizedBox(width: (4).w),
            ],
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: (11).sp,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// B. Trip Details / Booking Information Card
  Widget _buildTripDetailsCard(
    BuildContext context,
    _BookingProgressInfo progress,
  ) {
    final bool hasSeparateDates = _effectiveDepartDate != null &&
        _effectiveReturnDate != null &&
        _effectiveDepartDate != _effectiveReturnDate;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: _surfaceCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            context,
            icon: Icons.event_note_rounded,
            title: 'Booking information',
          ),
          SizedBox(height: (12).h),
          if (_effectiveTripType != null) ...[
            _buildInfoRow(
              context,
              label: 'Trip Type',
              value: _effectiveTripType!,
            ),
            SizedBox(height: (8).h),
          ],
          if (_effectivePickup != null) ...[
            _buildInfoRow(
              context,
              label: 'Pickup Location',
              value: _effectivePickup!,
            ),
            SizedBox(height: (8).h),
          ],
          if (_effectiveDestination != null) ...[
            _buildInfoRow(
              context,
              label: 'Destination',
              value: _effectiveDestination!,
            ),
            SizedBox(height: (8).h),
          ],
          _buildInfoRow(
            context,
            label: 'Route',
            value: _effectiveRoute,
            valueWeight: FontWeight.w700,
          ),
          SizedBox(height: (8).h),
          _buildInfoRow(
            context,
            label: 'Travel Date',
            value: _effectiveTravelDate,
          ),
          if (hasSeparateDates) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'Departure Date',
              value: _effectiveDepartDate!,
            ),
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'Return Date',
              value: _effectiveReturnDate!,
            ),
          ],
          if (_effectivePickupTime != null) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'Departure Time',
              value: _effectivePickupTime!,
            ),
          ],
          if (_effectiveSeatsBooked != null) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'Passengers',
              value: _effectiveSeatsBooked!,
            ),
          ],
          if (_effectiveApproxKm != null) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'Estimated Distance',
              value: _effectiveApproxKm!,
            ),
          ],
          if (_effectivePurpose != null) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'Trip Purpose',
              value: _effectivePurpose!,
            ),
          ],
          if (_effectiveNotes != null) ...[
            SizedBox(height: (10).h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all((10).w),
              decoration: BoxDecoration(
                color: _tileBgColor(context),
                borderRadius: BorderRadius.circular((10).r),
                border: Border.all(color: BookingWebsiteTheme.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Additional Requirements',
                    style: GoogleFonts.poppins(
                      fontSize: (11).sp,
                      fontWeight: FontWeight.w600,
                      color: BookingWebsiteTheme.mutedText,
                    ),
                  ),
                  SizedBox(height: (3).h),
                  Text(
                    _effectiveNotes!,
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w500,
                      color: _headingColor(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: (10).h),
          _buildInfoRow(
            context,
            label: 'Booking Status',
            valueWidget: _buildStatusBadge(progress),
          ),
        ],
      ),
    );
  }

  /// C. Vehicle Details Card (preserves clickable navigation to VehicleDetailsScreen)
  Widget _buildVehicleDetailsCard(BuildContext context) {
    final String resolvedImage = _nonEmpty(_remoteDetail?.busImage) ??
        widget.vehicle?.primaryPhoto ??
        widget.imageAsset ??
        'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg';
    final bool canOpenVehicleDetails =
        widget.vehicle != null || !widget.showDefaultBillingFallback;
    final Color headingColor = _headingColor(context);

    void openVehicleDetails() {
      if (!canOpenVehicleDetails) return;
      final CustomerVehicleModel? v = widget.vehicle;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => v != null
              ? VehicleDetailsScreen(
                  vehicle: v,
                  initialTitle: v.vehicleName.isNotEmpty
                      ? v.vehicleName
                      : _effectiveTitle,
                  initialRating: v.rating ?? widget.rating?.toStringAsFixed(1),
                  initialImage: v.primaryPhoto ?? resolvedImage,
                )
              : VehicleDetailsScreen(
                  initialTitle: _effectiveTitle,
                  initialRating: widget.rating?.toStringAsFixed(1),
                  initialImage: resolvedImage,
                ),
        ),
      );
    }

    return GestureDetector(
      key: const ValueKey('booking_details_vehicle_card'),
      behavior: HitTestBehavior.opaque,
      onTap: canOpenVehicleDetails ? openVehicleDetails : null,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all((14).w),
        decoration: _surfaceCardDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _buildSectionTitle(
                    context,
                    icon: Icons.directions_bus_rounded,
                    title: 'Vehicle Details',
                  ),
                ),
                if (canOpenVehicleDetails) ...[
                  SizedBox(width: (6).w),
                  Flexible(
                    flex: 2,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (8).w,
                          vertical: (4).h,
                        ),
                        decoration: BoxDecoration(
                          color: BookingWebsiteTheme.tealSummaryTile,
                          borderRadius: BorderRadius.circular((8).r),
                          border: Border.all(
                            color: BookingWebsiteTheme.cardBorder,
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View Vehicle',
                                style: GoogleFonts.poppins(
                                  fontSize: (10.5).sp,
                                  fontWeight: FontWeight.w600,
                                  color: BookingWebsiteTheme.tealAccent,
                                ),
                              ),
                              SizedBox(width: (2).w),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: (14).sp,
                                color: BookingWebsiteTheme.tealAccent,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            SizedBox(height: (12).h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: (100).w,
                  height: (84).h,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular((12).r),
                    border: Border.all(
                      color: BookingWebsiteTheme.cardBorder,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular((11).r),
                    child: CustomerVehicleModel.buildPhotoWidget(
                      resolvedImage,
                      fit: BoxFit.cover,
                      errorBuilder: () => Container(
                        color: _tileBgColor(context),
                        child: Icon(
                          Icons.directions_bus_rounded,
                          color: BookingWebsiteTheme.tealAccent,
                          size: (32).sp,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: (12).w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_effectiveVehicleCategory != null)
                        Text(
                          _effectiveVehicleCategory!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (13.5).sp,
                            fontWeight: FontWeight.w700,
                            color: headingColor,
                          ),
                        ),
                      if (_effectiveBusNumber != null) ...[
                        SizedBox(height: (3).h),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: (8).w,
                            vertical: (3).h,
                          ),
                          decoration: BoxDecoration(
                            color: _tileBgColor(context),
                            borderRadius: BorderRadius.circular((6).r),
                            border: Border.all(
                              color: BookingWebsiteTheme.cardBorder,
                            ),
                          ),
                          child: Text(
                            _effectiveBusNumber!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (11).sp,
                              fontWeight: FontWeight.w700,
                              color: BookingWebsiteTheme.tealAccent,
                            ),
                          ),
                        ),
                      ],
                      if (_effectiveSeatCapacity != null) ...[
                        SizedBox(height: (5).h),
                        Row(
                          children: [
                            Icon(
                              Icons.airline_seat_recline_normal_rounded,
                              size: (13.5).sp,
                              color: BookingWebsiteTheme.tealAccent,
                            ),
                            SizedBox(width: (5).w),
                            Expanded(
                              child: Text(
                                _effectiveSeatCapacity!,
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
                      if (_effectiveAcType != null) ...[
                        SizedBox(height: (4).h),
                        Row(
                          children: [
                            Icon(
                              Icons.ac_unit_rounded,
                              size: (13.5).sp,
                              color: BookingWebsiteTheme.tealAccent,
                            ),
                            SizedBox(width: (5).w),
                            Expanded(
                              child: Text(
                                _effectiveAcType!,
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
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// D. Customer & Operator Details Card
  Widget _buildCustomerAndOperatorCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: _surfaceCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            context,
            icon: Icons.person_outline_rounded,
            title: 'Customer & Operator Details',
          ),
          if (_effectiveCustomerName != null) ...[
            SizedBox(height: (12).h),
            _buildInfoRow(
              context,
              label: 'Customer Name',
              value: _effectiveCustomerName!,
            ),
          ],
          if (_effectiveCustomerMobile != null) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'Mobile Number',
              value: _effectiveCustomerMobile!,
            ),
          ],
          if (_effectiveCustomerEmail != null) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'Email',
              value: _effectiveCustomerEmail!,
            ),
          ],
          if (_effectiveAddress != null) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'Boarding Address',
              value: _effectiveAddress!,
              maxLines: 2,
            ),
          ],
          if (_effectiveCityPincode != null) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'City & Pincode',
              value: _effectiveCityPincode!,
            ),
          ],
          if (_effectiveAltContact != null) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'Alternate Contact',
              value: _effectiveAltContact!,
              maxLines: 2,
            ),
          ],
          if (_effectiveCompany != null) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'Company',
              value: _effectiveCompany!,
            ),
          ],
          if (_effectiveGstin != null) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'GSTIN',
              value: _effectiveGstin!,
            ),
          ],
          if (_effectiveOwnerName != null || _effectiveOwnerMobile != null) ...[
            SizedBox(height: (10).h),
            Divider(color: BookingWebsiteTheme.cardBorder, height: (12).h),
          ],
          if (_effectiveOwnerName != null) ...[
            SizedBox(height: (6).h),
            _buildInfoRow(
              context,
              label: 'Operator',
              value: _effectiveOwnerName!,
            ),
          ],
          if (_effectiveOwnerMobile != null) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'Operator Mobile',
              value: _effectiveOwnerMobile!,
            ),
          ],
        ],
      ),
    );
  }

  /// E. Fare & Payment Details Card
  Widget _buildFareAndPaymentCard(
    BuildContext context,
    _BookingProgressInfo progress,
  ) {
    final String? vehicleFare = _nonEmpty(widget.vehicleFare);
    final String? taxes = _nonEmpty(widget.taxesAndCharges);
    final String? advance = _effectiveAdvanceAmount;
    final String? balance = _effectiveBalanceAmount;
    final String? total = _effectiveTotalAmount;
    final String? paymentStatus = _effectivePaymentStatus;
    final String? paymentMode = _effectivePaymentMode;
    final String? transactionId = _effectiveTransactionId;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: _surfaceCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            context,
            icon: Icons.receipt_long_rounded,
            title: 'Fare & Payment Details',
          ),
          if (vehicleFare != null) ...[
            SizedBox(height: (12).h),
            _buildInfoRow(
              context,
              label: 'Vehicle Fare',
              value: vehicleFare,
              valueWeight: FontWeight.w700,
            ),
          ],
          if (taxes != null) ...[
            SizedBox(height: (8).h),
            _buildInfoRow(
              context,
              label: 'Taxes & Charges',
              value: taxes,
              valueWeight: FontWeight.w700,
            ),
          ],
          if (total != null) ...[
            SizedBox(height: (12).h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all((12).w),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [BookingWebsiteTheme.darkTeal, _darkTealEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular((12).r),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          advance != null ? 'Estimated Total' : 'Total Amount',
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
                            total,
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
                  if (advance != null || balance != null) ...[
                    SizedBox(height: (8).h),
                    Divider(
                      color: Colors.white.withValues(alpha: 0.16),
                      height: 1,
                    ),
                    SizedBox(height: (8).h),
                  ],
                  if (advance != null)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '20% Advance',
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
                              advance,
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
                  if (balance != null) ...[
                    SizedBox(height: (6).h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Remaining Balance (80%)',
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
                              balance,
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
          if (_hasPaymentDetails) ...[
            SizedBox(height: (12).h),
            if (paymentStatus != null)
              _buildInfoRow(
                context,
                label: 'Payment Status',
                valueWidget: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: (8).w,
                    vertical: (3).h,
                  ),
                  decoration: BoxDecoration(
                    color: progress.isAdvancePaid
                        ? BookingWebsiteTheme.completedPillBg
                        : _warningBg,
                    borderRadius: BorderRadius.circular((12).r),
                    border: Border.all(
                      color: progress.isAdvancePaid
                          ? BookingWebsiteTheme.completedPillBorder
                          : _warningBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        progress.isAdvancePaid
                            ? Icons.check_circle_rounded
                            : Icons.schedule_rounded,
                        size: (12).sp,
                        color: progress.isAdvancePaid
                            ? BookingWebsiteTheme.completedText
                            : _warningColor,
                      ),
                      SizedBox(width: (4).w),
                      Flexible(
                        child: Text(
                          paymentStatus,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (10.5).sp,
                            fontWeight: FontWeight.w700,
                            color: progress.isAdvancePaid
                                ? BookingWebsiteTheme.completedText
                                : _warningColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (paymentMode != null) ...[
              SizedBox(height: (8).h),
              _buildInfoRow(
                context,
                label: 'Payment Method',
                value: paymentMode,
              ),
            ],
            if (transactionId != null) ...[
              SizedBox(height: (8).h),
              _buildInfoRow(
                context,
                label: 'Transaction ID',
                valueWidget: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _copyToClipboard(
                    transactionId,
                    'Transaction ID',
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          transactionId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (12).sp,
                            fontWeight: FontWeight.w700,
                            color: _headingColor(context),
                          ),
                        ),
                      ),
                      SizedBox(width: (5).w),
                      Icon(
                        Icons.copy_rounded,
                        size: (14).sp,
                        color: BookingWebsiteTheme.tealAccent,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  /// Customer Actions Card (integrated with APIs 2524 & 2525)
  Widget _buildCustomerActionsCard(
    BuildContext context,
    _BookingProgressInfo progress,
  ) {
    final Color headingColor = _headingColor(context);
    final bookingProvider = context.watch<BookingProvider>();
    final bool isCancelling = bookingProvider.isCancellingBooking;
    final bool isPayingAdvance = bookingProvider.isPayingAdvance;
    final bool isBusy = isCancelling || isPayingAdvance;

    return Container(
      key: const ValueKey('booking_customer_actions_card'),
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: _surfaceCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            context,
            icon: Icons.touch_app_rounded,
            title: 'Booking Actions',
          ),
          if (_actionErrorMessage != null &&
              _actionErrorMessage!.isNotEmpty) ...[
            SizedBox(height: (10).h),
            Container(
              key: const ValueKey('booking_action_error_banner'),
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: (12).w,
                vertical: (9).h,
              ),
              decoration: BoxDecoration(
                color: _dangerBg,
                borderRadius: BorderRadius.circular((10).r),
                border: Border.all(color: _dangerBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: (16).sp,
                    color: _dangerColor,
                  ),
                  SizedBox(width: (8).w),
                  Expanded(
                    child: Text(
                      _actionErrorMessage!,
                      style: GoogleFonts.poppins(
                        fontSize: (11.5).sp,
                        fontWeight: FontWeight.w600,
                        color: _dangerColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: (10).h),
          if (progress.canPayAdvance) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const ValueKey('booking_detail_pay_advance_button'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: BookingWebsiteTheme.limeCta,
                  foregroundColor: BookingWebsiteTheme.darkTeal,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(
                    horizontal: (16).w,
                    vertical: (12).h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular((12).r),
                  ),
                ),
                onPressed: isBusy ? null : _showAdvancePaymentPreviewSheet,
                icon: isPayingAdvance
                    ? SizedBox(
                        key: const ValueKey('booking_pay_advance_loading'),
                        width: (16).w,
                        height: (16).w,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: BookingWebsiteTheme.darkTeal,
                        ),
                      )
                    : Icon(Icons.payment_rounded, size: (18).sp),
                label: Text(
                  isPayingAdvance
                      ? 'Processing Payment...'
                      : (_effectiveAdvanceAmount != null
                          ? 'Pay 20% Advance ($_effectiveAdvanceAmount)'
                          : 'Pay 20% Advance'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (13.5).sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (progress.canCancel) SizedBox(height: (10).h),
          ],
          if (progress.canCancel)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('booking_detail_cancel_button'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: _dangerBg,
                  foregroundColor: _dangerColor,
                  side: const BorderSide(color: _dangerBorder),
                  padding: EdgeInsets.symmetric(
                    horizontal: (16).w,
                    vertical: (12).h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular((12).r),
                  ),
                ),
                onPressed: isBusy ? null : _showCancelConfirmationDialog,
                icon: isCancelling
                    ? SizedBox(
                        key: const ValueKey('booking_cancel_loading'),
                        width: (16).w,
                        height: (16).w,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _dangerColor,
                        ),
                      )
                    : Icon(Icons.close_rounded, size: (17).sp),
                label: Text(
                  isCancelling ? 'Cancelling...' : 'Cancel Booking',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (13).sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          SizedBox(height: (8).h),
          Text(
            progress.canPayAdvance
                ? 'Review your 20% advance details above or cancel this booking before payment.'
                : (progress.isConfirmed
                    ? 'You can cancel this confirmed booking using our cancellation service.'
                    : 'You can cancel this booking request while waiting for operator approval.'),
            style: GoogleFonts.poppins(
              fontSize: (11).sp,
              color: headingColor.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshBookingsAfterMutation(String bookingId) async {
    final bookingProvider = context.read<BookingProvider>();
    final updatedDetail = await bookingProvider.loadBookingDetail(
      bookingId: bookingId,
    );
    if (!mounted) return;
    if (updatedDetail != null) {
      setState(() {
        _remoteDetail = updatedDetail;
        if (updatedDetail.resolvedBookingStatus.isNotEmpty) {
          _statusCodeOverride = null;
          _statusNameOverride = null;
        }
      });
    }

    try {
      final hasSession = await BookingProvider.hasAuthenticatedSession();
      if (!mounted || !hasSession) return;
      await Provider.of<EnquiryProvider>(
        context,
        listen: false,
      ).fetchMyBookings(forceRefresh: true);
    } on ProviderNotFoundException {
      // Optional in isolated widget test wrappers that omit EnquiryProvider.
    }
  }

  Future<void> _showCancelConfirmationDialog() async {
    final bookingProvider = context.read<BookingProvider>();
    if (bookingProvider.isCancellingBooking ||
        bookingProvider.isPayingAdvance) {
      return;
    }

    final String ref = _effectiveBookingRef ?? 'this booking';
    final String? selectedReason = await showBookingReasonSelectionDialog(
      context: context,
      title: 'Cancel Booking',
      subtitle: 'Please tell us why you want to cancel this booking.',
      reasons: BookingCancellationReasons.customerReasons,
      submitButtonLabel: 'Continue',
      dismissButtonLabel: 'Keep Booking',
      bookingReferenceText: '$ref · $_effectiveRoute',
      dialogKey: const ValueKey('cancel_booking_reason_dialog'),
      submitButtonKey: const ValueKey('cancel_reason_continue_button'),
      dismissButtonKey: const ValueKey('cancel_reason_dismiss_button'),
    );

    if (selectedReason == null ||
        selectedReason.trim().isEmpty ||
        !mounted) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final Color headingColor = _headingColor(ctx);
        return AlertDialog(
          key: const ValueKey('cancel_booking_confirm_dialog'),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular((16).r),
          ),
          title: Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: _dangerColor,
                size: (22).sp,
              ),
              SizedBox(width: (8).w),
              Expanded(
                child: Text(
                  'Cancel Booking?',
                  style: GoogleFonts.poppins(
                    fontSize: (16).sp,
                    fontWeight: FontWeight.w700,
                    color: headingColor,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Do you want to cancel booking $ref ($_effectiveRoute)? Once cancelled, this trip request will be closed.',
                style: GoogleFonts.poppins(
                  fontSize: (12.5).sp,
                  color: headingColor,
                ),
              ),
              SizedBox(height: (10).h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all((10).w),
                decoration: BoxDecoration(
                  color: _tileBgColor(ctx),
                  borderRadius: BorderRadius.circular((10).r),
                  border: Border.all(
                    color: BookingWebsiteTheme.cardBorder,
                  ),
                ),
                child: Text(
                  'Reason: $selectedReason',
                  style: GoogleFonts.poppins(
                    fontSize: (11.5).sp,
                    fontWeight: FontWeight.w600,
                    color: BookingWebsiteTheme.tealAccent,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              key: const ValueKey('keep_booking_button'),
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                'Keep Booking',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  color: BookingWebsiteTheme.tealAccent,
                ),
              ),
            ),
            ElevatedButton(
              key: const ValueKey('confirm_cancel_booking_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _dangerColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular((10).r),
                ),
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                'Cancel Booking',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final String? bookingId = _effectiveBookingId;
    if (bookingId == null) {
      setState(() {
        _actionErrorMessage = 'Invalid booking ID. Please try again.';
      });
      return;
    }

    setState(() {
      _actionErrorMessage = null;
    });

    final outcome = await bookingProvider.cancelCustomerBooking(
      bookingId: bookingId,
      reason: selectedReason,
    );
    if (!mounted) return;

    if (!outcome.success) {
      if (outcome.unauthorized) return;
      setState(() {
        _actionErrorMessage = outcome.message;
      });
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            outcome.message,
            style: GoogleFonts.poppins(fontSize: (12).sp),
          ),
          backgroundColor: _dangerColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final cancelResp = outcome.cancelResponse;
    setState(() {
      _actionErrorMessage = null;
      _statusCodeOverride =
          (cancelResp != null && cancelResp.status.isNotEmpty)
              ? cancelResp.status
              : '5';
      _statusNameOverride =
          (cancelResp != null && cancelResp.resolvedStatusLabel.isNotEmpty)
              ? cancelResp.resolvedStatusLabel
              : 'Cancelled';
      if (cancelResp?.cancellation != null) {
        _cancellationOverride = cancelResp!.cancellation;
      }
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          outcome.message,
          style: GoogleFonts.poppins(fontSize: (12).sp),
        ),
        backgroundColor: BookingWebsiteTheme.darkTeal,
        behavior: SnackBarBehavior.floating,
      ),
    );

    await _refreshBookingsAfterMutation(bookingId);
  }

  Future<void> _showAdvancePaymentPreviewSheet() async {
    final String advanceText =
        _effectiveAdvanceAmount ?? 'As per accepted booking';
    final String? totalText = _effectiveTotalAmount;
    final String? balanceText = _effectiveBalanceAmount;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bool isDark = Theme.of(ctx).brightness == Brightness.dark;
        final Color sheetBg =
            isDark ? Theme.of(ctx).colorScheme.surface : Colors.white;
        final Color headingColor = _headingColor(ctx);

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.88,
            ),
            child: Container(
              key: const ValueKey('advance_payment_sheet'),
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular((22).r),
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                (18).w,
                (12).h,
                (18).w,
                (14).h + MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: (40).w,
                      height: (4).h,
                      decoration: BoxDecoration(
                        color: BookingWebsiteTheme.cardBorder,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  SizedBox(height: (10).h),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pay 20% Advance',
                            style: GoogleFonts.poppins(
                              fontSize: (17).sp,
                              fontWeight: FontWeight.w700,
                              color: headingColor,
                            ),
                          ),
                          SizedBox(height: (2).h),
                          Text(
                            'Booking ${_effectiveBookingRef ?? ''} • $_effectiveRoute',
                            style: GoogleFonts.poppins(
                              fontSize: (12).sp,
                              color: BookingWebsiteTheme.mutedText,
                            ),
                          ),
                          SizedBox(height: (12).h),
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all((12).w),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  BookingWebsiteTheme.darkTeal,
                                  _darkTealEnd,
                                ],
                              ),
                              borderRadius: BorderRadius.circular((14).r),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        '20% Advance Payable',
                                        style: GoogleFonts.poppins(
                                          fontSize: (12.5).sp,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white
                                              .withValues(alpha: 0.9),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: (8).w),
                                    Text(
                                      advanceText,
                                      style: GoogleFonts.poppins(
                                        fontSize: (17).sp,
                                        fontWeight: FontWeight.w700,
                                        color: BookingWebsiteTheme.limeCta,
                                      ),
                                    ),
                                  ],
                                ),
                                if (totalText != null) ...[
                                  SizedBox(height: (6).h),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Estimated Total Fare',
                                        style: GoogleFonts.poppins(
                                          fontSize: (11).sp,
                                          color: Colors.white
                                              .withValues(alpha: 0.78),
                                        ),
                                      ),
                                      Text(
                                        totalText,
                                        style: GoogleFonts.poppins(
                                          fontSize: (12).sp,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (balanceText != null) ...[
                                  SizedBox(height: (6).h),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Remaining Balance',
                                        style: GoogleFonts.poppins(
                                          fontSize: (11).sp,
                                          color: Colors.white
                                              .withValues(alpha: 0.78),
                                        ),
                                      ),
                                      Text(
                                        balanceText,
                                        style: GoogleFonts.poppins(
                                          fontSize: (12).sp,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          SizedBox(height: (12).h),
                          Container(
                            key: const ValueKey('payment_unavailable_notice'),
                            width: double.infinity,
                            padding: EdgeInsets.all((12).w),
                            decoration: BoxDecoration(
                              color: _warningBg,
                              borderRadius: BorderRadius.circular((12).r),
                              border: Border.all(color: _warningBorder),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: (18).sp,
                                  color: _warningColor,
                                ),
                                SizedBox(width: (10).w),
                                Expanded(
                                  child: Text(
                                    'Online payment is currently unavailable. Please try again later.',
                                    style: GoogleFonts.poppins(
                                      fontSize: (12).sp,
                                      fontWeight: FontWeight.w600,
                                      color: _warningColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: (14).h),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      key: const ValueKey('close_advance_payment_sheet_button'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: headingColor,
                        side: const BorderSide(
                          color: BookingWebsiteTheme.cardBorder,
                        ),
                        padding: EdgeInsets.symmetric(vertical: (12).h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular((12).r),
                        ),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(
                        'Close',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700,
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

  Widget _buildSectionTitle(
    BuildContext context, {
    required IconData icon,
    required String title,
  }) {
    final Color headingColor = _headingColor(context);
    return Row(
      children: [
        Container(
          width: (30).w,
          height: (30).w,
          decoration: BoxDecoration(
            color: BookingWebsiteTheme.tealSummaryTile,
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
              color: headingColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(
    BuildContext context, {
    required String label,
    String? value,
    Widget? valueWidget,
    FontWeight valueWeight = FontWeight.w600,
    int maxLines = 1,
  }) {
    final Color headingColor = _headingColor(context);
    return Row(
      crossAxisAlignment: maxLines > 1
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Flexible(
          flex: 2,
          fit: FlexFit.tight,
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              fontWeight: FontWeight.w500,
              color: BookingWebsiteTheme.mutedText,
            ),
          ),
        ),
        SizedBox(width: (10).w),
        Expanded(
          flex: 3,
          child: Align(
            alignment: Alignment.centerRight,
            child: valueWidget ??
                Text(
                  value ?? '',
                  textAlign: TextAlign.end,
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: valueWeight,
                    color: headingColor,
                  ),
                ),
          ),
        ),
      ],
    );
  }

  Widget _buildDownloadInvoiceBar(BuildContext context) {
    final isDownloading =
        context.watch<BookingProvider>().isDownloadingInvoice;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (12).h),
      decoration: BoxDecoration(
        color: isDark ? Theme.of(context).colorScheme.surface : Colors.white,
        border: const Border(
          top: BorderSide(color: BookingWebsiteTheme.cardBorder, width: 1),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            backgroundColor:
                isDark ? Theme.of(context).colorScheme.surface : Colors.white,
            foregroundColor: BookingWebsiteTheme.darkTeal,
            side: const BorderSide(
              color: BookingWebsiteTheme.tealAccent,
              width: 1.4,
            ),
            padding: EdgeInsets.symmetric(vertical: (12).h, horizontal: (16).w),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular((14).r),
            ),
          ),
          onPressed: isDownloading ? null : _handleDownloadInvoice,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isDownloading)
                SizedBox(
                  width: (17).sp,
                  height: (17).sp,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      BookingWebsiteTheme.tealAccent,
                    ),
                  ),
                )
              else
                Icon(
                  Icons.download_rounded,
                  size: (18).sp,
                  color: BookingWebsiteTheme.tealAccent,
                ),
              SizedBox(width: (8).w),
              Flexible(
                child: Text(
                  isDownloading ? 'Downloading...' : 'Download Invoice',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (13.5).sp,
                    fontWeight: FontWeight.w700,
                    color: _headingColor(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
