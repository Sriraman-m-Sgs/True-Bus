import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/providers/theme_provider.dart';
import 'package:true_travels/login_screen/splash_screen.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/slots/providers/owner_slot_provider.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final initialThemeMode = await ThemeProvider.loadSavedThemeMode();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(TrueBusApp(initialThemeMode: initialThemeMode));
}

typedef TrueTravelsApp = TrueBusApp;

class TrueBusApp extends StatelessWidget {
  final ThemeMode? initialThemeMode;

  const TrueBusApp({super.key, this.initialThemeMode});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(initialMode: initialThemeMode),
        ),
        ChangeNotifierProvider<ProfileProvider>(
          create: (_) => ProfileProvider(),
        ),
        ChangeNotifierProvider<WishlistProvider>(
          create: (_) => WishlistProvider(),
        ),
        ChangeNotifierProvider<TravellerHomeProvider>(
          create: (_) => TravellerHomeProvider(),
        ),
        ChangeNotifierProvider<EnquiryProvider>(
          create: (_) => EnquiryProvider(),
        ),
        ChangeNotifierProvider<BookingProvider>(
          create: (_) => BookingProvider(),
        ),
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
      child: Selector<ThemeProvider, ThemeMode>(
        selector: (_, themeProvider) => themeProvider.themeMode,
        builder: (context, currentMode, _) {
          return MaterialApp(
          title: 'True Bus',
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
