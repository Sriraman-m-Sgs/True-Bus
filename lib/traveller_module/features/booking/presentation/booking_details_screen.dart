import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/utils/screen_util.dart';

class BookingDetailsScreen extends StatefulWidget {
  final String? bookingId;
  final String? title;
  final String? imageAsset;
  final String? travelDate;
  final String? route;
  final String? seatCapacity;
  final String? seatsBooked;
  final String? bookingStatus;
  final String? vehicleFare;
  final String? taxesAndCharges;
  final String? totalPaid;
  final String? paymentStatus;
  final String? paymentMode;
  final String? transactionId;
  final String? tripPurpose;
  final CustomerVehicleModel? vehicle;
  final double? rating;
  final bool showDefaultBillingFallback;

  const BookingDetailsScreen({
    super.key,
    this.bookingId = 'TTB426873',
    this.title = 'Tourist Bus',
    this.imageAsset = 'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg',
    this.travelDate = '24 Nov 2026',
    this.route = 'Coimbatore → Ooty',
    this.seatCapacity = '32 Seats Available',
    this.seatsBooked = '28 Seats',
    this.bookingStatus = 'Confirmed',
    this.vehicleFare = '₹ 28,000',
    this.taxesAndCharges = '₹ 2,800',
    this.totalPaid = '₹ 30,800',
    this.paymentStatus = 'Paid',
    this.paymentMode = 'UPI',
    this.transactionId = 'UPI786543218',
    this.tripPurpose,
    this.vehicle,
    this.rating = 4.5,
    this.showDefaultBillingFallback = true,
  });

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color cyanBrandDark = Color(0xFF007A87);
  static const Color darkTextColor = Color(0xFF1E2022);
  static const Color subTextColor = Color(0xFF64748B);
  static const Color cardBorderColor = Color(0xFFE2E8F0);
  static const Color greenSuccess = Color(0xFF16A34A);
  static const Color greenSuccessBg = Color(0xFFE8F9EE);
  static const Color greenSuccessBorder = Color(0xFFB9F1D4);
  static const Color iconBoxBg = Color(0xFFE0F7FA);
  static const Color iconBoxColor = Color(0xFF0097A7);

