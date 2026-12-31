import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/utils/screen_util.dart';

class PaymentScreen extends StatefulWidget {
  final String amount;
  final String? vehicleTitle;
  final String? vehicleImage;
  final String? vehicleSpecs;
  final String? tripPurpose;

  const PaymentScreen({
    super.key,
    this.amount = '',
    this.vehicleTitle,
    this.vehicleImage,
    this.vehicleSpecs,
    this.tripPurpose,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  static const Color darkTextColor = Color(0xFF1E293B);
  static const Color bodyTextColor = Color(0xFF475569);
  static const Color mutedTextColor = Color(0xFF64748B);
  static const Color tealBrand = Color(0xFF00A3B4);
  static const Color greenVerified = Color(0xFF007D56);

  BookingProvider? _bookingProvider;
  bool _isProcessingPayment = false;

  static const List<String> _monthNames = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _formatBookingDate(DateTime? date) {
    final target = date ?? DateTime.now();
    final dd = target.day.toString().padLeft(2, '0');
    final mm = _monthNames[(target.month - 1).clamp(0, 11)];
    return '$dd $mm ${target.year}';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BookingProvider>().startPaymentSession(amount: widget.amount);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bookingProvider = context.read<BookingProvider>();
  }

  @override
  void dispose() {
    _bookingProvider?.stopPaymentTimer();
    super.dispose();
  }

  void _handlePaymentSelection(String method) {
    if (_isProcessingPayment) return;
    _isProcessingPayment = true;
    final bookingProvider = context.read<BookingProvider>();
    bookingProvider.selectPaymentMethod(method);

    EnquiryProvider? enquiryProvider;
    try {
      enquiryProvider = Provider.of<EnquiryProvider>(context, listen: false);
    } on ProviderNotFoundException {
      enquiryProvider = null;
    }

    if (enquiryProvider != null) {
      final vehicleModel = bookingProvider.vehicle;
      final String resolvedTitle =
          (bookingProvider.vehicleTitle ?? widget.vehicleTitle ?? '').trim();
      final String title = resolvedTitle.isNotEmpty
          ? resolvedTitle
          : (vehicleModel?.vehicleName.isNotEmpty == true
              ? vehicleModel!.vehicleName
              : 'Tourist Bus');
      final String pickup = bookingProvider.pickupLocation.trim();
      final String destination = bookingProvider.destinationLocation.trim();
      final String route = (pickup.isNotEmpty && destination.isNotEmpty)
          ? '$pickup → $destination'
          : 'Custom Route';
      final String passengers = bookingProvider.passengerCount.trim();
      final String seatCapacity = passengers.isNotEmpty
          ? '$passengers Passengers'
          : (bookingProvider.vehicleSpecs ?? widget.vehicleSpecs ?? 'Group Trip');
      final String imageAsset = vehicleModel?.primaryPhoto ??
          bookingProvider.vehicleImage ??
          widget.vehicleImage ??
          'Assets/traveller_module/home_assets/bus_example_image_1.png';
      final double? parsedRating =
          double.tryParse(vehicleModel?.rating ?? '');
      final String rawPurpose =
          (widget.tripPurpose ?? bookingProvider.selectedTripPurpose ?? '')
              .trim();

      enquiryProvider.addBookingTrip(
        BookingTripItem(
          id: 'BK-${DateTime.now().millisecondsSinceEpoch % 100000}',
          title: title,
          status: 'Confirmed',
          category: 'Upcoming',
          route: route,
          date: _formatBookingDate(bookingProvider.departureDate),
          seatCapacity: seatCapacity,
          rating: parsedRating,
          imageAsset: imageAsset,
          vehicleId: bookingProvider.vehicleId ?? vehicleModel?.vehicleId,
          vehicle: vehicleModel,
          tripPurpose: rawPurpose.isNotEmpty ? rawPurpose : null,
        ),
      );
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular((24).r)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: (20).w, vertical: (20).h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: (54).w,
                  height: (54).w,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8F9F7),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: greenVerified,
                      size: 36,
                    ),
                  ),
                ),
                SizedBox(height: (14).h),
                Text(
                  'Booking Confirmed!',
                  style: GoogleFonts.poppins(
                    fontSize: (18).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
                SizedBox(height: (6).h),
                Text(
                  'Demo booking of ${widget.amount} via $method is saved locally in My Bookings. Live payment & server sync are pending backend integration.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    color: mutedTextColor,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: (20).h),
                SizedBox(
                  width: double.infinity,
                  height: (46).h,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: tealBrand,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular((12).r),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => const HomeScreen(initialIndex: 1),
                        ),
                        (route) => false,
                      );
                    },
                    child: Text(
                      'Back to Home',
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
    ).whenComplete(() {
      if (mounted) {
        _isProcessingPayment = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            _buildTopAppBar(),

            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(bottom: (24).h),
                children: [
                  SizedBox(height: (6).h),

                  // Amount Payable Banner with background_iamge_2.png
                  _buildAmountPayableCard(),

                  SizedBox(height: (14).h),

                  // Payment method Section Header + Timer
                  _buildPaymentMethodHeader(),

                  SizedBox(height: (10).h),

                  // Payment Method List Options (UPI, Card, Net Banking, Wallets)
                  _buildPaymentMethodsList(),

                  SizedBox(height: (18).h),

                  // Secure & Safe Payment Banner
                  _buildSecurePaymentBanner(),

                  SizedBox(height: (16).h),

                  // Please note: Section with bullet points
                  _buildPleaseNoteSection(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Top App Bar matching mockup: Back icon + "Payment" + Sparkle icon on right
  Widget _buildTopAppBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (10).h),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: EdgeInsets.all((6).w),
              child: Icon(
                Icons.arrow_back,
                color: darkTextColor,
                size: (22).sp,
              ),
            ),
          ),
          SizedBox(width: (10).w),
          Text(
            'Payment',
            style: GoogleFonts.poppins(
              fontSize: (18).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
              letterSpacing: -0.2,
            ),
          ),
          const Spacer(),
          // Sparkle icon matching mockup
          Icon(
            Icons.auto_awesome,
            color: const Color(0xFF38BDF8),
            size: (22).sp,
          ),
        ],
      ),
    );
  }

  /// Amount Payable Card using background_iamge_2.png from payment_assets
  Widget _buildAmountPayableCard() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (16).w),
      child: Container(
        width: double.infinity,
        height: (76).h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular((12).r),
          image: const DecorationImage(
            image: AssetImage(
              'Assets/traveller_module/payment_assets/background_iamge_2.png',
            ),
            fit: BoxFit.fill,
          ),
        ),
        padding: EdgeInsets.symmetric(horizontal: (18).w),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                'Amount Payable',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: (14).sp,
                  fontWeight: FontWeight.w700,
                  color: darkTextColor,
                ),
              ),
            ),
            SizedBox(width: (8).w),
            Flexible(
              child: Text(
                widget.amount.trim().isNotEmpty
                    ? widget.amount
                    : 'Pending Quote',
                textAlign: TextAlign.right,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: widget.amount.trim().length > 14 ? (13).sp : (18).sp,
                  fontWeight: FontWeight.w700,
                  color: darkTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Payment Method Header with countdown timer
  Widget _buildPaymentMethodHeader() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (16).w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Payment method',
            style: GoogleFonts.poppins(
              fontSize: (14).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.access_time_rounded,
                size: (15).sp,
                color: tealBrand,
              ),
              SizedBox(width: (4).w),
              Text(
                context.watch<BookingProvider>().paymentTimerString,
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  fontWeight: FontWeight.w600,
                  color: tealBrand,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 4 Payment Method Tiles (UPI, Debit/Credit Card, Net Banking, Mobile Wallets)
  Widget _buildPaymentMethodsList() {
    final List<Map<String, String>> methods = [
      {
        'title': 'Pay by any UPI App',
        'subtitle': 'Google Pay, PhonePe, Paytm and more',
        'icon': 'Assets/traveller_module/payment_assets/upi_icon_1.png',
      },
      {
        'title': 'Debit/Credit Card',
        'subtitle': 'Visa, Mastercard, RuPay and more',
        'icon': 'Assets/traveller_module/payment_assets/dbcard_icon_1.png',
      },
      {
        'title': 'Net Banking',
        'subtitle': 'All major banks supported',
        'icon': 'Assets/traveller_module/payment_assets/bank_icon_1.png',
      },
      {
        'title': 'Mobile Wallets',
        'subtitle': 'Paytm, Amazon Pay and more',
        'icon': 'Assets/traveller_module/payment_assets/wallet_icon_4.png',
      },
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (16).w),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular((16).r),
          border: Border.all(
            color: const Color(0xFFE2E8F0),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: (8).r,
              offset: Offset(0, (2).h),
            ),
          ],
        ),
        child: Column(
          children: [
            for (int i = 0; i < methods.length; i++) ...[
              if (i > 0)
                const Divider(
                  height: 1,
                  thickness: 0.8,
                  color: Color(0xFFF1F5F9),
                ),
              _buildPaymentOptionTile(
                title: methods[i]['title']!,
                subtitle: methods[i]['subtitle']!,
                iconAsset: methods[i]['icon']!,
                onTap: () => _handlePaymentSelection(methods[i]['title']!),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Individual Payment Option Tile
  Widget _buildPaymentOptionTile({
    required String title,
    required String subtitle,
    required String iconAsset,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular((16).r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: (14).w, vertical: (12).h),
        child: Row(
          children: [
            // Payment method icon
            SizedBox(
              width: (36).w,
              height: (26).h,
              child: Image.asset(
                iconAsset,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stackTrace) => const Icon(
                  Icons.payment_rounded,
                  color: tealBrand,
                  size: 24,
                ),
              ),
            ),
            SizedBox(width: (12).w),

            // Title & Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: (13.5).sp,
                      fontWeight: FontWeight.w600,
                      color: darkTextColor,
                    ),
                  ),
                  SizedBox(height: (2).h),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      color: mutedTextColor,
                    ),
                  ),
                ],
              ),
            ),

            // Chevron
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: (13).sp,
              color: const Color(0xFF475569),
            ),
          ],
        ),
      ),
    );
  }

  /// Secure & Safe Payment Banner matching design
  Widget _buildSecurePaymentBanner() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (16).w),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: (14).w, vertical: (12).h),
        decoration: BoxDecoration(
          color: const Color(0xFFE0F8F3),
          borderRadius: BorderRadius.circular((14).r),
          border: Border.all(
            color: const Color(0xFFA7F3D0),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: (4).r,
              offset: Offset(0, (1).h),
            ),
          ],
        ),
        child: Row(
          children: [
            // Green Shield with Checkmark
            Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.shield_rounded,
                  color: const Color(0xFF0E7051),
                  size: (36).sp,
                ),
                Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: (18).sp,
                ),
              ],
            ),
            SizedBox(width: (12).w),

            // Text column
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Demo Payment Preview',
                    style: GoogleFonts.poppins(
                      fontSize: (13.5).sp,
                      fontWeight: FontWeight.w700,
                      color: darkTextColor,
                    ),
                  ),
                  SizedBox(height: (2).h),
                  Text(
                    'Demo payment preview only. Live payment processing and verification await backend integration.',
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      color: bodyTextColor,
                      height: 1.3,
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

  /// "Please note:" Section with Bullet Points matching design
  Widget _buildPleaseNoteSection() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (16).w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: tealBrand,
                size: (17).sp,
              ),
              SizedBox(width: (6).w),
              Text(
                'Please note:',
                style: GoogleFonts.poppins(
                  fontSize: (13).sp,
                  fontWeight: FontWeight.w700,
                  color: darkTextColor,
                ),
              ),
            ],
          ),
          SizedBox(height: (8).h),

          // Bullet 1
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '• ',
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  color: mutedTextColor,
                  height: 1.4,
                ),
              ),
              Expanded(
                child: Text(
                  'Demo mode only: selecting a payment method records a local booking preview in My Bookings without charging or server sync.',
                  style: GoogleFonts.poppins(
                    fontSize: (11).sp,
                    color: mutedTextColor,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: (6).h),

          // Bullet 2
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '• ',
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  color: mutedTextColor,
                  height: 1.4,
                ),
              ),
              Expanded(
                child: Text(
                  'In card payments, the cardholder may be required to verify during the transaction.',
                  style: GoogleFonts.poppins(
                    fontSize: (11).sp,
                    color: mutedTextColor,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
