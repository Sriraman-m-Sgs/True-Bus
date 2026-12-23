import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:true_travels/traveller_module/features/destinations/data/demo_destination_data.dart';
import 'package:true_travels/traveller_module/features/destinations/models/destination_model.dart';
import 'package:true_travels/traveller_module/features/destinations/presentation/destination_details_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/utils/screen_util.dart';

class PopularDestinationsScreen extends StatefulWidget {
  final List<DestinationModel> destinations;

  const PopularDestinationsScreen({
    super.key,
    this.destinations = DemoDestinationData.popularDestinations,
  });

  @override
  State<PopularDestinationsScreen> createState() =>
      _PopularDestinationsScreenState();
}

class _PopularDestinationsScreenState extends State<PopularDestinationsScreen> {
  static const Color navyText = Color(0xFF0F172A);
  static const Color tealIcon = Color(0xFF0097A7);
  static const Color aquaFill = Color(0xFFEAFBFC);
  static const Color aquaBorder = Color(0xFFBFEFF4);
  static const Color mutedText = Color(0xFF64748B);

  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<DestinationModel> get _filteredDestinations {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.destinations;
    return widget.destinations
        .where((dest) => dest.name.toLowerCase().contains(q))
        .toList(growable: false);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _query = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final filtered = _filteredDestinations;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leadingWidth: (44).w,
        titleSpacing: 0,
        leading: GestureDetector(
          key: const ValueKey('popular_destinations_back_button'),
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).maybePop(),
          child: Container(
            padding: EdgeInsets.all((8).w),
            child: Icon(
              Icons.arrow_back,
              color: navyText,
              size: (22).sp,
            ),
          ),
        ),
        title: Text(
          'Popular Destinations',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            color: navyText,
            fontSize: (18).sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: ScreenUtil.maxContentWidth),
            child: Column(
              children: [
                // Search Box
                Padding(
                  padding: EdgeInsets.fromLTRB((16).w, (12).h, (16).w, (14).h),
                  child: Container(
                    height: (46).h,
                    padding: EdgeInsets.symmetric(horizontal: (14).w),
                    decoration: BoxDecoration(
                      color: aquaFill,
                      borderRadius: BorderRadius.circular((23).r),
                      border: Border.all(color: aquaBorder, width: 1.0),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          color: tealIcon,
                          size: (20).sp,
                        ),
                        SizedBox(width: (10).w),
                        Expanded(
                          child: TextField(
                            key: const ValueKey(
                              'popular_destinations_search_input',
                            ),
                            controller: _searchController,
                            textInputAction: TextInputAction.search,
                            onChanged: (value) {
                              setState(() {
                                _query = value;
                              });
                            },
                            style: GoogleFonts.poppins(
                              fontSize: (13.5).sp,
                              color: navyText,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: AppTheme.borderlessDecoration(
                              hintText: 'Search destinations',
                              hintStyle: GoogleFonts.poppins(
                                fontSize: (13.5).sp,
                                color: mutedText,
                                fontWeight: FontWeight.w400,
                              ),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        if (_query.isNotEmpty)
                          GestureDetector(
                            key: const ValueKey(
                              'popular_destinations_clear_search',
                            ),
                            behavior: HitTestBehavior.opaque,
                            onTap: _clearSearch,
                            child: Padding(
                              padding: EdgeInsets.all((4).w),
                              child: Icon(
                                Icons.close_rounded,
                                size: (18).sp,
                                color: mutedText,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Two-column responsive grid or empty state
                Expanded(
                  child: filtered.isEmpty
                      ? _buildEmptyState()
                      : GridView.builder(
                          key: const ValueKey('popular_destinations_grid'),
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            (16).w,
                            (2).h,
                            (16).w,
                            (20).h,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: (14).w,
                            mainAxisSpacing: (14).h,
                            childAspectRatio: 1.15,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) =>
                              _buildDestinationGridCard(filtered[index]),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDestinationGridCard(DestinationModel destination) {
    return GestureDetector(
      key: ValueKey('destination_grid_card_${destination.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DestinationDetailsScreen(destination: destination),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular((16).r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: (8).r,
              offset: Offset(0, (3).h),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular((16).r),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                destination.imageAsset,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: const Color(0xFF4A708B),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: (60).h,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.65),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: (10).w,
                right: (10).w,
                bottom: (10).h,
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      size: (15).sp,
                      color: Colors.white,
                    ),
                    SizedBox(width: (4).w),
                    Expanded(
                      child: Text(
                        destination.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (13.5).sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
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
    );
  }

  Widget _buildEmptyState() {
    return Center(
      key: const ValueKey('popular_destinations_empty_state'),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: (24).w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.location_off_rounded,
              size: (44).sp,
              color: const Color(0xFF94A3B8),
            ),
            SizedBox(height: (12).h),
            Text(
              'No destinations found',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: (15).sp,
                fontWeight: FontWeight.w600,
                color: navyText,
              ),
            ),
            SizedBox(height: (4).h),
            Text(
              'Try another destination name or clear your search.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                color: mutedText,
              ),
            ),
            SizedBox(height: (14).h),
            GestureDetector(
              key: const ValueKey('popular_destinations_empty_clear_button'),
              behavior: HitTestBehavior.opaque,
              onTap: _clearSearch,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (18).w,
                  vertical: (9).h,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryCyan,
                  borderRadius: BorderRadius.circular((20).r),
                ),
                child: Text(
                  'Clear Search',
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
      ),
    );
  }
}