  final GlobalKey _invoiceRepaintKey = GlobalKey();

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              '$label copied to clipboard',
              style: GoogleFonts.poppins(fontSize: (12.5).sp),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1E293B),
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
      final String filename =
          'TrueBus_Invoice_${widget.bookingId ?? "TTB426873"}.png';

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
      Uint8List pngBytes, String filePath, String fileName) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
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
                    color: Color(0xFFE8F9F7),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF00A86B),
                      size: 34,
                    ),
                  ),
                ),
                SizedBox(height: (12).h),
                Text(
                  'Saved to Gallery & Downloads!',
                  style: GoogleFonts.poppins(
                    fontSize: (17).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
                SizedBox(height: (4).h),
                Text(
                  'Invoice saved to your Photo Gallery (Pictures/TrueBus) and Downloads folder ($fileName).',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    color: subTextColor,
                  ),
                ),
                SizedBox(height: (14).h),
                Container(
                  height: (180).h,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular((12).r),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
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
                      backgroundColor: cyanBrand,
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
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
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

  bool get _hasFareDetails =>
      _nonEmpty(widget.vehicleFare) != null ||
      _nonEmpty(widget.taxesAndCharges) != null ||
      _nonEmpty(widget.totalPaid) != null ||
      widget.showDefaultBillingFallback;

  bool get _hasPaymentDetails =>
      _nonEmpty(widget.paymentStatus) != null ||
      _nonEmpty(widget.paymentMode) != null ||
      _nonEmpty(widget.transactionId) != null ||
      widget.showDefaultBillingFallback;

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leadingWidth: (42).w,
        titleSpacing: 0,
        leading: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).maybePop(),
          child: Container(
            padding: EdgeInsets.all((6).w),
            child: Icon(
              Icons.arrow_back,
              color: darkTextColor,
              size: (24).sp,
            ),
          ),
        ),
        title: Text(
          'Booking Details',
          style: GoogleFonts.poppins(
            color: darkTextColor,
            fontSize: (18).sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (12).h),
                child: RepaintBoundary(
                  key: _invoiceRepaintKey,
                  child: Container(
                    color: const Color(0xFFF8FAFC),
                    child: Column(
                      children: [
                        // 1. Top Vehicle Card
                        _buildVehicleSummaryCard(),

                        SizedBox(height: (14).h),

                        // 2. Booking Information Card
                        _buildBookingInfoCard(context),

                        if (_hasFareDetails) ...[
                          SizedBox(height: (14).h),

                          // 3. Fare Details Card
                          _buildFareDetailsCard(),
                        ],

                        if (_hasPaymentDetails) ...[
                          SizedBox(height: (14).h),

                          // 4. Payment Information Card
                          _buildPaymentInfoCard(context),
                        ],

                        SizedBox(height: (16).h),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // 5. Download Invoice Button at bottom
            _buildDownloadInvoiceButton(context),
          ],
        ),
      ),
    );
  }

  /// 1. Vehicle Summary Card with enlarged bus photo and share_icon_5.png
  Widget _buildVehicleSummaryCard() {
    final String resolvedImage =
        widget.vehicle?.primaryPhoto ??
        widget.imageAsset ??
        'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg';
    final bool canOpenVehicleDetails =
        widget.vehicle != null || !widget.showDefaultBillingFallback;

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
                      : widget.title,
                  initialRating:
                      v.rating ?? (widget.rating ?? 4.5).toStringAsFixed(1),
                  initialImage: v.primaryPhoto ?? resolvedImage,
                )
              : VehicleDetailsScreen(
                  initialTitle: widget.title,
                  initialRating: (widget.rating ?? 4.5).toStringAsFixed(1),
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
      padding: EdgeInsets.all((12).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorderColor, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (8).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Vehicle Image: increased width & height (116w x 96h) with clean rounded corners
          Container(
            width: (116).w,
            height: (96).h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular((10).r),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular((10).r),
              child: CustomerVehicleModel.buildPhotoWidget(
                resolvedImage,
                fit: BoxFit.cover,
                errorBuilder: () => Container(
                  color: const Color(0xFFF1F5F9),
                  child: Icon(
                    Icons.directions_bus_rounded,
                    color: cyanBrand,
                    size: (38).sp,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: (12).w),
          // Details column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title & Rating Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        widget.title ?? 'Tourist Bus',
                        style: GoogleFonts.poppins(
                          fontSize: (15.5).sp,
                          fontWeight: FontWeight.w700,
                          color: darkTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: (6).w, vertical: (2).h),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular((6).r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.star_rounded,
                            size: (12).sp,
                            color: const Color(0xFFF59E0B),
                          ),
                          SizedBox(width: (2).w),
                          Text(
                            (widget.rating ?? 4.5).toStringAsFixed(1),
                            style: GoogleFonts.poppins(
                              fontSize: (11.5).sp,
                              fontWeight: FontWeight.w700,
                              color: darkTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: (6).h),
                // Date: "05 Dec 2026"
                Row(
                  children: [
                    Image.asset(
                      'Assets/traveller_module/my_enqury_Assets/date_icon_1.png',
                      width: (13.5).w,
                      height: (13.5).w,
                      fit: BoxFit.contain,
                      color: const Color(0xFF009688),
                      errorBuilder: (_, error, stackTrace) => Icon(
                        Icons.calendar_today_outlined,
                        size: (13.5).sp,
                        color: const Color(0xFF009688),
                      ),
                    ),
                    SizedBox(width: (6).w),
                    Expanded(
                      child: Text(
                        widget.travelDate ?? '24 Nov 2026',
                        style: GoogleFonts.poppins(
                          fontSize: (12).sp,
                          fontWeight: FontWeight.w400,
                          color: subTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: (5).h),
                // Route: "Coimbatore → Ooty" using share_icon_5.png
                Row(
                  children: [
                    Image.asset(
                      'Assets/traveller_module/my_enqury_Assets/share_icon_5.png',
                      width: (13.5).w,
                      height: (13.5).w,
                      fit: BoxFit.contain,
                      color: const Color(0xFF009688),
                      errorBuilder: (_, error, stackTrace) => Icon(
                        Icons.share_location_rounded,
                        size: (13.5).sp,
                        color: const Color(0xFF009688),
                      ),
                    ),
                    SizedBox(width: (6).w),
                    Expanded(
                      child: Text(
                        widget.route ?? 'Coimbatore → Ooty',
                        style: GoogleFonts.poppins(
                          fontSize: (12).sp,
                          fontWeight: FontWeight.w400,
                          color: subTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: (5).h),
                // Seats Available: "32 Seats Available"
                Row(
                  children: [
                    Image.asset(
                      'Assets/traveller_module/home_assets/seat_icon_1.png',
                      width: (13.5).w,
                      height: (13.5).w,
                      fit: BoxFit.contain,
                      color: const Color(0xFF009688),
                      errorBuilder: (_, error, stackTrace) => Icon(
                        Icons.airline_seat_recline_normal_rounded,
                        size: (13.5).sp,
                        color: const Color(0xFF009688),
                      ),
                    ),
                    SizedBox(width: (6).w),
                    Expanded(
                      child: Text(
                        widget.seatCapacity ?? '32 Seats Available',
                        style: GoogleFonts.poppins(
                          fontSize: (12).sp,
                          fontWeight: FontWeight.w400,
                          color: subTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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

  /// 2. Booking Information Card
  Widget _buildBookingInfoCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorderColor, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (8).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Row(
            children: [
              Container(
                width: (30).w,
                height: (30).w,
                decoration: BoxDecoration(
                  color: iconBoxBg,
                  borderRadius: BorderRadius.circular((8).r),
                ),
                child: Center(
                  child: Image.asset(
                    'Assets/traveller_module/my_enqury_Assets/date_icon_1.png',
                    width: (15).w,
                    height: (15).w,
                    fit: BoxFit.contain,
                    color: iconBoxColor,
                    errorBuilder: (_, error, stackTrace) => Icon(
                      Icons.calendar_today_rounded,
                      size: (15).sp,
                      color: iconBoxColor,
                    ),
                  ),
                ),
              ),
              SizedBox(width: (8).w),
              Expanded(
                child: Text(
                  'Booking information',
                  style: GoogleFonts.poppins(
                    fontSize: (13.5).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: (14).h),

          // Booking ID + Copy Action
          _buildInfoRow(
            label: 'Booking ID',
            valueWidget: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _copyToClipboard(
                widget.bookingId ?? 'TTB426873',
                'Booking ID',
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: (2).h),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        widget.bookingId ?? 'TTB426873',
                        style: GoogleFonts.poppins(
                          fontSize: (12.5).sp,
                          fontWeight: FontWeight.w700,
                          color: darkTextColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: (6).w),
                    Icon(
                      Icons.copy_rounded,
                      size: (14).sp,
                      color: cyanBrand,
                    ),
                  ],
                ),
              ),
            ),
          ),

          SizedBox(height: (10).h),

          // Travel Date
          _buildInfoRow(
            label: 'Travel Date',
            value: widget.travelDate ?? '24 Nov 2026',
            valueWeight: FontWeight.w500,
          ),

          SizedBox(height: (10).h),

          // Route
          _buildInfoRow(
            label: 'Route',
            valueWidget: Text(
              widget.route ?? 'Coimbatore → Ooty',
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                fontWeight: FontWeight.w700,
                color: darkTextColor,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Seats Booked (only when populated or standalone defaults enabled)
          if (_nonEmpty(widget.seatsBooked) != null ||
              widget.showDefaultBillingFallback) ...[
            SizedBox(height: (10).h),
            _buildInfoRow(
              label: 'Seats Booked',
              value: _nonEmpty(widget.seatsBooked) ?? '28 Seats',
              valueWeight: FontWeight.w500,
            ),
          ],

          if (_nonEmpty(widget.tripPurpose) != null) ...[
            SizedBox(height: (10).h),
            _buildInfoRow(
              label: 'Trip Purpose',
              value: _nonEmpty(widget.tripPurpose)!,
              valueWeight: FontWeight.w500,
            ),
          ],

          SizedBox(height: (10).h),

          // Booking Status
          _buildInfoRow(
            label: 'Booking Status',
            valueWidget: Builder(
              builder: (context) {
                final String statusText =
                    _nonEmpty(widget.bookingStatus) ?? 'Confirmed';
                final bool isCompletedStatus =
                    statusText.trim().toLowerCase() == 'completed';
                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: (6).w,
                    vertical: (2).h,
                  ),
                  decoration: BoxDecoration(
                    color: isCompletedStatus
                        ? const Color(0xFFE0F7FA)
                        : greenSuccessBg,
                    borderRadius: BorderRadius.circular((12).r),
                    border: Border.all(
                      color: isCompletedStatus
                          ? const Color(0xFFB2EBF2)
                          : greenSuccessBorder,
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isCompletedStatus)
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: (11).sp,
                          color: const Color(0xFF00A3B4),
                        )
                      else
                        Container(
                          width: (5).w,
                          height: (5).w,
                          decoration: const BoxDecoration(
                            color: greenSuccess,
                            shape: BoxShape.circle,
                          ),
                        ),
                      SizedBox(width: (3.5).w),
                      Text(
                        statusText,
                        style: GoogleFonts.poppins(
                          fontSize: (10).sp,
                          fontWeight: FontWeight.w600,
                          color: isCompletedStatus
                              ? const Color(0xFF00A3B4)
                              : greenSuccess,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 3. Fare Details Card
  Widget _buildFareDetailsCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorderColor, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (8).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Row(
            children: [
              Container(
                width: (30).w,
                height: (30).w,
                decoration: BoxDecoration(
                  color: iconBoxBg,
                  borderRadius: BorderRadius.circular((8).r),
                ),
                child: Center(
                  child: Image.asset(
                    'Assets/traveller_module/home_assets/rupee_icon_1.png',
                    width: (15).w,
                    height: (15).w,
                    fit: BoxFit.contain,
                    color: iconBoxColor,
                    errorBuilder: (_, error, stackTrace) => Icon(
                      Icons.receipt_long_rounded,
                      size: (15).sp,
                      color: iconBoxColor,
                    ),
                  ),
                ),
              ),
              SizedBox(width: (8).w),
              Expanded(
                child: Text(
                  'Fare Details',
                  style: GoogleFonts.poppins(
                    fontSize: (13.5).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
              ),
            ],
          ),

          // Vehicle Fare
          if (_nonEmpty(widget.vehicleFare) != null ||
              widget.showDefaultBillingFallback) ...[
            SizedBox(height: (14).h),
            _buildInfoRow(
              label: 'Vehicle Fare',
              value: _nonEmpty(widget.vehicleFare) ?? '₹ 28,000',
              valueWeight: FontWeight.w700,
            ),
          ],

          // Taxes & Charges
          if (_nonEmpty(widget.taxesAndCharges) != null ||
              widget.showDefaultBillingFallback) ...[
            SizedBox(height: (10).h),
            _buildInfoRow(
              label: 'Taxes & Charges',
              value: _nonEmpty(widget.taxesAndCharges) ?? '₹ 2,800',
              valueWeight: FontWeight.w700,
            ),
          ],

          // Highlight Total Paid Banner
          if (_nonEmpty(widget.totalPaid) != null ||
              widget.showDefaultBillingFallback) ...[
            SizedBox(height: (12).h),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: (10).w,
                vertical: (10).h,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFD4F6F9),
                borderRadius: BorderRadius.circular((10).r),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.receipt_rounded,
                          size: (15).sp,
                          color: cyanBrandDark,
                        ),
                        SizedBox(width: (6).w),
                        Flexible(
                          child: Text(
                            'Total Paid',
                            style: GoogleFonts.poppins(
                              fontSize: (12.5).sp,
                              fontWeight: FontWeight.w700,
                              color: cyanBrandDark,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _nonEmpty(widget.totalPaid) ?? '₹ 30,800',
                    style: GoogleFonts.poppins(
                      fontSize: (14.5).sp,
                      fontWeight: FontWeight.w700,
                      color: cyanBrandDark,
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

  /// 4. Payment Information Card
  Widget _buildPaymentInfoCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorderColor, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (8).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Row(
            children: [
              Container(
                width: (30).w,
                height: (30).w,
                decoration: BoxDecoration(
                  color: iconBoxBg,
                  borderRadius: BorderRadius.circular((8).r),
                ),
                child: Center(
                  child: Image.asset(
                    'Assets/traveller_module/home_assets/wallet_icon_4.png',
                    width: (15).w,
                    height: (15).w,
                    fit: BoxFit.contain,
                    color: iconBoxColor,
                    errorBuilder: (_, error, stackTrace) => Icon(
                      Icons.credit_card_rounded,
                      size: (15).sp,
                      color: iconBoxColor,
                    ),
                  ),
                ),
              ),
              SizedBox(width: (8).w),
              Expanded(
                child: Text(
                  'Payment Information',
                  style: GoogleFonts.poppins(
                    fontSize: (13.5).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
              ),
            ],
          ),

          // Payment Status
          if (_nonEmpty(widget.paymentStatus) != null ||
              widget.showDefaultBillingFallback) ...[
            SizedBox(height: (14).h),
            _buildInfoRow(
              label: 'Payment Status',
              valueWidget: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (6).w,
                  vertical: (2).h,
                ),
                decoration: BoxDecoration(
                  color: greenSuccessBg,
                  borderRadius: BorderRadius.circular((12).r),
                  border: Border.all(color: greenSuccessBorder, width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_rounded,
                      size: 11,
                      color: greenSuccess,
                    ),
                    SizedBox(width: (3).w),
                    Text(
                      _nonEmpty(widget.paymentStatus) ?? 'Paid',
                      style: GoogleFonts.poppins(
                        fontSize: (10).sp,
                        fontWeight: FontWeight.w600,
                        color: greenSuccess,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Payment Mode
          if (_nonEmpty(widget.paymentMode) != null ||
              widget.showDefaultBillingFallback) ...[
            SizedBox(height: (10).h),
            _buildInfoRow(
              label: 'Payment Mode',
              valueWidget: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: (6).w,
                    height: (6).w,
                    decoration: const BoxDecoration(
                      color: Color(0xFF00A3B4),
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: (5).w),
                  Text(
                    _nonEmpty(widget.paymentMode) ?? 'UPI',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w600,
                      color: darkTextColor,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Transaction ID + Copy Action
          if (_nonEmpty(widget.transactionId) != null ||
              widget.showDefaultBillingFallback) ...[
            SizedBox(height: (10).h),
            _buildInfoRow(
              label: 'Transaction ID',
              valueWidget: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _copyToClipboard(
                  _nonEmpty(widget.transactionId) ?? 'UPI786543218',
                  'Transaction ID',
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: (2).h),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          _nonEmpty(widget.transactionId) ?? 'UPI786543218',
                          style: GoogleFonts.poppins(
                            fontSize: (11.5).sp,
                            fontWeight: FontWeight.w700,
                            color: darkTextColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: (6).w),
                      Icon(
                        Icons.copy_rounded,
                        size: (14).sp,
                        color: cyanBrand,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Reusable row for label + value with increased text sizes
  Widget _buildInfoRow({
    required String label,
    String? value,
    Widget? valueWidget,
    FontWeight valueWeight = FontWeight.w600,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: (11.5).sp,
            fontWeight: FontWeight.w400,
            color: subTextColor,
          ),
        ),
        SizedBox(width: (4).w),
        Flexible(
          child: Align(
            alignment: Alignment.centerRight,
            child: valueWidget ??
                Text(
                  value ?? '',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: valueWeight,
                    color: darkTextColor,
                  ),
                ),
          ),
        ),
      ],
    );
  }

  /// 5. Download Invoice Button (Outline style with gallery & downloads saving)
  Widget _buildDownloadInvoiceButton(BuildContext context) {
    final isDownloading =
        context.watch<BookingProvider>().isDownloadingInvoice;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (12).h),
      color: Colors.white,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isDownloading ? null : _handleDownloadInvoice,
        child: Container(
          height: (46).h,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular((24).r),
            border: Border.all(
              color: cyanBrand,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isDownloading)
                SizedBox(
                  width: (18).sp,
                  height: (18).sp,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(cyanBrand),
                  ),
                )
              else
                Icon(
                  Icons.download_rounded,
                  size: (18).sp,
                  color: cyanBrand,
                ),
              SizedBox(width: (8).w),
              Text(
                isDownloading ? 'Downloading...' : 'Download Invoice',
                style: GoogleFonts.poppins(
                  fontSize: (14).sp,
                  fontWeight: FontWeight.w600,
                  color: cyanBrand,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
