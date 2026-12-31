import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/document_preview_dialog.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Read-only Owner preview of the vehicle listing drafted across Steps 1–3
/// (or populated from a future `preview_listing` API response).
///
/// Follows the visual design of the Customer Vehicle Details screen while
/// strictly excluding booking, wishlist, share, enquiry, edit, and submit actions.
class OwnerListingPreviewScreen extends StatefulWidget {
  final OwnerListingPreviewData data;

  const OwnerListingPreviewScreen({
    super.key,
    required this.data,
  });

  @override
  State<OwnerListingPreviewScreen> createState() =>
      _OwnerListingPreviewScreenState();
}

class _OwnerListingPreviewScreenState extends State<OwnerListingPreviewScreen> {
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color cyanBrandDark = Color(0xFF0097A7);
  static const Color darkText = Color(0xFF1E2022);
  static const Color bodyText = Color(0xFF475569);
  static const Color mutedText = Color(0xFF718096);
  static const Color cardBorder = Color(0xFFE2E8F0);

  int _selectedThumbnailIndex = -1;

  OwnerListingPreviewData get _data => widget.data;

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHeader(),
            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey('owner_preview_scroll_view'),
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.only(bottom: (28).h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFeaturedImageSection(),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: (16).w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_data.galleryThumbnails.isNotEmpty) ...[
                            SizedBox(height: (16).h),
                            _buildGalleryThumbnails(),
                          ],
                          if (_data.priceText != null &&
                              _data.priceText!.trim().isNotEmpty) ...[
                            SizedBox(height: (18).h),
                            _buildRateBadge(_data.priceText!.trim()),
                          ],
                          SizedBox(height: (18).h),
                          _buildOverviewCard(),
                          SizedBox(height: (24).h),
                          _buildQuickSpecsRow(),
                          SizedBox(height: (26).h),
                          _buildVehicleInfoSection(),
                          SizedBox(height: (26).h),
                          _buildAmenitiesSection(),
                          SizedBox(height: (26).h),
                          _buildDocumentsSection(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Pinned header bar with Back button and "Listing Preview" title.
  Widget _buildTopHeader() {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
      child: Row(
        children: [
          GestureDetector(
            key: const ValueKey('owner_preview_back_button'),
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              padding: EdgeInsets.all((6).w),
              decoration: const BoxDecoration(shape: BoxShape.circle),
              child: Icon(
                Icons.arrow_back,
                color: darkText,
                size: (26).sp,
              ),
            ),
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: Text(
              'Listing Preview',
              style: GoogleFonts.poppins(
                color: darkText,
                fontSize: (19.5).sp,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  /// Hero vehicle photo displaying actual uploaded exterior photo (or selected thumbnail).
  Widget _buildFeaturedImageSection() {
    final thumbnails = _data.galleryThumbnails;
    final OwnerListingPhoto? currentPhoto =
        (_selectedThumbnailIndex >= 0 &&
                _selectedThumbnailIndex < thumbnails.length)
            ? thumbnails[_selectedThumbnailIndex]
            : _data.primaryPhoto;

    return Stack(
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: currentPhoto != null
              ? _buildPhotoImage(currentPhoto)
              : _buildEmptyPhotoState(
                  message: 'No vehicle photos uploaded',
                ),
        ),
        if (currentPhoto != null)
          Positioned(
            top: (12).h,
            left: (12).w,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (5).h),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular((20).r),
              ),
              child: Text(
                currentPhoto.label,
                style: GoogleFonts.poppins(
                  fontSize: (11.5).sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        if (_data.verificationStatus != null &&
            _data.verificationStatus!.trim().isNotEmpty)
          Positioned(
            top: (12).h,
            right: (12).w,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (5).h),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F7FA),
                borderRadius: BorderRadius.circular((20).r),
              ),
              child: Text(
                _data.verificationStatus!.trim(),
                style: GoogleFonts.poppins(
                  fontSize: (11.5).sp,
                  fontWeight: FontWeight.w600,
                  color: cyanBrandDark,
                ),
              ),
            ),
          ),
        if (_selectedThumbnailIndex != -1 && _data.primaryPhoto != null)
          Positioned(
            bottom: (10).h,
            right: (10).w,
            child: GestureDetector(
              onTap: () => setState(() => _selectedThumbnailIndex = -1),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (9).w,
                  vertical: (4).h,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular((16).r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: (6).r,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.arrow_back_rounded,
                      size: (14).sp,
                      color: darkText,
                    ),
                    SizedBox(width: (4).w),
                    Text(
                      'Main Image',
                      style: GoogleFonts.poppins(
                        fontSize: (11).sp,
                        fontWeight: FontWeight.w600,
                        color: darkText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Horizontal thumbnail strip for uploaded interior and additional photos.
  Widget _buildGalleryThumbnails() {
    final thumbnails = _data.galleryThumbnails;
    return SizedBox(
      height: (68).h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: thumbnails.length,
        separatorBuilder: (context, index) => SizedBox(width: (8).w),
        itemBuilder: (context, index) {
          final photo = thumbnails[index];
          final isSelected = _selectedThumbnailIndex == index;
          return GestureDetector(
            key: ValueKey('owner_preview_thumbnail_$index'),
            onTap: () {
              setState(() {
                _selectedThumbnailIndex = isSelected ? -1 : index;
              });
            },
            child: Container(
              width: (100).w,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular((10).r),
                border: Border.all(
                  color: isSelected ? cyanBrand : cardBorder,
                  width: isSelected ? 2.2 : 1.0,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: cyanBrand.withValues(alpha: 0.3),
                          blurRadius: (6).r,
                          offset: Offset(0, (2).h),
                        ),
                      ]
                    : [],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular((8).r),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildPhotoImage(photo),
                    Positioned(
                      left: (4).w,
                      bottom: (4).h,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (5).w,
                          vertical: (1.5).h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular((4).r),
                        ),
                        child: Text(
                          photo.label,
                          style: GoogleFonts.poppins(
                            fontSize: (8.5).sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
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
      ),
    );
  }

  Widget _buildPhotoImage(OwnerListingPhoto photo) {
    switch (photo.sourceType) {
      case OwnerListingPhotoSourceType.network:
        return Image.network(
          photo.pathOrUrl,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildEmptyPhotoState(
            message: 'Unable to load photo',
          ),
        );
      case OwnerListingPhotoSourceType.asset:
        return Image.asset(
          photo.pathOrUrl,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildEmptyPhotoState(
            message: 'Unable to load photo',
          ),
        );
      case OwnerListingPhotoSourceType.file:
        return Image.file(
          File(photo.pathOrUrl),
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildEmptyPhotoState(
            message: 'Photo file unavailable',
          ),
        );
    }
  }

  Widget _buildEmptyPhotoState({required String message}) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFF1F5F9),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.directions_bus_rounded,
            color: cyanBrand,
            size: (40).sp,
          ),
          SizedBox(height: (6).h),
          Text(
            message,
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              fontWeight: FontWeight.w500,
              color: mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRateBadge(String priceText) {
    return Container(
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFA2E011),
            Color(0xFF17BDC8),
          ],
        ),
        borderRadius: BorderRadius.circular((20).r),
      ),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (5).h),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF5CCEDD),
              Color(0xFFBAEFC0),
              Color(0xFFCBF05E),
            ],
          ),
          borderRadius: BorderRadius.circular((18.5).r),
        ),
        child: Text(
          priceText,
          style: GoogleFonts.poppins(
            fontSize: (12.5).sp,
            fontWeight: FontWeight.w600,
            color: darkText,
          ),
        ),
      ),
    );
  }

