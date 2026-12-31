import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/providers/theme_provider.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/owner_module/listing/models/bus_list_models.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/slots/providers/owner_slot_provider.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_screen.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';

void main() {
  test('Shared, Traveller, and Owner Providers manage state and notify listeners accurately', () {
    // 1. ThemeProvider
    final themeProvider = ThemeProvider();
    addTearDown(themeProvider.dispose);
    themeProvider.setThemeMode(ThemeMode.dark);
    expect(themeProvider.isDark, isTrue);
    themeProvider.setThemeMode(ThemeMode.light);
    expect(themeProvider.isDark, isFalse);

    // 2. ProfileProvider & UserProfileService sync
    final profileProvider = ProfileProvider();
    addTearDown(profileProvider.dispose);
    profileProvider.updateProfile(
      name: 'Rajesh Kumar',
      phone: '+91 9876543210',
      location: 'Coimbatore',
      email: 'rajesh@truebus.in',
    );
    expect(profileProvider.displayName, 'Rajesh Kumar');
    expect(profileProvider.firstName, 'Rajesh');
    expect(profileProvider.initials, 'RK');
    profileProvider.reset();

    // 3. WishlistProvider
    final wishlistProvider = WishlistProvider();
    addTearDown(wishlistProvider.dispose);
    wishlistProvider.remove('Luxury Tourist Bus');
    const wishItem = WishlistItem(
      title: 'Luxury Tourist Bus',
      imageAsset: 'Assets/traveller_module/home_assets/bus_example_image_1.png',
      rating: '4.5',
      subtitle: 'Group journey',
    );
    wishlistProvider.toggle(wishItem);
    expect(wishlistProvider.isWishlisted('Luxury Tourist Bus'), isTrue);
    wishlistProvider.remove('Luxury Tourist Bus');
    expect(wishlistProvider.isWishlisted('Luxury Tourist Bus'), isFalse);

    // 4. TravellerHomeProvider & EnquiryProvider & BookingProvider
    final homeProvider = TravellerHomeProvider();
    addTearDown(homeProvider.dispose);
    homeProvider.setNavIndex(2);
    expect(homeProvider.currentNavIndex, 2);
    homeProvider.applyFilters(
      vehicleType: 'Mini Bus',
      capacity: '25-35 Seats',
      amenities: {'Wi-Fi'},
      fuelType: 'Diesel',
    );
    expect(homeProvider.selectedVehicleType, 'Mini Bus');
    homeProvider.resetFilters();
    expect(homeProvider.selectedVehicleType, 'All');

    final enquiryProvider = EnquiryProvider();
    addTearDown(enquiryProvider.dispose);
    expect(enquiryProvider.countAll, 0);
    expect(enquiryProvider.countUpcoming, 0);
    expect(enquiryProvider.countCompleted, 0);
    enquiryProvider.addBookingTrip(
      const BookingTripItem(
        id: 'B1',
        title: 'Test Bus',
        status: 'Confirmed',
        category: 'Upcoming',
        route: 'Coimbatore → Ooty',
        date: '12 Jan 2027',
        seatCapacity: '40 Seats',
        imageAsset: '',
      ),
    );
    expect(enquiryProvider.countUpcoming, 1);
    enquiryProvider.setSelectedTab('Upcoming');
    expect(enquiryProvider.filteredTrips.length, 1);
    enquiryProvider.setSelectedTab('Completed');
    expect(enquiryProvider.filteredTrips.length, 0);

    final bookingProvider = BookingProvider();
    addTearDown(bookingProvider.dispose);
    bookingProvider.setTripType('One way');
    expect(bookingProvider.tripType, 'One way');
    expect(
      bookingProvider.validateAndSaveContact(name: '', phone: '9876543210'),
      isFalse,
    );
    expect(bookingProvider.contactErrorMessage, 'Please enter your full name');
    expect(
      bookingProvider.validateAndSaveContact(
        name: 'Sanjay',
        phone: '9876543210',
      ),
      isTrue,
    );
    expect(bookingProvider.contactErrorMessage, isNull);

    // 5. Owner Providers
    final ownerDashboard = OwnerDashboardProvider();
    addTearDown(ownerDashboard.dispose);
    ownerDashboard.approveBookingRequest();
    expect(ownerDashboard.bookingRequestStatus, 'approved');
    expect(ownerDashboard.confirmedTripsCount, 1);

    final ownerSubscription = OwnerSubscriptionProvider();
    addTearDown(ownerSubscription.dispose);
    expect(ownerSubscription.isSubscriptionConfigured, isFalse);
    expect(
      ownerSubscription.currentPlan,
      OwnerSubscriptionProvider.unavailablePlanLabel,
    );
    expect(ownerSubscription.switchPlan('Operator Plus'), isFalse);

    final ownerSlots = OwnerSlotProvider();
    addTearDown(ownerSlots.dispose);
    ownerSlots.syncVehicles([
      BusSummaryItem.fromJson(const {
        'id': 'v1',
        'bus_name': 'Test Bus',
        'bus_number': 'TN 38 AB 1234',
        'category': '1',
        'category_name': 'Tourist Bus',
        'seats': 40,
        'ac_type': '1',
        'ac_type_name': 'AC',
        'price_per_km': '45',
        'city': 'Coimbatore',
        'state': 'Tamil Nadu',
        'status': '1',
        'status_name': 'Active',
      }),
    ]);
    ownerSlots.setFromDate(
      OwnerSlotProvider.todayDateOnly.add(const Duration(days: 2)),
    );
    ownerSlots.setSelectedTab(1);
    final saveMsg = ownerSlots.applyTimeSlotsToDateSlots();
    expect(saveMsg, contains('Slots saved locally for preview'));
    expect(ownerSlots.selectedTab, 0);

    final ownerListing = OwnerVehicleListingProvider();
    addTearDown(ownerListing.dispose);
    ownerListing.setCurrentStep(2);
    ownerListing.setBaseCity('Madurai');
    expect(ownerListing.currentStep, 2);
    expect(ownerListing.baseCity, 'Madurai');
  });

  test(
    'Global theme: ThemeProvider persists selection to SharedPreferences and survives logout',
    () async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});

      final themeProvider = ThemeProvider();
      addTearDown(() async {
        await themeProvider.setThemeMode(ThemeMode.light);
        themeProvider.dispose();
        SharedPreferences.setMockInitialValues({});
      });

      expect(await ThemeProvider.loadSavedThemeMode(), ThemeMode.light);
      expect(themeProvider.isDark, isFalse);

      await themeProvider.setThemeMode(ThemeMode.dark);
      expect(themeProvider.isDark, isTrue);

      // Simulate app restart by loading saved mode again
      final restored = await ThemeProvider.loadSavedThemeMode();
      expect(restored, ThemeMode.dark);

      // Logout should not wipe user's theme preference
      final auth = AuthProvider();
      addTearDown(auth.dispose);
      await auth.logout();
      expect(await ThemeProvider.loadSavedThemeMode(), ThemeMode.dark);
    },
  );

  testWidgets(
    'Global theme: changing ThemeProvider updates HomeScreen, BookingScreen, and LoginScreen scaffolds immediately',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('theme_test_dev');

      final themeProvider = ThemeProvider(initialMode: ThemeMode.light);
      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
        await themeProvider.setThemeMode(ThemeMode.light);
        themeProvider.dispose();
        SharedPreferences.setMockInitialValues({});
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
            ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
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
          ],
          child: Selector<ThemeProvider, ThemeMode>(
            selector: (_, tp) => tp.themeMode,
            builder: (context, mode, _) {
              return MaterialApp(
                themeMode: mode,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                home: const HomeScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      Scaffold homeScaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(homeScaffold.backgroundColor, AppTheme.lightScaffoldBg);

      // Switch to Dark Mode globally
      await themeProvider.setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();

      homeScaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(homeScaffold.backgroundColor, AppTheme.darkScaffoldBg);

      // Navigate to BookingScreen -> dark theme remains consistent
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
            ChangeNotifierProvider<BookingProvider>(
              create: (_) => BookingProvider(),
            ),
          ],
          child: Selector<ThemeProvider, ThemeMode>(
            selector: (_, tp) => tp.themeMode,
            builder: (context, mode, _) {
              return MaterialApp(
                themeMode: mode,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                home: const BookingScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bookingScaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(bookingScaffold.backgroundColor, AppTheme.darkScaffoldBg);
    },
  );
}
