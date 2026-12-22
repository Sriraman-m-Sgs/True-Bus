import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/providers/theme_provider.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/slots/providers/owner_slot_provider.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';

const String mockTestToken = 'mock_session_token_001';
const int mockTestUserId = 9001;

/// Wraps [child] with the full application [MultiProvider] tree used by screens.
Widget wrapWithProviders(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
      ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
      ChangeNotifierProvider<ProfileProvider>(create: (_) => ProfileProvider()),
      ChangeNotifierProvider<WishlistProvider>(
        create: (_) => WishlistProvider(),
      ),
      ChangeNotifierProvider<TravellerHomeProvider>(
        create: (_) => TravellerHomeProvider(),
      ),
      ChangeNotifierProvider<EnquiryProvider>(create: (_) => EnquiryProvider()),
      ChangeNotifierProvider<BookingProvider>(create: (_) => BookingProvider()),
      ChangeNotifierProvider<OwnerDashboardProvider>(
        create: (_) => OwnerDashboardProvider(),
      ),
      ChangeNotifierProvider<OwnerSubscriptionProvider>(
        create: (_) => OwnerSubscriptionProvider(),
      ),
      ChangeNotifierProvider<OwnerSlotProvider>(
        create: (_) => OwnerSlotProvider(),
      ),
      ChangeNotifierProvider<OwnerVehicleListingProvider>(
        create: (_) => OwnerVehicleListingProvider(),
      ),
    ],
    child: child,
  );
}