  /// Overview Card matching Customer Vehicle Details card styling.
  Widget _buildOverviewCard() {
    final String titleText = _data.vehicleName ?? 'Not provided';
    final String typeText = _data.vehicleType ?? 'Not provided';
    final String regText = _data.regNumber ?? 'Not provided';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: (10).r,
            spreadRadius: (1).r,
            offset: Offset(0, (3).h),
          ),
          BoxShadow(
            color: cyanBrand.withValues(alpha: 0.03),
            blurRadius: (6).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titleText,
            style: GoogleFonts.poppins(
              fontSize: (19.5).sp,
              fontWeight: FontWeight.w700,
              color: _data.vehicleName != null ? darkText : mutedText,
            ),
          ),
          SizedBox(height: (6).h),
          Wrap(
            spacing: (8).w,
            runSpacing: (6).h,
            children: [
              _buildOverviewBadge(
                icon: Icons.directions_bus_outlined,
                text: typeText,
              ),
              _buildOverviewBadge(
                icon: Icons.credit_card_outlined,
                text: regText,
              ),
              if (_data.listingStatus != null &&
                  _data.listingStatus!.trim().isNotEmpty)
                _buildOverviewBadge(
                  icon: Icons.toggle_on_outlined,
                  text: 'Status: ${_data.listingStatus!.trim()}',
                ),
            ],
          ),
          if (_data.rating != null) ...[
            SizedBox(height: (8).h),
            Row(
              children: [
                Icon(
                  Icons.star_rounded,
                  color: const Color(0xFFFACC15),
                  size: (16).sp,
                ),
                SizedBox(width: (4).w),
                Text(
                  _data.rating!.toStringAsFixed(1),
                  style: GoogleFonts.poppins(
                    fontSize: (13.5).sp,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
                if (_data.reviewCount != null) ...[
                  SizedBox(width: (6).w),
                  Text(
                    '(${_data.reviewCount} reviews)',
                    style: GoogleFonts.poppins(
                      fontSize: (12.5).sp,
                      color: mutedText,
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (_data.description != null &&
              _data.description!.trim().isNotEmpty) ...[
            SizedBox(height: (8).h),
            Text(
              _data.description!.trim(),
              style: GoogleFonts.poppins(
                fontSize: (13).sp,
                color: bodyText,
                height: 1.4,
              ),
            ),
          ],
          if (_data.baseCity != null && _data.baseCity!.trim().isNotEmpty) ...[
            SizedBox(height: (12).h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: (2).h),
                  child: Icon(
                    Icons.location_on_outlined,
                    size: (16).sp,
                    color: cyanBrandDark,
                  ),
                ),
                SizedBox(width: (6).w),
                Expanded(
                  child: Text(
                    (_data.state != null && _data.state!.trim().isNotEmpty)
                        ? 'Base Location: ${_data.baseCity!.trim()}, ${_data.state!.trim()}'
                        : 'Base City: ${_data.baseCity!.trim()}',
                    style: GoogleFonts.poppins(
                      fontSize: (12.5).sp,
                      color: bodyText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (_data.serviceAreas.isNotEmpty) ...[
            SizedBox(height: (12).h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: (2).h),
                  child: Icon(
                    Icons.location_on_outlined,
                    size: (16).sp,
                    color: cyanBrandDark,
                  ),
                ),
                SizedBox(width: (6).w),
                Expanded(
                  child: Text(
                    'Service Areas: ${_data.serviceAreas.join(', ')}',
                    style: GoogleFonts.poppins(
                      fontSize: (12.5).sp,
                      color: bodyText,
                      fontWeight: FontWeight.w500,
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

  Widget _buildOverviewBadge({
    required IconData icon,
    required String text,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (5).h),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular((20).r),
        border: Border.all(color: cardBorder, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: (14).sp, color: cyanBrandDark),
          SizedBox(width: (5).w),
          Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              fontWeight: FontWeight.w600,
              color: darkText,
            ),
          ),
        ],
      ),
    );
  }

  /// 3-Card Quick Specifications row matching Customer Vehicle Details.
  Widget _buildQuickSpecsRow() {
    final String seatsValue = _data.seatingCapacity != null
        ? '${_data.seatingCapacity} Seater'
        : (_data.seatingCapacityText ?? 'Not provided');
    final String typeValue = _data.vehicleType ?? 'Not provided';
    final String yearValue = _data.mfgYear != null
        ? '${_data.mfgYear} Model'
        : (_data.mfgYearText ?? 'Not provided');

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _buildSpecCard(
              iconAsset: 'Assets/traveller_module/images/seat_icon_3.png',
              fallbackIcon: Icons.airline_seat_recline_normal_rounded,
              value: seatsValue,
              label: 'Seating Capacity',
            ),
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: _buildSpecCard(
              iconAsset: 'Assets/traveller_module/images/bus_icon_1.png',
              fallbackIcon: Icons.directions_bus_outlined,
              value: typeValue,
              label: 'Vehicle Type',
            ),
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: _buildSpecCard(
              iconAsset: 'Assets/traveller_module/images/date_icon_2.png',
              fallbackIcon: Icons.calendar_today_outlined,
              value: yearValue,
              label: 'Manufacturing Year',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecCard({
    required String iconAsset,
    required IconData fallbackIcon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: (10).h, horizontal: (6).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(color: cardBorder, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: (8).r,
            spreadRadius: (1).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: (34).w,
            height: (34).w,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F9F7),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Image.asset(
                iconAsset,
                width: (18).w,
                height: (18).w,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Icon(
                  fallbackIcon,
                  size: 18,
                  color: cyanBrandDark,
                ),
              ),
            ),
          ),
          SizedBox(height: (6).h),
          Text(
            value,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              fontWeight: FontWeight.w700,
              color: value == 'Not provided' ? mutedText : darkText,
            ),
          ),
          SizedBox(height: (2).h),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: (10.5).sp,
              color: mutedText,
            ),
          ),
        ],
      ),
    );
  }

  /// Vehicle Information grid + optional Base City / Legacy Service Areas / Trip Types.
  Widget _buildVehicleInfoSection() {
    final List<Widget> infoTiles = <Widget>[
      _buildInfoGridTile(
        label: 'Registration Number',
        value: _data.regNumber ?? 'Not provided',
        isMuted: _data.regNumber == null,
      ),
      if (_data.acType != null && _data.acType!.trim().isNotEmpty)
        _buildInfoGridTile(
          label: 'AC Type',
          value: _data.acType!.trim(),
        )
      else if (_data.acFacilityType != null &&
          _data.acFacilityType!.trim().isNotEmpty) ...[
        _buildInfoGridTile(
          label: 'AC Facility',
          value: _data.hasAcAmenity ? 'Available' : 'No',
        ),
        if (_data.hasAcAmenity)
          _buildInfoGridTile(
            label: 'AC Facility Type',
            value: _data.acFacilityType!.trim(),
          ),
      ],
      if (_data.seatingLayout != null && _data.seatingLayout!.trim().isNotEmpty)
        _buildInfoGridTile(
          label: 'Seating Layout',
          value: _data.seatingLayout!.trim(),
        ),
      if (_data.fuelType != null && _data.fuelType!.trim().isNotEmpty)
        _buildInfoGridTile(
          label: 'Fuel Type',
          value: _data.fuelType!.trim(),
        ),
      if (_data.baseCity != null && _data.baseCity!.trim().isNotEmpty)
        _buildInfoGridTile(
          label: 'Base City',
          value: _data.baseCity!.trim(),
        ),
      if (_data.state != null && _data.state!.trim().isNotEmpty)
        _buildInfoGridTile(
          label: 'State',
          value: _data.state!.trim(),
        ),
      if (_data.listingStatus != null && _data.listingStatus!.trim().isNotEmpty)
        _buildInfoGridTile(
          label: 'Listing Status',
          value: _data.listingStatus!.trim(),
        ),
      if (_data.luggageSpace != null && _data.luggageSpace!.trim().isNotEmpty)
        _buildInfoGridTile(
          label: 'Luggage Space',
          value: _data.luggageSpace!.trim(),
        ),
      if (_data.sleeperType != null && _data.sleeperType!.trim().isNotEmpty)
        _buildInfoGridTile(
          label: 'Configuration',
          value: _data.sleeperType!.trim(),
        ),
    ];

    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < infoTiles.length; i += 2) {
      if (i > 0) rows.add(SizedBox(height: (8).h));
      final Widget first = infoTiles[i];
      final Widget? second =
          (i + 1 < infoTiles.length) ? infoTiles[i + 1] : null;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: first),
              if (second != null) ...[
                SizedBox(width: (8).w),
                Expanded(child: second),
              ] else ...[
                SizedBox(width: (8).w),
                const Expanded(child: SizedBox.shrink()),
              ],
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: (18).sp,
              color: cyanBrandDark,
            ),
            SizedBox(width: (7).w),
            Expanded(
              child: Text(
                'Vehicle Information',
                style: GoogleFonts.poppins(
                  fontSize: (14).sp,
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: (10).h),
        ...rows,
        if (_data.serviceAreas.isNotEmpty) ...[
          SizedBox(height: (16).h),
          Text(
            'Service Areas',
            style: GoogleFonts.poppins(
              fontSize: (14).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          SizedBox(height: (8).h),
          Wrap(
            spacing: (8).w,
            runSpacing: (8).h,
            children: _data.serviceAreas
                .map(
                  (area) => _buildPillTag(
                    icon: Icons.location_on_outlined,
                    label: area,
                  ),
                )
                .toList(),
          ),
        ],
        if (_data.selectedTripTypes.isNotEmpty) ...[
          SizedBox(height: (16).h),
          Text(
            'Suitable For',
            style: GoogleFonts.poppins(
              fontSize: (14).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          SizedBox(height: (8).h),
          Wrap(
            spacing: (8).w,
            runSpacing: (8).h,
            children: _data.selectedTripTypes
                .map(
                  (tripType) => _buildPillTag(
                    icon: Icons.route_outlined,
                    label: tripType,
                  ),
                )
                .toList(),
          ),
        ],
        if (_data.suitableFor != null && _data.suitableFor!.isNotEmpty) ...[
          SizedBox(height: (16).h),
          Text(
            'Suitable For',
            style: GoogleFonts.poppins(
              fontSize: (14).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          SizedBox(height: (8).h),
          Wrap(
            spacing: (8).w,
            runSpacing: (8).h,
            children: _data.suitableFor!
                .map(
                  (item) => _buildPillTag(
                    icon: Icons.check_circle_outline,
                    label: item,
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildInfoGridTile({
    required String label,
    String? value,
    Widget? valueWidget,
    bool isMuted = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F8FD),
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(color: cardBorder, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: (4).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: (11).sp,
              color: mutedText,
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: (3).h),
          if (valueWidget != null)
            valueWidget
          else
            Text(
              value ?? '',
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                fontWeight: FontWeight.w700,
                color: isMuted ? mutedText : darkText,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPillTag({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (7.5).h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((20).r),
        border: Border.all(color: cardBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (6).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: (15).sp,
            color: const Color(0xFF00A88F),
          ),
          SizedBox(width: (6).w),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                fontWeight: FontWeight.w500,
                color: darkText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Dynamic Amenities grid matching Customer Amenities card styling.
  Widget _buildAmenitiesSection() {
    final amenities = _data.displayAmenities;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((12).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorder, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: (10).r,
            spreadRadius: (1).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Amenities',
            style: GoogleFonts.poppins(
              fontSize: (14).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          SizedBox(height: (10).h),
          if (amenities.isEmpty)
            Text(
              'No amenities selected',
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                color: mutedText,
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: amenities.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 1.25,
                crossAxisSpacing: (8).w,
                mainAxisSpacing: (8).h,
              ),
              itemBuilder: (context, index) {
                final label = amenities[index];
                final visual = _amenityVisualFor(label);
                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: (4).w,
                    vertical: (6).h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FDFE),
                    borderRadius: BorderRadius.circular((10).r),
                    border: Border.all(
                      color: const Color(0xFFB2EBF2),
                      width: 0.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: (5).r,
                        offset: Offset(0, (2).h),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (visual.assetPath != null)
                        Image.asset(
                          visual.assetPath!,
                          width: (18).w,
                          height: (18).w,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            visual.fallbackIcon,
                            size: 18,
                            color: cyanBrandDark,
                          ),
                        )
                      else
                        Icon(
                          visual.fallbackIcon,
                          size: 18,
                          color: cyanBrandDark,
                        ),
                      SizedBox(height: (4).h),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (9.5).sp,
                          fontWeight: FontWeight.w500,
                          color: darkText,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  /// Documents card showing listing documents with actual upload statuses.
  Widget _buildDocumentsSection() {
    const defaultKeys = <String>['rc', 'permit', 'fitness'];
    final List<String> orderedKeys = _data.documents.isNotEmpty
        ? _data.documents.keys.toList(growable: false)
        : defaultKeys;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((12).w),
      decoration: BoxDecoration(
        color: const Color(0xB2F3FFF5),
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: const Color(0xFFD1FAE5), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: (10).r,
            spreadRadius: (1).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.description_outlined,
                color: cyanBrandDark,
                size: (18).sp,
              ),
              SizedBox(width: (6).w),
              Expanded(
                child: Text(
                  'Documents',
                  style: GoogleFonts.poppins(
                    fontSize: (14).sp,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: (10).h),
          for (int i = 0; i < orderedKeys.length; i++) ...[
            if (i > 0) SizedBox(height: (8).h),
            _buildDocumentRow(
              _data.documents[orderedKeys[i]] ??
                  OwnerListingPreviewDocument(
                    docKey: orderedKeys[i],
                    title: OwnerListingPreviewData
                            .documentTitles[orderedKeys[i]] ??
                        orderedKeys[i].toUpperCase(),
                    isUploaded: false,
                    statusLabel: 'Not uploaded',
                  ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDocumentRow(OwnerListingPreviewDocument doc) {
    final bool canPreviewFile = doc.isUploaded && doc.documentFile != null;
    final String subtitleText = doc.isUploaded
        ? (doc.documentFile != null
            ? '${doc.documentFile!.fileName} (${doc.documentFile!.formattedSize})'
            : 'Document attached')
        : 'No file selected';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('owner_preview_doc_${doc.docKey}'),
        borderRadius: BorderRadius.circular((10).r),
        onTap: canPreviewFile
            ? () => showInAppDocumentPreviewDialog(
                  context,
                  docTitle: doc.title,
                  document: doc.documentFile!,
                )
            : null,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (8).h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular((10).r),
            border: Border.all(
              color: doc.isUploaded
                  ? const Color(0xFFE2F5EB)
                  : cardBorder,
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: (6).r,
                offset: Offset(0, (2).h),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: (32).w,
                height: (32).w,
                decoration: BoxDecoration(
                  color: doc.isUploaded
                      ? const Color(0xFFEAF7F8)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular((8).r),
                ),
                child: Center(
                  child: Icon(
                    _documentIconFor(doc.docKey),
                    size: 16,
                    color: doc.isUploaded ? cyanBrandDark : mutedText,
                  ),
                ),
              ),
              SizedBox(width: (10).w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.title,
                      style: GoogleFonts.poppins(
                        fontSize: (12).sp,
                        fontWeight: FontWeight.w600,
                        color: darkText,
                      ),
                    ),
                    Text(
                      subtitleText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (10.5).sp,
                        color: doc.isUploaded ? bodyText : mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: (8).w),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (8).w,
                  vertical: (3).h,
                ),
                decoration: BoxDecoration(
                  color: doc.isUploaded
                      ? const Color(0xFFD1FAE5)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular((12).r),
                ),
                child: Text(
                  doc.displayStatus,
                  style: GoogleFonts.poppins(
                    fontSize: (10).sp,
                    fontWeight: FontWeight.w600,
                    color: doc.isUploaded ? const Color(0xFF065F46) : mutedText,
                  ),
                ),
              ),
              if (canPreviewFile) ...[
                SizedBox(width: (6).w),
                Icon(
                  Icons.visibility_outlined,
                  size: (16).sp,
                  color: cyanBrandDark,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  IconData _documentIconFor(String docKey) {
    switch (docKey) {
      case 'rc':
        return Icons.badge_outlined;
      case 'insurance':
        return Icons.shield_outlined;
      case 'fitness':
        return Icons.assignment_ind_outlined;
      case 'permit':
        return Icons.description_outlined;
      case 'puc':
        return Icons.workspace_premium_outlined;
      default:
        return Icons.description_outlined;
    }
  }

  _AmenityVisual _amenityVisualFor(String label) {
    switch (label.trim().toLowerCase()) {
      case 'ac':
        return const _AmenityVisual(
          assetPath: 'Assets/traveller_module/home_assets/ac_icone_1.png',
          fallbackIcon: Icons.ac_unit_rounded,
        );
      case 'reclining':
      case 'pushback seats':
        return const _AmenityVisual(
          assetPath:
              'Assets/owner_module/owner_homescreen_assets/seat_puchback_icon.png',
          fallbackIcon: Icons.event_seat_rounded,
        );
      case 'music':
      case 'music system':
        return const _AmenityVisual(
          assetPath: 'Assets/traveller_module/home_assets/music_icon_1.png',
          fallbackIcon: Icons.music_note_rounded,
        );
      case 'luggage':
      case 'luggage space':
        return const _AmenityVisual(
          assetPath:
              'Assets/owner_module/owner_homescreen_assets/lagage_icon_5.png',
          fallbackIcon: Icons.luggage_rounded,
        );
      case 'tv':
      case 'led tv audio':
        return const _AmenityVisual(
          assetPath: 'Assets/owner_module/owner_homescreen_assets/tv_icon_3.png',
          fallbackIcon: Icons.tv_rounded,
        );
      case 'wi-fi':
      case 'fast wi-fi':
        return const _AmenityVisual(
          assetPath: 'Assets/traveller_module/images/wifi_icon_1.png',
          fallbackIcon: Icons.wifi_rounded,
        );
      case 'charging':
      case 'usb ports':
        return const _AmenityVisual(
          assetPath:
              'Assets/owner_module/owner_homescreen_assets/charge_icon_2.png',
          fallbackIcon: Icons.usb_rounded,
        );
      case 'gps tracker':
      case 'gps tracking':
        return const _AmenityVisual(fallbackIcon: Icons.gps_fixed_rounded);
      case 'first aid box':
      case 'first aid kit':
        return const _AmenityVisual(
          assetPath: 'Assets/traveller_module/images/firstaid_icon_1.png',
          fallbackIcon: Icons.medical_services_outlined,
        );
      case 'water bottle holder':
      case 'water bottles':
        return const _AmenityVisual(
          assetPath: 'Assets/traveller_module/images/bottle_icon_1.png',
          fallbackIcon: Icons.local_drink_outlined,
        );
      case 'reading light':
        return const _AmenityVisual(fallbackIcon: Icons.lightbulb_outline);
      case 'fire extinguisher':
      case 'fire safety':
        return const _AmenityVisual(
          assetPath: 'Assets/traveller_module/images/fireexit_icon_1.png',
          fallbackIcon: Icons.fire_extinguisher_outlined,
        );
      default:
        return const _AmenityVisual(fallbackIcon: Icons.check_circle_outline);
    }
  }
}

class _AmenityVisual {
  final String? assetPath;
  final IconData fallbackIcon;

  const _AmenityVisual({
    this.assetPath,
    required this.fallbackIcon,
  });
}
