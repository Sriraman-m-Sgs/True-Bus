import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/auth/services/auth_session_coordinator.dart';
import 'package:true_travels/features/common/navigation/app_route_observer.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/providers/theme_provider.dart';
import 'package:true_travels/login_screen/login_screen.dart';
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

class TrueBusApp extends StatefulWidget {
  final ThemeMode? initialThemeMode;
  final Widget? home;

  const TrueBusApp({
    super.key,
    this.initialThemeMode,
    this.home,
  });

  @override
  State<TrueBusApp> createState() => _TrueBusAppState();
}

class _TrueBusAppState extends State<TrueBusApp> {
  late final AuthProvider _authProvider;
  late final ThemeProvider _themeProvider;
  late final ProfileProvider _profileProvider;
  late final WishlistProvider _wishlistProvider;
  late final TravellerHomeProvider _travellerHomeProvider;
  late final EnquiryProvider _enquiryProvider;
  late final BookingProvider _bookingProvider;
  late final OwnerDashboardProvider _ownerDashboardProvider;
  late final OwnerSubscriptionProvider _ownerSubscriptionProvider;
  late final OwnerSlotProvider _ownerSlotProvider;
  late final OwnerVehicleListingProvider _ownerVehicleListingProvider;

  bool _hasHandledCurrentExpiry = false;

  @override
  void initState() {
    super.initState();
    _authProvider = AuthProvider();
    _themeProvider = ThemeProvider(initialMode: widget.initialThemeMode);
    _profileProvider = ProfileProvider();
    _wishlistProvider = WishlistProvider();
    _travellerHomeProvider = TravellerHomeProvider();
    _enquiryProvider = EnquiryProvider();
    _bookingProvider = BookingProvider();
    _ownerDashboardProvider = OwnerDashboardProvider();
    _ownerSubscriptionProvider = OwnerSubscriptionProvider();
    _ownerSlotProvider = OwnerSlotProvider();
    _ownerVehicleListingProvider = OwnerVehicleListingProvider();

    _authProvider.addListener(_onAuthStateChanged);
    AuthSessionCoordinator.registerSessionExpiredHandler(_handleSessionExpired);
  }

  void _onAuthStateChanged() {
    if (_authProvider.isAuthenticated &&
        (_authProvider.fToken?.isNotEmpty ?? false)) {
      _hasHandledCurrentExpiry = false;
    }
  }

  Future<void> _handleSessionExpired(String message) async {
    if (!mounted || _hasHandledCurrentExpiry) return;
    _hasHandledCurrentExpiry = true;

    await _authProvider.logout();
    _profileProvider.resetAuthenticatedState();
    _wishlistProvider.clearSessionState();
    _enquiryProvider.clearSessionState();
    _bookingProvider.clearSessionState();
    _ownerVehicleListingProvider.clearAuthenticatedOwnerState(resetForm: false);
    _ownerDashboardProvider.resetSessionState();
    _travellerHomeProvider.switchToHome();

    final navigator = appNavigatorKey.currentState;
    if (navigator == null || !mounted) return;

    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );

    final displayMsg = message.trim().isNotEmpty
        ? message.trim()
        : 'Session logged out. Please login again.';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navCtx = appNavigatorKey.currentContext;
      if (navCtx == null || !navCtx.mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(navCtx);
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(displayMsg),
          backgroundColor: const Color(0xFFD97706),
          behavior: SnackBarBehavior.floating,
        ),
      );
    });
  }

  @override
  void dispose() {
    _authProvider.removeListener(_onAuthStateChanged);
    AuthSessionCoordinator.registerSessionExpiredHandler(null);
    _authProvider.dispose();
    _themeProvider.dispose();
    _profileProvider.dispose();
    _wishlistProvider.dispose();
    _travellerHomeProvider.dispose();
    _enquiryProvider.dispose();
    _bookingProvider.dispose();
    _ownerDashboardProvider.dispose();
    _ownerSubscriptionProvider.dispose();
    _ownerSlotProvider.dispose();
    _ownerVehicleListingProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider<ThemeProvider>.value(value: _themeProvider),
        ChangeNotifierProvider<ProfileProvider>.value(value: _profileProvider),
        ChangeNotifierProvider<WishlistProvider>.value(value: _wishlistProvider),
        ChangeNotifierProvider<TravellerHomeProvider>.value(
          value: _travellerHomeProvider,
        ),
        ChangeNotifierProvider<EnquiryProvider>.value(value: _enquiryProvider),
        ChangeNotifierProvider<BookingProvider>.value(value: _bookingProvider),
        ChangeNotifierProvider<OwnerDashboardProvider>.value(
          value: _ownerDashboardProvider,
        ),
        ChangeNotifierProvider<OwnerSubscriptionProvider>.value(
          value: _ownerSubscriptionProvider,
        ),
        ChangeNotifierProvider<OwnerSlotProvider>.value(
          value: _ownerSlotProvider,
        ),
        ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
          value: _ownerVehicleListingProvider,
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
            navigatorKey: appNavigatorKey,
            navigatorObservers: [appRouteObserver],
            home: widget.home ?? const SplashScreen(),
          );
        },
      ),
    );
  }
}
